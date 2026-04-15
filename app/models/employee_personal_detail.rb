class EmployeePersonalDetail < ApplicationRecord
  include BelongsToTenant

  belongs_to :employee

  validates :employee_id, uniqueness: { scope: :tenant_id }
end
