# Dates in the formats of docs/design-system.md ("Content and data rules").
module FormatHelper
  DATE_STYLES = %i[short long].freeze

  # Wraps a date in a <time> tag using one of the documented styles: :short ("26 nov.") or :long ("26 novembre 2026").
  #
  # @raise [ArgumentError] on an undocumented style
  def format_date(date, style, **options)
    raise ArgumentError, "Unknown date style #{style.inspect}: use #{DATE_STYLES.join(", ")}" unless DATE_STYLES.include?(style)

    time_tag(date.to_date, l(date.to_date, format: style), **options)
  end

  # Short relative time for timelines ("il y a 2 h"); after a week, the long date.
  def format_relative_time(time, **options)
    seconds = Time.current - time
    text =
      if seconds < 1.minute then t("relative_time.now")
      elsif seconds < 1.hour then t("relative_time.minutes", count: (seconds / 1.minute).floor)
      elsif seconds < 1.day then t("relative_time.hours", count: (seconds / 1.hour).floor)
      elsif seconds < 7.days then t("relative_time.days", count: (seconds / 1.day).floor)
      else l(time.to_date, format: :long)
      end

    time_tag(time, text, **options)
  end
end
