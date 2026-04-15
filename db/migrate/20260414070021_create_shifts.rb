require_relative "../../lib/tenant_rls"

class CreateShifts < ActiveRecord::Migration[8.1]
  def change
    create_table :shifts, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :tenant, type: :uuid, null: false, foreign_key: true, index: true
      t.string :name, null: false, limit: 255
      t.string :code, limit: 20
      t.time :start_time, null: false
      t.time :end_time, null: false
      t.integer :grace_minutes, null: false, default: 0
      t.decimal :half_day_hours, precision: 4, scale: 2
      t.decimal :full_day_hours, null: false, precision: 4, scale: 2
      t.boolean :is_night_shift, null: false, default: false
      t.jsonb :weekly_offs, null: false, default: ["saturday", "sunday"]
      t.boolean :is_flexible, null: false, default: false
      t.decimal :min_hours, precision: 4, scale: 2
      t.boolean :is_default, null: false, default: false
      t.boolean :is_active, null: false, default: true
      t.timestamps
    end

    add_index :shifts, [:tenant_id, :name], unique: true
    TenantRls.enable!(self, :shifts)
  end
end
