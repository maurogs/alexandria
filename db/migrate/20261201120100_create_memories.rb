class CreateMemories < ActiveRecord::Migration[8.1]
  def change
    create_table :memories do |t|
      t.references :user, null: false, foreign_key: true
      t.string :kind, null: false, default: "note"
      t.string :status, null: false, default: "active"
      t.string :title
      t.text :body
      t.datetime :event_at
      t.datetime :next_occurrence_at
      t.boolean :all_day, null: false, default: false
      t.string :recurrence, null: false, default: "none"
      t.string :location_name
      t.string :address
      t.decimal :latitude, precision: 10, scale: 6
      t.decimal :longitude, precision: 10, scale: 6
      t.string :secret_label
      t.string :secret_username
      t.text :secret
      t.jsonb :tags, null: false, default: []
      t.jsonb :metadata, null: false, default: {}
      t.string :source, null: false, default: "web"
      t.string :ai_status, null: false, default: "pending"
      t.text :ai_error
      t.datetime :ai_processed_at
      t.timestamps
    end

    add_index :memories, [ :user_id, :kind ]
    add_index :memories, [ :user_id, :status ]
    add_index :memories, [ :user_id, :event_at ]
    add_index :memories, [ :user_id, :next_occurrence_at ]
  end
end
