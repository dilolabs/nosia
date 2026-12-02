require "test_helper"

# A generation that fails leaves a visible, retryable notice in the conversation
# instead of an empty bubble that silently disappears.
class ChatResponseJobFailureTest < ActiveJob::TestCase
  setup do
    @user = User.create!(email: "failure@example.com", password: "testpassword123")
    @account = Account.create!(name: "Failure Account", owner: @user)
    @account.account_users.grant_to(@user)
    ActsAsTenant.current_tenant = @account
    @chat = @account.chats.create!(user: @user, model: "test-model", provider: :openai, assume_model_exists: true)
    @question = @chat.messages.create!(role: "user", content: "Quels jours au bureau ?")
  end

  teardown { ActsAsTenant.current_tenant = nil }

  test "an unconfigured provider leaves an 'unavailable' notice that offers the question again" do
    perform_failing_with RubyLLM::ConfigurationError.new("OpenAI provider is not configured")

    notice = @chat.messages.assistant.last
    assert notice.error?
    assert_equal "unavailable", notice.generation_error
    assert notice.retryable?
    assert_equal "Quels jours au bureau ?", notice.metadata["original_question"]
    assert_includes @chat.messages.for_user, notice
    assert_not @chat.reload.generating
  end

  test "any other failure leaves a generic notice, purged before the next turn" do
    perform_failing_with RuntimeError.new("boom")

    notice = @chat.messages.assistant.last
    assert_equal "failed", notice.generation_error

    @chat.purge_blank_assistant_messages!
    assert_not Message.exists?(notice.id)
  end

  test "the notice renders as an alert with a retry button" do
    perform_failing_with RubyLLM::ConfigurationError.new("missing key")
    notice = @chat.messages.assistant.last

    html = I18n.with_locale(:fr) { ApplicationController.render(partial: "messages/assistant", locals: { message: notice, body_only: true }) }
    fragment = Nokogiri::HTML.fragment(html)

    assert fragment.at_css("[role=alert][data-chat-error=true]")
    assert_includes fragment.text, I18n.t("nosia.chat.generation_errors.unavailable", locale: :fr)
    assert fragment.at_css("form input[name='message[content]'][value='Quels jours au bureau ?']")
    assert_nil fragment.at_css("#thinking_animation, [data-thinking]")
  end

  private
    def perform_failing_with(error)
      @chat.start_generation!
      @chat.define_singleton_method(:complete_with_agent_skills) { |*, **| raise error }
      @chat.define_singleton_method(:complete_with_nosia) { |*, **| raise error }

      # The job re-fetches the chat; route Chat.find to the stubbed instance.
      chat, original_find = @chat, Chat.method(:find)
      Chat.define_singleton_method(:find) { |*args| args.first == chat.id ? chat : original_find.call(*args) }
      assert_raises(error.class) { ChatResponseJob.perform_now(@chat.id, @question.content, @question.id) }
    ensure
      Chat.singleton_class.send(:remove_method, :find) if Chat.singleton_methods(false).include?(:find)
    end
end
