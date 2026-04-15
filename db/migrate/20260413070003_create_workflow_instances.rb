require_relative "../../lib/tenant_rls"

class CreateWorkflowInstances < ActiveRecord::Migration[8.1]
  def change
    create_table :workflow_instances, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :workflow_definition, type: :uuid, null: false, foreign_key: true, index: true
      t.references :tenant, type: :uuid, null: false, foreign_key: true, index: true
      t.string :entity_type, null: false, limit: 100
      t.uuid :entity_id, null: false
      t.references :initiated_by, type: :uuid, null: false, foreign_key: { to_table: :users }
      t.integer :current_step_order, null: false, default: 1
      t.string :status, null: false, limit: 20, default: "pending"
      t.datetime :completed_at
      t.timestamps
    end

    add_index :workflow_instances, [:entity_type, :entity_id], name: "idx_workflow_instances_entity"
    add_index :workflow_instances, :status

    TenantRls.enable!(self, :workflow_instances)
  end
end
