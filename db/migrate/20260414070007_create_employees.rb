require_relative "../../lib/tenant_rls"

class CreateEmployees < ActiveRecord::Migration[8.1]
  def change
    create_table :employees, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :tenant, type: :uuid, null: false, foreign_key: true, index: true
      t.references :user, type: :uuid, null: false, foreign_key: true
      t.references :company, type: :uuid, null: false, foreign_key: true
      t.references :department, type: :uuid, foreign_key: true
      t.references :designation, type: :uuid, foreign_key: true
      t.references :grade, type: :uuid, foreign_key: true
      t.references :location, type: :uuid, foreign_key: true
      t.references :business_unit, type: :uuid, foreign_key: true
      t.uuid :reporting_manager_id

      t.string :employee_number, null: false, limit: 50
      t.string :first_name, null: false, limit: 100
      t.string :last_name, null: false, limit: 100
      t.string :middle_name, limit: 100
      t.string :email_official, null: false, limit: 255
      t.string :email_personal, limit: 255
      t.string :phone, limit: 20
      t.date :date_of_birth
      t.string :gender, limit: 20
      t.string :marital_status, limit: 20
      t.string :blood_group, limit: 10
      t.string :nationality, limit: 50, default: "Indian"
      t.text :profile_photo_url

      t.date :date_of_joining, null: false
      t.date :date_of_confirmation
      t.date :probation_end_date
      t.date :date_of_exit
      t.integer :notice_period_days, default: 0
      t.string :employment_type, null: false, default: "full_time", limit: 20
      t.string :employment_status, null: false, default: "active", limit: 20
      t.text :exit_reason

      t.string :status, null: false, default: "active", limit: 20
      t.timestamps
    end

    add_index :employees, [:tenant_id, :employee_number], unique: true
    add_index :employees, [:tenant_id, :user_id], unique: true
    add_index :employees, :reporting_manager_id
    add_index :employees, :employment_status
    add_index :employees, :date_of_joining
    add_foreign_key :employees, :employees, column: :reporting_manager_id

    TenantRls.enable!(self, :employees)
  end
end
