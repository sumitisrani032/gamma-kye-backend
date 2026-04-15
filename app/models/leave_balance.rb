class LeaveBalance < ApplicationRecord
  include BelongsToTenant

  belongs_to :employee
  belongs_to :leave_type

  validates :year, presence: true
  validates :employee_id, uniqueness: { scope: [ :tenant_id, :leave_type_id, :year ] }

  scope :for_year, ->(year) { where(year: year) }
  scope :for_type, ->(type_id) { where(leave_type_id: type_id) }

  def recalculate!
    self.balance = carry_forwarded + accrued - used + adjusted
    save!
  end

  def available
    carry_forwarded + accrued - used + adjusted
  end
end
