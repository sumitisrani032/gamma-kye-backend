class AddWorkModeToEmployeesAndAttendance < ActiveRecord::Migration[8.1]
  def change
    # Employee-level default work mode: office, wfh (permanent remote), hybrid
    add_column :employees, :work_mode, :string, limit: 20, default: "office", null: false

    # Per-day work mode on attendance records
    add_column :attendance_records, :work_mode, :string, limit: 20, default: "office", null: false

    add_index :employees, :work_mode
  end
end
