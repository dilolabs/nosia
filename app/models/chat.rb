class Chat < ApplicationRecord
  # Raised inside the streaming loop when the user hits stop; caught by the
  # completion path, which keeps whatever already streamed.
  class GenerationStopped < StandardError; end

  include ActionView::RecordIdentifier
  include LocalizedBroadcasting
  include AccountScoped
  include AnswerRelevance
  include AugmentedPrompt
  include Completionable
  include ContextRelevance
  include ModelContextProtocol
  include SimilaritySearch
  include AgentSkillable

  acts_as_chat
  broadcasts_localized_to ->(chat) { [ chat, "messages" ] }

  belongs_to :account
  belongs_to :chat, optional: true
  belongs_to :user
  has_many :chats, dependent: :destroy
  has_many :token_usages, dependent: :destroy

  before_destroy :destroy_provider_usage, prepend: true

  scope :root, -> { where(chat_id: nil) }

  # @param chats [Array<Chat>] Already-authorized, bounded rows
  # @return [Hash] First user-question markup keyed by chat ID; blank messages may map to nil
  def self.first_questions_for(chats)
    return {} if chats.empty?

    Message.user.where(chat_id: chats.map(&:id))
      .select("DISTINCT ON (chat_id) messages.*")
      .reorder(:chat_id, :created_at, :id)
      .to_h { |message| [ message.chat_id, message.question ] }
  end

  # Chats whose user questions contain the literal query, ignoring the retrieved
  # <context> block stored inside each question.
  scope :with_matching_questions, ->(query) do
    questions = Message.user.where("messages.chat_id = chats.id").where(
      "regexp_replace(messages.content, :context_pattern, '', 'gis') ILIKE :pattern",
      context_pattern: "<context>.*?</context>", pattern: "%#{sanitize_sql_like(query)}%")
    where(questions.arel.exists)
  end

  # Recompute cached token counters from the token_usages event log (drift repair).
  # Rails 8's sum takes a single column, so two queries (small, indexed).
  def recount!
    update!(input_tokens_count: token_usages.sum(:input_tokens) || 0,
            output_tokens_count: token_usages.sum(:output_tokens) || 0)
  end

  # Per-kind token breakdown: { "completion" => [in, out], ... }
  def token_totals_by_kind
    inputs = token_usages.group(:kind).sum(:input_tokens)
    outputs = token_usages.group(:kind).sum(:output_tokens)
    (inputs.keys | outputs.keys).index_with do |kind|
      [ inputs[kind] || 0, outputs[kind] || 0 ]
    end
  end

  # Bounded poll over a user message's attached sources (websites, documents)
  # until every one reaches a terminal index_status (indexed or failed), or the
  # timeout elapses. Returns { ready:, failed:, timed_out: }. No-op when the
  # message has no attached sources.
  def wait_for_attached_sources!(user_message, timeout: ENV.fetch("CHAT_INDEXING_TIMEOUT", 120).to_i.seconds, step: 1.second)
    sources = user_message.attached_websites + user_message.attached_documents
    return { ready: [], failed: [], timed_out: [] } if sources.empty?

    broadcast_thinking_phase("indexing")

    deadline = Time.current + timeout

    loop do
      pending = sources.reject { |source| source.indexed? || source.failed? }
      break if pending.empty? || Time.current >= deadline
      sleep step
      sources = sources.map(&:reload)
    end

    {
      ready:     sources.select { |source| source.indexed? },
      failed:    sources.select { |source| source.failed? },
      timed_out: sources.reject { |source| source.indexed? || source.failed? }
    }
  end

  # Record a TokenUsage for an assistant message produced by a completion,
  # de-duped via the polymorphic source link (idempotent: re-running a
  # completion for the same message does not create a duplicate). Called from
  # Chat::Completionable#complete_with_nosia with the just-completed message.
  # @param message [Message, nil] Persisted assistant with normalized provider usage
  # @return [TokenUsage, nil] The new ledger event, or nil for unreported/already-recorded usage
  # @raise [ActiveRecord::RecordInvalid] if the ledger event cannot be saved
  def record_completion_usage!(message)
    return if message.nil?
    tokens = message.tokens
    return if tokens.input.nil?
    return if TokenUsage.where(source: message).exists?

    TokenUsage.create!(
      account_id:,
      chat_id: id,
      kind: :completion,
      source: message,
      model_id: message.model,
      input_tokens: tokens.input || 0,
      output_tokens: tokens.output || 0,
      cached_tokens: tokens.cache_read || 0,
      cache_creation_tokens: tokens.cache_write || 0,
      thinking_tokens: tokens.thinking || 0
    )
  end

  # Remove blank assistant messages left behind by a failed or empty generation.
  # ruby_llm serializes every persisted message into the next request's history, and
  # an assistant message with nil/empty content makes the provider reject the whole
  # request ("invalid message content type: <nil>"), which permanently blocks every
  # further turn in the chat. A blank assistant that carries tool_calls is a
  # legitimate intermediate step, so it is preserved. Called before each completion
  # so a prior failed turn cannot poison the conversation.
  # @return [Array<Message>] Destroyed blank assistant records without internal tool calls
  def purge_blank_assistant_messages!
    messages.assistant.where(content: [ nil, "" ]).where.missing(:ruby_llm_tool_calls).destroy_all
  end

  def first_question
    messages.where(role: "user").order(:created_at).first&.question
  end

  def response_number
    Message.where(chat_id: id).count
  end

  def title
    first_question
  end

  # Mark the chat as actively generating so the composer renders busy. Also
  # clears a stale stop flag so the next turn isn't aborted by an old click.
  # No broadcast —
  # the create response renders the busy form, and a fresh page load mid-generation
  # reads `generating` from the DB (reconnect-safe). Uses update_column to skip this
  # model's broadcasts_localized_to after_update_commit auto-replace (a spurious
  # chat-partial BroadcastJob that is a no-op on the show page, which has no
  # #chat_<id> target).
  def start_generation!
    update_columns(generating: true, stopped_at: nil)
  end

  # Called from the web process while the worker streams: raises the flag the
  # streaming loop checks between chunks and unlocks the composer right away.
  def stop_generation!
    update_columns(stopped_at: Time.current, generating: false)
  end

  def generation_stopped?
    stopped_at.present?
  end

  # Mark generation done and broadcast the composer unlock + a thinking_animation
  # remove (no-op on success where broadcast_created already removed it; cleans up the
  # error-before-bubble case). update_column skips the broadcasts_localized_to
  # auto-replace; the two explicit broadcasts are synchronous so the unlock is immediate.
  # Errors that mean the model cannot be reached at all, as opposed to a failed answer.
  UNAVAILABLE_ERRORS = [ RubyLLM::ConfigurationError, Faraday::ConnectionFailed, Faraday::TimeoutError ].freeze

  # A turn that could not be answered leaves a visible, retryable notice instead of vanishing.
  # The notice has no content, so the next turn purges it from the history sent to the model.
  def fail_generation!(question, error)
    kind = UNAVAILABLE_ERRORS.any? { |klass| error.is_a?(klass) } ? "unavailable" : "failed"
    messages.create!(role: "assistant", content: "", metadata: { "generation_error" => kind, "original_question" => question.to_s })
  end

  def finish_generation!
    update_column(:generating, false)
    broadcast_localized_to :replace, self, "messages",
      target: "#{dom_id(self)}_message_form",
      partial: "messages/form",
      locals: { chat: self }
    broadcast_localized_to :remove, self, :messages, target: "thinking_animation"

    # Safety net for missed live broadcasts: at completion the DB holds the final
    # state, so a morph refresh re-renders every subscribed tab from it. A tab that
    # dropped its subscription mid-stream (and would otherwise sit stuck on
    # "Preparing" / the streaming placeholder) recovers here without a manual reload.
    broadcast_localized_to :refresh, self, :messages
  end

  private
    def destroy_provider_usage
      # Nosia deletes chat-owned usage before RubyLLM nullifies the chat link.
      ruby_llm_usages.reset.destroy_all
    end
end
