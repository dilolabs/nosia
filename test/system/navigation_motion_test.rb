require "application_system_test_case"
require_relative "../support/account_experience_fixtures"

# Page changes run a View Transition with the frame kept in place, the route progress bar
# takes the action green, and slow submits show the button spinner (nosia/motion.css).
class NavigationMotionTest < ApplicationSystemTestCase
  include AccountExperienceFixtures

  setup do
    visit root_url
    fill_in "email", with: @user.email
    fill_in "password", with: AccountExperienceFixtures::PASSWORD
    find_field("password").send_keys(:enter)
    assert_selector "[data-dashboard]"
  end

  test "a visit runs a view transition and keeps the rail out of the page fade" do
    assert_equal "nosia-rail", computed(".n-orbite-rail", "view-transition-name")
    assert_equal "nosia-page", computed(".n-orbite-main", "view-transition-name")

    page.execute_script(<<~JS)
      const start = document.startViewTransition.bind(document)
      document.startViewTransition = (...args) => { window.transitions = (window.transitions || 0) + 1; return start(...args) }
    JS
    find(".n-orbite-rail a[href*='sources']").click

    assert_current_path %r{/sources}
    assert_selector ".n-orbite-rail a[href*='sources'][aria-current='page']"
    assert_operator page.evaluate_script("window.transitions || 0"), :>=, 1, "Turbo Drive kept the window and ran a view transition"
  end

  test "the route progress bar uses the action green" do
    accent = page.evaluate_script("getComputedStyle(document.documentElement).getPropertyValue('--ds-accent').trim()")
    bar = page.evaluate_script(<<~JS)
      (() => {
        const probe = document.createElement("div"); probe.style.color = "#{accent}"; document.body.append(probe)
        const bar = document.createElement("div"); bar.className = "turbo-progress-bar"; document.body.append(bar)
        const result = [getComputedStyle(bar).backgroundColor, getComputedStyle(probe).color, getComputedStyle(bar).height]
        probe.remove(); bar.remove(); return result
      })()
    JS
    assert_equal bar[1], bar[0]
    assert_equal "2px", bar[2]
  end

  test "a slow submit shows the spinner on its design-system button, then clears it" do
    page.execute_script(<<~JS)
      const button = document.createElement("button"); button.id = "probe-submit"; button.className = "ds-btn ds-btn-primary"
      document.body.append(button)
      document.dispatchEvent(new CustomEvent("turbo:submit-start", { detail: { formSubmission: { submitter: button } } }))
    JS
    assert_selector "#probe-submit[aria-busy='true']", visible: :all

    page.execute_script(<<~JS)
      const button = document.getElementById("probe-submit")
      document.dispatchEvent(new CustomEvent("turbo:submit-end", { detail: { formSubmission: { submitter: button } } }))
    JS
    assert_no_selector "#probe-submit[aria-busy]", visible: :all
  end

  private
    def computed(selector, property)
      page.evaluate_script("getComputedStyle(document.querySelector('#{selector}')).getPropertyValue('#{property}')").strip
    end
end
