require_relative "../../lib/tenant_rls"

class CreatePolicyDocuments < ActiveRecord::Migration[8.1]
  def change
    create_table :policy_documents, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :tenant, type: :uuid, null: false, foreign_key: true, index: true
      t.references :attachment, type: :uuid, null: false, foreign_key: true
      t.uuid :published_by_id
      t.string :title, null: false, limit: 255
      t.text :description
      t.string :category, null: false, limit: 50
      t.string :status, null: false, limit: 20, default: "draft"
      t.boolean :acknowledgement_required, null: false, default: false
      t.date :effective_date
      t.date :expiry_date
      t.integer :version_number, null: false, default: 1
      t.uuid :previous_version_id
      t.string :applicable_to, null: false, limit: 20, default: "all"
      t.jsonb :applicable_ids, null: false, default: []
      t.datetime :published_at
      t.timestamps
    end

    add_foreign_key :policy_documents, :users, column: :published_by_id
    add_foreign_key :policy_documents, :policy_documents, column: :previous_version_id
    add_index :policy_documents, :category
    add_index :policy_documents, :status
    add_index :policy_documents, [:tenant_id, :title, :version_number], unique: true, name: "idx_policy_docs_tenant_title_version"
    TenantRls.enable!(self, :policy_documents)
  end
end
