require_relative "../../lib/tenant_rls"

class CreateDocumentRequirements < ActiveRecord::Migration[8.1]
  def change
    create_table :document_requirements, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :tenant, type: :uuid, null: false, foreign_key: true, index: true
      t.string :name, null: false, limit: 255
      t.string :document_type, null: false, limit: 50
      t.text :description
      t.boolean :is_mandatory, null: false, default: true
      t.boolean :is_active, null: false, default: true
      t.string :applicable_to, null: false, limit: 20, default: "all"
      t.jsonb :applicable_ids, null: false, default: []
      t.boolean :has_expiry, null: false, default: false
      t.string :allowed_file_types, limit: 255
      t.integer :max_file_size_mb
      t.timestamps
    end

    add_index :document_requirements, [:tenant_id, :name], unique: true, name: "idx_doc_requirements_tenant_name"
    add_index :document_requirements, :document_type
    TenantRls.enable!(self, :document_requirements)
  end
end
