class LeavePolicy < ApplicationRecord
  include BelongsToTenant
  include Auditable

  ACCRUAL_TYPES = %w[annual monthly quarterly].freeze
  PRORATION_BASES = %w[calendar_days working_days 15th_cutoff].freeze
  APPLICABLE_TO_OPTIONS = %w[all grade department designation location].freeze

  belongs_to :leave_type

  validates :name, presence: true, length: { maximum: 255 }
  validates :effective_from, presence: true
  validates :accrual_type, presence: true, inclusion: { in: ACCRUAL_TYPES }
  validates :annual_quota, presence: true, numericality: { greater_than_or_equal_to: 0 }
  validates :applicable_to, presence: true, inclusion: { in: APPLICABLE_TO_OPTIONS }

  scope :active, -> { where(is_active: true) }
  scope :effective_on, ->(date) { where("effective_from <= ? AND (effective_to IS NULL OR effective_to >= ?)", date, date) }

  def applicable_to_employee?(employee)
    return true if applicable_to == "all"

    case applicable_to
    when "grade" then applicable_ids.include?(employee.grade_id)
    when "department" then applicable_ids.include?(employee.department_id)
    when "designation" then applicable_ids.include?(employee.designation_id)
    when "location" then applicable_ids.include?(employee.location_id)
    else false
    end
  end
end
