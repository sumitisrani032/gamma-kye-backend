class OvertimeRule < ApplicationRecord
  include BelongsToTenant
  include Auditable

  has_many :overtime_records, dependent: :restrict_with_error

  validates :name, presence: true, length: { maximum: 255 }, uniqueness: { scope: :tenant_id }
  validates :threshold_hours, presence: true, numericality: { greater_than: 0 }
  validates :rate_multiplier, presence: true, numericality: { greater_than: 0 }

  scope :active, -> { where(is_active: true) }
end
