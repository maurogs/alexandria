class Tag < ApplicationRecord
  PALETTE = %w[
    #B45309 #9A3412 #A16207 #4D7C0F #15803D #0F766E #0E7490 #1D4ED8
    #6D28D9 #BE185D #BE123C #7C2D12 #475569 #4338CA #047857
  ].freeze

  belongs_to :user
  has_many :taggings, dependent: :destroy
  has_many :links, through: :taggings

  validates :name, presence: true
  validates :slug, presence: true, uniqueness: { scope: :user_id }

  before_validation :assign_slug_and_color

  scope :popular, -> { order(links_count: :desc, name: :asc) }

  def self.find_or_create_for(user, name)
    slug = name.to_s.parameterize.presence || name.to_s.downcase.gsub(/\s+/, "-")
    tag = user.tags.find_by(slug: slug)
    tag || user.tags.create!(name: name.to_s.strip.downcase, slug: slug, color: color_for(name))
  rescue ActiveRecord::RecordNotUnique
    user.tags.find_by!(slug: slug)
  end

  def self.color_for(name)
    PALETTE[Zlib.crc32(name.to_s.downcase) % PALETTE.length]
  end

  private
    def assign_slug_and_color
      self.name = name.to_s.strip.downcase if name.present?
      self.slug = name.to_s.parameterize.presence || name.to_s.downcase.gsub(/[^a-z0-9]+/, "-") if name.present?
      self.color = self.class.color_for(name) if color.blank?
    end
end
