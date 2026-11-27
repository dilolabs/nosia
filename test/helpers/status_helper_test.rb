require "test_helper"

class StatusHelperTest < ActionView::TestCase
  include IconHelper

  test "every status of the vocabulary renders a toned badge with translated words in every locale" do
    I18n.available_locales.each do |locale|
      I18n.with_locale(locale) do
        StatusHelper::STATUSES.each do |object, statuses|
          statuses.each do |status, style|
            assert I18n.exists?("statuses.#{object}.#{status}"), "statuses.#{object}.#{status} is missing in #{locale}"
            html = status_badge(object, status)
            assert_includes html, I18n.t("statuses.#{object}.#{status}")
            assert_includes html, "ds-badge-#{style[:tone]}" if style[:tone]
          end
        end
      end
    end
  end

  test "an unknown status is a programming error" do
    assert_raises(ArgumentError) { status_badge(:source, :archived) }
  end

  test "icons come from the curated set and are hidden unless labelled" do
    assert_includes icon("search"), %(aria-hidden="true")
    assert_includes icon("search", label: "Search"), %(aria-label="Search")
    assert_raises(ArgumentError) { icon("not-an-icon") }
  end
end
