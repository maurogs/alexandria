class CreateMemoryReminders < ActiveRecord::Migration[8.1]
  def change
    create_table :memory_reminders do |t|
      t.references :memory, null: false, foreign_key: true
      t.datetime :remind_at, null: false
      t.datetime :sent_at
      t.string :channel, null: false, default: "telegram"
      t.timestamps
    end

    add_index :memory_reminders, [ :remind_at, :sent_at ]
  end
end
