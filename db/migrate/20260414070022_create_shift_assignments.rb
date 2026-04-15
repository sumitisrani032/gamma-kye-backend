require_relative "../../lib/tenant_rls"

class CreateShiftAssignments < ActiveRecord::Migration[8.1]
  def change
    create_table :shift_assignments, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :tenant, type: :uuid, null: false, foreign_key: true, index: true
      t.references :employee, type: :uuid, null: false, foreign_key: true, index: true
      t.references :shift, type: :uuid, null: false, foreign_key: true, index: true
      t.date :effective_from, null: false
      t.date :effective_to
      t.uuid :assigned_by_id
      t.timestamps
    end

    add_index :shift_assignments, [:tenant_id, :employee_id, :effective_from], name: "idx_shift_assignments_unique"
    add_foreign_key :shift_assignments, :users, column: :assigned_by_id
    TenantRls.enable!(self, :shift_assignments)
  end
end
