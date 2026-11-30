class CreateGuides < ActiveRecord::Migration[8.1]
  def change
    create_table :guides do |t|
      t.references :user, null: false, foreign_key: true
      t.string :title
      t.string :filename
      t.string :content_type, null: false, default: "text/html"
      t.bigint :byte_size, null: false, default: 0
      t.binary :file_data, null: false
      t.text :summary
      t.text :text_content
      t.jsonb :tags, null: false, default: []
      t.string :ai_status, null: false, default: "pending"
      t.text :ai_error
      t.datetime :ai_processed_at
      t.jsonb :metadata, null: false, default: {}
      t.timestamps
    end

    add_index :guides, [ :user_id, :created_at ]
    add_index :guides, [ :user_id, :ai_status ]
  end
end
