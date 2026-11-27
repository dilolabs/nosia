require "test_helper"
require_relative "../support/chat_account_fixtures"

class DesignSystemControllerTest < ActionDispatch::IntegrationTest
  include ChatAccountFixtures

  SECTIONS = %w[colours typography shape icons motion buttons forms navigation badges data feedback popups editorial density signature errors emails].freeze

  setup do
    sign_in_picker_user(users(:picker_owner))
    get design_path
    assert_response :success
  end

  test "every section renders and is linked from the grouped side navigation" do
    SECTIONS.each do |section|
      assert_select "section#design-#{section}", 1
      assert_select ".ds-sidenav a[href='#design-#{section}']", 1, "#{section} has no link in the side navigation"
    end
    assert_select ".ds-sidenav .ds-eyebrow", 3
  end

  test "foundations show every token, icon and replayable curve" do
    DesignSystemHelper::SWATCHES.each { |swatch| assert_select "[data-swatch='#{swatch.fetch(:token)}']", 1 }
    IconHelper::ICON_NAMES.each { |name| assert_select "#design-icons [data-icon='#{name}'] svg.ds-icon", 1 }
    DesignSystemHelper::MOTIONS.each do |motion|
      assert_select "[data-motion='#{motion.fetch(:key)}'] button[data-action~='design-specimen#replay']", 1
    end
  end

  test "buttons are shown in every variant and state" do
    %w[primary secondary ghost danger].each do |variant|
      assert_select "#design-buttons tr[data-variant=#{variant}] .ds-btn-#{variant}", 3
      assert_select "#design-buttons tr[data-variant=#{variant}] .ds-btn-#{variant}[aria-busy=true]", 1
      assert_select "#design-buttons tr[data-variant=#{variant}] .ds-btn-#{variant}[disabled]", 1
    end
    assert_select "#design-buttons .ds-btn-icon[aria-label]"
  end

  test "the form-builder demo shows a real validation error and one primary submit" do
    assert_select "#design-forms form .ds-field input.ds-input[aria-invalid=true] ~ p.ds-field-error"
    assert_select "#design-forms form .ds-label-optional", I18n.t("forms.optional")
    assert_select "#design-forms form button.ds-btn-primary[type=submit]", 1
  end

  test "every status of the vocabulary has a specimen" do
    StatusHelper::STATUSES.each do |object, statuses|
      statuses.each_key { |status| assert_select "#design-badges [data-status='#{object}.#{status}']", 1 }
    end
  end

  test "feedback, popups and pages are all present" do
    assert_select "#design-feedback .ds-alert", 4
    assert_select "#design-feedback turbo-frame .ds-skeleton", minimum: 3
    assert_select "#design-feedback .ds-empty .ds-btn-primary", 1
    assert_select "#design-popups [popover].ds-menu [role=menuitem]", 3
    assert_select "dialog#design-dialog.ds-dialog", 1
    assert_select "dialog#design-sheet.ds-sheet", 1
    assert_select "#design-editorial .ds-prose .ds-citation", minimum: 1
    assert_select "#design-density .density-compact .ds-table", 1
    assert_select ".ds-thinking", 1
    %w[/404.html /422.html /500.html /406-unsupported-browser.html].each { |path| assert_select "#design-errors a[href='#{path}']", 1 }
  end

  test "dates and relative times come from the format helpers" do
    assert_select "#design-data time[datetime]", minimum: 3
  end
end
