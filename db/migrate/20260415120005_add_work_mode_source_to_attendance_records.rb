class AddWorkModeSourceToAttendanceRecords < ActiveRecord::Migration[8.1]
  def change
    add_column :attendance_records, :work_mode_source, :string, limit: 20, default: "auto", null: false
  end
end
