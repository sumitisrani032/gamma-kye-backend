require_relative "../../lib/tenant_rls"

class CreateLeaveBalances < ActiveRecord::Migration[8.1]
  def change
    create_table :leave_balances, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :tenant, type: :uuid, null: false, foreign_key: true, index: true
      t.references :employee, type: :uuid, null: false, foreign_key: true, index: true
      t.references :leave_type, type: :uuid, null: false, foreign_key: true, index: true
      t.integer :year, null: false
      t.decimal :entitled, null: false, default: 0, precision: 5, scale: 1
      t.decimal :accrued, null: false, default: 0, precision: 5, scale: 1
      t.decimal :used, null: false, default: 0, precision: 5, scale: 1
      t.decimal :carry_forwarded, null: false, default: 0, precision: 5, scale: 1
      t.decimal :adjusted, null: false, default: 0, precision: 5, scale: 1
      t.decimal :balance, null: false, default: 0, precision: 5, scale: 1
      t.timestamps
    end

    add_index :leave_balances, [:tenant_id, :employee_id, :leave_type_id, :year], unique: true, name: "idx_leave_balances_unique"
    TenantRls.enable!(self, :leave_balances)
  end
end
