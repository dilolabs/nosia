require "test_helper"

class DesignSystemFormBuilderTest < ActionView::TestCase
  include IconHelper

  class Request
    include ActiveModel::Model
    include ActiveModel::Attributes

    attribute :email, :string
    attribute :title, :string
    attribute :kind, :string
    attribute :notes, :string
    attribute :enabled, :boolean
    attribute :scope, :string

    validates :email, presence: true

    def self.model_name = ActiveModel::Name.new(self, nil, "Request")
    def persisted? = false
  end

  setup { @request_record = Request.new(title: "Quarterly review") }

  def form(record = @request_record, &block)
    form_with(model: record, url: "/requests", builder: DesignSystemFormBuilder, &block)
  end

  test "a field wraps label, control and hint in the design-system markup" do
    render html: form { |f| f.field :title, hint: "Shown in the sidebar" }

    assert_select ".ds-field > label.ds-label[for=request_title]", "Title"
    assert_select ".ds-field > input.ds-input#request_title[value='Quarterly review'][aria-describedby=request_title_hint]"
    assert_select ".ds-field > p.ds-hint#request_title_hint", "Shown in the sidebar"
    assert_select ".ds-field-error", count: 0
  end

  test "an invalid field is marked and explains itself" do
    @request_record.validate
    render html: form { |f| f.field :email, as: :email_field }

    assert_select "input.ds-input[type=email][aria-invalid=true][aria-describedby=request_email_error]"
    assert_select "p.ds-field-error#request_email_error svg"
    assert_select "p.ds-field-error#request_email_error", /\S/
  end

  test "optional fields say so in the current language" do
    render html: form { |f| f.field :notes, as: :text_area, optional: true }

    assert_select "label.ds-label .ds-label-optional", I18n.t("forms.optional")
    assert_select "textarea.ds-textarea#request_notes"
  end

  test "selects, choices and switches use their components" do
    render html: form { |f| safe_join([ f.field(:kind, as: :select, choices: %w[Document Website]), f.switch(:enabled, "Enabled"), f.choice(:scope, "This account", value: "account") ]) }

    assert_select "select.ds-select#request_kind option", 2
    assert_select "label.ds-choice input.ds-switch[type=checkbox][role=switch]"
    assert_select "label.ds-choice input.ds-radio[type=radio][value=account]"
  end

  test "selects keep the design-system class next to a screen class" do
    render html: form { |f| safe_join([ f.select(:kind, %w[Document Website], {}, class: "n-screen-hook"), f.collection_select(:scope, %w[a b], :to_s, :upcase, {}, class: "n-other") ]) }

    assert_select "select.ds-select.n-screen-hook#request_kind[data-controller=ds-select]"
    assert_select "select.ds-select.n-other#request_scope[data-controller=ds-select]"
  end

  test "a select keeps the screen's own controllers next to ds-select" do
    render html: form { |f| f.select(:kind, %w[Document Website], {}, data: { controller: "auto-submit", action: "change->auto-submit#submit" }) }

    assert_select "select#request_kind[data-controller='auto-submit ds-select'][data-action='change->auto-submit#submit']"
  end

  test "submit is a primary design-system button" do
    render html: form { |f| f.submit "Save" }

    assert_select "button.ds-btn.ds-btn-primary[type=submit]", "Save"
  end
end
