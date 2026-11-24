# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_11_24_000001) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"
  enable_extension "vector"

  create_table "account_users", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_account_users_on_account_id"
    t.index ["user_id"], name: "index_account_users_on_user_id"
  end

  create_table "accounts", force: :cascade do |t|
    t.string "name"
    t.bigint "owner_id", null: false
    t.string "uid"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "input_tokens_count", default: 0, null: false
    t.integer "output_tokens_count", default: 0, null: false
    t.index ["owner_id"], name: "index_accounts_on_owner_id"
  end

  create_table "active_storage_attachments", force: :cascade do |t|
    t.string "name", null: false
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.string "key", null: false
    t.string "filename", null: false
    t.string "content_type"
    t.text "metadata"
    t.string "service_name", null: false
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.datetime "created_at", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "agent_skill_executions", force: :cascade do |t|
    t.bigint "agent_skill_id", null: false
    t.bigint "chat_id", null: false
    t.bigint "message_id"
    t.string "execution_mode", null: false
    t.string "status", null: false
    t.jsonb "trigger_context", default: {}
    t.jsonb "input", default: {}
    t.jsonb "output", default: {}
    t.text "error_message"
    t.integer "duration_ms"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "account_id", null: false
    t.index ["account_id"], name: "index_agent_skill_executions_on_account_id"
    t.index ["agent_skill_id", "created_at"], name: "index_agent_skill_executions_on_agent_skill_id_and_created_at"
    t.index ["agent_skill_id"], name: "index_agent_skill_executions_on_agent_skill_id"
    t.index ["chat_id", "created_at"], name: "index_agent_skill_executions_on_chat_id_and_created_at"
    t.index ["chat_id"], name: "index_agent_skill_executions_on_chat_id"
    t.index ["created_at"], name: "index_agent_skill_executions_on_created_at"
    t.index ["message_id"], name: "index_agent_skill_executions_on_message_id"
    t.index ["status"], name: "index_agent_skill_executions_on_status"
  end

  create_table "agent_skills", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.string "name", null: false
    t.text "description"
    t.string "execution_mode", default: "llm", null: false
    t.string "trigger_mode", default: "explicit", null: false
    t.jsonb "metadata", default: {}
    t.boolean "requires_rag_context", default: false
    t.boolean "enabled", default: true
    t.integer "priority", default: 0
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.text "skill_content"
    t.index ["account_id", "enabled"], name: "index_agent_skills_on_account_id_and_enabled"
    t.index ["account_id", "execution_mode"], name: "index_agent_skills_on_account_id_and_execution_mode"
    t.index ["account_id", "name"], name: "index_agent_skills_on_account_id_and_name", unique: true
    t.index ["account_id", "trigger_mode"], name: "index_agent_skills_on_account_id_and_trigger_mode"
    t.index ["account_id"], name: "index_agent_skills_on_account_id"
    t.index ["name"], name: "index_agent_skills_on_name"
  end

  create_table "api_tokens", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "name"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "account_id", null: false
    t.string "token_digest"
    t.index ["account_id"], name: "index_api_tokens_on_account_id"
    t.index ["token_digest"], name: "index_api_tokens_on_token_digest", unique: true
    t.index ["user_id"], name: "index_api_tokens_on_user_id"
  end

  create_table "authors", force: :cascade do |t|
    t.string "name"
    t.string "description"
    t.string "url"
    t.string "image_url"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "chat_mcp_sessions", force: :cascade do |t|
    t.bigint "chat_id", null: false
    t.bigint "mcp_server_id", null: false
    t.boolean "enabled", default: true
    t.jsonb "metadata", default: {}
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["chat_id", "mcp_server_id"], name: "index_chat_mcp_sessions_on_chat_id_and_mcp_server_id", unique: true
    t.index ["chat_id"], name: "index_chat_mcp_sessions_on_chat_id"
    t.index ["mcp_server_id"], name: "index_chat_mcp_sessions_on_mcp_server_id"
  end

  create_table "chats", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.bigint "account_id", null: false
    t.bigint "ruby_llm_model_id"
    t.bigint "chat_id"
    t.boolean "generating", default: false, null: false
    t.integer "input_tokens_count", default: 0, null: false
    t.integer "output_tokens_count", default: 0, null: false
    t.datetime "stopped_at"
    t.boolean "cancelled", default: false, null: false
    t.string "claim_token"
    t.datetime "claimed_until"
    t.index ["account_id"], name: "index_chats_on_account_id"
    t.index ["chat_id"], name: "index_chats_on_chat_id"
    t.index ["claimed_until"], name: "index_chats_on_claimed_until", where: "(claim_token IS NOT NULL)"
    t.index ["ruby_llm_model_id"], name: "index_chats_on_ruby_llm_model_id"
    t.index ["user_id"], name: "index_chats_on_user_id"
  end

  create_table "chunks", force: :cascade do |t|
    t.bigint "chunkable_id", null: false
    t.text "content"
    t.vector "embedding", limit: 768
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "chunkable_type"
    t.bigint "account_id", null: false
    t.jsonb "metadata", default: {}
    t.integer "index"
    t.index ["account_id"], name: "index_chunks_on_account_id"
    t.index ["chunkable_type", "chunkable_id"], name: "index_chunks_on_chunkable_type_and_chunkable_id"
    t.index ["embedding"], name: "index_chunks_on_embedding", opclass: :vector_cosine_ops, using: :hnsw
  end

  create_table "credentials", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "provider"
    t.text "uid"
    t.jsonb "data"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_credentials_on_user_id"
  end

  create_table "documents", force: :cascade do |t|
    t.string "title"
    t.text "content"
    t.vector "embedding", limit: 768
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "source_url"
    t.bigint "author_id"
    t.string "uid"
    t.string "content_hash"
    t.string "purpose"
    t.bigint "account_id", null: false
    t.string "keywords"
    t.string "url"
    t.jsonb "metadata", default: {}
    t.integer "index_status", default: 0, null: false
    t.datetime "indexed_at"
    t.index ["account_id"], name: "index_documents_on_account_id"
    t.index ["author_id"], name: "index_documents_on_author_id"
  end

  create_table "mcp_authorizations", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "mcp_server_id", null: false
    t.bigint "account_user_id", null: false
    t.text "endpoint", null: false
    t.datetime "reconnect_required_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["account_id"], name: "index_mcp_authorizations_on_account_id"
    t.index ["account_user_id"], name: "index_mcp_authorizations_on_account_user_id"
    t.index ["mcp_server_id", "account_user_id"], name: "index_mcp_authorizations_on_mcp_server_id_and_account_user_id", unique: true
    t.index ["user_id"], name: "index_mcp_authorizations_on_user_id"
  end

  create_table "mcp_servers", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.string "name", null: false
    t.string "transport_type", default: "streamable", null: false
    t.text "endpoint"
    t.jsonb "auth_config", default: {}
    t.jsonb "connection_config", default: {}
    t.boolean "enabled", default: true
    t.string "status", default: "disconnected"
    t.datetime "last_connected_at"
    t.text "last_error"
    t.integer "latency_ms"
    t.text "notes"
    t.string "tags"
    t.jsonb "metadata", default: {}
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "auth_mode", default: "static", null: false
    t.bigint "connection_revision", default: 0, null: false
    t.bigint "connection_test_attempt", default: 0, null: false
    t.index ["account_id", "name"], name: "index_mcp_servers_on_account_id_and_name", unique: true
    t.index ["account_id"], name: "index_mcp_servers_on_account_id"
    t.index ["enabled"], name: "index_mcp_servers_on_enabled"
    t.index ["status"], name: "index_mcp_servers_on_status"
  end

  create_table "messages", force: :cascade do |t|
    t.bigint "chat_id", null: false
    t.integer "role", null: false
    t.string "content"
    t.integer "response_number", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "similar_document_ids", default: [], array: true
    t.boolean "done", default: false
    t.string "similar_chunk_ids", default: [], array: true
    t.text "reasoning_content"
    t.bigint "model_id"
    t.bigint "tool_call_id"
    t.integer "input_tokens"
    t.integer "output_tokens"
    t.string "step", default: "default"
    t.jsonb "metadata", default: {}, null: false
    t.integer "cached_tokens"
    t.integer "cache_creation_tokens"
    t.jsonb "content_raw"
    t.text "thinking_text"
    t.text "thinking_signature"
    t.integer "thinking_tokens"
    t.string "attached_website_ids", default: [], array: true
    t.string "attached_document_ids", default: [], array: true
    t.boolean "cache_until_here", default: false, null: false
    t.string "finish_reason"
    t.jsonb "citations"
    t.jsonb "server_tool_calls"
    t.jsonb "raw_content"
    t.jsonb "raw_reasoning"
    t.string "cache_ttl"
    t.string "phase"
    t.text "continuation"
    t.index ["chat_id"], name: "index_messages_on_chat_id"
    t.index ["metadata"], name: "index_messages_on_metadata", using: :gin
    t.index ["model_id"], name: "index_messages_on_model_id"
    t.index ["tool_call_id"], name: "index_messages_on_tool_call_id"
  end

  create_table "note_folder_trashings", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "note_folder_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["note_folder_id"], name: "index_note_folder_trashings_on_note_folder_id", unique: true
  end

  create_table "note_folders", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "parent_id"
    t.string "name", null: false
    t.string "system_key"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "parent_id"], name: "index_note_folders_on_account_id_and_parent_id"
    t.index ["account_id", "system_key"], name: "index_note_folders_on_account_id_and_system_key", unique: true, where: "(system_key IS NOT NULL)"
  end

  create_table "note_import_staged_files", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "note_import_id", null: false
    t.text "path", null: false
    t.text "payload", null: false
    t.string "digest", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["note_import_id", "path"], name: "index_note_import_files_on_import_and_path", unique: true
  end

  create_table "note_imports", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "initiator_id", null: false
    t.uuid "confirmation_key", null: false
    t.string "root_name", null: false
    t.string "status", default: "uploading", null: false
    t.jsonb "manifest", null: false
    t.jsonb "ignored_counts", null: false
    t.jsonb "report"
    t.bigint "root_note_folder_id"
    t.datetime "activity_at", null: false
    t.datetime "sealed_at"
    t.datetime "enqueued_at"
    t.datetime "claim_expires_at"
    t.uuid "claim_token"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "initiator_id", "confirmation_key"], name: "idx_on_account_id_initiator_id_confirmation_key_c4adadc3d9", unique: true
    t.index ["status", "activity_at"], name: "index_note_imports_on_status_and_activity_at"
  end

  create_table "note_pins", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "note_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["note_id"], name: "index_note_pins_on_note_id", unique: true
  end

  create_table "note_taggings", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "note_id", null: false
    t.bigint "note_tag_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["note_id", "note_tag_id"], name: "index_note_taggings_on_note_id_and_note_tag_id", unique: true
    t.index ["note_tag_id", "note_id"], name: "index_note_taggings_on_note_tag_id_and_note_id"
  end

  create_table "note_tags", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.text "key", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "key"], name: "index_note_tags_on_account_id_and_key", unique: true
  end

  create_table "note_trashings", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "note_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["note_id"], name: "index_note_trashings_on_note_id", unique: true
  end

  create_table "notes", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "note_folder_id", null: false
    t.uuid "draft_key", null: false
    t.text "title", default: "", null: false
    t.text "body_html", default: "", null: false
    t.text "body_text", default: "", null: false
    t.integer "content_revision", null: false
    t.datetime "content_updated_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "embedding_generation", default: 0, null: false
    t.bigint "indexed_generation"
    t.string "embedding_status", default: "empty", null: false
    t.string "icon", limit: 32
    t.index ["account_id", "content_updated_at", "id"], name: "index_notes_on_account_id_and_content_updated_at_and_id"
    t.index ["account_id", "draft_key"], name: "index_notes_on_account_id_and_draft_key", unique: true
    t.index ["account_id", "note_folder_id", "content_updated_at", "id"], name: "idx_on_account_id_note_folder_id_content_updated_at_4ffd20809f"
  end

  create_table "passwordless_sessions", force: :cascade do |t|
    t.string "authenticatable_type"
    t.integer "authenticatable_id"
    t.datetime "timeout_at", precision: nil, null: false
    t.datetime "expires_at", precision: nil, null: false
    t.datetime "claimed_at", precision: nil
    t.string "token_digest", null: false
    t.string "identifier", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["authenticatable_type", "authenticatable_id"], name: "authenticatable"
    t.index ["identifier"], name: "index_passwordless_sessions_on_identifier", unique: true
  end

  create_table "prompts", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "user_id"
    t.string "name"
    t.text "content"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_prompts_on_account_id"
    t.index ["user_id"], name: "index_prompts_on_user_id"
  end

  create_table "qnas", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.text "question"
    t.text "answer"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "keywords"
    t.string "title"
    t.string "url"
    t.integer "index_status", default: 0, null: false
    t.datetime "indexed_at"
    t.index ["account_id"], name: "index_qnas_on_account_id"
  end

  create_table "ruby_llm_batches", force: :cascade do |t|
    t.string "provider_batch_id", null: false
    t.string "provider", null: false
    t.string "status", null: false
    t.string "raw_status"
    t.boolean "completed", default: false, null: false
    t.string "chat_type"
    t.string "batch_protocol"
    t.jsonb "chat_ids", default: []
    t.jsonb "request_counts"
    t.jsonb "reported_cost"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["provider", "provider_batch_id"], name: "index_ruby_llm_batches_on_provider_and_provider_batch_id", unique: true
    t.index ["status"], name: "index_ruby_llm_batches_on_status"
  end

  create_table "ruby_llm_chat_files", force: :cascade do |t|
    t.string "chat_type", null: false
    t.bigint "chat_id", null: false
    t.string "owner_type"
    t.bigint "owner_id"
    t.string "path", null: false
    t.string "content_type"
    t.bigint "byte_size"
    t.string "digest"
    t.text "text"
    t.string "read_digest"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["chat_type", "chat_id", "path"], name: "index_ruby_llm_chat_files_on_chat_type_and_chat_id_and_path"
    t.index ["owner_type", "owner_id"], name: "index_ruby_llm_chat_files_on_owner_type_and_owner_id"
  end

  create_table "ruby_llm_mcp_credentials", force: :cascade do |t|
    t.string "owner_type"
    t.bigint "owner_id"
    t.string "key", null: false
    t.text "data"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["key"], name: "index_ruby_llm_mcp_credentials_on_key", unique: true
    t.index ["owner_type", "owner_id"], name: "index_ruby_llm_mcp_credentials_on_owner"
  end

  create_table "ruby_llm_models", force: :cascade do |t|
    t.string "model_id", null: false
    t.string "name", null: false
    t.string "provider", null: false
    t.string "family"
    t.datetime "model_created_at"
    t.integer "context_window"
    t.integer "max_output_tokens"
    t.date "knowledge_cutoff"
    t.jsonb "modalities", default: {}
    t.jsonb "capabilities", default: []
    t.jsonb "pricing", default: {}
    t.jsonb "metadata", default: {}
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "unlisted_at"
    t.index ["capabilities"], name: "index_ruby_llm_models_on_capabilities", using: :gin
    t.index ["family"], name: "index_ruby_llm_models_on_family"
    t.index ["modalities"], name: "index_ruby_llm_models_on_modalities", using: :gin
    t.index ["provider", "model_id"], name: "index_ruby_llm_models_on_provider_and_model_id", unique: true
    t.index ["provider"], name: "index_ruby_llm_models_on_provider"
  end

  create_table "ruby_llm_provider_files", force: :cascade do |t|
    t.string "blob_key", null: false
    t.string "provider", null: false
    t.string "account", null: false
    t.text "file_id", null: false
    t.datetime "expires_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["blob_key", "provider", "account"], name: "index_ruby_llm_provider_files_uniqueness", unique: true
  end

  create_table "ruby_llm_queued_messages", force: :cascade do |t|
    t.string "chat_type", null: false
    t.bigint "chat_id", null: false
    t.string "sender_type"
    t.bigint "sender_id"
    t.text "content"
    t.boolean "steer", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["chat_type", "chat_id"], name: "index_ruby_llm_queued_messages_on_chat_type_and_chat_id"
    t.index ["sender_type", "sender_id"], name: "index_ruby_llm_queued_messages_on_sender_type_and_sender_id"
  end

  create_table "ruby_llm_tool_calls", force: :cascade do |t|
    t.string "tool_call_id", null: false
    t.string "name", null: false
    t.jsonb "arguments", default: {}
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "message_id", null: false
    t.text "thought_signature"
    t.string "message_type", null: false
    t.string "result_type"
    t.bigint "result_id"
    t.string "approval"
    t.boolean "remote", default: false, null: false
    t.jsonb "mcp_state"
    t.jsonb "mcp_result"
    t.string "provider_call_id"
    t.string "namespace"
    t.datetime "claimed_until"
    t.index ["message_type", "message_id"], name: "index_ruby_llm_tool_calls_on_message_type_and_message_id"
    t.index ["name"], name: "index_ruby_llm_tool_calls_on_name"
    t.index ["result_type", "result_id"], name: "index_ruby_llm_tool_calls_on_result_type_and_result_id"
    t.index ["tool_call_id"], name: "index_ruby_llm_tool_calls_on_tool_call_id", unique: true
  end

  create_table "ruby_llm_usages", force: :cascade do |t|
    t.string "chat_type"
    t.bigint "chat_id"
    t.string "message_type"
    t.bigint "message_id"
    t.string "operation", null: false
    t.string "provider", null: false
    t.string "model", null: false
    t.string "status", null: false
    t.integer "input_tokens"
    t.integer "output_tokens"
    t.integer "cache_read_tokens"
    t.integer "cache_write_tokens"
    t.integer "thinking_tokens"
    t.decimal "input_cost", precision: 16, scale: 10
    t.decimal "output_cost", precision: 16, scale: 10
    t.decimal "cache_read_cost", precision: 16, scale: 10
    t.decimal "cache_write_cost", precision: 16, scale: 10
    t.decimal "thinking_cost", precision: 16, scale: 10
    t.decimal "total_cost", precision: 16, scale: 10
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.jsonb "server_tool_use"
    t.string "owner_type"
    t.bigint "owner_id"
    t.string "workflow_id"
    t.string "workflow_name"
    t.string "workflow_step_id"
    t.string "workflow_step_name"
    t.integer "characters"
    t.decimal "audio_seconds", precision: 16, scale: 6
    t.integer "search_units"
    t.decimal "characters_cost", precision: 16, scale: 10
    t.decimal "audio_seconds_cost", precision: 16, scale: 10
    t.decimal "search_units_cost", precision: 16, scale: 10
    t.index ["chat_type", "chat_id"], name: "index_ruby_llm_usages_on_chat_type_and_chat_id"
    t.index ["message_type", "message_id"], name: "index_ruby_llm_usages_on_message_type_and_message_id"
    t.index ["owner_type", "owner_id"], name: "index_ruby_llm_usages_on_owner"
    t.index ["status"], name: "index_ruby_llm_usages_on_status"
    t.index ["workflow_id"], name: "index_ruby_llm_usages_on_workflow_id"
    t.check_constraint "operation::text = ANY (ARRAY['chat'::text, 'embedding'::text, 'moderation'::text, 'image'::text, 'speech'::text, 'transcription'::text, 'ocr'::text, 'rerank'::text, 'judgment'::text, 'video'::text, 'research'::text, 'code_execution'::text])"
    t.check_constraint "status::text = ANY (ARRAY['pending'::character varying, 'succeeded'::character varying, 'failed'::character varying, 'cancelled'::character varying]::text[])"
  end

  create_table "ruby_llm_v2_backfills", id: false, force: :cascade do |t|
    t.string "task", null: false
    t.bigint "last_id"
    t.boolean "completed", default: false, null: false
    t.index ["task"], name: "index_ruby_llm_v2_backfills_on_task", unique: true
  end

  create_table "sessions", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "ip_address"
    t.string "user_agent"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_sessions_on_user_id"
  end

  create_table "solid_queue_blocked_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.string "queue_name", null: false
    t.integer "priority", default: 0, null: false
    t.string "concurrency_key", null: false
    t.datetime "expires_at", null: false
    t.datetime "created_at", null: false
    t.index ["concurrency_key", "priority", "job_id"], name: "index_solid_queue_blocked_executions_for_release"
    t.index ["expires_at", "concurrency_key"], name: "index_solid_queue_blocked_executions_for_maintenance"
    t.index ["job_id"], name: "index_solid_queue_blocked_executions_on_job_id", unique: true
  end

  create_table "solid_queue_claimed_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.bigint "process_id"
    t.datetime "created_at", null: false
    t.index ["job_id"], name: "index_solid_queue_claimed_executions_on_job_id", unique: true
    t.index ["process_id", "job_id"], name: "index_solid_queue_claimed_executions_on_process_id_and_job_id"
  end

  create_table "solid_queue_failed_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.text "error"
    t.datetime "created_at", null: false
    t.index ["job_id"], name: "index_solid_queue_failed_executions_on_job_id", unique: true
  end

  create_table "solid_queue_jobs", force: :cascade do |t|
    t.string "queue_name", null: false
    t.string "class_name", null: false
    t.text "arguments"
    t.integer "priority", default: 0, null: false
    t.string "active_job_id"
    t.datetime "scheduled_at"
    t.datetime "finished_at"
    t.string "concurrency_key"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["active_job_id"], name: "index_solid_queue_jobs_on_active_job_id"
    t.index ["class_name"], name: "index_solid_queue_jobs_on_class_name"
    t.index ["finished_at"], name: "index_solid_queue_jobs_on_finished_at"
    t.index ["queue_name", "finished_at"], name: "index_solid_queue_jobs_for_filtering"
    t.index ["scheduled_at", "finished_at"], name: "index_solid_queue_jobs_for_alerting"
  end

  create_table "solid_queue_pauses", force: :cascade do |t|
    t.string "queue_name", null: false
    t.datetime "created_at", null: false
    t.index ["queue_name"], name: "index_solid_queue_pauses_on_queue_name", unique: true
  end

  create_table "solid_queue_processes", force: :cascade do |t|
    t.string "kind", null: false
    t.datetime "last_heartbeat_at", null: false
    t.bigint "supervisor_id"
    t.integer "pid", null: false
    t.string "hostname"
    t.text "metadata"
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.index ["last_heartbeat_at"], name: "index_solid_queue_processes_on_last_heartbeat_at"
    t.index ["name", "supervisor_id"], name: "index_solid_queue_processes_on_name_and_supervisor_id", unique: true
    t.index ["supervisor_id"], name: "index_solid_queue_processes_on_supervisor_id"
  end

  create_table "solid_queue_ready_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.string "queue_name", null: false
    t.integer "priority", default: 0, null: false
    t.datetime "created_at", null: false
    t.index ["job_id"], name: "index_solid_queue_ready_executions_on_job_id", unique: true
    t.index ["priority", "job_id"], name: "index_solid_queue_poll_all"
    t.index ["queue_name", "priority", "job_id"], name: "index_solid_queue_poll_by_queue"
  end

  create_table "solid_queue_recurring_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.string "task_key", null: false
    t.datetime "run_at", null: false
    t.datetime "created_at", null: false
    t.index ["job_id"], name: "index_solid_queue_recurring_executions_on_job_id", unique: true
    t.index ["task_key", "run_at"], name: "index_solid_queue_recurring_executions_on_task_key_and_run_at", unique: true
  end

  create_table "solid_queue_recurring_tasks", force: :cascade do |t|
    t.string "key", null: false
    t.string "schedule", null: false
    t.string "command", limit: 2048
    t.string "class_name"
    t.text "arguments"
    t.string "queue_name"
    t.integer "priority", default: 0
    t.boolean "static", default: true, null: false
    t.text "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["key"], name: "index_solid_queue_recurring_tasks_on_key", unique: true
    t.index ["static"], name: "index_solid_queue_recurring_tasks_on_static"
  end

  create_table "solid_queue_scheduled_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.string "queue_name", null: false
    t.integer "priority", default: 0, null: false
    t.datetime "scheduled_at", null: false
    t.datetime "created_at", null: false
    t.index ["job_id"], name: "index_solid_queue_scheduled_executions_on_job_id", unique: true
    t.index ["scheduled_at", "priority", "job_id"], name: "index_solid_queue_dispatch_all"
  end

  create_table "solid_queue_semaphores", force: :cascade do |t|
    t.string "key", null: false
    t.integer "value", default: 1, null: false
    t.datetime "expires_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["expires_at"], name: "index_solid_queue_semaphores_on_expires_at"
    t.index ["key", "value"], name: "index_solid_queue_semaphores_on_key_and_value"
    t.index ["key"], name: "index_solid_queue_semaphores_on_key", unique: true
  end

  create_table "texts", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.text "data"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "keywords"
    t.string "title"
    t.string "url"
    t.integer "index_status", default: 0, null: false
    t.datetime "indexed_at"
    t.index ["account_id"], name: "index_texts_on_account_id"
  end

  create_table "token_usages", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "chat_id"
    t.string "source_type"
    t.bigint "source_id"
    t.string "kind", null: false
    t.string "model_id"
    t.integer "input_tokens", default: 0, null: false
    t.integer "output_tokens", default: 0, null: false
    t.integer "cached_tokens", default: 0
    t.integer "cache_creation_tokens", default: 0
    t.integer "thinking_tokens", default: 0
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "created_at"], name: "index_token_usages_on_account_id_and_created_at"
    t.index ["account_id", "kind"], name: "index_token_usages_on_account_id_and_kind"
    t.index ["account_id", "model_id"], name: "index_token_usages_on_account_id_and_model_id"
    t.index ["account_id"], name: "index_token_usages_on_account_id"
    t.index ["chat_id"], name: "index_token_usages_on_chat_id"
    t.index ["source_type", "source_id"], name: "index_token_usages_on_source_type_and_source_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "email", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "admin", default: false
    t.string "password_digest"
    t.index "lower((email)::text)", name: "index_users_on_lowercase_email", unique: true
  end

  create_table "websites", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.string "url"
    t.text "data"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "keywords"
    t.string "title"
    t.integer "index_status", default: 0, null: false
    t.datetime "indexed_at"
    t.index ["account_id", "url"], name: "index_websites_on_account_id_and_url", unique: true
    t.index ["account_id"], name: "index_websites_on_account_id"
  end

  add_foreign_key "account_users", "accounts"
  add_foreign_key "account_users", "users"
  add_foreign_key "accounts", "users", column: "owner_id"
  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "agent_skill_executions", "accounts"
  add_foreign_key "agent_skill_executions", "agent_skills"
  add_foreign_key "agent_skill_executions", "chats"
  add_foreign_key "agent_skill_executions", "messages"
  add_foreign_key "agent_skills", "accounts"
  add_foreign_key "api_tokens", "accounts"
  add_foreign_key "api_tokens", "users"
  add_foreign_key "chat_mcp_sessions", "chats"
  add_foreign_key "chat_mcp_sessions", "mcp_servers"
  add_foreign_key "chats", "accounts"
  add_foreign_key "chats", "chats"
  add_foreign_key "chats", "ruby_llm_models"
  add_foreign_key "chats", "users"
  add_foreign_key "chunks", "accounts"
  add_foreign_key "credentials", "users"
  add_foreign_key "documents", "accounts"
  add_foreign_key "documents", "authors"
  add_foreign_key "mcp_authorizations", "account_users"
  add_foreign_key "mcp_authorizations", "accounts"
  add_foreign_key "mcp_authorizations", "mcp_servers"
  add_foreign_key "mcp_authorizations", "users"
  add_foreign_key "mcp_servers", "accounts"
  add_foreign_key "messages", "chats"
  add_foreign_key "messages", "ruby_llm_models", column: "model_id"
  add_foreign_key "messages", "ruby_llm_tool_calls", column: "tool_call_id", on_delete: :nullify
  add_foreign_key "prompts", "accounts"
  add_foreign_key "prompts", "users"
  add_foreign_key "qnas", "accounts"
  add_foreign_key "sessions", "users"
  add_foreign_key "solid_queue_blocked_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_claimed_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_failed_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_ready_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_recurring_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_scheduled_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "texts", "accounts"
  add_foreign_key "token_usages", "accounts"
  add_foreign_key "token_usages", "chats"
  add_foreign_key "websites", "accounts"
end
