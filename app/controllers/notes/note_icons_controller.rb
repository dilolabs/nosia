# Sets or clears a note's emoji icon.
class Notes::NoteIconsController < ApplicationController
  include NotesWorkspaceRendering

  def update
    note = with_notes_write { note_for_change.change_icon!(params[:icon].to_s) }
    respond_to do |format|
      format.json { render json: { icon: note.icon } }
      format.html do
        list_options
        redirect_to_note(note)
      end
    end
  rescue ActiveRecord::RecordInvalid
    head :unprocessable_entity
  end
end
