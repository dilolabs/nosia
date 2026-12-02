class WorkspaceSearchesController < ApplicationController
  include AccountScoped

  rate_limit to: 60, within: 1.minute, by: -> { Current.user.id }, with: -> { head :too_many_requests }

  def show
    @account = member_account(request.path_parameters.fetch(:account_id))
    @search = @account.search(params[:q], user: Current.user)
  end
end
