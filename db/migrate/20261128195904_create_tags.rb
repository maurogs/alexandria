class CreateTags < ActiveRecord::Migration[8.1]
  def change
    create_table :tags do |t|
      t.references :user, null: false, foreign_key: true
      t.string :name, null: false
      t.string :slug, null: false
      t.string :color, null: false, default: "#B45309"
      t.integer :links_count, null: false, default: 0
      t.timestamps
    end
    add_index :tags, [ :user_id, :slug ], unique: true
  end
end
