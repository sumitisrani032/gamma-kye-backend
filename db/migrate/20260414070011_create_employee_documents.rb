require_relative "../../lib/tenant_rls"

class CreateEmployeeDocuments < ActiveRecord::Migration[8.1]
  def change
    create_table :employee_documents, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :tenant, type: :uuid, null: false, foreign_key: true, index: true
      t.references :employee, type: :uuid, null: false, foreign_key: true, index: true
      t.references :attachment, type: :uuid, null: false, foreign_key: true
      t.string :document_type, null: false, limit: 50
      t.string :document_name, null: false, limit: 255
      t.text :description
      t.boolean :verified, null: false, default: false
      t.uuid :verified_by_id
      t.datetime :verified_at
      t.datetime :expires_at
      t.timestamps
    end

    add_index :employee_documents, :document_type
    add_foreign_key :employee_documents, :users, column: :verified_by_id
    TenantRls.enable!(self, :employee_documents)
  end
end
