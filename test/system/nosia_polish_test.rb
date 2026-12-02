require "application_system_test_case"
require_relative "../support/chat_workspace_fixtures"
require_relative "../support/orbite_browser_checks"

class NosiaPolishTest < ApplicationSystemTestCase
  include ChatWorkspaceFixtures
  include OrbiteBrowserChecks

  teardown do
    page.driver.browser.execute_cdp("Emulation.clearDeviceMetricsOverride")
    page.driver.browser.execute_cdp("Emulation.setEmulatedMedia", features: [])
  end

  test "the public entry uses the shared sign in screen on desktop and phone" do
    orbite_viewport(1440, 900)
    visit root_path
    assert_selector ".ds-auth-stage"
    assert_selector ".ds-auth-card h1", text: "Sign in to Nosia"
    assert_no_selector "[data-application-header]"
    page.evaluate_async_script("const done = arguments[0]; Promise.all(document.getAnimations().map(animation => animation.finished)).then(() => done())")
    orbite_record("sign-in-desktop", {}, screenshot: true)

    orbite_viewport(375, 812)
    assert_no_selector ".ds-auth-stage"
    assert_selector ".ds-auth-card input[type=submit][value='Sign in']"
    assert page.evaluate_script("document.scrollingElement.scrollWidth <= innerWidth")
    fill_in "email", with: @user.email
    fill_in "password", with: "incorrect-password"
    click_on "Sign in"
    assert_selector ".ds-auth-card [role=alert]"
    assert_equal @user.email, find("#email").value
  end

  test "wide chat history can collapse and reopen while usage stays readable on demand" do
    orbite_viewport(1680, 1000)
    sign_in
    visit chat_path(@chat)
    assert_selector "#chat-history[open][data-history-docked]:not(:modal)"
    assert_selector "#workspace-history-rail-trigger[aria-expanded=true][aria-label='Collapse conversation history'] .n-orbite-history-arrow"
    assert_selector "#chat-usage-details:not([open])"
    assert_no_selector "[data-chat-total-tokens]"
    orbite_theme(true)
    orbite_read_start
    orbite_record("chat-wide-dark", {}, screenshot: true)

    find("#chat-usage-summary").click
    assert_selector "#chat-usage-details[open] [data-chat-total-tokens]", text: "149"

    find("#workspace-history-rail-trigger").click
    assert_no_selector "#chat-history[open]", visible: :all
    assert_selector "#workspace-history-rail-trigger:focus"
    visit chat_path(@chat)
    assert_selector "#workspace-history-rail-trigger[aria-expanded=false][aria-label='Show history'] .n-orbite-history-arrow"
    page.driver.browser.action.key_down(:control).send_keys("k").key_up(:control).perform
    assert_selector "#chat-history:modal #chat-history-search:focus"
    page.driver.browser.action.send_keys(:escape).perform
    find("#workspace-history-rail-trigger").click
    assert_selector "#chat-history[open][data-history-docked]:not(:modal)"
  ensure
    page.execute_script('sessionStorage.removeItem("nosia.chat.history")')
  end

  test "desktop preferences live in the profile menu and mobile keeps its navigation" do
    orbite_viewport(1680, 1000)
    sign_in
    visit accounts_path
    assert_no_selector "#workspace-history-rail-trigger", visible: :all
    assert_no_selector "#theme-toggle"
    find("#workspace-utilities-trigger").click
    assert_selector "#dropdown:popover-open #theme-toggle"
    assert_selector "#dropdown:popover-open #language_preference_locale"
    orbite_record("accounts-menu-desktop", {}, screenshot: true)

    orbite_viewport(375, 812)
    assert_no_selector "#dropdown:popover-open"
    find("#workspace-mobile-trigger").click
    assert_selector "#chat-history:modal #theme-toggle"
    assert_selector "#chat-history:modal #language_preference_locale"
  end

  test "history deletes an individual row without losing the open conversation or draft" do
    orbite_viewport(1680, 1000)
    sign_in
    visit chat_path(@chat)
    other = workspace(:chats, :workspace_first_chat)
    row = "[data-history-chat='#{other.id}']"
    trigger = "#{row} button[type=submit]"
    assert_selector "#chat-history[data-history-docked][open]"
    assert_no_selector "#{row} time, #{row} .n-chat-history-meta", visible: :all

    editor = find("lexxy-editor .lexxy-editor__content")
    editor.send_keys("Keep this draft while cleaning up history")
    assert_equal "0", page.evaluate_script("getComputedStyle(document.querySelector(arguments[0])).opacity", trigger)
    find(row).hover
    orbite_settle
    page.evaluate_async_script(<<~JS, row)
      const done = arguments[arguments.length - 1]
      const row = document.querySelector(arguments[0])
      Promise.all(row.getAnimations({ subtree: true }).map(animation => animation.finished.catch(() => {}))).then(() => done())
    JS
    assert_equal "1", page.evaluate_script("getComputedStyle(document.querySelector(arguments[0])).opacity", trigger)
    assert page.evaluate_script(<<~JS, row)
      (() => {
        const row = document.querySelector(arguments[0])
        const link = row.querySelector(":scope > a")
        return getComputedStyle(row).backgroundColor !== "rgba(0, 0, 0, 0)" &&
          getComputedStyle(link).backgroundColor === "rgba(0, 0, 0, 0)" &&
          row.getBoundingClientRect().right === row.querySelector("button").getBoundingClientRect().right
      })()
    JS
    find(trigger).hover
    assert_equal "rgba(0, 0, 0, 0)", page.evaluate_script("getComputedStyle(document.querySelector(arguments[0])).backgroundColor", trigger)
    orbite_record("history-row-hover", {}, screenshot: true)
    find(trigger).click
    assert_selector "#history-delete-confirmation:modal p", text: "First account question"
    assert_selector "#history-delete-confirmation button:focus", text: "Cancel"
    within("#history-delete-confirmation") { click_button "Cancel" }
    assert Chat.exists?(other.id)
    assert_current_path chat_path(@chat)

    find(trigger).click
    within("#history-delete-confirmation:modal") { click_button "Delete" }
    assert_no_selector row, visible: :all
    refute Chat.exists?(other.id)
    assert_current_path chat_path(@chat)
    assert_selector "lexxy-editor .lexxy-editor__content", text: "Keep this draft while cleaning up history"
    assert_selector "#chat-history[data-history-docked][open]"
  end

  test "the history palette on a narrow viewport keeps its search and removes the last matching row" do
    orbite_viewport(375, 812)
    sign_in
    visit chat_path(@chat)
    other = workspace(:chats, :workspace_first_chat)
    find(orbite_navigation_trigger).click
    find("#chat-history-search").send_keys("First account")
    assert_selector "#chat-history [data-history-chat]", count: 1
    find("[data-history-chat='#{other.id}'] a").send_keys(:tab)
    assert_selector "[data-history-chat='#{other.id}'] button:focus"
    page.send_keys(:enter)
    within("#history-delete-confirmation:modal") { click_button "Delete" }

    assert_selector "#chat-history:modal .ds-palette-empty", text: "No conversation matches."
    assert_selector "#chat-history-search:focus"
    assert_current_path chat_path(@chat)
  end

  test "the live generation state uses the composer animation and respects reduced motion" do
    orbite_viewport(1200, 900)
    sign_in
    @chat.start_generation!
    visit chat_path(@chat)
    assert_selector "[data-generation-busy=true] .ds-composer-surface.ds-thinking"
    animation = "getComputedStyle(document.querySelector('.ds-composer-surface'), '::before').animationName"
    assert_equal "ds-orbit", page.evaluate_script(animation)

    page.driver.browser.execute_cdp("Emulation.setEmulatedMedia", features: [ { name: "prefers-reduced-motion", value: "reduce" } ])
    assert_equal "none", page.evaluate_script(animation)
  end

  private
    def sign_in
      visit root_path
      fill_in "email", with: @user.email
      fill_in "password", with: ChatAccountFixtures::PASSWORD
      click_on "Sign in"
      assert_selector "[data-dashboard]"
    end
end
