require "test_helper"

class NotesNoteIconsTest < ActionDispatch::IntegrationTest
  self.fixture_paths = [ Rails.root.join("test/support/fixtures/chat_accounts") ]
  fixtures :users, :accounts, :account_users, :note_folders, :notes

  setup do
    @account = accounts(:picker_first)
    @note = notes(:field_notes)
    post login_path, params: { email: users(:picker_owner).email, password: "picker-password-123" }
    assert_response :redirect
  end

  test "a member sets and clears a note icon" do
    patch account_note_icon_path(@account, @note), params: { icon: "📄" }, as: :json
    assert_response :success
    assert_equal "📄", response.parsed_body["icon"]
    assert_equal "📄", @note.reload.icon

    patch account_note_icon_path(@account, @note), params: { icon: "" }, as: :json
    assert_response :success
    assert_nil @note.reload.icon
  end

  test "an invalid icon is rejected" do
    patch account_note_icon_path(@account, @note), params: { icon: "ab" }, as: :json
    assert_response :unprocessable_entity
    assert_nil @note.reload.icon
  end

  test "a note of another account is not found" do
    other = notes(:second_team_note)
    patch account_note_icon_path(@account, other), params: { icon: "📄" }, as: :json
    assert_response :not_found
    assert_nil other.reload.icon
  end

  test "a trashed note cannot change its icon" do
    @note.trash
    patch account_note_icon_path(@account, @note), params: { icon: "📄" }, as: :json
    assert_response :conflict
    assert_nil @note.reload.icon
  end
end
