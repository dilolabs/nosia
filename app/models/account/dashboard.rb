# What the home page shows for one account: the user's recent work to resume
# and a short pulse of the account (sources by status, usage this week).
# Every read is bounded and stays inside the account; conversations stay
# private to their author.
class Account::Dashboard
  RECENT_CHATS = 3
  RECENT_NOTES = 3
  TREND_DAYS = 7

  attr_reader :account, :user

  # @param account [Account] An account the user is a member of
  # @param user [User] The viewer
  def initialize(account, user:, now: Time.current)
    @account = account
    @user = user
    @now = now
  end

  # @return [Array<Chat>] Most recently updated root conversations, newest first
  def recent_chats
    @recent_chats ||= account.conversations_for(user).limit(RECENT_CHATS).to_a
  end

  # @return [Hash] First question of each recent chat, keyed by chat ID
  def chat_titles
    @chat_titles ||= Chat.first_questions_for(recent_chats)
  end

  # @return [Array<Note>] Most recently edited active notes
  def recent_notes
    @recent_notes ||= Note.active_in(account.id).includes(:note_folder)
      .order(content_updated_at: :desc, id: :desc).limit(RECENT_NOTES).to_a
  end

  # @return [Hash] Totals by type and status, see SourceRow.counts_for
  def source_counts
    @source_counts ||= SourceRow.counts_for(account)
  end

  # @return [Hash{Date => Integer}] Tokens per day over the last week, zero-filled
  def usage_trend
    @usage_trend ||= TokenUsage::Report.new(accounts: Account.where(id: account.id), now: @now)
      .daily_totals.to_a.last(TREND_DAYS).to_h
  end

  # @return [Integer] Tokens used over the last week
  def usage_total
    usage_trend.values.sum
  end
end
