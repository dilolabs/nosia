# Literal, case-insensitive search across one account: its active notes, its
# sources and the searcher's own conversations. The account must already be one
# the user belongs to; every query below stays inside it, and conversations
# stay private to their author.
class Account::Search
  MAX_QUERY_LENGTH = 200
  RESULT_LIMIT = 8

  attr_reader :account, :user, :query

  # @param account [Account] An account the user is a member of
  # @param user [User] The searcher
  # @param query [Object] Raw input; anything but a String is ignored
  def initialize(account, user:, query:)
    @account = account
    @user = user
    @query = normalize(query)
  end

  # @return [Array<Note>]
  def notes
    @notes ||= query ? Note.active_in(account.id).search_literal(query).order(content_updated_at: :desc, id: :desc).limit(RESULT_LIMIT).to_a : []
  end

  # @return [Array<Chat>]
  def chats
    @chats ||= query ? account.conversations_for(user).with_matching_questions(query).limit(RESULT_LIMIT).to_a : []
  end

  # @return [Hash] First question of each found chat, keyed by chat ID
  def chat_titles
    @chat_titles ||= Chat.first_questions_for(chats)
  end

  # @return [Array<Document, Text, Qna, Website>]
  def sources
    @sources ||= query ? SourceRow.search_records(account, query:, limit: RESULT_LIMIT) : []
  end

  def empty?
    [ notes, chats, sources ].all?(&:empty?)
  end

  private
    def normalize(input)
      if input.is_a?(String)
        input.delete("\0").strip.first(MAX_QUERY_LENGTH).presence
      end
    end
end
