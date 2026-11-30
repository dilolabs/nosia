require "test_helper"
require_relative "../support/account_experience_fixtures"

class AccountScopeLabelTest < ActionDispatch::IntegrationTest
  include AccountExperienceFixtures

  test "a user with one account never sees which account a page uses" do
    sign_in_overview(@member)

    [ user_root_path, agent_skills_path, mcp_servers_path, mcp_catalog_index_path, sources_path ].each do |path|
      get path
      assert_response :success
      assert_select "[data-workspace-scope], .ds-page-scope", count: 0
    end
  end

  test "a user with several accounts sees the account each page uses" do
    sign_in_overview

    [ agent_skills_path, mcp_servers_path ].each do |path|
      get path
      assert_response :success
      assert_select "[data-workspace-scope]", text: I18n.t("nosia.workspace.account", name: @first.name)
    end
    get user_root_path
    assert_select "[data-dashboard-hero] .ds-page-scope", text: I18n.t("nosia.notes.account", name: @first.name)
    refute_match(/Default account/, response.body)
  end
end
