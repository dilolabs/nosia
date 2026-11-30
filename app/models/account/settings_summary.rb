# Counts shown on the settings hub: the account's skills and MCP servers,
# and the user's own API tokens and the system prompts of their accounts.
class Account::SettingsSummary
  # @param account [Account] The user's active account
  # @param user [User] The viewer
  def initialize(account, user:)
    @account = account
    @user = user
  end

  def skills_count = skill_counts.values.sum
  def enabled_skills_count = skill_counts.fetch(true, 0)
  def mcp_servers_count = mcp_counts[:total]
  def ready_mcp_servers_count = mcp_counts[:ready]

  def api_tokens_count
    @api_tokens_count ||= @user.api_tokens.count
  end

  def prompts_count
    @prompts_count ||= Prompt.where(account: @user.accounts, name: "system_prompt").count
  end

  private
    def skill_counts
      @skill_counts ||= ActsAsTenant.with_tenant(@account) { @account.agent_skills.group(:enabled).count }
    end

    def mcp_counts
      @mcp_counts ||= ActsAsTenant.with_tenant(@account) do
        { total: @account.mcp_servers.count, ready: @account.mcp_servers.enabled.ready.count }
      end
    end
end
