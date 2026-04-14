require_relative "../../lib/tenant_rls"

class CreateOvertimeRecords < ActiveRecord::Migration[8.1]
  def change
    create_table :overtime_records, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :tenant, type: :uuid, null: false, foreign_key: true, index: true
      t.references :employee, type: :uuid, null: false, foreign_key: true, index: true
      t.references :overtime_rule, type: :uuid, null: false, foreign_key: true, index: true
      t.date :date, null: false
      t.decimal :overtime_hours, null: false, precision: 5, scale: 2
      t.decimal :rate_multiplier, null: false, precision: 4, scale: 2
      t.boolean :is_holiday_ot, null: false, default: false
      t.string :status, null: false, default: "computed", limit: 20
      t.uuid :approved_by_id
      t.timestamps
    end

    add_index :overtime_records, [:tenant_id, :employee_id, :date], unique: true, name: "idx_overtime_records_unique"
    add_index :overtime_records, :status
    add_foreign_key :overtime_records, :users, column: :approved_by_id
    TenantRls.enable!(self, :overtime_records)
  end
end
