require_relative "../../lib/tenant_rls"

class CreateLeaveRequests < ActiveRecord::Migration[8.1]
  def change
    create_table :leave_requests, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :tenant, type: :uuid, null: false, foreign_key: true, index: true
      t.references :employee, type: :uuid, null: false, foreign_key: true, index: true
      t.references :leave_type, type: :uuid, null: false, foreign_key: true, index: true
      t.date :start_date, null: false
      t.date :end_date, null: false
      t.string :start_half, limit: 15
      t.string :end_half, limit: 15
      t.decimal :number_of_days, null: false, precision: 5, scale: 1
      t.text :reason
      t.string :status, null: false, default: "pending", limit: 20
      t.uuid :workflow_instance_id
      t.uuid :approved_by_id
      t.datetime :approved_at
      t.datetime :cancelled_at
      t.text :cancellation_reason
      t.timestamps
    end

    add_index :leave_requests, :status
    add_index :leave_requests, [:start_date, :end_date], name: "idx_leave_requests_dates"
    add_foreign_key :leave_requests, :workflow_instances, column: :workflow_instance_id
    add_foreign_key :leave_requests, :users, column: :approved_by_id
    TenantRls.enable!(self, :leave_requests)
  end
end
