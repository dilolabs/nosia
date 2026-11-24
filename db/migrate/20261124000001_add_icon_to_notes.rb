class AddIconToNotes < ActiveRecord::Migration[8.1]
  def change
    add_column :notes, :icon, :string, limit: 32
  end
end
