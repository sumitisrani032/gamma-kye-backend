require_relative "../../lib/tenant_rls"

class CreateEmployeeCustomFieldDefinitions < ActiveRecord::Migration[8.1]
  def change
    create_table :employee_custom_field_definitions, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :tenant, type: :uuid, null: false, foreign_key: true, index: true
      t.string :field_name, null: false, limit: 255
      t.string :field_key, null: false, limit: 100
      t.string :field_type, null: false, limit: 20
      t.jsonb :options, null: false, default: []
      t.boolean :is_required, null: false, default: false
      t.boolean :is_active, null: false, default: true
      t.string :section, limit: 50, default: "custom"
      t.integer :display_order, default: 0
      t.timestamps
    end

    add_index :employee_custom_field_definitions, [:tenant_id, :field_key], unique: true, name: "idx_emp_custom_fields_tenant_key"
    TenantRls.enable!(self, :employee_custom_field_definitions)
  end
end
