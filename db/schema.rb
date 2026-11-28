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

ActiveRecord::Schema[8.1].define(version: 2026_11_28_204500) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"
  enable_extension "pg_trgm"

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

  add_foreign_key "links", "users"
  add_foreign_key "queries", "users"
  add_foreign_key "sessions", "users"
  add_foreign_key "taggings", "links"
  add_foreign_key "taggings", "tags"
  add_foreign_key "tags", "users"
end
