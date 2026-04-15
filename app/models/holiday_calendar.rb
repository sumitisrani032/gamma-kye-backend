class HolidayCalendar < ApplicationRecord
  include BelongsToTenant

  belongs_to :location, optional: true
  has_many :holidays, dependent: :destroy

  validates :name, presence: true, length: { maximum: 255 }
  validates :year, presence: true
  validates :location_id, uniqueness: { scope: [ :tenant_id, :year ], message: "already has a calendar for this year" }

  scope :active, -> { where(is_active: true) }
  scope :for_year, ->(year) { where(year: year) }
  scope :for_location, ->(loc_id) { where(location_id: loc_id) }
  scope :global, -> { where(location_id: nil) }
end
