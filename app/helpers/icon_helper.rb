# Inline SVG icons from the curated set in app/assets/images/svg (1.5 px stroke, currentColor).
#
#   <%= icon "search" %>                          decorative, next to visible words
#   <%= icon "trash-bin", label: t(".delete") %>  icon-only: gets role="img" and an accessible name
module IconHelper
  ICON_DIRECTORY = Rails.root.join("app/assets/images/svg")
  ICON_NAMES = Dir.children(ICON_DIRECTORY).filter_map { |file| File.basename(file, ".svg") if file.end_with?(".svg") }.to_set.freeze
  ICON_CACHE = Concurrent::Map.new

  # @param name [String] file name without extension
  # @param label [String, nil] accessible name; omit for decorative icons
  # @return [ActiveSupport::SafeBuffer]
  # @raise [ArgumentError] if the icon is not in the curated set
  def icon(name, label: nil, **options)
    raise ArgumentError, "Unknown icon: #{name} (add the SVG to app/assets/images/svg)" unless ICON_NAMES.include?(name.to_s)

    view_box, fill, body = icon_source(name.to_s)
    attributes = label ? { role: "img", aria: { label: label } } : { aria: { hidden: true } }
    tag.svg(body, xmlns: "http://www.w3.org/2000/svg", viewBox: view_box, fill: fill, focusable: false,
            class: token_list("ds-icon", options.delete(:class)), **attributes, **options)
  end

  private
    # Trusted files from the repository: their inner markup is reused as is, attributes are rebuilt.
    def icon_source(name)
      ICON_CACHE[name] ||= begin
        source = ICON_DIRECTORY.join("#{name}.svg").read
        root = source[/<svg\b[^>]*>/m].to_s
        view_box = root[/viewBox="([^"]+)"/, 1] || "0 0 24 24"
        fill = root[/\sfill="([^"]+)"/, 1] || "none"
        body = source[%r{<svg\b[^>]*>(.*)</svg>}m, 1].to_s.squish
        [ view_box.freeze, fill.freeze, body.html_safe ] # rubocop:disable Rails/OutputSafety -- repository SVG files only
      end
    end
end
