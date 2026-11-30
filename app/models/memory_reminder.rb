class MemoryReminder < ApplicationRecord
  belongs_to :memory

  scope :due, -> { where(sent_at: nil).where("remind_at <= ?", Time.current).order(:remind_at) }
  scope :pending, -> { where(sent_at: nil) }

  def sent?
    sent_at.present?
  end

  def overdue?
    sent_at.nil? && remind_at < Time.current - 5.minutes
  end
end
