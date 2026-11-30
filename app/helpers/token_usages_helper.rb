module TokenUsagesHelper
  # @return [Boolean] Whether this request renders the Token usage workspace
  def token_usage_workspace_page?
    controller_path == "token_usages"
  end

  # @param buckets [Hash{Date, String => Integer}] Existing SQL/report date buckets
  # @return [Hash{Date => Integer}] Chronological buckets with quantities unchanged
  def usage_display_days(buckets)
    buckets.map { |date, tokens| [ date.to_date, tokens ] }.sort_by(&:first).to_h
  end

  # @param account [Account, nil] Already-authorized scoped account; nil is uncached global
  # @param section [String] Headline, estimates or breakdowns presentation identity
  # @return [Array] Locale/account/counter/version identity, never a recent-window key
  def usage_lifetime_cache_key(account, section)
    [ "usage-workspace-v1", I18n.locale, account, account&.input_tokens_count,
      account&.output_tokens_count, section ]
  end

  # @param daily_totals [Hash{Date => Integer}] Ordered daily token totals
  # @return [String] Numeric SVG coordinate pairs, never user-authored markup
  def usage_trend_points(daily_totals)
    values = daily_totals.values
    maximum = [ values.max.to_f, 1.0 ].max
    denominator = [ values.length - 1, 1 ].max

    values.each_with_index.map do |value, index|
      format("%.1f,%.1f", index * 300.0 / denominator, 36.0 - value.to_f / maximum * 32.0)
    end.join(" ")
  end

  def usage_sparkline(daily_totals, css_class:, title:, title_id: nil, area: false)
    points = usage_trend_points(daily_totals)

    description_id = title_id.sub(/-title\z/, "-description") if title_id
    aria = title_id ? { labelledby: "#{title_id} #{description_id}" } : { label: title }

    tag.svg(viewBox: "0 0 300 40", preserveAspectRatio: "none", class: token_list("ds-sparkline", css_class),
      role: "img", aria: aria) do
      safe_join([
        (tag.title(title, id: title_id) if title_id),
        (tag.desc(t("nosia.dashboard.trend_description"), id: description_id) if description_id),
        (tag.polygon(class: "ds-sparkline-area", points: "0,40 #{points} 300,40") if area),
        tag.polyline(pathLength: 1, fill: "none", stroke: "currentColor", "stroke-width": 2, "vector-effect": "non-scaling-stroke", points: points),
        (tag.circle(cx: 0, cy: points.split(",").last, r: 2, fill: "currentColor") if daily_totals.one?)
      ].compact)
    end
  end
end
