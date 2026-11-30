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

ActiveRecord::Schema[8.1].define(version: 2026_12_01_120300) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"
  enable_extension "pg_trgm"
  enable_extension "unaccent"

  create_table "guides", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "title"
    t.string "filename"
    t.string "content_type", default: "text/html", null: false
    t.bigint "byte_size", default: 0, null: false
    t.binary "file_data", null: false
    t.text "summary"
    t.text "text_content"
    t.jsonb "tags", default: [], null: false
    t.string "ai_status", default: "pending", null: false
    t.text "ai_error"
    t.datetime "ai_processed_at"
    t.jsonb "metadata", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "ai_status"], name: "index_guides_on_user_id_and_ai_status"
    t.index ["user_id", "created_at"], name: "index_guides_on_user_id_and_created_at"
    t.index ["user_id"], name: "index_guides_on_user_id"
  end

  create_table "links", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.text "url", null: false
    t.text "canonical_url", null: false
    t.string "title"
    t.text "description"
    t.text "summary"
    t.text "notes"
    t.text "content"
    t.string "site_name"
    t.string "author"
    t.string "domain"
    t.string "content_type", default: "article", null: false
    t.string "category"
    t.string "language"
    t.string "difficulty"
    t.string "sentiment"
    t.integer "reading_time"
    t.integer "word_count"
    t.text "image_url"
    t.text "favicon_url"
    t.datetime "published_at"
    t.string "status", default: "unread", null: false
    t.boolean "favorite", default: false, null: false
    t.datetime "read_at"
    t.string "ai_status", default: "pending", null: false
    t.text "ai_error"
    t.datetime "ai_processed_at"
    t.jsonb "metadata", default: {}, null: false
    t.jsonb "key_points", default: [], null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["category"], name: "index_links_on_category"
    t.index ["content_type"], name: "index_links_on_content_type"
    t.index ["description"], name: "index_links_on_description", opclass: :gin_trgm_ops, using: :gin
    t.index ["title"], name: "index_links_on_title", opclass: :gin_trgm_ops, using: :gin
    t.index ["user_id", "canonical_url"], name: "index_links_on_user_id_and_canonical_url", unique: true
    t.index ["user_id", "created_at"], name: "index_links_on_user_id_and_created_at"
    t.index ["user_id", "favorite"], name: "index_links_on_user_id_and_favorite"
    t.index ["user_id", "status"], name: "index_links_on_user_id_and_status"
    t.index ["user_id"], name: "index_links_on_user_id"
  end

  create_table "media_items", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "kind", default: "document", null: false
    t.string "title"
    t.string "filename"
    t.string "content_type"
    t.bigint "byte_size", default: 0, null: false
    t.binary "file_data", null: false
    t.text "caption"
    t.string "source", default: "telegram", null: false
    t.string "telegram_file_id"
    t.string "category"
    t.text "summary"
    t.jsonb "key_points", default: [], null: false
    t.jsonb "tags", default: [], null: false
    t.string "ai_status", default: "pending", null: false
    t.text "ai_error"
    t.datetime "ai_processed_at"
    t.jsonb "metadata", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.text "transcript"
    t.bigint "memory_id"
    t.index ["memory_id"], name: "index_media_items_on_memory_id"
    t.index ["user_id", "ai_status"], name: "index_media_items_on_user_id_and_ai_status"
    t.index ["user_id", "created_at"], name: "index_media_items_on_user_id_and_created_at"
    t.index ["user_id", "kind"], name: "index_media_items_on_user_id_and_kind"
    t.index ["user_id"], name: "index_media_items_on_user_id"
  end

  create_table "memories", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "kind", default: "note", null: false
    t.string "status", default: "active", null: false
    t.string "title"
    t.text "body"
    t.datetime "event_at"
    t.datetime "next_occurrence_at"
    t.boolean "all_day", default: false, null: false
    t.string "recurrence", default: "none", null: false
    t.string "location_name"
    t.string "address"
    t.decimal "latitude", precision: 10, scale: 6
    t.decimal "longitude", precision: 10, scale: 6
    t.string "secret_label"
    t.string "secret_username"
    t.text "secret"
    t.jsonb "tags", default: [], null: false
    t.jsonb "metadata", default: {}, null: false
    t.string "source", default: "web", null: false
    t.string "ai_status", default: "pending", null: false
    t.text "ai_error"
    t.datetime "ai_processed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "event_at"], name: "index_memories_on_user_id_and_event_at"
    t.index ["user_id", "kind"], name: "index_memories_on_user_id_and_kind"
    t.index ["user_id", "next_occurrence_at"], name: "index_memories_on_user_id_and_next_occurrence_at"
    t.index ["user_id", "status"], name: "index_memories_on_user_id_and_status"
    t.index ["user_id"], name: "index_memories_on_user_id"
  end

  create_table "memory_reminders", force: :cascade do |t|
    t.bigint "memory_id", null: false
    t.datetime "remind_at", null: false
    t.datetime "sent_at"
    t.string "channel", default: "telegram", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["memory_id"], name: "index_memory_reminders_on_memory_id"
    t.index ["remind_at", "sent_at"], name: "index_memory_reminders_on_remind_at_and_sent_at"
  end

  create_table "queries", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.text "question", null: false
    t.text "answer"
    t.jsonb "link_ids", default: [], null: false
    t.integer "tokens_used"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "created_at"], name: "index_queries_on_user_id_and_created_at"
    t.index ["user_id"], name: "index_queries_on_user_id"
  end

  create_table "sessions", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "ip_address"
    t.string "user_agent"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_sessions_on_user_id"
  end

  create_table "solid_cable_messages", force: :cascade do |t|
    t.binary "channel", null: false
    t.binary "payload", null: false
    t.datetime "created_at", null: false
    t.bigint "channel_hash", null: false
    t.index ["channel_hash"], name: "index_solid_cable_messages_on_channel_hash"
    t.index ["created_at"], name: "index_solid_cable_messages_on_created_at"
  end

  create_table "solid_cache_entries", force: :cascade do |t|
    t.binary "key", null: false
    t.binary "value", null: false
    t.datetime "created_at", null: false
    t.bigint "key_hash", null: false
    t.integer "byte_size", null: false
    t.index ["byte_size"], name: "index_solid_cache_entries_on_byte_size"
    t.index ["key_hash", "byte_size"], name: "index_solid_cache_entries_on_key_hash_and_byte_size"
    t.index ["key_hash"], name: "index_solid_cache_entries_on_key_hash", unique: true
  end

  create_table "solid_queue_batch_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.bigint "batch_id", null: false
    t.datetime "created_at", null: false
    t.index ["batch_id"], name: "index_solid_queue_batch_executions_on_batch_id"
    t.index ["job_id"], name: "index_solid_queue_batch_executions_on_job_id", unique: true
  end

  create_table "solid_queue_batches", force: :cascade do |t|
    t.string "active_job_batch_id"
    t.string "description"
    t.text "on_finish"
    t.text "on_success"
    t.text "on_failure"
    t.text "metadata"
    t.integer "total_jobs", default: 0, null: false
    t.integer "completed_jobs", default: 0, null: false
    t.integer "failed_jobs", default: 0, null: false
    t.datetime "enqueued_at"
    t.datetime "finished_at"
    t.datetime "failed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["active_job_batch_id"], name: "index_solid_queue_batches_on_active_job_batch_id", unique: true
    t.index ["finished_at"], name: "index_solid_queue_batches_on_finished_at"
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
    t.bigint "batch_id"
    t.index ["active_job_id"], name: "index_solid_queue_jobs_on_active_job_id"
    t.index ["batch_id"], name: "index_solid_queue_jobs_on_batch_id"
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

  create_table "taggings", force: :cascade do |t|
    t.bigint "link_id", null: false
    t.bigint "tag_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["link_id", "tag_id"], name: "index_taggings_on_link_id_and_tag_id", unique: true
    t.index ["link_id"], name: "index_taggings_on_link_id"
    t.index ["tag_id"], name: "index_taggings_on_tag_id"
  end

  create_table "tags", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "name", null: false
    t.string "slug", null: false
    t.string "color", default: "#B45309", null: false
    t.integer "links_count", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "slug"], name: "index_tags_on_user_id_and_slug", unique: true
    t.index ["user_id"], name: "index_tags_on_user_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "email_address", null: false
    t.string "password_digest", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "name"
    t.string "deepseek_api_key"
    t.string "deepseek_model", default: "deepseek-chat", null: false
    t.string "telegram_bot_token"
    t.string "telegram_chat_id"
    t.bigint "telegram_offset", default: 0, null: false
    t.string "api_token"
    t.string "telegram_pairing_code", null: false
    t.index ["api_token"], name: "index_users_on_api_token", unique: true
    t.index ["email_address"], name: "index_users_on_email_address", unique: true
    t.index ["telegram_pairing_code"], name: "index_users_on_telegram_pairing_code", unique: true
  end

  add_foreign_key "guides", "users"
  add_foreign_key "links", "users"
  add_foreign_key "media_items", "memories"
  add_foreign_key "media_items", "users"
  add_foreign_key "memories", "users"
  add_foreign_key "memory_reminders", "memories"
  add_foreign_key "queries", "users"
  add_foreign_key "sessions", "users"
  add_foreign_key "solid_queue_batch_executions", "solid_queue_batches", column: "batch_id", on_delete: :cascade
  add_foreign_key "solid_queue_batch_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_blocked_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_claimed_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_failed_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_ready_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_recurring_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_scheduled_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "taggings", "links"
  add_foreign_key "taggings", "tags"
  add_foreign_key "tags", "users"
end
