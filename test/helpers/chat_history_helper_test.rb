require "test_helper"

class ChatHistoryHelperTest < ActionView::TestCase
  Conversation = Struct.new(:name, :updated_at)

  test "conversations are grouped by recency in a fixed order, empty groups left out" do
    travel_to Time.zone.local(2026, 11, 27, 15, 0) do
      today = Conversation.new("today", 2.hours.ago)
      yesterday = Conversation.new("yesterday", 1.day.ago)
      week = Conversation.new("week", 4.days.ago)
      older = Conversation.new("older", 40.days.ago)

      groups = chat_history_groups([ older, today, week, yesterday ])

      assert_equal %i[today yesterday week older], groups.keys
      assert_equal [ today ], groups[:today]
      assert_equal [ yesterday ], groups[:yesterday]
      assert_equal [ week ], groups[:week]
      assert_equal [ older ], groups[:older]
      assert_equal %i[today older], chat_history_groups([ today, older ]).keys
    end
  end
end
