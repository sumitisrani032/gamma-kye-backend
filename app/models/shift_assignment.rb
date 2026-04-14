class ShiftAssignment < ApplicationRecord
  include BelongsToTenant

  belongs_to :employee
  belongs_to :shift
  belongs_to :assigned_by, class_name: "User", optional: true

  validates :effective_from, presence: true
  validate :no_overlapping_assignment

  scope :active_on, ->(date) {
    where("effective_from <= ? AND (effective_to IS NULL OR effective_to >= ?)", date, date)
  }
  scope :current, -> { active_on(Date.current) }

  private

  def no_overlapping_assignment
    return unless employee_id && effective_from

    scope = ShiftAssignment.where(employee_id: employee_id, tenant_id: tenant_id)
    scope = scope.where.not(id: id) if persisted?
    scope = scope.where("effective_from <= ? AND (effective_to IS NULL OR effective_to >= ?)",
                         effective_to || Date.new(9999, 12, 31), effective_from)

    errors.add(:base, "Overlapping shift assignment exists") if scope.exists?
  end
end
