class ChatResponseJob < ApplicationJob
  queue_as :real_time

  # Transient provider/network failures deserve another shot. Anything else
  # propagates: Solid Queue marks the execution failed and Mission Control
  # surfaces it, instead of a swallow-rescue hiding dead chats as successes.
  # Once retries are exhausted, the conversation shows the failure instead of going quiet.
  retry_on Faraday::TimeoutError, Faraday::ConnectionFailed,
    wait: :polynomially_longer, attempts: 3 do |job, error|
    if (chat = Chat.find_by(id: job.arguments.first))
      ActsAsTenant.with_tenant(chat.account) do
        chat.fail_generation!(job.arguments.second, error)
        chat.finish_generation!
      end
    end
    raise error
  end

  around_perform do |job, operation|
    chat = Chat.find(job.arguments.first)
    ActsAsTenant.with_tenant(chat.account) { operation.call }
  end

  def perform(chat_id, content, user_message_id = nil)
    Rails.logger.info "=== ChatResponseJob started for chat ##{chat_id} ==="
    chat = Chat.find(chat_id)
    user_message = user_message_id ? Message.find(user_message_id) : nil

    # Drop any blank assistant message left by a previous failed/empty generation.
    # ruby_llm would serialize it into this request's history and the provider
    # rejects nil content ("invalid message content type: <nil>"), which would
    # otherwise block every further response in this chat.
    chat.purge_blank_assistant_messages!

    # Wait for any sources attached to the user message to finish indexing so
    # retrieval can find them; collect the ones that failed or timed out so the
    # model can be warned instead of hallucinating over them.
    excluded = if user_message
      wait_result = chat.wait_for_attached_sources!(user_message)
      wait_result[:failed] + wait_result[:timed_out]
    else
      []
    end

    note_access = Chat::NoteRetrieval.web
    if Rails.application.config.agent_skills.enabled
      result = chat.complete_with_agent_skills(content, user_message: user_message, excluded_sources: excluded, note_access:)
    else
      result = chat.complete_with_nosia(content, user_message: user_message, excluded_sources: excluded, note_access:)
    end
    Rails.logger.info "=== ChatResponseJob completed. Result: #{result&.id} ==="
  rescue Faraday::TimeoutError, Faraday::ConnectionFailed
    raise # retried above
  rescue StandardError => error
    chat&.fail_generation!(content, error)
    raise
  ensure
    # Unlock the composer and clear any stuck thinking animation, whether the
    # completion succeeded or raised. The controller set generating=true on submit.
    chat&.finish_generation!
  end
end
