# Lists a folder's notes inside the Notes sidebar tree, one page at a time.
class Notes::FolderTreeNotesController < ApplicationController
  include NotesAccountScoped

  PAGE_SIZE = 50

  def show
    @folder = active_for_read(active_folders, @account.note_folders, notes_id(request.path_parameters.fetch(:note_folder_id)))
    @page = params[:page].to_s.to_i.clamp(1, NotesWorkspaceRendering::MAX_PAGE)
    @current_note_id = params[:current_note_id].to_s.to_i
    rows = active_notes.where(note_folder_id: @folder.id).left_joins(:pin)
      .order(Arel.sql("note_pins.id IS NULL"), content_updated_at: :desc, id: :desc)
      .offset((@page - 1) * PAGE_SIZE).limit(PAGE_SIZE + 1).to_a
    @more = rows.size > PAGE_SIZE
    @notes = rows.first(PAGE_SIZE)
    @pinned_ids = NotePin.where(note_id: @notes.map(&:id)).pluck(:note_id).to_set
  end
end
