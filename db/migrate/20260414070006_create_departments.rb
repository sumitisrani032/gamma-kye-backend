require_relative "../../lib/tenant_rls"

class CreateDepartments < ActiveRecord::Migration[8.1]
  def change
    create_table :departments, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :tenant, type: :uuid, null: false, foreign_key: true, index: true
      t.references :company, type: :uuid, null: false, foreign_key: true, index: true
      t.string :name, null: false, limit: 255
      t.string :code, limit: 50
      t.text :description
      t.uuid :parent_department_id
      t.uuid :head_employee_id
      t.string :status, null: false, default: "active", limit: 20
      t.timestamps
    end

    add_index :departments, [:tenant_id, :company_id, :name], unique: true, name: "idx_departments_tenant_company_name"
    add_index :departments, :parent_department_id
    add_foreign_key :departments, :departments, column: :parent_department_id

    TenantRls.enable!(self, :departments)
  end
end
