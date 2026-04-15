class OvertimeRecord < ApplicationRecord
  include BelongsToTenant

  belongs_to :employee
  belongs_to :overtime_rule
  belongs_to :approved_by, class_name: "User", optional: true

  validates :date, presence: true, uniqueness: { scope: [ :tenant_id, :employee_id ] }
  validates :overtime_hours, presence: true, numericality: { greater_than: 0 }
  validates :rate_multiplier, presence: true, numericality: { greater_than: 0 }
  validates :status, presence: true, inclusion: { in: %w[computed approved rejected] }

  scope :for_month, ->(year, month) { where(date: Date.new(year, month, 1)..Date.new(year, month, -1)) }
end
