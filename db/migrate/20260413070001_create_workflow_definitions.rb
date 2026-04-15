require_relative "../../lib/tenant_rls"

class CreateWorkflowDefinitions < ActiveRecord::Migration[8.1]
  def change
    create_table :workflow_definitions, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :tenant, type: :uuid, null: false, foreign_key: true, index: true
      t.string :name, null: false, limit: 255
      t.string :entity_type, null: false, limit: 100
      t.boolean :is_active, null: false, default: true
      t.timestamps
    end

    add_index :workflow_definitions, [:tenant_id, :entity_type], name: "idx_workflow_defs_tenant_entity"

    TenantRls.enable!(self, :workflow_definitions)
  end
end
