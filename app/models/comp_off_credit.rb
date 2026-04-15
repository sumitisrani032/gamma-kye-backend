class CompOffCredit < ApplicationRecord
  include BelongsToTenant

  belongs_to :employee
  belongs_to :approved_by, class_name: "User", optional: true

  validates :earned_date, presence: true
  validates :days_credited, presence: true, numericality: { greater_than: 0 }
  validates :reason, presence: true
  validates :status, presence: true, inclusion: { in: %w[active used expired cancelled] }

  scope :active, -> { where(status: "active") }
  scope :not_expired, -> { where("expires_at IS NULL OR expires_at >= ?", Date.current) }
  scope :available, -> { active.not_expired.where("days_credited > days_used") }

  def available_days
    days_credited - days_used
  end
end
