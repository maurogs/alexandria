class AddTranscriptToMediaItems < ActiveRecord::Migration[8.1]
  def change
    add_column :media_items, :transcript, :text
  end
end
