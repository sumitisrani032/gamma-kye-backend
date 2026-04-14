class Shift < ApplicationRecord
  include BelongsToTenant
  include Auditable

  has_many :shift_assignments, dependent: :restrict_with_error
  has_many :attendance_records, dependent: :restrict_with_error

  validates :name, presence: true, length: { maximum: 255 }, uniqueness: { scope: :tenant_id }
  validates :start_time, presence: true
  validates :end_time, presence: true
  validates :full_day_hours, presence: true, numericality: { greater_than: 0 }
  validates :grace_minutes, numericality: { greater_than_or_equal_to: 0 }

  scope :active, -> { where(is_active: true) }
  scope :default_shift, -> { where(is_default: true) }

  def weekly_off?(date)
    day_name = date.strftime("%A").downcase
    weekly_offs.include?(day_name)
  end

  def shift_duration_hours
    start_seconds = start_time.seconds_since_midnight
    end_seconds = end_time.seconds_since_midnight
    end_seconds += 86_400 if is_night_shift && end_seconds < start_seconds
    (end_seconds - start_seconds) / 3600.0
  end
end
