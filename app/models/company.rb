class Company < ApplicationRecord
  include BelongsToTenant
  include Auditable

  has_many :departments, dependent: :restrict_with_error
  has_many :business_units, dependent: :restrict_with_error
  has_many :employees, dependent: :restrict_with_error

  validates :name, presence: true, length: { maximum: 255 }, uniqueness: { scope: :tenant_id }
  validates :country, presence: true
  validates :status, presence: true, inclusion: { in: %w[active inactive] }

  scope :active, -> { where(status: "active") }

  def primary?
    is_primary
  end
end
