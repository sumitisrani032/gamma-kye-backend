require_relative "../../lib/tenant_rls"

class CreateAttendanceSummaries < ActiveRecord::Migration[8.1]
  def change
    create_table :attendance_summaries, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :tenant, type: :uuid, null: false, foreign_key: true, index: true
      t.references :employee, type: :uuid, null: false, foreign_key: true, index: true
      t.integer :year, null: false
      t.integer :month, null: false
      t.integer :total_working_days, null: false, default: 0
      t.integer :days_present, null: false, default: 0
      t.integer :days_absent, null: false, default: 0
      t.integer :days_half_day, null: false, default: 0
      t.integer :days_on_leave, null: false, default: 0
      t.integer :days_holiday, null: false, default: 0
      t.integer :days_weekly_off, null: false, default: 0
      t.decimal :total_hours_worked, null: false, default: 0, precision: 7, scale: 2
      t.decimal :total_overtime_hours, null: false, default: 0, precision: 7, scale: 2
      t.integer :late_count, null: false, default: 0
      t.integer :early_exit_count, null: false, default: 0
      t.timestamps
    end

    add_index :attendance_summaries, [:tenant_id, :employee_id, :year, :month], unique: true, name: "idx_attendance_summaries_unique"
    TenantRls.enable!(self, :attendance_summaries)
  end
end
