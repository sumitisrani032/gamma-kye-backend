class LeaveType < ApplicationRecord
  include BelongsToTenant
  include Auditable

  has_many :leave_policies, dependent: :destroy
  has_many :leave_balances, dependent: :destroy
  has_many :leave_requests, dependent: :restrict_with_error

  validates :name, presence: true, length: { maximum: 100 }, uniqueness: { scope: :tenant_id }
  validates :code, presence: true, length: { maximum: 20 }, uniqueness: { scope: :tenant_id }

  scope :active, -> { where(is_active: true) }
end
