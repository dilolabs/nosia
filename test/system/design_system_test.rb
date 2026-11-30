require "application_system_test_case"
require_relative "../support/chat_account_fixtures"
require_relative "../support/orbite_browser_checks"

class DesignSystemBrowserTest < ApplicationSystemTestCase
  include ChatAccountFixtures
  include OrbiteBrowserChecks

  setup do
    visit root_path
    fill_in "email", with: users(:picker_owner).email
    fill_in "password", with: PASSWORD
    click_on "Sign in"
    assert_selector "[data-dashboard]"
  end

  test "the style guide specimens respond like the real components" do
    orbite_viewport(1440, 900)
    visit design_path
    assert_selector "h1", text: "Design system"

    within("[data-motion='pop']") { click_on "Replay" }
    assert_selector "[data-motion='pop'].is-playing"

    field = find("#design-email")
    field.fill_in(with: "not an address")
    field.send_keys(:enter)
    assert_selector "#design-email[aria-invalid='true']"
    assert_text "Enter a valid e-mail address."

    click_on "Open a dialog"
    assert_selector "dialog#design-dialog[open]"
    sleep 0.6 # let the entry spring settle before measuring
    offsets = page.evaluate_script(<<~JS)
      (() => {
        const box = document.getElementById("design-dialog").getBoundingClientRect()
        return [ Math.abs(box.left + box.width / 2 - innerWidth / 2), Math.abs(box.top + box.height / 2 - innerHeight / 2) ]
      })()
    JS
    assert offsets.all? { |offset| offset <= 2 }, "dialog is not centred: #{offsets.inspect}"
    within("dialog#design-dialog") { click_on "Cancel" }
    assert_no_selector "dialog#design-dialog[open]"

    click_on "Open the sheet"
    assert_selector "dialog#design-sheet[open]"
    find("dialog#design-sheet [aria-label=Close]").click
    assert_no_selector "dialog#design-sheet[open]"

    page.execute_script("document.querySelector('[popovertarget=design-menu]').scrollIntoView({ block: 'center' })")
    click_on "Note actions"
    assert_selector "#design-menu:popover-open [role=menuitem]", count: 3
    sleep 0.3 # let the entry transition settle before measuring
    gap, offset = page.evaluate_script(<<~JS)
      (() => {
        const trigger = document.querySelector("[popovertarget=design-menu]").getBoundingClientRect()
        const menu = document.getElementById("design-menu").getBoundingClientRect()
        return [ menu.top - trigger.bottom, Math.abs(menu.left - trigger.left) ]
      })()
    JS
    assert gap.between?(0, 12) && offset <= 2, "menu is not anchored under its button: gap #{gap}, offset #{offset}"
    find("#design-menu [role=menuitem]", text: "Pin").click
    assert_no_selector "#design-menu:popover-open"

    within("#design-navigation") { click_on "Websites" }
    assert_selector "#design-navigation [role=tab][aria-selected=true]", text: "Websites"

    within("#design-chat") do
      assert_no_text "Compared the 2025"
      find("summary", text: "Reasoning").click
      assert_selector "details.ds-disclosure[open]", text: "Compared the 2025 and 2026 versions"
    end

    click_on "Open conversation history"
    assert_selector "#design-history-palette:modal"
    assert_selector "#design-history-search:focus"
    find("#design-history-search").send_keys("pricing")
    assert_selector "#design-history-palette .ds-navlist-item", count: 1, text: "Pricing questions"
    find("#design-history-search").send_keys(:enter)
    assert_no_selector "#design-history-palette:modal"

    within("#design-signature") { click_on "Ask" }
    assert_selector ".ds-thinking.is-thinking"
    assert_text "Answer ready · 3 notes cited", wait: 5
    assert_no_selector ".ds-thinking.is-thinking"
  end

  test "the style guide has no horizontal scroll on a phone" do
    orbite_viewport(375, 812)
    visit design_path
    assert_selector "#design-signature"
    assert page.evaluate_script("document.documentElement.scrollWidth <= innerWidth + 1 && [...document.querySelectorAll('main, .n-orbite-main')].every(el => el.scrollWidth <= el.clientWidth + 1)")
  end
end
