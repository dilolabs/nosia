require "application_system_test_case"
require_relative "../support/orbite_browser_checks"
require_relative "../support/account_experience_fixtures"

class DashboardSystemTest < ApplicationSystemTestCase
  include OrbiteBrowserChecks
  include AccountExperienceFixtures

  setup { sign_in_on_home(@user) }

  teardown do
    page.driver.browser.execute_cdp("Emulation.clearDeviceMetricsOverride")
    page.driver.browser.execute_cdp("Emulation.setEmulatedMedia", features: [])
    page.current_window.resize_to(1400, 1400)
  end

  test "capture search and resume work in the selected account" do
    find("#workspace-account-trigger").click
    within("#workspace-account-menu:popover-open") { click_button @second.name }
    assert_current_path user_root_path
    assert_selector ".n-dashboard-heading .ds-page-scope", text: @second.name

    within(".n-dashboard-actions") { click_link "New note" }
    assert_current_path new_account_note_path(@second)
    assert_selector "lexxy-editor[connected]"
    fill_in "Title (optional)", with: "Quick field notes"
    find(".lexxy-editor__content").send_keys("Find this unique report detail")
    assert_selector "[data-note-autosave-target=status]", text: "Saved"

    visit user_root_path(account_id: @second.id)
    note = @second.notes.find_by!(title: "Quick field notes")
    within("[data-dashboard-note='#{note.id}']") do
      assert_text "Find this unique report detail"
      click_link "Quick field notes"
    end
    assert_current_path account_note_path(@second, note)

    visit user_root_path(account_id: @second.id)
    find(".n-workspace-search input").send_keys("unique report", :enter)
    assert_current_path account_search_path(@second, q: "unique report")
    assert_text "Quick field notes"
  end

  test "chat action sends in the selected account and centers the import control" do
    visit user_root_path(account_id: @second.id, model: "overview-test-model")
    within(".n-dashboard-actions") { click_link "New chat" }
    assert_selector "select[name='chat[account_id]'] option[selected][value='#{@second.id}']"
    assert_selector "lexxy-editor[connected]"

    [ [ 1440, 900 ], [ 375, 812 ] ].each do |width, height|
      orbite_viewport(width, height)
      centers = page.evaluate_script(<<~JS)
        [...document.querySelectorAll('.n-chat-start h1, .n-chat-source-upload > button, #chat-source-upload-help')]
          .map(e => { const box = e.getBoundingClientRect(); return box.left + box.width / 2 })
      JS
      assert_equal 3, centers.size
      assert_operator centers.max - centers.min, :<=, 1
    end

    find(".lexxy-editor__content").send_keys("Question from the workspace")
    assert_enqueued_jobs 1, only: ChatResponseJob do
      find("button[aria-label='Send']").click
      assert_selector "[data-chat-account-readonly]", text: @second.name
    end
    chat = @user.chats.order(:id).last
    assert_equal @second.id, chat.account_id
    assert_equal "Question from the workspace", chat.messages.user.last.content.strip
  end

  test "a recent conversation opens directly from home" do
    chat = experience(:chats, :overview_first_chat)
    within("[data-dashboard-chat='#{chat.id}']") { click_link "Alpha private question" }
    assert_current_path chat_path(chat)
    assert_selector ".n-chat-header h1", text: "Alpha private question"
  end

  test "the mobile selector switches accounts inside the Sources workspace" do
    orbite_viewport(375, 812)
    visit account_sources_path(@first)
    find("#workspace-mobile-trigger").click
    assert_selector "#chat-history:modal"
    find("#mobile-workspace-account-trigger").click
    within("#mobile-workspace-account-menu:popover-open") { click_button @second.name }
    assert_current_path account_sources_path(@second)
    assert_selector "[data-source-workspace] [data-workspace-scope]", text: @second.name
    visit root_path
    assert_selector ".n-dashboard-heading .ds-page-scope", text: @second.name
  end

  test "the account form creates an account from its name on mobile" do
    orbite_viewport(375, 812)
    visit new_account_path
    assert_selector ".n-account-form-page h1", text: "New Account"
    assert_no_selector "#account_uid", visible: :all
    fill_in "Account name", with: "Creative studio"
    orbite_record("new-account-mobile", {}, screenshot: true)
    click_button "Create account"
    assert_selector "[data-account-overview] h1", text: "Creative studio"
    visit root_path
    assert_selector ".n-dashboard-heading .ds-page-scope", text: "Creative studio"
  end

  test "the two entry actions fit in French in both themes across viewports" do
    @first.update_columns(name: "CompteDeRecherche" * 12)
    Note.save_draft!(account: @first, folder: @first.general_note_folder, draft_key: SecureRandom.uuid,
      title: "Préparer l’entretien", body_html: "<p>Faire le point sur les premières pistes avec l’équipe.</p>")
    orbite_select_language("FR")
    assert_selector "html[lang=fr]"

    [ [ 375, 812 ], [ 768, 1024 ], [ 1440, 900 ], [ 812, 375 ] ].each do |width, height|
      orbite_viewport(width, height)
      [ false, true ].each do |dark|
        orbite_theme(dark)
        assert_selector "h1", text: "Votre espace de travail"
        assert_no_text(/translation missing|missing translation/i)
        assert page.evaluate_script("document.querySelector('main').scrollWidth <= document.querySelector('main').clientWidth + 1")
        assert_selector ".n-dashboard-actions a.ds-btn", count: 2
        within(".n-dashboard-actions") { assert_link "Nouvelle note" }
        within(".n-dashboard-actions") { assert_link "Nouvelle conversation" }
        if [ 375, 1440 ].include?(width)
          orbite_record("workspace-#{width}-#{dark ? 'dark' : 'light'}", {}, screenshot: true)
        end
      end
    end
  end

  test "no-account setup stays actionable" do
    page.driver.browser.manage.delete_all_cookies
    sign_in_on_home(experience(:users, :overview_no_account))
    assert_no_selector ".n-dashboard-actions, .n-workspace-search"
    click_link "Set up an account"
    assert_current_path accounts_path
  end

  private
    def sign_in_on_home(user)
      visit root_url
      fill_in "email", with: user.email
      fill_in "password", with: AccountExperienceFixtures::PASSWORD
      click_on "Sign in"
      assert_selector "[data-dashboard]"
    end
end
