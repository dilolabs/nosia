require "test_helper"
require_relative "../support/account_experience_fixtures"

class WorkspaceNavigationTest < ActionDispatch::IntegrationTest
  include AccountExperienceFixtures

  setup { sign_in_overview }

  test "account navigation puts Accounts before Settings and keeps the chosen account across tools" do
    get settings_path
    links = css_select(".n-orbite-rail a.n-orbite-link").map { |link| link["href"] }
    assert_equal [ accounts_path, settings_path ], links.last(2)
    assert_select ".n-orbite-rail a[href^='/accounts/'][href$='/search']", count: 0

    patch workspace_account_path, params: { account_id: @second.id, destination: "notes" }
    assert_redirected_to account_notes_workspace_path(@second)
    get notes_entry_path
    assert_redirected_to account_notes_workspace_path(@second)
    get new_chat_path
    assert_select "select[name='chat[account_id]'] option[value='#{@second.id}'][selected]"
    get sources_path
    assert_select "[data-source-workspace] [data-workspace-scope]", text: /#{Regexp.escape(@second.name)}/
    get user_root_path
    assert_select "[data-dashboard] form[action=?]", account_search_path(@second)
    assert_equal @first, @user.first_account
  end

  test "workspace selection rejects foreign memberships and falls back when a membership ends" do
    patch workspace_account_path, params: { account_id: @foreign.id, destination: "notes" }
    assert_response :not_found

    patch workspace_account_path, params: { account_id: @second.id, destination: "sources" }
    assert_redirected_to account_sources_path(@second)
    experience(:account_users, :overview_owner_second).destroy!
    get notes_entry_path
    assert_redirected_to account_notes_workspace_path(@first)
  end

  test "search stays in the selected account and shows only personal conversations" do
    text = experience(:texts, :overview_second_text)
    chat = experience(:chats, :overview_second_chat_27)
    peer = experience(:chats, :overview_member_chat)
    experience(:messages, :overview_member_question).update_columns(content: "Research question from another user")
    note = Note.save_draft!(account: @second, folder: @second.general_note_folder,
      draft_key: SecureRandom.uuid, title: "Field notes", body_html: "<p>Research discussion</p>")
    trashed = Note.save_draft!(account: @second, folder: @second.general_note_folder,
      draft_key: SecureRandom.uuid, title: "Research trash", body_html: "")
    trashed.trash
    experience(:texts, :overview_first_text).update_columns(title: "Research evidence from another account")

    get account_search_path(@second), params: { q: "Research" }
    assert_response :success
    assert_select "#search-notes + ul a[href=?]", account_note_path(@second, note)
    assert_select "#search-notes + ul a[href=?]", account_note_path(@second, trashed), count: 0
    assert_select "#search-conversations + ul a[href=?]", chat_path(chat)
    assert_select "#search-conversations + ul a[href=?]", chat_path(peer), count: 0
    assert_select "#search-sources + ul a[href=?]", account_sources_text_path(@second, text)
    refute_includes response.body, "Research evidence from another account"

    get account_search_path(@foreign), params: { q: "Research" }
    assert_response :not_found
  end

  test "a new account only asks for a name and becomes active" do
    get new_account_path
    assert_select ".n-account-form input[name='account[name]'][required]"
    assert_select ".n-account-form input[name='account[uid]']", count: 0

    assert_no_difference("Account.count") do
      post accounts_path, params: { account: { name: " " } }
    end
    assert_response :unprocessable_entity
    assert_select "input[name='account[name]'][aria-invalid=true]"

    assert_difference("Account.count") do
      post accounts_path, params: { account: { name: "Personal notes" } }
    end
    account = @user.accounts.find_by!(name: "Personal notes")
    assert_nil account.uid
    assert_redirected_to account_path(account)
    get notes_entry_path
    assert_redirected_to account_notes_workspace_path(account)
  end

  test "search finds accented question text and skips private context embedded in the message" do
    chat = experience(:chats, :overview_first_chat)
    experience(:messages, :overview_first_question).update_columns(
      content: "<context>Unique background marker</context><p>Quelles expériences sont pertinentes ?</p>")

    get account_search_path(@first), params: { q: "expériences" }
    assert_response :success
    assert_select "#search-conversations + ul a[href=?]", chat_path(chat)

    get account_search_path(@first), params: { q: "Unique background marker" }
    assert_response :success
    assert_select "#search-conversations", count: 0
  end

  test "search ignores malformed queries instead of failing" do
    get account_search_path(@first), params: { q: [ "Research" ] }
    assert_response :success
    assert_select "#search-notes", count: 0

    get account_search_path(@first), params: { q: { nested: "Research" } }
    assert_response :success
  end

  test "switching account from Sources lands on the full Sources page of the new account" do
    turbo = { "Accept" => "text/vnd.turbo-stream.html, text/html, application/xhtml+xml" }
    patch workspace_account_path, params: { account_id: @second.id, destination: "sources" }, headers: turbo
    assert_redirected_to account_sources_path(@second)

    # Turbo follows the redirect with the form's Accept header; the list page must still be HTML.
    get account_sources_path(@second), headers: turbo
    assert_response :success
    assert_equal "text/html", response.media_type
    assert_select "[data-source-workspace] h1", text: I18n.t("nosia.sources.title")

    get account_sources_path(@second, page: 2, format: :turbo_stream)
    assert_equal "text/vnd.turbo-stream.html", response.media_type
  end

  test "the rail marks the current section even when its pages live under an account" do
    get account_notes_workspace_path(@first)
    assert_select ".n-orbite-rail a.n-orbite-link[href='#{notes_entry_path}'][aria-current=page]"

    get account_sources_path(@second)
    assert_select ".n-orbite-rail a.n-orbite-link[href='#{sources_path}'][aria-current=page]"
    assert_select ".n-orbite-rail a.n-orbite-link[href='#{notes_entry_path}'][aria-current]", count: 0
  end
end
