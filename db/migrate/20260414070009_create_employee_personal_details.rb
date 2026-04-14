require_relative "../../lib/tenant_rls"

class CreateEmployeePersonalDetails < ActiveRecord::Migration[8.1]
  def change
    create_table :employee_personal_details, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :tenant, type: :uuid, null: false, foreign_key: true, index: true
      t.references :employee, type: :uuid, null: false, foreign_key: true

      # Current address
      t.text :current_address
      t.string :current_city, limit: 100
      t.string :current_state, limit: 100
      t.string :current_country, limit: 100
      t.string :current_pincode, limit: 20

      # Permanent address
      t.text :permanent_address
      t.string :permanent_city, limit: 100
      t.string :permanent_state, limit: 100
      t.string :permanent_country, limit: 100
      t.string :permanent_pincode, limit: 20

      # Emergency contact
      t.string :emergency_contact_name, limit: 200
      t.string :emergency_contact_phone, limit: 20
      t.string :emergency_contact_relation, limit: 50

      # Identity documents
      t.string :pan_number, limit: 20
      t.string :aadhaar_number, limit: 20
      t.string :passport_number, limit: 20
      t.date :passport_expiry
      t.string :uan_number, limit: 20

      t.timestamps
    end

    add_index :employee_personal_details, [:tenant_id, :employee_id], unique: true, name: "idx_emp_personal_details_tenant_employee"
    TenantRls.enable!(self, :employee_personal_details)
  end
end
