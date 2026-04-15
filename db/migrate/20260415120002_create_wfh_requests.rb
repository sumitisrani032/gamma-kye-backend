class CreateWfhRequests < ActiveRecord::Migration[8.1]
  def change
    create_table :wfh_requests, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :tenant, type: :uuid, null: false, foreign_key: true
      t.references :employee, type: :uuid, null: false, foreign_key: true
      t.references :workflow_instance, type: :uuid, foreign_key: true
      t.date :date, null: false
      t.text :reason
      t.string :status, limit: 20, default: "pending", null: false
      t.datetime :approved_at
      t.datetime :cancelled_at
      t.text :cancellation_reason
      t.timestamps
    end

    add_index :wfh_requests, [ :tenant_id, :employee_id, :date ], unique: true, name: "idx_wfh_requests_unique"
    add_index :wfh_requests, :status
    add_index :wfh_requests, :date
  end
end
