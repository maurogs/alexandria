class CreateMediaItems < ActiveRecord::Migration[8.1]
  def change
    create_table :media_items do |t|
      t.references :user, null: false, foreign_key: true
      t.string :kind, null: false, default: "document"
      t.string :title
      t.string :filename
      t.string :content_type
      t.bigint :byte_size, null: false, default: 0
      t.binary :file_data, null: false
      t.text :caption
      t.string :source, null: false, default: "telegram"
      t.string :telegram_file_id
      t.string :category
      t.text :summary
      t.jsonb :key_points, null: false, default: []
      t.jsonb :tags, null: false, default: []
      t.string :ai_status, null: false, default: "pending"
      t.text :ai_error
      t.datetime :ai_processed_at
      t.jsonb :metadata, null: false, default: {}
      t.timestamps
    end

    add_index :media_items, [ :user_id, :created_at ]
    add_index :media_items, [ :user_id, :kind ]
    add_index :media_items, [ :user_id, :ai_status ]
  end
end
