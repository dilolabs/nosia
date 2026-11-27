# Groups conversations for the history palette: today, yesterday, the previous 7 days, older.
module ChatHistoryHelper
  CHAT_HISTORY_GROUPS = %i[today yesterday week older].freeze

  def chat_history_groups(conversations)
    today = Time.zone.today
    grouped = conversations.group_by do |conversation|
      day = conversation.updated_at.in_time_zone.to_date
      if day >= today then :today
      elsif day == today - 1 then :yesterday
      elsif day > today - 7 then :week
      else :older
      end
    end
    CHAT_HISTORY_GROUPS.filter_map { |group| [ group, grouped[group] ] if grouped[group] }.to_h
  end
end
