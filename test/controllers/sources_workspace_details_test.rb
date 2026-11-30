require "test_helper"
require_relative "../support/account_experience_fixtures"

class SourcesWorkspaceDetailsTest < ActionDispatch::IntegrationTest
  include AccountExperienceFixtures

  setup { sign_in_overview(@member) }

  test "long Q&A questions remain fully visible and escaped with custom or abbreviated titles" do
    source = experience(:qnas, :overview_second_qna)
    question = "How does the research policy preserve the full question when it exceeds the presentation title limit? <script>alert('question')</script>"
    answer = source.answer

    [ "Research policy in detail", nil ].each do |title|
      source.update_columns(title: title, question: question)
      before = source.reload.attributes

      assert_no_enqueued_jobs { get account_sources_qna_path(@second, source) }
      assert_response :success
      assert_select "[data-source-detail] h1", text: title || question.first(80)
      assert_select "[data-source-full-question]", text: question
      assert_select "[data-source-detail-content] h2", text: I18n.t("nosia.sources.question_label")
      assert_select "[data-source-detail-content] h2", text: I18n.t("nosia.sources.answer_label")
      assert_select "[data-source-answer]", text: answer
      assert_select "[data-source-detail] script, [data-source-detail] [onerror]", count: 0
      assert_equal before, source.reload.attributes
    end
  end

  test "a short Q&A question matching its title is not repeated in the body" do
    source = experience(:qnas, :overview_second_qna)

    get account_sources_qna_path(@second, source)
    assert_response :success
    assert_select "[data-source-detail] h1", text: source.question
    assert_select "[data-source-full-question]", count: 0
    assert_select "[data-source-detail-content]", text: source.answer
  end

  test "each legacy and scoped detail names the source and account with separate actions" do
    SourceRow::TYPES.each do |type|
      source = experience(type.pluralize, "overview_second_#{type}")
      scoped = public_send("account_sources_#{type}_path", @second, source)
      legacy = public_send("sources_#{type}_path", source)
      edit_path = public_send("edit_account_sources_#{type}_path", @second, source)
      [ legacy, scoped ].each do |path|
        before = source.reload.attributes
        assert_no_enqueued_jobs { get path }
        assert_response :success
        assert_select "[data-source-detail] h1", text: source.display_title
        # The member belongs to one account only, so the page does not name it.
        assert_select "[data-workspace-scope]", count: 0
        assert_select "[data-source-detail] [data-source-type-label]", text: source.source_type_label
        status_key = source.pending? ? (type == "website" ? "crawling" : "processing") : source.index_status
        assert_select "[data-source-detail] [data-source-index-status='#{source.index_status}']",
          text: I18n.t("nosia.sources.status.#{status_key}")
        chunks_count = source.chunks.count
        chunks_value = source.pending? && chunks_count.zero? ? "—" : ActiveSupport::NumberHelper.number_to_delimited(chunks_count)
        assert_select "[data-source-detail] [data-source-chunks]", text: chunks_value
        assert_select "[data-source-detail] time[datetime='#{source.created_at.iso8601}']"
        assert_select "[data-source-detail] a[data-source-edit][href='#{edit_path}']", text: I18n.t("nosia.sources.#{type.pluralize}.edit_action")
        assert_select "[data-source-detail] a[data-turbo-method='delete'][href='#{scoped}']" do |links|
          assert_includes links.first["data-turbo-confirm"], source.display_title
          assert_includes links.first["data-turbo-confirm"], @second.name
        end
        assert_select "#accordion-right-actions, #drawer-right", count: 0
        assert_equal before, source.reload.attributes
        retry_path = public_send("account_sources_#{type}_retry_path", @second, source)
        assert_select "[data-source-detail] form[action='#{retry_path}']", count: source.failed? ? 1 : 0
      end
    end
  end

  {
    en: { indexed: "Indexed", failed: "Failed", crawling: "Crawling…", processing: "Processing…", chunks: "Chunks" },
    fr: { indexed: "Indexé", failed: "En échec", crawling: "Exploration…", processing: "Traitement…", chunks: "Extraits" }
  }.each do |locale, labels|
    test "#{locale} detail requests show localized statuses and distinguish pending chunks from real zero counts" do
      SourceRow::TYPES.each do |type|
        source = experience(type.pluralize, "overview_second_#{type}")
        before = source.reload.attributes
        chunks_count = source.chunks.count
        assert_equal 0, chunks_count
        status_key = source.pending? ? (type == "website" ? :crawling : :processing) : source.index_status.to_sym
        chunks_value = source.pending? ? "—" : ActiveSupport::NumberHelper.number_to_delimited(chunks_count, locale: locale)
        paths = [ public_send("sources_#{type}_path", source), public_send("account_sources_#{type}_path", @second, source) ]

        paths.each do |path|
          assert_no_enqueued_jobs { get path, headers: { "Accept-Language" => locale.to_s } }
          assert_response :success
          assert_select "[data-source-detail] [data-source-index-status='#{source.index_status}']", text: labels.fetch(status_key)
          assert_select "[data-source-detail] dt", text: labels.fetch(:chunks)
          assert_select "[data-source-detail] [data-source-chunks]", text: chunks_value
          assert_select "[data-source-detail] time[datetime='#{source.created_at.iso8601}']"
          assert_equal before, source.reload.attributes
        end
      end

      source = experience(:texts, :overview_second_text)
      source.update_columns(index_status: :pending)
      before = source.reload.attributes
      assert_equal 0, source.chunks.count

      [ sources_text_path(source), account_sources_text_path(@second, source) ].each do |path|
        assert_no_enqueued_jobs { get path, headers: { "Accept-Language" => locale.to_s } }
        assert_response :success
        assert_select "[data-source-detail] [data-source-index-status='pending']", text: labels.fetch(:processing)
        assert_select "[data-source-detail] [data-source-chunks]", text: "—"
        assert_select "[data-source-detail] time[datetime='#{source.created_at.iso8601}']"
        assert_equal before, source.reload.attributes
      end
    end
  end

  test "saved chunks remain visible as a real count for failed and pending sources" do
    ActiveRecord::FixtureSet.reset_cache
    ActiveRecord::FixtureSet.create_fixtures(Rails.root.join("test/support/fixtures/sources_workspace").to_s, [ "chunks" ])
    source = experience(:texts, :overview_second_text)
    assert_equal 2, source.chunks.count
    assert_equal [ @second.id ], source.chunks.distinct.pluck(:account_id)
    assert source.chunks.all? { |chunk| chunk.embedding.nil? }
    chunks_before = source.chunks.order(:id).map(&:attributes)

    %i[ failed pending ].each do |status|
      source.update_columns(index_status: status)
      before = source.reload.attributes

      { en: "2", fr: "2" }.each do |locale, label|
        [ sources_text_path(source), account_sources_text_path(@second, source) ].each do |path|
          assert_no_enqueued_jobs { get path, headers: { "Accept-Language" => locale.to_s } }
          assert_response :success
          assert_select "[data-source-detail] [data-source-index-status='#{status}']"
          assert_select "[data-source-detail] [data-source-chunks]", text: label
          assert_equal before, source.reload.attributes
          assert_equal chunks_before, source.chunks.order(:id).map(&:attributes)
        end
      end
    end
  end

  test "a persisted document without its attachment has a localized fallback and preserves the shared blob" do
    source = experience(:documents, :overview_second_document)
    other = experience(:documents, :overview_first_document)
    blob = source.file.blob
    other_attachment = other.file_attachment
    assert_equal blob.id, other_attachment.blob_id
    before = [ source.attributes, other_attachment.attributes, blob.attributes ]

    assert_no_enqueued_jobs do
      assert_difference "ActiveStorage::Attachment.count", -1 do
        source.file_attachment.delete
      end
    end
    assert source.reload.persisted?
    assert_not source.file.attached?

    { en: "No file is available for this document.", fr: "Aucun fichier n’est disponible pour ce document." }.each do |locale, label|
      [ sources_document_path(source), account_sources_document_path(@second, source) ].each do |path|
        assert_no_difference [ "Document.count", "ActiveStorage::Attachment.count", "ActiveStorage::Blob.count" ] do
          assert_no_enqueued_jobs { get path, headers: { "Accept-Language" => locale.to_s } }
        end
        assert_response :success
        assert_select "[data-source-document-preview] .ds-page-description", text: label
        assert_select "[data-source-document-preview] iframe, [data-source-document-preview] img, [data-source-file-link]", count: 0
        assert_equal before, [ source.reload.attributes, other_attachment.reload.attributes, blob.reload.attributes ]
        assert other.reload.file.attached?
      end
    end
  end

  test "text and Q&A stay escaped while website HTML keeps its existing sanitizer" do
    text = experience(:texts, :overview_second_text)
    qna = experience(:qnas, :overview_second_qna)
    website = experience(:websites, :overview_second_website)
    text.update_columns(data: "<script>alert('text')</script>")
    qna.update_columns(question: "<img src=x onerror=alert(1)>", answer: "<script>alert('answer')</script>")
    website.update_columns(data: "# Safe heading\n\n**Safe bold**\n\n<script>alert('website')</script>\n\n<img src=x onerror=alert(1)>")

    [ text, qna, website ].each do |source|
      type = source.model_name.element
      get public_send("account_sources_#{type}_path", @second, source)
      assert_response :success
      assert_select "[data-source-detail] script, [data-source-detail] [onerror]", count: 0
      assert_equal source.data, source.reload.data if source.respond_to?(:data)
    end
    get account_sources_text_path(@second, text)
    assert_select "[data-source-detail-content]", text: "<script>alert('text')</script>"
    get account_sources_qna_path(@second, qna)
    assert_select "[data-source-detail-content]", text: "<script>alert('answer')</script>"
    get account_sources_website_path(@second, website)
    assert_select "[data-source-detail-content] strong", text: "Safe bold"
  end

  test "empty permitted content has a presentation title but remains unchanged" do
    source = experience(:texts, :overview_second_text)
    source.update_columns(title: nil, data: "")

    get account_sources_text_path(@second, source)
    assert_response :success
    assert_select "[data-source-detail] .n-workspace-header h1", text: "Untitled Text"
    assert_empty source.reload.data
  end

  test "workspace document previews have one heading while the shared citation keeps its title" do
    source = experience(:documents, :overview_second_document)
    source.file.blob.update_columns(content_type: "application/pdf")
    html = ApplicationController.render(partial: "sources/documents/document", locals: { document: source })
    citation = Nokogiri::HTML.fragment(html)
    assert_select citation, "h2.n-title.truncate", text: source.title
    assert_select citation, "iframe.h-full.w-full[title='#{source.title}']"
    assert_select citation, "[data-source-document-preview], [data-source-file-link]", count: 0

    [ sources_document_path(source), account_sources_document_path(@second, source) ].each do |path|
      assert_no_enqueued_jobs { get path }
      assert_response :success
      assert_select "[data-source-detail] h1", text: source.display_title, count: 1
      assert_select "[data-source-document-preview] h1, [data-source-document-preview] h2", count: 0
      assert_select "[data-source-file-link]", text: source.file.filename.to_s
      assert_select "[data-source-document-preview] iframe.n-source-file-frame[title='#{source.display_title}']"
    end
  end

  test "document details keep the original file link and MIME-specific preview" do
    source = experience(:documents, :overview_second_document)

    get account_sources_document_path(@second, source)
    assert_response :success
    assert_select "[data-source-file-link][target='_blank'][rel='noopener']", text: source.file.filename.to_s
    assert_select "[data-source-file-link][href=?]", account_sources_document_file_path(@second, source)
    assert_select "[data-source-document-preview] iframe, [data-source-document-preview] img", count: 0

    source.file.blob.update_columns(content_type: "application/pdf")
    get account_sources_document_path(@second, source)
    assert_select "[data-source-document-preview] iframe[title='#{source.display_title}']"

    source.file.blob.update_columns(content_type: "image/png")
    get account_sources_document_path(@second, source)
    assert_select "[data-source-document-preview] img[alt='#{source.display_title}']"
  end

  test "detail explains failed and pending indexing next to the action that fixes it" do
    source = experience(:texts, :overview_second_text)
    path = account_sources_text_path(@second, source)

    source.update_columns(index_status: :failed)
    get path
    assert_select "[data-source-detail] .ds-alert-danger[role=alert]" do
      assert_select ".ds-alert-title", text: I18n.t("nosia.sources_workspace.failed_title")
      assert_select "form[action=?]", account_sources_text_retry_path(@second, source)
    end

    source.update_columns(index_status: :pending)
    get path
    assert_select "[data-source-detail] .ds-alert-info[role=status] .ds-alert-title", text: I18n.t("nosia.sources_workspace.pending_title")
    assert_select "[data-source-detail] form[action=?]", account_sources_text_retry_path(@second, source), count: 0

    source.update_columns(index_status: :indexed)
    get path
    assert_select "[data-source-detail] .ds-alert", count: 0
  end
end
