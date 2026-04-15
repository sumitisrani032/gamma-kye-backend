class BusinessUnit < ApplicationRecord
  include BelongsToTenant
  include Auditable

  belongs_to :company
  belongs_to :head_employee, class_name: "Employee", optional: true

  has_many :employees, dependent: :restrict_with_error

  validates :name, presence: true, length: { maximum: 255 }, uniqueness: { scope: :tenant_id }
  validates :status, presence: true, inclusion: { in: %w[active inactive] }

  scope :active, -> { where(status: "active") }
end
