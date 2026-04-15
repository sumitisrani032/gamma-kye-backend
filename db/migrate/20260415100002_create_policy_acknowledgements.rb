require_relative "../../lib/tenant_rls"

class CreatePolicyAcknowledgements < ActiveRecord::Migration[8.1]
  def change
    create_table :policy_acknowledgements, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :tenant, type: :uuid, null: false, foreign_key: true, index: true
      t.references :policy_document, type: :uuid, null: false, foreign_key: true, index: true
      t.references :employee, type: :uuid, null: false, foreign_key: true, index: true
      t.string :status, null: false, limit: 20, default: "pending"
      t.datetime :acknowledged_at
      t.text :ip_address
      t.timestamps
    end

    add_index :policy_acknowledgements, [:tenant_id, :policy_document_id, :employee_id],
              unique: true, name: "idx_policy_acks_unique"
    add_index :policy_acknowledgements, :status
    TenantRls.enable!(self, :policy_acknowledgements)
  end
end
