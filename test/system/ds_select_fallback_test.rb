require "application_system_test_case"
require_relative "../support/account_experience_fixtures"

# Browsers without customizable selects get the Nosia list from ds_select_controller.js.
# Chrome supports them, so these tests force the fallback with data-select-fallback.
class DsSelectFallbackTest < ApplicationSystemTestCase
  include AccountExperienceFixtures

  setup do
    visit root_url
    fill_in "email", with: @user.email
    fill_in "password", with: AccountExperienceFixtures::PASSWORD
    find_field("password").send_keys(:enter)
    assert_selector "[data-dashboard]"
  end

  test "the fallback list replaces the browser's and keeps the native select in sync" do
    visit_with_fallback design_url
    select_box = find("#design-select", visible: :all)
    trigger = select_box.find(:xpath, "following-sibling::button[1]")
    assert_equal "Llama 3.1 8B", trigger.text
    assert_equal "true", select_box["aria-hidden"]

    trigger.click
    assert_selector ".ds-select-list:popover-open [role=option][aria-selected=true]", text: "Llama 3.1 8B"
    page.save_screenshot("/tmp/claude-1000/-home-melvin-dilolabs-workspace-nosia/7f701fc2-e2e8-49cd-a398-5bce604a70ce/scratchpad/fallback-open.png") if ENV["SHOT"]
    find(".ds-select-list:popover-open [role=option]", text: "Qwen 2.5 14B").click

    assert_no_selector ".ds-select-list:popover-open"
    assert_equal "third", select_box.value
    assert_equal "Qwen 2.5 14B", trigger.text
    assert_equal trigger, page.active_element
  end

  test "the fallback list works from the keyboard and fires change" do
    visit_with_fallback design_url
    page.execute_script("document.getElementById('design-select').addEventListener('change', () => document.body.dataset.changed = 'yes')")
    trigger = find("#design-select", visible: :all).find(:xpath, "following-sibling::button[1]")

    trigger.send_keys(:arrow_down)
    assert_selector ".ds-select-list:popover-open"
    page.active_element.send_keys(:home, :enter)

    assert_equal "first", find("#design-select", visible: :all).value
    assert_equal "Mistral Small", trigger.text
    assert_equal "yes", page.evaluate_script("document.body.dataset.changed")

    trigger.send_keys(:enter)
    page.active_element.send_keys(:escape)
    assert_no_selector ".ds-select-list:popover-open"
    assert_equal "first", find("#design-select", visible: :all).value
  end

  private
    def visit_with_fallback(url)
      visit url
      page.execute_script("document.documentElement.setAttribute('data-select-fallback', ''); Turbo.visit(location.href)")
      assert_selector "button.ds-select-trigger", minimum: 1
    end
end
