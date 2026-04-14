require_relative "../../lib/tenant_rls"

class CreateAttendanceRecords < ActiveRecord::Migration[8.1]
  def change
    create_table :attendance_records, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :tenant, type: :uuid, null: false, foreign_key: true, index: true
      t.references :employee, type: :uuid, null: false, foreign_key: true, index: true
      t.references :shift, type: :uuid, foreign_key: true
      t.date :date, null: false
      t.datetime :clock_in
      t.datetime :clock_out
      t.decimal :total_hours, precision: 5, scale: 2
      t.decimal :effective_hours, precision: 5, scale: 2
      t.string :status, null: false, default: "absent", limit: 20
      t.string :source, default: "manual", limit: 20
      t.boolean :is_late, null: false, default: false
      t.integer :late_minutes, default: 0
      t.boolean :is_early_departure, null: false, default: false
      t.integer :overtime_minutes, default: 0
      t.text :remarks
      t.boolean :is_regularized, null: false, default: false
      t.timestamps
    end

    add_index :attendance_records, [:tenant_id, :employee_id, :date], unique: true, name: "idx_attendance_records_unique"
    add_index :attendance_records, :status
    add_index :attendance_records, :date
    TenantRls.enable!(self, :attendance_records)
  end
end
