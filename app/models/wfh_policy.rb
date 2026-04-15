class WfhPolicy < ApplicationRecord
  include BelongsToTenant

  APPLICABLE_TO_OPTIONS = %w[all department designation grade location].freeze

  validates :name, presence: true, uniqueness: { scope: :tenant_id }
  validates :effective_from, presence: true
  validates :applicable_to, presence: true, inclusion: { in: APPLICABLE_TO_OPTIONS }
  validates :max_wfh_per_month, numericality: { greater_than_or_equal_to: 0 }
  validates :min_days_advance, numericality: { greater_than_or_equal_to: 0 }
  validates :priority, numericality: { greater_than_or_equal_to: 0 }

  has_many :wfh_requests, dependent: :nullify

  scope :active, -> { where(is_active: true) }
  scope :effective_on, ->(date) {
    where("effective_from <= ? AND (effective_to IS NULL OR effective_to >= ?)", date, date)
  }

  # ── Targeting — same pattern as LeavePolicy ──────────────
  def applicable_to_employee?(employee)
    return true if applicable_to == "all"

    case applicable_to
    when "department"  then applicable_ids.include?(employee.department_id)
    when "designation" then applicable_ids.include?(employee.designation_id)
    when "grade"       then applicable_ids.include?(employee.grade_id)
    when "location"    then applicable_ids.include?(employee.location_id)
    else false
    end
  end

  # ── Day-of-week restriction ──────────────────────────────
  def allows_day?(date)
    return true if allowed_days.blank?

    allowed_days.include?(date.strftime("%A").downcase)
  end

  # ── Resolve the best matching policy for an employee ─────
  def self.resolve_for(employee:, date: Date.current)
    active
      .effective_on(date)
      .order(priority: :desc, created_at: :desc)
      .find { |policy| policy.applicable_to_employee?(employee) }
  end
end
