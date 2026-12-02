module DashboardsHelper
  SUGGESTIONS = %w[summarize compare draft].freeze

  # @return [String] "Good morning", "Good afternoon" or "Good evening" for the current hour
  def dashboard_greeting(now = Time.current)
    part =
      case now.hour
      when 5...12 then "morning"
      when 12...18 then "afternoon"
      else "evening"
      end
    t("nosia.dashboard.greeting.#{part}")
  end

  # @return [Integer] Share of the total, 0 to 100, for a .ds-bar fill
  def dashboard_share(count, total)
    total.zero? ? 0 : (count * 100.0 / total).round
  end
end
