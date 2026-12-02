class DashboardsController < ApplicationController
  include ChatAccountScoped

  def show
    @account = selected_chat_account(params[:account_id])
    @selected_model = params[:model]
    if @account
      @dashboard = @account.dashboard_for(Current.user)
      @chat = Current.user.chats.new(account: @account)
    end
  end
end
