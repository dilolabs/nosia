# Lists a folder's notes inside the Notes sidebar tree, one page at a time.
class Notes::FolderTreeNotesController < ApplicationController
  include NotesAccountScoped

  def show
    @folder = active_for_read(active_folders, @account.note_folders, notes_id(request.path_parameters.fetch(:note_folder_id)))
    @page = params[:page].to_s.to_i.clamp(1, NotesWorkspaceRendering::MAX_PAGE)
    @current_note_id = params[:current_note_id].to_s.to_i
    @notes, @more = Note.tree_page(account_id: @account.id, folder_id: @folder.id, page: @page)
  end
end
