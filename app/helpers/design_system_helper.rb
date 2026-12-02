# Data for the /design style guide. Token names and values mirror
# app/assets/tailwind/application.css and app/assets/stylesheets/nosia/design_system.css.
module DesignSystemHelper
  SWATCHES = [
    { token: "--color-neutral-100", group: :neutrals, light: "#eef1eb", dark: "#2b332b", use: :frame },
    { token: "--color-neutral-50", group: :neutrals, light: "#f6f8f3", dark: "#f6f8f3", use: :paper },
    { token: "--color-neutral-200", group: :neutrals, light: "#dfe5da", dark: "#dfe5da", use: :soft },
    { token: "--color-neutral-500", group: :neutrals, light: "#66735f", dark: "#66735f", use: :muted },
    { token: "--color-neutral-800", group: :neutrals, light: "#1c1b18", dark: "#222923", use: :surface_dark },
    { token: "--color-neutral-900", group: :neutrals, light: "#121210", dark: "#171c19", use: :paper_dark },
    { token: "--color-green-50", group: :action, light: "#eef4ee", dark: "#eef4ee", use: :tint },
    { token: "--color-green-200", group: :action, light: "#c2dcb4", dark: "#bbf7d0", use: :soft_action },
    { token: "--color-green-300", group: :action, light: "#a3c59a", dark: "#86efac", use: :action_dark },
    { token: "--color-green-700", group: :action, light: "#335940", dark: "#335940", use: :action },
    { token: "--color-green-800", group: :action, light: "#284733", dark: "#284733", use: :action_hover },
    { token: "--color-signal", group: :signal, light: "#1fcf5d", dark: "#1fcf5d", use: :signal }
  ].freeze

  MOTIONS = [
    { key: "press", duration: "--ds-duration-instant", curve: "--ds-ease-standard" },
    { key: "snappy", duration: "--ds-duration-spring-snappy", curve: "--ds-spring-snappy" },
    { key: "smooth", duration: "--ds-duration-spring-smooth", curve: "--ds-spring-smooth" },
    { key: "pop", duration: "--ds-duration-spring-pop", curve: "--ds-spring-pop" },
    { key: "enter", duration: "--ds-duration-base", curve: "--ds-ease-out" },
    { key: "reveal", duration: "--ds-duration-slower", curve: "--ds-ease-out-expo" },
    { key: "page", duration: "--ds-duration-slow", curve: "--ds-ease-out-expo" }
  ].freeze

  RADII = %w[--ds-radius-sm --ds-radius-md --ds-radius-lg].freeze
  # Note icons offered by the icon picker specimen (user content, not interface icons).
  ICON_CHOICES = %w[📝 📁 💡 📌 ✅ 📊 🗂️ 🧭].freeze
  DEPTHS = %w[--ds-elevation-1 --ds-elevation-2 --ds-shadow-3].freeze

  def design_swatch_style(swatch)
    "--swatch: var(#{swatch.fetch(:token)})"
  end
end
