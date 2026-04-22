class Post < ApplicationRecord
  CATEGORIES = %w[ cerita resep bahan budaya ].freeze

  has_rich_text :body
  has_one_attached :hero_image
  has_many :comments, dependent: :destroy

  enum :category, CATEGORIES.index_with(&:itself)

  validates :title, presence: true
  validates :category, presence: true, inclusion: { in: CATEGORIES }
  validates :slug, presence: true, uniqueness: true
  validate :body_must_be_present
  validate :hero_image_required_if_published

  before_validation :generate_slug, on: :create
  before_validation :ensure_unique_slug

  scope :published, -> { where.not(published_at: nil).order(published_at: :desc) }
  scope :drafts, -> { where(published_at: nil) }

  def to_param
    slug
  end

  def published?
    published_at.present?
  end

  def display_excerpt
    excerpt.presence || body.to_plain_text.truncate(160, separator: /\s/)
  end

  private
    def generate_slug
      return if slug.present?
      self.slug = title.to_s.parameterize
    end

    def ensure_unique_slug
      return if slug.blank?
      base = slug
      suffix = 2
      while Post.where.not(id: id).exists?(slug: slug)
        self.slug = "#{base}-#{suffix}"
        suffix += 1
      end
    end

    def body_must_be_present
      errors.add(:body, :blank) if body.blank?
    end

    def hero_image_required_if_published
      return unless published?
      errors.add(:hero_image, :blank) unless hero_image.attached?
    end
end
