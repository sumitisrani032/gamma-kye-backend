require_relative "../../lib/tenant_rls"

class CreateAttendanceSessions < ActiveRecord::Migration[8.1]
  def change
    create_table :attendance_sessions, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :tenant, type: :uuid, null: false, foreign_key: true, index: true
      t.references :attendance_record, type: :uuid, null: false, foreign_key: true, index: true
      t.references :employee, type: :uuid, null: false, foreign_key: true, index: true
      t.datetime :clock_in, null: false
      t.datetime :clock_out
      t.decimal :hours, precision: 5, scale: 2
      t.string :source, limit: 20, default: "web"
      t.integer :session_number, null: false, default: 1
      t.timestamps
    end

    add_index :attendance_sessions, [ :attendance_record_id, :session_number ],
              unique: true, name: "idx_att_sessions_record_number"
    TenantRls.enable!(self, :attendance_sessions)
  end
end
