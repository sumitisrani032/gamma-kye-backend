class LeaveRequest < ApplicationRecord
  include BelongsToTenant
  include Auditable

  STATUSES = %w[pending approved rejected cancelled withdrawn].freeze
  HALF_DAY_OPTIONS = %w[first_half second_half].freeze

  belongs_to :employee
  belongs_to :leave_type
  belongs_to :workflow_instance, optional: true
  belongs_to :approved_by, class_name: "User", optional: true

  validates :start_date, presence: true
  validates :end_date, presence: true
  validates :number_of_days, presence: true, numericality: { greater_than: 0 }
  validates :status, presence: true, inclusion: { in: STATUSES }
  validates :start_half, inclusion: { in: HALF_DAY_OPTIONS }, allow_nil: true
  validates :end_half, inclusion: { in: HALF_DAY_OPTIONS }, allow_nil: true
  validate :end_date_after_start_date
  validate :no_overlapping_active_request, on: :create

  scope :pending, -> { where(status: "pending") }
  scope :approved, -> { where(status: "approved") }
  scope :active, -> { where(status: %w[pending approved]) }
  scope :in_range, ->(from, to) { where("start_date <= ? AND end_date >= ?", to, from) }
  scope :for_employee, ->(emp_id) { where(employee_id: emp_id) }

  private

  def no_overlapping_active_request
    return unless employee_id && start_date && end_date

    overlapping = LeaveRequest.active
                              .for_employee(employee_id)
                              .in_range(start_date, end_date)
                              .where.not(id: id)

    errors.add(:base, "Overlapping leave request already exists for these dates") if overlapping.exists?
  end

  def end_date_after_start_date
    return unless start_date && end_date
    errors.add(:end_date, "must be on or after start date") if end_date < start_date
  end
end
