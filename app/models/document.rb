# Stores an account's uploaded file and coordinates source registration.
class Document < ApplicationRecord
  include Chunkable
  include Indexable
  include Sourceable
  include Parsable

  belongs_to :account, optional: true
  belongs_to :author, optional: true
  has_one_attached :file

  validates :file, presence: true

  # Intentionally searches the title only, not the large extracted `content`
  # column -- matching the user-facing label keeps results fast and predictable.
  scope :search, ->(query) {
    query.present? ? where("title ILIKE ?", "%#{sanitize_sql_like(query.to_s)}%") : all
  }

  # A multipart retry has a new blob, but still represents the same upload intent.
  # Reuses a matching account-local intent without replacing its file or attributes.
  # @param account [Account] Authorized, persisted filing account
  # @param attributes [Hash, ActionController::Parameters] Permitted document attributes
  # @option attributes [String] :title Display title
  # @option attributes [ActionDispatch::Http::UploadedFile, ActiveStorage::Blob, String] :file Upload, blob, or signed blob ID
  # @param upload_id [String, nil] Stable per-file intent ID, reused across retries
  # @return [Document] Existing or newly saved document, or an unsaved document with validation errors
  # @raise [ActiveSupport::MessageVerifier::InvalidSignature] if a supplied signed blob ID is invalid
  def self.create_from_upload(account, attributes, upload_id: nil)
    account.with_lock do
      document = account.documents.find_by("metadata ->> 'dashboard_upload_id' = ?", upload_id) if upload_id.present?

      unless document
        document = account.documents.new(attributes)
        document.metadata["dashboard_upload_id"] = upload_id if upload_id.present?
        if document.save
          ActiveRecord.after_all_transactions_commit { AddDocumentJob.perform_later(document.id) }
        end
      end

      document
    end
  end

  # Registers a direct-uploaded blob once per account and enqueues indexing after commit.
  # @param account [Account] Authorized, persisted filing account
  # @param signed_id [String] Active Storage blob signed ID, not an attachable SGID
  # @param user [User] The uploader and current account member
  # @return [Document] Existing or newly persisted account-local document
  # @raise [ActiveRecord::RecordNotFound] if the blob reference is invalid or outside the upload scope
  # @raise [ActiveRecord::RecordInvalid] if document validation fails
  def self.create_from_blob!(account, signed_id, user:)
    blob = Upload.resolve(signed_id, account:, user:)

    account.with_lock do
      Upload.authorize(blob, account:, user:)
      document = account.documents.joins(:file_attachment).lock.find_by(active_storage_attachments: { blob_id: blob.id })

      unless document
        document = account.documents.create!(file: blob)
        ActiveRecord.after_all_transactions_commit { AddDocumentJob.perform_later(document.id) }
      end

      document
    end
  end

  # Lexxy uploads a PDF via Active Storage direct upload, then embeds an
  # <action-text-attachment sgid="..."> node carrying the blob's attachable
  # sgid — which is NOT the blob's signed_id (attach(sgid) raises
  # InvalidSignature). Resolve the blob the way Action Text does, then delegate
  # to create_from_blob! with the real signed_id.
  # @param account [Account] Authorized, persisted filing account
  # @param sgid [String] Action Text attachable SGID for an uploaded blob
  # @param user [User] The uploader and current account member
  # @return [Document] Existing or newly persisted account-local document
  # @raise [ActiveRecord::RecordNotFound] if the attachable cannot be resolved
  # @raise [ActiveRecord::RecordInvalid] if document validation fails
  def self.create_from_attachable_sgid!(account, sgid, user:)
    blob = ActionText::Attachable.from_attachable_sgid(sgid, only: ActiveStorage::Blob)
    raise ActiveRecord::RecordNotFound, "invalid attachable sgid" unless blob.is_a?(ActiveStorage::Blob)

    create_from_blob!(account, blob.signed_id, user:)
  end

  def context
    content
  end

  def titlize!
    update(title: file.filename.to_s)
  end

  def display_title
    title.presence || file.filename.to_s.presence || I18n.t("nosia.sources.untitled_document")
  end

  def source_subtitle
    return "" unless file.attached?
    "#{ActiveSupport::NumberHelper.number_to_human_size(file.byte_size)} · #{file.filename.extension.to_s.upcase.presence || I18n.t('nosia.sources.file_type')}"
  end
end
