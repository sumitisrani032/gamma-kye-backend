require_relative "../../lib/tenant_rls"

class CreateAttachments < ActiveRecord::Migration[8.1]
  def change
    create_table :attachments, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :tenant, type: :uuid, null: false, foreign_key: true, index: true
      t.references :uploaded_by, type: :uuid, null: false, foreign_key: { to_table: :users }
      t.string :file_name, null: false, limit: 255
      t.string :file_type, limit: 50
      t.bigint :file_size
      t.text :s3_key, null: false
      t.string :entity_type, limit: 100
      t.uuid :entity_id
      t.timestamps
    end

    add_index :attachments, [:entity_type, :entity_id], name: "idx_attachments_entity"

    TenantRls.enable!(self, :attachments)
  end
end
