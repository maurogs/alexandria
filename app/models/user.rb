class User < ApplicationRecord
  has_secure_password
  has_many :sessions, dependent: :destroy
  has_many :links, dependent: :destroy
  has_many :tags, dependent: :destroy
  has_many :queries, dependent: :destroy
  has_many :media_items, dependent: :destroy
  has_many :memories, dependent: :destroy
  has_many :guides, dependent: :destroy

  normalizes :email_address, with: ->(e) { e.strip.downcase }
  normalizes :name, with: ->(name) { name.to_s.strip.presence }

  validates :email_address, presence: true, uniqueness: true
  validates :password, length: { minimum: 8 }, allow_nil: true

  before_create :generate_api_token
  before_create :generate_telegram_pairing_code

  def deepseek_configured?
    api_key.present?
  end

  def api_key
    deepseek_api_key.presence || ENV["DEEPSEEK_API_KEY"].presence
  end

  def telegram_configured?
    telegram_bot_token.present? && telegram_chat_id.present?
  end

  def first_name
    name.to_s.split.first.presence || email_address.to_s.split("@").first.to_s.titleize
  end

  def display_name
    name.presence || first_name
  end

  def regenerate_api_token!
    update!(api_token: SecureRandom.urlsafe_base64(24))
  end

  def regenerate_telegram_pairing_code!
    update!(telegram_pairing_code: SecureRandom.alphanumeric(6).upcase)
  end

  private
    def generate_api_token
      self.api_token ||= SecureRandom.urlsafe_base64(24)
    end

    def generate_telegram_pairing_code
      self.telegram_pairing_code ||= SecureRandom.alphanumeric(6).upcase
    end
end
