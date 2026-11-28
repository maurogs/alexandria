class Query < ApplicationRecord
  belongs_to :user

  validates :question, presence: true

  scope :recent_page, -> { order(created_at: :desc).limit(8) }
end
