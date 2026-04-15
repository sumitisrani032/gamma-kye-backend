class AttendanceSession < ApplicationRecord
  include BelongsToTenant

  belongs_to :attendance_record
  belongs_to :employee

  validates :clock_in, presence: true
  validates :session_number, presence: true, numericality: { greater_than: 0 }
  validates :session_number, uniqueness: { scope: :attendance_record_id }

  scope :open, -> { where(clock_out: nil) }
  scope :closed, -> { where.not(clock_out: nil) }
  scope :ordered, -> { order(:session_number) }

  def open?
    clock_out.nil?
  end

  def compute_hours!
    return unless clock_in && clock_out
    self.hours = ((clock_out - clock_in) / 3600.0).round(2)
    save!
  end
end
