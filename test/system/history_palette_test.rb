require "application_system_test_case"
require_relative "../support/chat_workspace_fixtures"
require_relative "../support/orbite_browser_checks"

class HistoryPaletteSystemTest < ApplicationSystemTestCase
  include ChatWorkspaceFixtures
  include OrbiteBrowserChecks

  setup do
    visit root_url
    fill_in "email", with: @user.email
    fill_in "password", with: ChatAccountFixtures::PASSWORD
    click_on "Sign in"
    assert_selector "[data-dashboard]"
  end

  teardown { page.driver.browser.execute_cdp("Emulation.clearDeviceMetricsOverride") }

  test "history is a centred search palette opened with Ctrl+K, not a sidebar" do
    orbite_viewport(1400, 1000)
    visit chat_path(@chat)
    assert_selector "lexxy-editor[connected]"
    assert_no_selector "#chat-history[open]", visible: :all

    page.driver.browser.action.key_down(:control).send_keys("k").key_up(:control).perform
    assert_selector "#chat-history:modal"
    assert_selector "#chat-history-search:focus"
    offset = page.evaluate_script("(() => { const box = document.getElementById('chat-history').getBoundingClientRect(); return Math.abs(box.left + box.width / 2 - innerWidth / 2) })()")
    assert_operator offset, :<=, 2
    assert_no_selector "#chat-history .n-orbite-panel-links a"
    assert_selector "#chat-history .ds-palette-heading", minimum: 1

    target = page.evaluate_script("[...document.querySelectorAll('#chat-history [data-history-chat] a:not([aria-current])')].map(a => [a.getAttribute('href'), a.querySelector('.n-chat-history-title').textContent.trim()])[0]")
    refute_nil target, "the fixtures need a second conversation"
    find("#chat-history-search").send_keys(target.last)
    assert_selector "#chat-history [data-history-chat] a.is-active[href='#{target.first}']"
    find("#chat-history-search").send_keys("zzzz-no-such-conversation")
    assert_text "No conversation matches."
    find("#chat-history-search").set(target.last)
    find("#chat-history-search").send_keys(:enter)
    assert_current_path target.first

    page.driver.browser.action.key_down(:control).send_keys("k").key_up(:control).perform
    assert_selector "#chat-history:modal"
    find("#chat-history-search").send_keys(:escape)
    assert_no_selector "#chat-history:modal"
  end

  test "the shortcut preserves a focused editor across a Turbo refresh" do
    orbite_viewport(1400, 1000)
    visit chat_path(@chat)
    find("lexxy-editor .lexxy-editor__content").send_keys("Keep this draft")
    page.driver.browser.action.key_down(:control).send_keys("k").key_up(:control).perform
    assert_selector "#chat-history-search:focus"

    page.execute_script(<<~JS)
      document.addEventListener("turbo:render", () => document.documentElement.dataset.paletteRefreshed = "true", { once: true })
      Turbo.visit(location.href, { action: "replace" })
    JS
    assert_selector "html[data-palette-refreshed=true]"
    assert_selector "#chat-history:modal #chat-history-search:focus"

    find("#chat-history-search").send_keys(:escape)
    assert_no_selector "#chat-history:modal"
    assert_selector "lexxy-editor .lexxy-editor__content:focus", text: "Keep this draft"
  end
end
