class AddTelegramPairingCodeToUsers < ActiveRecord::Migration[8.1]
  def up
    add_column :users, :telegram_pairing_code, :string
    execute "UPDATE users SET telegram_pairing_code = upper(substr(md5(random()::text), 1, 6))"
    change_column_null :users, :telegram_pairing_code, false
    add_index :users, :telegram_pairing_code, unique: true
  end

  def down
    remove_column :users, :telegram_pairing_code
  end
end
