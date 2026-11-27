require "test_helper"
require_relative "../support/chat_account_fixtures"

class DesignSystemControllerTest < ActionDispatch::IntegrationTest
  include ChatAccountFixtures

  test "the local style guide shows every foundation and component section" do
    sign_in_picker_user(users(:picker_owner))

    get design_path

    assert_response :success
    %w[colours typography shape motion components signature].each do |section|
      assert_select "section#design-#{section}", 1
    end
    DesignSystemHelper::SWATCHES.each do |swatch|
      assert_select "[data-swatch='#{swatch.fetch(:token)}']", 1
    end
    DesignSystemHelper::MOTIONS.each do |motion|
      assert_select "[data-motion='#{motion.fetch(:key)}'] button[data-action~='design-specimen#replay']", 1
    end
    assert_select ".n-workspace-button.n-workspace-primary", minimum: 1
    assert_select "dialog#design-dialog", 1
    assert_select ".ds-thinking", minimum: 1
  end
end
