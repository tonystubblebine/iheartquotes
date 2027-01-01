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

ActiveRecord::Schema[8.1].define(version: 2027_01_02_000002) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"
  enable_extension "vector"

  create_table "embedding_usages", force: :cascade do |t|
    t.date "day", null: false
    t.integer "count", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["day"], name: "index_embedding_usages_on_day", unique: true
  end

  create_table "hearts", force: :cascade do |t|
    t.bigint "quote_id", null: false
    t.string "session_id"
    t.string "ip_address"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["quote_id", "session_id"], name: "index_hearts_on_quote_id_and_session_id"
    t.index ["quote_id"], name: "index_hearts_on_quote_id"
  end

  create_table "quotes", force: :cascade do |t|
    t.string "slug", null: false
    t.text "body", null: false
    t.string "source"
    t.string "genre"
    t.string "author"
    t.string "submitter"
    t.integer "line_count", default: 0, null: false
    t.integer "character_count", default: 0, null: false
    t.integer "score", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.halfvec "embedding", limit: 256
    t.string "embedding_model"
    t.string "text_key"
    t.string "citation_title"
    t.string "citation_url"
    t.string "attribution_name"
    t.string "attribution_url"
    t.index "to_tsvector('simple'::regconfig, body)", name: "index_quotes_on_body_tsv", using: :gin
    t.index ["character_count"], name: "index_quotes_on_character_count"
    t.index ["line_count"], name: "index_quotes_on_line_count"
    t.index ["score", "id"], name: "index_quotes_on_score_and_id", order: { score: :desc }
    t.index ["slug"], name: "index_quotes_on_slug", unique: true
    t.index ["source"], name: "index_quotes_on_source"
    t.index ["text_key"], name: "index_quotes_on_text_key"
  end

  create_table "taggings", force: :cascade do |t|
    t.bigint "quote_id", null: false
    t.bigint "tag_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["quote_id", "tag_id"], name: "index_taggings_on_quote_id_and_tag_id", unique: true
    t.index ["quote_id"], name: "index_taggings_on_quote_id"
    t.index ["tag_id"], name: "index_taggings_on_tag_id"
  end

  create_table "tags", force: :cascade do |t|
    t.string "name", null: false
    t.string "raw_name"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_tags_on_name", unique: true
  end

  add_foreign_key "hearts", "quotes"
  add_foreign_key "taggings", "quotes"
  add_foreign_key "taggings", "tags"
end
