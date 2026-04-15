class AttendanceRecord < ApplicationRecord
  include BelongsToTenant

  STATUSES = %w[present absent half_day on_leave holiday weekly_off comp_off regularized].freeze
  SOURCES = %w[manual biometric web mobile system].freeze
  WORK_MODES = %w[office wfh].freeze
  WORK_MODE_SOURCES = %w[auto request manual].freeze

  belongs_to :employee
  belongs_to :shift, optional: true

  has_many :sessions, class_name: "AttendanceSession", dependent: :destroy
  has_many :attendance_regularizations, dependent: :destroy

  validates :date, presence: true, uniqueness: { scope: [ :tenant_id, :employee_id ] }
  validates :status, presence: true, inclusion: { in: STATUSES }
  validates :source, inclusion: { in: SOURCES }, allow_nil: true
  validates :work_mode, inclusion: { in: WORK_MODES }, allow_nil: true
  validates :work_mode_source, inclusion: { in: WORK_MODE_SOURCES }, allow_nil: true

  scope :for_date, ->(date) { where(date: date) }
  scope :for_month, ->(year, month) { where(date: Date.new(year, month, 1)..Date.new(year, month, -1)) }
  scope :present_days, -> { where(status: %w[present half_day regularized]) }

  def compute_hours!
    return unless clock_in && clock_out

    self.total_hours = ((clock_out - clock_in) / 3600.0).round(2)
    self.effective_hours = total_hours
    save!
  end
end
