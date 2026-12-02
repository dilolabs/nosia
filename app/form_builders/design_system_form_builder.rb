# Design-system form builder: forms built with it emit the ds- field markup (docs/design-system.md, "Forms"),
# so they stay conformant without hand-written classes. ApplicationController uses it by default:
#
#   <%= form_with model: @source do |f| %>
#     <%= f.field :title, hint: t(".title_hint") %>
#     <%= f.field :kind, as: :select, choices: @kinds %>
#     <%= f.field :notes, as: :text_area, optional: true %>
#     <%= f.switch :enabled, t(".enabled") %>
#     <%= f.submit t(".save") %>
#   <% end %>
#
# Errors come from the model: the control gets aria-invalid and points to its message.
class DesignSystemFormBuilder < ActionView::Helpers::FormBuilder
  TEXT_FIELDS = %i[text_field email_field password_field telephone_field number_field search_field url_field date_field].freeze

  TEXT_FIELDS.each do |helper|
    define_method(helper) do |method, options = {}|
      super(method, control_options(method, "ds-input", options))
    end
  end

  def text_area(method, options = {})
    super(method, control_options(method, "ds-textarea", options))
  end

  def select(method, choices = nil, options = {}, html_options = {}, &block)
    super(method, choices, options, control_options(method, "ds-select", with_added_class(html_options, "ds-select")), &block)
  end

  def collection_select(method, collection, value_method, text_method, options = {}, html_options = {})
    super(method, collection, value_method, text_method, options, control_options(method, "ds-select", with_added_class(html_options, "ds-select")))
  end

  def check_box(method, options = {}, checked_value = "1", unchecked_value = "0")
    super(method, with_default_class(options, "ds-checkbox"), checked_value, unchecked_value)
  end

  def radio_button(method, tag_value, options = {})
    super(method, tag_value, with_default_class(options, "ds-radio"))
  end

  def label(method, text = nil, options = {}, &block)
    text, options = nil, text if text.is_a?(Hash)
    super(method, text, with_default_class(options || {}, "ds-label"), &block)
  end

  # A complete field: label, control, hint and validation error, in a .ds-field wrapper.
  #
  # @param as [Symbol] the control helper (:text_field, :email_field, :text_area, :select, …)
  # @param optional [Boolean] adds the translated "(optional)" mark to the label
  # @yield a custom control instead of the one built from +as+
  def field(method, as: :text_field, label: nil, hint: nil, optional: false, choices: nil, **options, &block)
    hint_id = "#{field_id(method)}_hint" if hint
    options[:aria] = { describedby: hint_id }.merge(options.fetch(:aria, {})) if hint_id

    control =
      if block then @template.capture(&block)
      elsif as == :select then select(method, choices, {}, options)
      else public_send(as, method, options)
      end

    @template.tag.div(class: "ds-field") do
      @template.safe_join([
        label(method, label_text(method, label, optional)),
        control,
        (@template.tag.p(hint, id: hint_id, class: "ds-hint") if hint),
        error(method)
      ].compact)
    end
  end

  # The validation message for an attribute, or nil when it is valid.
  def error(method)
    return unless errors_on?(method)

    @template.tag.p(id: error_id(method), class: "ds-field-error") do
      @template.safe_join([ @template.icon("circle-alert"), object.errors.messages_for(method).first.to_s.upcase_first ])
    end
  end

  # A checkbox or, with +value+, a radio button with its words, in a .ds-choice label.
  def choice(method, text, value: nil, **options)
    input = value.nil? ? check_box(method, options) : radio_button(method, value, options)
    @template.tag.label(class: "ds-choice") { @template.safe_join([ input, text ]) }
  end

  # An on/off switch with its words on the left.
  def switch(method, text, **options)
    input = check_box(method, { role: "switch" }.merge(with_default_class(options, "ds-switch")))
    @template.tag.label(class: "ds-choice justify-between") { @template.safe_join([ @template.tag.span(text), input ]) }
  end

  # A submit <button>; Turbo sets aria-busy while submitting and the stylesheet shows a spinner.
  #
  # @param variant [Symbol] :primary (one per screen), :secondary or :ghost
  def submit(value = nil, variant: nil, size: nil, block: false, **options)
    # Styled, existing submits retain their Rails input markup and Turbo busy labels.
    return super(value, options) if options[:class] && !variant && !size && !block

    classes = [ "ds-btn", "ds-btn-#{variant || :primary}", ("ds-btn-#{size}" if size), ("ds-btn-block" if block), options.delete(:class) ]
    button(value || submit_default_value, { type: "submit", class: classes.compact.join(" ") }.merge(options))
  end

  private
    def errors_on?(method)
      object.respond_to?(:errors) && object.errors.include?(method)
    end

    def error_id(method)
      "#{field_id(method)}_error"
    end

    def label_text(method, text, optional)
      text ||= object.class.respond_to?(:human_attribute_name) ? object.class.human_attribute_name(method) : method.to_s.humanize
      return text unless optional

      @template.safe_join([ text, " ", @template.tag.span(I18n.t("forms.optional"), class: "ds-label-optional") ])
    end

    def control_options(method, css_class, options)
      options = with_default_class(options, css_class)
      return options unless errors_on?(method)

      aria = options.fetch(:aria, {})
      return options if aria.key?(:invalid)

      describedby = [ error_id(method), aria[:describedby] ].compact.join(" ")
      options.merge(aria: aria.merge(invalid: true, describedby: describedby))
    end

    # Selects always carry .ds-select and its controller, so screen hooks never lose the component look.
    def with_added_class(options, css_class)
      data = (options[:data] || {}).to_h.symbolize_keys
      controllers = [ *data[:controller].to_s.split, "ds-select" ].uniq.join(" ")
      options.merge(class: [ css_class, *options[:class].to_s.split ].uniq.join(" "), data: data.merge(controller: controllers))
    end

    def with_default_class(options, css_class)
      options[:class] ? options : options.merge(class: css_class)
    end
end
