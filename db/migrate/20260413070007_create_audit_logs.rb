require_relative "../../lib/tenant_rls"

class CreateAuditLogs < ActiveRecord::Migration[8.1]
  def change
    create_table :audit_logs, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :tenant, type: :uuid, null: false, foreign_key: true, index: true
      t.references :user, type: :uuid, foreign_key: true, index: true
      t.string :action, null: false, limit: 50
      t.string :resource_type, null: false, limit: 100
      t.uuid :resource_id
      t.jsonb :changes_data, null: false, default: {}
      t.inet :ip_address
      t.text :user_agent
      t.datetime :created_at, null: false
    end

    add_index :audit_logs, [:resource_type, :resource_id], name: "idx_audit_logs_resource"
    add_index :audit_logs, :action
    add_index :audit_logs, :created_at

    TenantRls.enable!(self, :audit_logs)
  end
end
