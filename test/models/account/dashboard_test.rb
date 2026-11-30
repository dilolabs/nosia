require "test_helper"
require_relative "../../support/account_experience_fixtures"

class Account::DashboardTest < ActiveSupport::TestCase
  include AccountExperienceFixtures

  test "resumes only the user's own recent conversations in the account" do
    dashboard = @second.dashboard_for(@user)

    assert_equal Account::Dashboard::RECENT_CHATS, dashboard.recent_chats.size
    assert dashboard.recent_chats.all? { |chat| chat.user_id == @user.id && chat.account_id == @second.id && chat.chat_id.nil? }
    assert_equal dashboard.recent_chats.map(&:id).sort, dashboard.chat_titles.keys.sort
  end

  test "usage trend covers the last week of the account only" do
    dashboard = @first.dashboard_for(@user)

    assert_equal Account::Dashboard::TREND_DAYS, dashboard.usage_trend.size
    assert_equal Date.current, dashboard.usage_trend.keys.last
    assert_equal dashboard.usage_trend.values.sum, dashboard.usage_total
  end

  test "source counts come from the account" do
    assert_equal SourceRow.counts_for(@second), @second.dashboard_for(@user).source_counts
  end
end
