require "test_helper"
require_relative "../support/chat_account_fixtures"

class DesignSystemControllerTest < ActionDispatch::IntegrationTest
  include ChatAccountFixtures

  SECTIONS = %w[colours typography shape icons motion layout frame buttons forms navigation badges data charts files secrets trees feedback popups editorial chat density signature auth errors emails].freeze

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

  test "the structure and frame sections show every layout component" do
    assert_select "#design-layout .ds-page-header .ds-page-title", 1
    assert_select "#design-layout .ds-page-header .ds-page-scope", 1
    assert_select "#design-layout .ds-page-header .ds-page-actions .ds-btn-primary", 1
    assert_select "#design-layout [data-panel-specimen=default].ds-panel .ds-panel-header .ds-panel-title", 1
    assert_select "#design-layout [data-panel-specimen=sunken].ds-panel-sunken", 1
    assert_select "#design-layout .ds-card-grid .ds-navcard .ds-navcard-chevron", 3
    assert_select "#design-layout .ds-rows .ds-row .ds-row-icon svg", 3
    assert_select "#design-layout .ds-row[data-row-status=failed] .ds-row-actions .ds-btn-secondary", 1
    assert_select "#design-layout .ds-row .ds-btn-icon[aria-label]", 3
    assert_select "#design-frame .ds-frame .ds-rail-item[aria-current=page]", 1
    assert_select "#design-frame .ds-canvas", 1
    assert_select "#design-frame .ds-nav-panel .ds-navlist", 1
  end

  test "content sections show charts, file drop, secrets, trees and sign-in" do
    assert_select "#design-charts svg.ds-sparkline[role=img] polyline[pathLength='1']", 1
    assert_select "#design-charts .ds-bar .ds-bar-fill[style*='--value']", 3
    assert_select "#design-files .ds-dropzone[data-dragging=false] input[type=file]", 1
    assert_select "#design-files .ds-dropzone[data-dragging=true]", 1
    assert_select "#design-files .ds-upload .ds-progress[role=progressbar]", 1
    assert_select "#design-secrets .ds-secret input.ds-secret-value[readonly]", 1
    assert_select "#design-secrets .ds-copy .ds-copy-done svg", 2
    assert_select "#design-secrets .ds-code pre code", 1
    assert_select "#design-trees .ds-tree[role=tree] .ds-tree-toggle[aria-expanded]", 2
    assert_select "#design-trees .ds-tree-item[aria-current=page]", 1
    assert_select "#design-trees .ds-icon-choice[aria-pressed=true]", 1
    assert_select "#design-auth .ds-auth-card .ds-btn-primary", 1
  end

  test "the conversation section shows every chat component and state" do
    assert_select "#design-chat .ds-message-user .ds-bubble", 1
    assert_select "#design-chat .ds-message-role", minimum: 2
    assert_select "#design-chat .ds-prose pre code", 1
    assert_select "#design-chat .ds-prose .table-wrapper table", 1
    assert_select "#design-chat .ds-tool-call .ds-tool-call-name", 1
    assert_select "#design-chat details.ds-disclosure[open] .ds-sources .ds-source .ds-source-index", 2
    assert_select "#design-chat details.ds-disclosure", 3
    %w[preparing searching generating].each { |phase| assert_select "#design-chat .ds-phase[data-phase=#{phase}] .ds-phase-indicator", 1 }
    assert_select "#design-chat .ds-message-body[data-chat-error=true] .ds-btn-primary", 1
    assert_select "#design-chat [data-composer-state=rest] .ds-composer-send[aria-label]", 1
    assert_select "#design-chat [data-composer-state=rest] .ds-composer-errors[role=alert]", 1
    assert_select "#design-chat [data-composer-state=generating] .ds-composer-stop[aria-label]", 1
    assert_select "#design-chat [data-composer-state=generating] textarea[disabled]", 1
    assert_select "#design-chat .ds-composer-popover .ds-menu-check input.ds-checkbox", 3
    assert_select "#design-chat .ds-listbox[role=listbox] .ds-option[aria-selected=true]", 1
    assert_select "#design-chat [data-usage-specimen=filled] .ds-meter .ds-meter-segment", 2
    assert_select "#design-chat [data-usage-specimen=empty] .ds-meter[data-empty=true]", 1
    assert_select "#design-chat .ds-navlist .ds-navlist-item[aria-current=page]", 1
    assert_select "#design-chat .ds-navlist time[datetime]", 3
  end

  test "dates and relative times come from the format helpers" do
    assert_select "#design-data time[datetime]", minimum: 3
  end
end
