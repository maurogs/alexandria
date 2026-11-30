class AddMemoryToMediaItems < ActiveRecord::Migration[8.1]
  def change
    add_reference :media_items, :memory, null: true, foreign_key: true, index: true
  end
end
