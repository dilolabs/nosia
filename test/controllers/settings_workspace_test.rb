require "test_helper"
require_relative "../support/account_experience_fixtures"

class SettingsWorkspaceTest < ActionDispatch::IntegrationTest
  include AccountExperienceFixtures

  setup { sign_in_overview }

  test "hub groups four descriptive links with their counts under one localized heading" do
    destinations = [ agent_skills_path, system_prompts_path, mcp_servers_path, api_tokens_path ]
    titles = %w[skills prompts mcp tokens]
    descriptions = %w[skills_description prompts_description mcp_description tokens_description]

    %i[en fr].each do |locale|
      get settings_path, headers: { "Accept-Language" => locale.to_s }
      assert_response :success
      assert_select "title", text: I18n.t("nosia.nav.settings", locale: locale)
      assert_select "main h1", text: I18n.t("nosia.nav.settings", locale: locale), count: 1
      assert_select "main nav", count: 1
      assert_select "main nav a[href='#{user_root_path}']"
      assert_select "main nav [aria-current='page']", text: I18n.t("nosia.nav.settings", locale: locale), count: 1
      assert_equal destinations, css_select("[data-settings-card]").map { |link| link["href"] }

      destinations.each_with_index do |path, index|
        assert_select "a[data-settings-card][href='#{path}']" do
          assert_select "h3", text: I18n.t("nosia.#{titles[index]}.title", locale: locale)
          assert_select "[data-settings-stat]", count: 1
          assert_select "p", text: I18n.t("nosia.settings.#{descriptions[index]}", locale: locale)
          assert_select "svg[aria-hidden='true']", count: 2
          assert_select "[data-settings-card] a, [data-settings-card] button, [data-settings-card] input, [data-settings-card] select", count: 0
        end
      end

      assert_select "[data-settings-workspace] h2", text: I18n.t("nosia.settings.groups.assistant", locale: locale)
      assert_select "[data-settings-workspace] h2", text: I18n.t("nosia.settings.groups.connections", locale: locale)
      assert_select "a[href='#{api_tokens_path}'] [data-settings-stat]", text: I18n.t("nosia.settings.stats.tokens", count: @user.api_tokens.count, locale: locale)
      assert_select "[data-settings-workspace] form, [data-settings-workspace] input", count: 0
      assert_select "main svg:not([aria-hidden='true'])", count: 0
      refute_match(/translation missing|missing translation/i, response.body)
    end
  end

  test "Settings MCP and tools share navigation while chat publishes native History" do
    get settings_path
    assert_select "#accordion-right-actions, #drawer-right, [data-drawer-target]", count: 0
    assert_select "[data-settings-workspace] .hidden.lg\\:block a[href='#{new_chat_path}']", text: I18n.t("nosia.nav.new_chat")
    assert_select "#chat-history .n-orbite-panel-links a[href='#{new_chat_path}']", count: 1

    get new_chat_path
    assert_response :success
    assert_select "#accordion-right-actions, #drawer-right", count: 0
    assert_select "dialog#chat-history:not([open])", count: 1
    assert_select ".n-chat-header #workspace-history-trigger, .n-chat-header [aria-controls=chat-history]", count: 0
    assert_select "#workspace-history-rail-trigger[aria-controls=chat-history], [data-orbite-composer-navigation][aria-controls=chat-history]", count: 2

    [ api_tokens_path, system_prompts_path ].each do |path|
      get path
      assert_response :success
      assert_select "#accordion-right-actions, #drawer-right", count: 0
      assert_select "[data-settings-tool] .n-workspace-header a[href=?]", new_chat_path
      assert_select "#chat-history .n-orbite-panel-links a[href=?]", new_chat_path
      assert_select ".n-orbite-rail a[href='#{new_chat_path}']", count: 1
      assert_select "#chat-history [data-history-chat]", count: 0
    end

    get mcp_servers_path
    assert_response :success
    assert_select "#accordion-right-actions, #drawer-right, [data-drawer-target]", count: 0
    assert_select ".n-workspace-header .hidden.lg\\:block a[href='#{new_chat_path}']", text: I18n.t("nosia.nav.new_chat")
    assert_select "#chat-history .n-orbite-panel-links a[href='#{new_chat_path}']", count: 1

    get account_settings_path(@second)
    assert_redirected_to account_path(@second)

    get api_tokens_path
    assert_response :success
    assert_select "#accordion-right-actions, #drawer-right", count: 0
    assert_select "[data-settings-tool] .n-workspace-header a[href=?]", new_chat_path
    assert_select "#chat-history .n-orbite-panel-links a[href=?]", new_chat_path
  end

  test "hub remains static and read only for members and users without accounts" do
    [ @user, @member, experience(:users, :overview_no_account) ].each do |user|
      sign_in_overview(user)
      before = [ Account.count, Chat.count, Prompt.count, Document.count, Text.count, Qna.count, Website.count, ApiToken.count ]

      assert_no_enqueued_jobs { get settings_path, params: { account_id: @foreign.id } }
      assert_response :success
      assert_select "[data-settings-card]", count: 4
      assert_select "[data-workspace-scope]", count: 0
      assert_equal before, [ Account.count, Chat.count, Prompt.count, Document.count, Text.count, Qna.count, Website.count, ApiToken.count ]
    end
  end
end
