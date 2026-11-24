# A note's optional emoji, shown wherever the note is listed or linked.
module Note::Iconic
  extend ActiveSupport::Concern

  MAX_BYTES = 32

  included do
    validate :icon_is_one_emoji, if: :will_save_change_to_icon?
  end

  # Sets or clears the icon without touching the content revision.
  # @param icon [String, nil] One emoji, or nil/blank to clear it.
  # @return [Note] The updated note.
  # @raise [ActiveRecord::RecordInvalid] If the icon is not exactly one emoji.
  # @raise [Note::Unavailable] If the note is missing or inactive.
  def change_icon!(icon)
    with_locked_note do
      ensure_active_note
      self.icon = icon.presence
      save!(context: :icon)
    end
  end

  private
    def icon_is_one_emoji
      return if icon.nil?

      single = icon.bytesize <= MAX_BYTES && icon.grapheme_clusters.one? && icon.match?(/\p{Extended_Pictographic}/)
      errors.add(:icon, :invalid) unless single
    end
end
