require "test_helper"
require_relative "../../support/account_experience_fixtures"

class Account::SettingsSummaryTest < ActiveSupport::TestCase
  include AccountExperienceFixtures

  test "counts the account's skills and servers and the user's tokens and prompts" do
    ActsAsTenant.with_tenant(@first) do
      @first.agent_skills.create!(name: "summarize", description: "Summaries", skill_content: "Summarize.", enabled: true)
      @first.agent_skills.create!(name: "translate", description: "Translations", skill_content: "Translate.", enabled: false)
    end
    ActsAsTenant.with_tenant(@second) do
      @second.agent_skills.create!(name: "elsewhere", description: "Other account", skill_content: "Other.", enabled: true)
    end

    summary = @first.settings_summary_for(@user)

    assert_equal 2, summary.skills_count
    assert_equal 1, summary.enabled_skills_count
    assert_equal 0, summary.mcp_servers_count
    assert_equal 0, summary.ready_mcp_servers_count
    assert_equal @user.api_tokens.count, summary.api_tokens_count
    assert_equal Prompt.where(account: @user.accounts, name: "system_prompt").count, summary.prompts_count
  end
end
