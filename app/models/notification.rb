class Notification < ApplicationRecord
  include BelongsToTenant

  belongs_to :user

  TYPES = %w[workflow_action workflow_complete info warning system].freeze

  validates :title, presence: true, length: { maximum: 255 }
  validates :notification_type, presence: true, inclusion: { in: TYPES }

  scope :unread, -> { where(is_read: false) }
  scope :recent, -> { order(created_at: :desc) }

  def read?
    is_read
  end

  def mark_read!
    update!(is_read: true, read_at: Time.current) unless read?
  end
end
