require_relative "../../lib/tenant_rls"

class CreateAttendanceRegularizations < ActiveRecord::Migration[8.1]
  def change
    create_table :attendance_regularizations, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :tenant, type: :uuid, null: false, foreign_key: true, index: true
      t.references :employee, type: :uuid, null: false, foreign_key: true, index: true
      t.references :attendance_record, type: :uuid, null: false, foreign_key: true, index: true
      t.datetime :original_clock_in
      t.datetime :original_clock_out
      t.datetime :requested_clock_in, null: false
      t.datetime :requested_clock_out, null: false
      t.text :reason, null: false
      t.string :status, null: false, default: "pending", limit: 20
      t.uuid :workflow_instance_id
      t.uuid :approved_by_id
      t.datetime :approved_at
      t.timestamps
    end

    add_index :attendance_regularizations, :status
    add_foreign_key :attendance_regularizations, :workflow_instances, column: :workflow_instance_id
    add_foreign_key :attendance_regularizations, :users, column: :approved_by_id
    TenantRls.enable!(self, :attendance_regularizations)
  end
end
