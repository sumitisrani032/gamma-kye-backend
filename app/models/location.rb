class Location < ApplicationRecord
  include BelongsToTenant
  include Auditable

  has_many :employees, dependent: :restrict_with_error
  has_many :holiday_calendars, dependent: :destroy

  validates :name, presence: true, length: { maximum: 255 }, uniqueness: { scope: :tenant_id }
  validates :country, presence: true
  validates :timezone, presence: true
  validates :status, presence: true, inclusion: { in: %w[active inactive] }

  scope :active, -> { where(status: "active") }
end
