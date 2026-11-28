class AddProfileAndSettingsToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :name, :string
    add_column :users, :deepseek_api_key, :string
    add_column :users, :deepseek_model, :string, default: "deepseek-chat", null: false
    add_column :users, :telegram_bot_token, :string
    add_column :users, :telegram_chat_id, :string
    add_column :users, :telegram_offset, :bigint, default: 0, null: false
    add_column :users, :api_token, :string
    add_index :users, :api_token, unique: true
  end
end
