require_relative "../../lib/tenant_rls"

class CreateEmployeeLifecycleEvents < ActiveRecord::Migration[8.1]
  def change
    create_table :employee_lifecycle_events, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :tenant, type: :uuid, null: false, foreign_key: true, index: true
      t.references :employee, type: :uuid, null: false, foreign_key: true, index: true
      t.string :event_type, null: false, limit: 50
      t.date :event_date, null: false
      t.date :effective_date, null: false
      t.text :description
      t.jsonb :previous_data, null: false, default: {}
      t.jsonb :new_data, null: false, default: {}
      t.text :remarks
      t.uuid :performed_by_id
      t.uuid :workflow_instance_id
      t.timestamps
    end

    add_index :employee_lifecycle_events, :event_type
    add_index :employee_lifecycle_events, :event_date
    add_foreign_key :employee_lifecycle_events, :users, column: :performed_by_id
    add_foreign_key :employee_lifecycle_events, :workflow_instances, column: :workflow_instance_id
    TenantRls.enable!(self, :employee_lifecycle_events)
  end
end
