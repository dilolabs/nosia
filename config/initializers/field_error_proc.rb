# Design system (docs/design-system.md, "Forms"): invalid controls are marked with aria-invalid and
# point to their message (DesignSystemFormBuilder), so Rails' extra <div class="field_with_errors">
# wrapper is not needed and would break the field layout.
Rails.application.config.action_view.field_error_proc = ->(html_tag, _instance) { html_tag }
