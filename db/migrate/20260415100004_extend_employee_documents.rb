class ExtendEmployeeDocuments < ActiveRecord::Migration[8.1]
  def change
    add_reference :employee_documents, :document_requirement, type: :uuid,
                  foreign_key: true, index: true, null: true
    add_column :employee_documents, :rejection_reason, :text
    add_column :employee_documents, :status, :string, limit: 20, null: false, default: "pending"

    add_index :employee_documents, :status
    add_index :employee_documents, [:tenant_id, :employee_id, :document_requirement_id],
              unique: true, name: "idx_emp_docs_tenant_emp_req",
              where: "document_requirement_id IS NOT NULL"

    # Sync existing verified records
    reversible do |dir|
      dir.up do
        execute "UPDATE employee_documents SET status = 'verified' WHERE verified = true"
      end
    end
  end
end
