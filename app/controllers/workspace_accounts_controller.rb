class WorkspaceAccountsController < ApplicationController
  include AccountScoped

  def update
    account = member_account(params[:account_id])
    session[:workspace_account_id] = account.id
    redirect_to destination(account), status: :see_other
  end

  private
    def destination(account)
      case params[:destination]
      when "notes" then account_notes_workspace_path(account)
      when "chat" then new_chat_path(account_id: account.id)
      when "history" then account_chats_path(account)
      when "sources" then account_sources_path(account)
      when "search" then account_search_path(account)
      when "accounts" then accounts_path
      when "account" then account_path(account)
      when "settings" then settings_path
      when "profile" then profile_path
      when "usage" then token_usage_path
      when "account_usage" then account_token_usage_path(account)
      when "skills" then account_agent_skills_path(account)
      when "mcp" then account_mcp_servers_path(account)
      when "tokens" then account_api_tokens_path(account)
      when "prompt" then account_system_prompt_path(account)
      when "members" then account_account_users_path(account)
      else user_root_path
      end
    end
end
