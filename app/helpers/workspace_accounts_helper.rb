module WorkspaceAccountsHelper
  def workspace_context_account
    if chat_workspace_page?
      @chat.account
    else
      (@account if @account&.persisted?) || Current.account
    end
  end

  # Sections whose pages live under an account path, so the rail link never matches their URL exactly.
  NAVIGATION_SECTIONS = { "notes" => %r{\Anotes/}, "sources" => %r{\Asources(/|\z)} }.freeze

  # @param key [String] Rail entry key (home, notes, sources…)
  # @param path [String] The entry's own path
  # @return [Boolean] Whether the page belongs to that entry's section
  def navigation_current?(key, path)
    section = NAVIGATION_SECTIONS[key]
    section ? controller_path.match?(section) : current_page?(path)
  end

  # @return [Array<Hash>] The phone tab bar: path, icon, label key and whether it is the current section
  def mobile_tabs
    [
      { key: "home", icon: "home", path: root_path, current: controller_path == "dashboards" },
      { key: "chat", icon: "chats", path: new_chat_path, current: controller_path.in?(%w[chats accounts/chats]) },
      { key: "notes", icon: "note-pen", path: notes_entry_path, current: controller_path.start_with?("notes/") },
      { key: "sources", icon: "file-search", path: sources_path, current: controller_path == "sources" || controller_path.start_with?("sources/") }
    ]
  end

  def workspace_accounts
    @workspace_accounts ||= Current.user.accounts.order(:name, :id).to_a
  end

  def workspace_account_destination
    case controller_path
    when %r{\Anotes/} then "notes"
    when "chats" then "chat"
    when "accounts/chats" then "history"
    when "sources", %r{\Asources/} then "sources"
    when "workspace_searches" then "search"
    when "accounts" then action_name == "index" ? "accounts" : "account"
    when "settings" then "settings"
    when "profiles" then "profile"
    when "token_usages" then @usage_account ? "account_usage" : "usage"
    when "agent_skills" then "skills"
    when "mcp_servers", "mcp_catalog" then "mcp"
    when "api_tokens" then "tokens"
    when "accounts/system_prompts", "system_prompts" then "prompt"
    when "accounts/account_users" then "members"
    end
  end
end
