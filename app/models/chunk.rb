class Chunk < ApplicationRecord
  include Enrichable, NoteVisibility, Searchable, Vectorizable

  belongs_to :account
  belongs_to :chunkable, polymorphic: true

  # Single source of truth for the embedding width the deployment embeds at;
  # the chunks.embedding column is migrated to match (see
  # AlignChunksEmbeddingDimensions). Keep in sync with install.sh's default.
  def self.embedding_dimensions
    ENV.fetch("EMBEDDING_DIMENSIONS", "768").to_i
  end

  def augmented_context
    previous = previous_chunks(2)
    following = next_chunks(2)
    (previous + [ self ] + following).map(&:context).join("\n")
  end

  def context
    content
  end

  # Positions are integers stored in JSON; compare them as numbers so 10 follows 9.
  POSITION = Arel.sql("(chunks.metadata ->> 'position')::int")

  def next_chunks(limit = 2)
    return [] unless position
    siblings.where("#{POSITION} > ?", position).order(POSITION).limit(limit).to_a
  end

  # The closest passages before this one, in reading order.
  def previous_chunks(limit = 2)
    return [] unless position
    siblings.where("#{POSITION} < ?", position).order(POSITION.desc).limit(limit).to_a.reverse
  end

  def position
    metadata["position"] if metadata["position"].is_a?(Integer)
  end

  def passages_count
    siblings.count
  end

  def source
    ""
  end

  def note_chunk?
    chunkable_type == "Note"
  end

  # Citations name their source; untitled sources fall back to the start of the passage.
  def title
    chunkable.try(:display_title).presence || context.to_s.first(42)
  end

  private
    def siblings
      chunkable.chunks.where(account_id: account_id)
    end
end
