class Tagging < ApplicationRecord
  belongs_to :link, touch: true
  belongs_to :tag, counter_cache: :links_count, touch: true
end
