require "test_helper"
require_relative "../support/account_experience_fixtures"

class DashboardsControllerTest < ActionDispatch::IntegrationTest
  include AccountExperienceFixtures

  setup { sign_in_overview }

  test "home puts the composer first and resumes active notes without creating records or jobs" do
    previous = create_note(@first, "Previous edits")
    latest = create_note(@first, "", "<p>Draft of the <strong>research summary</strong></p>")
    latest.update_columns(content_updated_at: 1.hour.from_now)
    trashed = create_note(@first, "Trashed note")
    trashed.trash
    create_note(@second, "Other account")
    previous.update_columns(updated_at: 1.day.from_now)
    clear_enqueued_jobs

    assert_no_difference [ "Note.count", "Chat.count", "Document.count" ] do
      assert_no_enqueued_jobs { get user_root_path }
    end

    assert_response :success
    assert_select "[data-dashboard] a[href='#{new_account_note_path(@first)}']", text: "New note"
    assert_select "form[role=search][action='#{account_search_path(@first)}'] input[name=q]"
    assert_select "[data-dashboard-hero] form#chat-form[action='#{chats_path}']" do
      assert_select "input[type=hidden][name='chat[account_id]'][value='#{@first.id}']"
      assert_select "lexxy-editor[name='chat[prompt]']"
    end
    assert_select "[data-dashboard-hero] button[data-prompt-suggestion]", count: 3
    assert_equal [ latest.id.to_s, previous.id.to_s ], css_select("[data-dashboard-note]").map { |row| row["data-dashboard-note"] }
    assert_select "a[href='#{account_note_path(@first, latest)}']", text: /Research summary/i
    assert_select "a[href='#{account_note_path(@first, latest)}'] strong", count: 0
    assert_select "[data-dashboard-chat] a[href='#{chat_path(experience(:chats, :overview_first_chat))}']"
    assert_select "[data-dashboard-chat]", count: 1
    assert_select "[data-dashboard-sources] [data-source-total]", text: SourceRow.counts_for(@first)[:total].to_s
    assert_select "[data-dashboard-usage] svg.ds-sparkline"
  end

  test "switching accounts updates every action and excludes accounts outside memberships" do
    note = create_note(@second, "Research notes")
    get user_root_path, params: { account_id: @second.id, model: "overview-test-model" }

    assert_response :success
    assert_select "#workspace-account-menu button[aria-current=true]", text: /#{Regexp.escape(@second.name)}/
    assert_select "[data-dashboard] a[href='#{new_account_note_path(@second)}']"
    assert_select "[data-dashboard] form[action='#{account_search_path(@second)}']"
    assert_select "[data-dashboard] a[href='#{account_note_path(@second, note)}']"
    assert_select "[data-dashboard-chat]", count: 3
    [ :overview_first_chat, :overview_member_chat, :overview_foreign_chat, :overview_child_chat ].each do |key|
      assert_select "[data-dashboard-chat='#{experience(:chats, key).id}']", count: 0
    end
    assert_select "[data-dashboard-hero] input[name='chat[account_id]'][value='#{@second.id}']"
    assert_select "[data-dashboard-hero] input[name='chat[model]'][value='overview-test-model']"
    assert_select "[data-dashboard-sources] [data-source-total]", text: SourceRow.counts_for(@second)[:total].to_s
    assert_select "#workspace-account-menu input[name=account_id][value='#{@foreign.id}']", count: 0
    assert_equal @first, @user.first_account

    get user_root_path, params: { account_id: @foreign.id }
    assert_response :not_found
  end

  test "no-account users are directed to account setup" do
    sign_in_overview(experience(:users, :overview_no_account))
    get user_root_path

    assert_response :success
    assert_select "[data-dashboard] a.ds-btn-primary[href='#{accounts_path}']", text: "Set up an account"
    assert_select "[data-dashboard] form, [data-dashboard-note]", count: 0
  end

  test "an empty account shows capture and guidance in both locales" do
    %i[en fr].each do |locale|
      get user_root_path, headers: { "Accept-Language" => locale.to_s }

      assert_response :success
      assert_select "[data-dashboard] h1", text: /#{Regexp.union(%w[morning afternoon evening].map { |part| I18n.t("nosia.dashboard.greeting.#{part}", locale: locale) })}/
      assert_select "[data-dashboard] p", text: I18n.t("nosia.dashboard.empty_notes", locale: locale)
      assert_select "[data-dashboard] a[href='#{new_account_note_path(@first)}']",
        text: I18n.t("nosia.notes.new_note", locale: locale)
      refute_match(/translation missing|missing translation/i, response.body)
    end
  end

  test "signed-out root continues to show sign-in" do
    delete logout_path
    get root_path

    assert_response :success
    assert_select "[data-dashboard]", count: 0
    assert_select "form[action='#{login_path}']", count: 1
  end

  private
    def create_note(account, title, body_html = "")
      Note.save_draft!(account: account, folder: account.general_note_folder, draft_key: SecureRandom.uuid, title: title, body_html: body_html)
    end

  test "the workspace column counts sources by status and links to the filtered list" do
    get user_root_path, params: { account_id: @second.id }
    counts = SourceRow.counts_for(@second)

    SourceRow::STATUSES.each do |status|
      assert_select "[data-dashboard-sources] a[href='#{account_sources_path(@second, status: status)}']" do
        assert_select "[data-source-status-count]", text: counts[:by_status][status].to_s
      end
    end
  end
end
