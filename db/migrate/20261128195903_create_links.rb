class CreateLinks < ActiveRecord::Migration[8.1]
  def change
    enable_extension "pg_trgm"

    create_table :links do |t|
      t.references :user, null: false, foreign_key: true
      t.text :url, null: false
      t.text :canonical_url, null: false
      t.string :title
      t.text :description
      t.text :summary
      t.text :notes
      t.text :content
      t.string :site_name
      t.string :author
      t.string :domain
      t.string :content_type, null: false, default: "article"
      t.string :category
      t.string :language
      t.string :difficulty
      t.string :sentiment
      t.integer :reading_time
      t.integer :word_count
      t.text :image_url
      t.text :favicon_url
      t.datetime :published_at
      t.string :status, null: false, default: "unread"
      t.boolean :favorite, null: false, default: false
      t.datetime :read_at
      t.string :ai_status, null: false, default: "pending"
      t.text :ai_error
      t.datetime :ai_processed_at
      t.jsonb :metadata, null: false, default: {}
      t.jsonb :key_points, null: false, default: []
      t.timestamps
    end

    add_index :links, [ :user_id, :canonical_url ], unique: true
    add_index :links, [ :user_id, :status ]
    add_index :links, [ :user_id, :favorite ]
    add_index :links, [ :user_id, :created_at ]
    add_index :links, :category
    add_index :links, :content_type
    add_index :links, :title, opclass: :gin_trgm_ops, using: :gin
    add_index :links, :description, opclass: :gin_trgm_ops, using: :gin
  end
end
