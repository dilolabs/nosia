require "test_helper"

# Guards the design system (docs/design-system.md) mechanically, so neither people nor AI agents can
# ship screens that bypass it. Each rule names the fix. Words in views are already guarded by
# test/internationalization/view_copy_test.rb.
#
# Existing offences are recorded in LEGACY_FILE (rule => file => count). New files must be clean and
# counts may only go down; the test lists entries to lower once screens are migrated.
# Re-record the baseline only after removing offences:  DESIGN_SYSTEM_BASELINE=1 bin/rails test test/design_system
class DesignSystemConformanceTest < ActiveSupport::TestCase
  VIEWS = Rails.root.glob("app/views/**/*.erb").reject { |path| path.to_s.include?("/design_system/") }.freeze
  CONTROLLERS = Rails.root.glob("app/javascript/controllers/**/*_controller.js").freeze
  STYLESHEETS = (Rails.root.glob("app/assets/stylesheets/nosia/*.css") + [ Rails.root.join("app/assets/tailwind/application.css") ]).freeze
  ALLOW = "design-system: allow"
  LEGACY_FILE = Rails.root.join("test/design_system/legacy.yml")

  VIEW_RULES = {
    "inline style: use component classes or tokens (only CSS custom properties like style=\"--i: 2\" are allowed)" =>
      ->(line) { line.scan(/style="([^"]*)"/).flatten.any? { |css| css.split(";").map(&:strip).reject(&:empty?).any? { |decl| !decl.start_with?("--") } } },
    "raw colour value in a view: use a design token" =>
      ->(line) { line.match?(/(?<![\w-])#(\h{3}|\h{4}|\h{6}|\h{8})(?![\w-])/) && !line.match?(/href="#|#\{/) || line.match?(/\b(rgb|rgba|hsl|hsla|oklch)\(/) },
    "arbitrary Tailwind colour: use a design token" =>
      ->(line) { line.match?(/-\[(#|rgb|hsl|oklch|color:)/) },
    "inline <svg>: use icon(\"name\") and add the SVG to app/assets/images/svg" =>
      ->(line) { line.match?(/<svg\b/) },
    "inline event handler: use a Stimulus controller" =>
      ->(line) { line.match?(/\son(click|submit|change|input|load|error)=/i) },
    "emoji in a view: use an icon" =>
      ->(line) { line.match?(/\p{Extended_Pictographic}/) && !line.match?(/[←→↑↓↵⌘✓›↗×…↕]/) },
    "arbitrary Tailwind timing: use the motion tokens" =>
      ->(line) { line.match?(/\b(transition-all|duration-\[|ease-\[|delay-\[)/) }
  }.freeze

  # Custom-property declarations are the tokens themselves and may hold raw values.
  STYLESHEET_RULES = {
    "raw colour outside a token: use var(--color-…) or a --token" =>
      ->(line) { !token_declaration?(line) && (line.match?(/(?<![\w-])#\h{3,8}\b/) || line.match?(/\b(rgb|rgba|hsl|hsla|oklch)\(/)) },
    "transition: all — list the properties you animate" =>
      ->(line) { line.match?(/transition(-property)?\s*:\s*all\b/) },
    "raw duration — use var(--ds-duration-…)" =>
      ->(line) { !token_declaration?(line) && line.match?(/\b(transition|animation)(-duration|-delay)?\s*:/) && line.match?(/(?<![\w.-])\d*\.?\d+m?s\b/) && !line.match?(/\b(0s|0ms|1ms)\b/) },
    "raw easing curve — use var(--ds-ease-…) or var(--ds-spring-…)" =>
      ->(line) { !token_declaration?(line) && (line.match?(/(cubic-bezier|linear)\(/) || line.match?(/(transition|animation)(-timing-function)?\s*:[^;]*(?<![\w-])(ease|ease-in|ease-out|ease-in-out)\b(?!-)/)) },
    "layout property animated — animate transform/opacity instead (or grid-template-rows for height)" =>
      ->(line) { line.match?(/transition(-property)?\s*:[^;]*\b(width|height|top|left|right|bottom|margin[\w-]*|padding[\w-]*)\b/) }
  }.freeze

  def self.token_declaration?(line) = line.strip.start_with?("--")

  VIEW_RULES.each do |message, violates|
    test message do
      assert_within_baseline message, scan(VIEWS, violates)
    end
  end

  STYLESHEET_RULES.each do |message, violates|
    test "stylesheet: #{message}" do
      assert_within_baseline "stylesheet: #{message}", scan(STYLESHEETS, violates)
    end
  end

  test "Stimulus controllers take their words from the page (values or data attributes), not from JavaScript" do
    offences = CONTROLLERS.flat_map do |path|
      path.readlines.each_with_index.filter_map do |line, index|
        next if line.strip.start_with?("//") || line.include?(ALLOW)
        literals = line.scan(/"([^"]*)"|'([^']*)'|`([^`]*)`/).flatten.compact
        "#{relative(path)}:#{index + 1}: #{line.strip}" if literals.any? { |text| sentence?(text) }
      end
    end

    assert_within_baseline "words in JavaScript", offences
  end

  test "the design system handles prefers-reduced-motion" do
    %w[design_system.css design_system_components.css design_system_library.css design_system_chat.css design_system_layout.css design_system_content.css].each do |file|
      assert_match(/prefers-reduced-motion:\s*reduce/, Rails.root.join("app/assets/stylesheets/nosia", file).read, "#{file} needs a reduced-motion block")
    end
  end

  test "every Stimulus controller documents its usage" do
    offences = CONTROLLERS.reject { |path| path.readlines.first(8).any? { |line| line.strip.start_with?("//") } }.map { |path| "#{relative(path)}:1: no usage comment" }

    assert_within_baseline "undocumented Stimulus controller", offences
  end

  private
    def scan(paths, violates)
      paths.flat_map do |path|
        path.readlines.each_with_index.filter_map do |line, index|
          next if line.include?(ALLOW)
          "#{relative(path)}:#{index + 1}: #{line.strip}" if violates.call(line)
        end
      end
    end

    def relative(path) = path.relative_path_from(Rails.root).to_s

    # Compares offences with the legacy baseline: new files or higher counts fail.
    def assert_within_baseline(rule, offences)
      counts = offences.map { |offence| offence.split(":").first }.tally
      if ENV["DESIGN_SYSTEM_BASELINE"]
        record_baseline(rule, counts)
        return pass
      end

      allowed = legacy.fetch(rule, {})
      regressions = offences.select { |offence| (file = offence.split(":").first) && counts[file] > allowed.fetch(file, 0) }
      assert_empty regressions, "#{rule}\n#{regressions.join("\n")}"

      improved = allowed.select { |file, count| counts.fetch(file, 0) < count }.keys
      puts "\n[design-system] lower or remove #{LEGACY_FILE.basename} entries for #{rule}: #{improved.join(", ")}" if improved.any?
    end

    def legacy
      @legacy ||= LEGACY_FILE.exist? ? YAML.load_file(LEGACY_FILE) || {} : {}
    end

    def record_baseline(rule, counts)
      data = LEGACY_FILE.exist? ? YAML.load_file(LEGACY_FILE) || {} : {}
      counts.empty? ? data.delete(rule) : data[rule] = counts.sort.to_h
      LEGACY_FILE.write(data.to_yaml)
    end

    def sentence?(text)
      text = text.gsub(/\$\{[^}]*\}/, "")
      text.match?(/[À-ÿ]/) || text.match?(/\b\p{Lu}\p{Ll}+[ ,]+\p{L}/)
    end
end
