class EmployeeBankDetail < ApplicationRecord
  include BelongsToTenant

  belongs_to :employee

  validates :bank_name, presence: true, length: { maximum: 255 }
  validates :account_number, presence: true, length: { maximum: 50 },
            uniqueness: { scope: [ :tenant_id, :employee_id ] }
  validates :ifsc_code, presence: true, length: { maximum: 20 }
  validates :account_type, presence: true, inclusion: { in: %w[savings current] }
  validates :status, presence: true, inclusion: { in: %w[active inactive] }

  scope :active, -> { where(status: "active") }
  scope :primary, -> { where(is_primary: true) }
end
