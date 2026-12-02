# frozen_string_literal: true

class SettingsController < ApplicationController
  def show
    @summary = Current.account&.settings_summary_for(Current.user)
  end
end
