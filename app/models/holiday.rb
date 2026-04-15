class Holiday < ApplicationRecord
  include BelongsToTenant

  HOLIDAY_TYPES = %w[mandatory optional restricted].freeze

  belongs_to :holiday_calendar

  validates :name, presence: true, length: { maximum: 255 }
  validates :date, presence: true, uniqueness: { scope: [ :tenant_id, :holiday_calendar_id ] }
  validates :holiday_type, presence: true, inclusion: { in: HOLIDAY_TYPES }
end
