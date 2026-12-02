# Living style guide of the "Sauge Atelier" design system (docs/design-system.md).
# Routed only in development and test; synthetic content, no records.
class DesignSystemController < ApplicationController
  # A form object built invalid on purpose so the guide shows a real validation error.
  class SampleRequest
    include ActiveModel::Model
    include ActiveModel::Attributes

    attribute :name, :string
    attribute :email, :string
    attribute :scope, :string
    attribute :notes, :string
    attribute :notify, :boolean, default: true

    validates :email, presence: true

    def self.model_name = ActiveModel::Name.new(self, nil, "SampleRequest")
    def persisted? = false
  end

  def show
    @sample_request = SampleRequest.new(name: "Camille Martin").tap(&:validate)
  end
end
