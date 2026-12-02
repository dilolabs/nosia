module SettingsHelper
  # @param kind [Symbol] :skills, :prompts, :mcp or :tokens
  # @param count [Integer] How many there are
  # @return [String] The card count, with its own wording when there are none
  def settings_stat(kind, count, **details)
    count.zero? ? t("nosia.settings.stats.#{kind}_none") : t("nosia.settings.stats.#{kind}", count: count, **details)
  end
end
