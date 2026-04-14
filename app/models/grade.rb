class Grade < ApplicationRecord
  include BelongsToTenant
  include Auditable

  has_many :employees, dependent: :restrict_with_error

  validates :name, presence: true, length: { maximum: 100 }, uniqueness: { scope: :tenant_id }
  validates :rank, presence: true, numericality: { greater_than: 0 }, uniqueness: { scope: :tenant_id }
  validates :status, presence: true, inclusion: { in: %w[active inactive] }

  scope :active, -> { where(status: "active") }
  scope :ordered, -> { order(:rank) }
end
