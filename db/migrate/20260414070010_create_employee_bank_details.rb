require_relative "../../lib/tenant_rls"

class CreateEmployeeBankDetails < ActiveRecord::Migration[8.1]
  def change
    create_table :employee_bank_details, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :tenant, type: :uuid, null: false, foreign_key: true, index: true
      t.references :employee, type: :uuid, null: false, foreign_key: true, index: true
      t.string :bank_name, null: false, limit: 255
      t.string :branch_name, limit: 255
      t.string :account_number, null: false, limit: 50
      t.string :ifsc_code, null: false, limit: 20
      t.string :account_type, null: false, default: "savings", limit: 20
      t.boolean :is_primary, null: false, default: false
      t.string :status, null: false, default: "active", limit: 20
      t.timestamps
    end

    add_index :employee_bank_details, [:tenant_id, :employee_id, :account_number], unique: true, name: "idx_emp_bank_tenant_employee_account"
    TenantRls.enable!(self, :employee_bank_details)
  end
end
