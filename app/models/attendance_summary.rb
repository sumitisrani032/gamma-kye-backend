class AttendanceSummary < ApplicationRecord
  include BelongsToTenant

  belongs_to :employee

  validates :year, presence: true
  validates :month, presence: true, inclusion: { in: 1..12 }
  validates :employee_id, uniqueness: { scope: [ :tenant_id, :year, :month ] }

  scope :for_month, ->(year, month) { where(year: year, month: month) }
end
