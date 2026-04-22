class Comment < ApplicationRecord
  NAME_MAX = 60
  BODY_MAX = 2000
  URL_PATTERN = %r{\b(?:https?://|www\.)\S+}i

  belongs_to :post, counter_cache: true

  validates :name, presence: true, length: { maximum: NAME_MAX }
  validates :body, presence: true, length: { maximum: BODY_MAX }
  validate :body_must_not_contain_urls

  scope :newest_first, -> { order(created_at: :desc) }
  scope :oldest_first, -> { order(created_at: :asc) }

  private
    def body_must_not_contain_urls
      return if body.blank?
      if URL_PATTERN.match?(body)
        errors.add(:body, "nggak bisa berisi link ya.")
      end
    end
end
