require_relative "../../lib/tenant_rls"

class CreateLeavePolicies < ActiveRecord::Migration[8.1]
  def change
    create_table :leave_policies, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :tenant, type: :uuid, null: false, foreign_key: true, index: true
      t.references :leave_type, type: :uuid, null: false, foreign_key: true, index: true
      t.string :name, null: false, limit: 255
      t.date :effective_from, null: false
      t.date :effective_to
      t.string :accrual_type, null: false, default: "annual", limit: 20
      t.decimal :annual_quota, null: false, precision: 5, scale: 1
      t.decimal :monthly_accrual, precision: 5, scale: 2
      t.boolean :prorate_on_joining, null: false, default: true
      t.boolean :prorate_on_exit, null: false, default: true
      t.string :proration_basis, limit: 20, default: "calendar_days"
      t.string :applicable_to, null: false, default: "all", limit: 20
      t.jsonb :applicable_ids, null: false, default: []
      t.decimal :min_days_per_request, precision: 3, scale: 1
      t.decimal :max_days_per_request, precision: 5, scale: 1
      t.boolean :requires_approval, null: false, default: true
      t.integer :advance_days_required, default: 0
      t.boolean :is_active, null: false, default: true
      t.timestamps
    end

    add_index :leave_policies, [:tenant_id, :leave_type_id, :name], unique: true, name: "idx_leave_policies_unique"
    TenantRls.enable!(self, :leave_policies)
  end
end
