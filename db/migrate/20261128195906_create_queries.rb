class CreateQueries < ActiveRecord::Migration[8.1]
  def change
    create_table :queries do |t|
      t.references :user, null: false, foreign_key: true
      t.text :question, null: false
      t.text :answer
      t.jsonb :link_ids, null: false, default: []
      t.integer :tokens_used
      t.timestamps
    end
    add_index :queries, [ :user_id, :created_at ]
  end
end
