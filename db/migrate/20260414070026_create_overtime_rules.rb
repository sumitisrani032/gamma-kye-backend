require_relative "../../lib/tenant_rls"

class CreateOvertimeRules < ActiveRecord::Migration[8.1]
  def change
    create_table :overtime_rules, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :tenant, type: :uuid, null: false, foreign_key: true, index: true
      t.string :name, null: false, limit: 255
      t.decimal :threshold_hours, null: false, precision: 4, scale: 2
      t.decimal :rate_multiplier, null: false, default: 1.5, precision: 4, scale: 2
      t.decimal :max_daily_ot_hours, precision: 4, scale: 2
      t.decimal :max_monthly_ot_hours, precision: 5, scale: 2
      t.boolean :applicable_on_holidays, null: false, default: true
      t.decimal :holiday_rate_multiplier, default: 2.0, precision: 4, scale: 2
      t.boolean :is_active, null: false, default: true
      t.timestamps
    end

    add_index :overtime_rules, [:tenant_id, :name], unique: true
    TenantRls.enable!(self, :overtime_rules)
  end
end
