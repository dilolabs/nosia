# Status badges from the closed vocabulary in docs/design-system.md ("Status vocabulary").
# Views never pick a badge colour or a status word themselves.
module StatusHelper
  # Badge tone and optional icon for every status, by object. Words live in config/locales (statuses.*).
  STATUSES = {
    source: {
      pending: { tone: :info }, indexed: { tone: :success }, failed: { tone: :danger, icon: "circle-alert" }
    },
    note_index: {
      empty: { tone: nil }, pending: { tone: :info }, ready: { tone: :success }, failed: { tone: :danger, icon: "circle-alert" }
    },
    mcp_server: {
      disabled: { tone: nil }, disconnected: { tone: :warning }, connecting: { tone: :info },
      ready: { tone: :success }, error: { tone: :danger, icon: "circle-alert" }
    },
    skill_run: {
      pending: { tone: :info }, completed: { tone: :success }, failed: { tone: :danger, icon: "circle-alert" }, timed_out: { tone: :warning }
    },
    note_import: {
      uploading: { tone: :info }, sealed: { tone: :info }, queued: { tone: :info }, running: { tone: :live },
      succeeded: { tone: :success }, failed: { tone: :danger, icon: "circle-alert" }, expired: { tone: nil }
    }
  }.freeze

  # Renders the badge for a status.
  #
  # @param object [Symbol] a key of STATUSES (:source, :note_index, :mcp_server, :skill_run, :note_import)
  # @param status [Symbol, String] a status of that object
  # @return [ActiveSupport::SafeBuffer] <span class="ds-badge ds-badge-success">Indexed</span>
  # @raise [ArgumentError] when the status is not in the vocabulary
  def status_badge(object, status, label: nil, data: {}, **options)
    style = STATUSES.dig(object.to_sym, status.to_sym) or
      raise ArgumentError, "Unknown #{object} status #{status.inspect}: use the vocabulary table in docs/design-system.md"

    classes = token_list("ds-badge", ("ds-badge-#{style[:tone]}" if style[:tone]), options.delete(:class))
    tag.span(class: classes, data: data.merge(status: "#{object}.#{status}"), **options) do
      safe_join([ (icon(style[:icon]) if style[:icon]), label || t("statuses.#{object}.#{status}") ].compact)
    end
  end
end
