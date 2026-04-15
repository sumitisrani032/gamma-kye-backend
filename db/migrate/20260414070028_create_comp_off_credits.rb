require_relative "../../lib/tenant_rls"

class CreateCompOffCredits < ActiveRecord::Migration[8.1]
  def change
    create_table :comp_off_credits, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :tenant, type: :uuid, null: false, foreign_key: true, index: true
      t.references :employee, type: :uuid, null: false, foreign_key: true, index: true
      t.date :earned_date, null: false
      t.date :expires_at
      t.decimal :days_credited, null: false, default: 1.0, precision: 3, scale: 1
      t.decimal :days_used, null: false, default: 0, precision: 3, scale: 1
      t.text :reason, null: false
      t.string :status, null: false, default: "active", limit: 20
      t.uuid :approved_by_id
      t.timestamps
    end

    add_index :comp_off_credits, [:tenant_id, :employee_id], name: "idx_comp_off_credits_employee"
    add_index :comp_off_credits, :status
    add_index :comp_off_credits, :expires_at
    add_foreign_key :comp_off_credits, :users, column: :approved_by_id
    TenantRls.enable!(self, :comp_off_credits)
  end
end
