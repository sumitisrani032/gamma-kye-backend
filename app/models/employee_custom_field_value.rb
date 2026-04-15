class EmployeeCustomFieldValue < ApplicationRecord
  include BelongsToTenant

  belongs_to :employee
  belongs_to :field_definition, class_name: "EmployeeCustomFieldDefinition"

  validates :field_definition_id, uniqueness: { scope: [ :tenant_id, :employee_id ] }
end
