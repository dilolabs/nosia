require "test_helper"

class NotesFolderTreeNotesTest < ActionDispatch::IntegrationTest
  self.fixture_paths = [ Rails.root.join("test/support/fixtures/chat_accounts") ]
  fixtures :users, :accounts, :account_users, :note_folders, :notes

  setup do
    @account = accounts(:picker_first)
    @folder = note_folders(:reading)
    post login_path, params: { email: users(:picker_owner).email, password: "picker-password-123" }
    assert_response :redirect
  end

  test "tree notes are paged with pinned notes first" do
    notes = 51.times.map do |index|
      travel_to(index.minutes.from_now) do
        Note.save_draft!(account: @account, folder: @folder, draft_key: SecureRandom.uuid, title: "Note #{index}", body_html: "")
      end
    end
    notes.first.pin_in_folder

    get account_note_folder_tree_notes_path(@account, @folder)
    assert_response :success
    assert_select "turbo-frame##{ActionView::RecordIdentifier.dom_id(@folder, :tree_notes)}" do
      assert_select "a[href^='#{account_note_path(@account, notes.first)}']", text: /Note 0/
      assert_select "li", 51 # 50 notes + "Show more"
      assert_select "li:first-child a", text: /Note 0/
      assert_select "a[href*='page=2']"
    end

    get account_note_folder_tree_notes_path(@account, @folder, page: 2)
    assert_select "turbo-frame li a[href^='/accounts']", 1
  end

  test "trashed notes are left out and other accounts are not found" do
    trashed = Note.save_draft!(account: @account, folder: @folder, draft_key: SecureRandom.uuid, title: "Gone", body_html: "")
    trashed.trash
    get account_note_folder_tree_notes_path(@account, @folder)
    assert_no_match "Gone", response.body

    get account_note_folder_tree_notes_path(@account, note_folders(:second_team))
    assert_response :not_found
  end
end
