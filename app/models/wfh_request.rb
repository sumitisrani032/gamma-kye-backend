class WfhRequest < ApplicationRecord
  include BelongsToTenant

  STATUSES = %w[pending approved rejected cancelled].freeze

  belongs_to :employee
  belongs_to :wfh_policy, optional: true
  belongs_to :workflow_instance, optional: true

  validates :date, presence: true, uniqueness: { scope: [ :tenant_id, :employee_id ] }
  validates :status, presence: true, inclusion: { in: STATUSES }

  scope :active, -> { where(status: %w[pending approved]) }
  scope :approved, -> { where(status: "approved") }
  scope :pending, -> { where(status: "pending") }
  scope :for_employee, ->(eid) { where(employee_id: eid) }
  scope :for_month, ->(year, month) { where(date: Date.new(year, month, 1)..Date.new(year, month, -1)) }
  scope :for_date_range, ->(start_date, end_date) { where(date: start_date..end_date) }
end
