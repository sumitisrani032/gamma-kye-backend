class AttendanceRegularization < ApplicationRecord
  include BelongsToTenant

  STATUSES = %w[pending approved rejected cancelled].freeze

  belongs_to :employee
  belongs_to :attendance_record
  belongs_to :workflow_instance, optional: true
  belongs_to :approved_by, class_name: "User", optional: true

  validates :requested_clock_in, presence: true
  validates :requested_clock_out, presence: true
  validates :reason, presence: true
  validates :status, presence: true, inclusion: { in: STATUSES }

  scope :pending, -> { where(status: "pending") }
end
