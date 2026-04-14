require_relative "../../lib/tenant_rls"

class CreateLeaveTypes < ActiveRecord::Migration[8.1]
  def change
    create_table :leave_types, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :tenant, type: :uuid, null: false, foreign_key: true, index: true
      t.string :name, null: false, limit: 100
      t.string :code, null: false, limit: 20
      t.text :description
      t.boolean :is_paid, null: false, default: true
      t.boolean :is_carry_forward, null: false, default: false
      t.decimal :max_carry_forward_days, precision: 5, scale: 1, default: 0
      t.boolean :is_encashable, null: false, default: false
      t.decimal :max_encashment_days, precision: 5, scale: 1, default: 0
      t.boolean :is_half_day_allowed, null: false, default: true
      t.boolean :is_negative_balance_allowed, null: false, default: false
      t.decimal :max_negative_days, precision: 5, scale: 1, default: 0
      t.boolean :requires_attachment, null: false, default: false
      t.integer :min_days_before_application, default: 0
      t.integer :max_consecutive_days
      t.string :gender_applicable, limit: 20
      t.boolean :is_active, null: false, default: true
      t.string :color_code, limit: 10
      t.timestamps
    end

    add_index :leave_types, [:tenant_id, :code], unique: true
    add_index :leave_types, [:tenant_id, :name], unique: true
    TenantRls.enable!(self, :leave_types)
  end
end
