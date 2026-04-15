require_relative "../../lib/tenant_rls"

class CreateEmployeeCustomFieldValues < ActiveRecord::Migration[8.1]
  def change
    create_table :employee_custom_field_values, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :tenant, type: :uuid, null: false, foreign_key: true, index: true
      t.references :employee, type: :uuid, null: false, foreign_key: true, index: true
      t.references :field_definition, type: :uuid, null: false, foreign_key: { to_table: :employee_custom_field_definitions }
      t.text :value
      t.timestamps
    end

    add_index :employee_custom_field_values, [:tenant_id, :employee_id, :field_definition_id], unique: true, name: "idx_emp_custom_values_unique"
    TenantRls.enable!(self, :employee_custom_field_values)
  end
end
