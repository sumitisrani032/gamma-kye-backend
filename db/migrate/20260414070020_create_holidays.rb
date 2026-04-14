require_relative "../../lib/tenant_rls"

class CreateHolidays < ActiveRecord::Migration[8.1]
  def change
    create_table :holidays, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :tenant, type: :uuid, null: false, foreign_key: true, index: true
      t.references :holiday_calendar, type: :uuid, null: false, foreign_key: true, index: true
      t.string :name, null: false, limit: 255
      t.date :date, null: false
      t.string :holiday_type, null: false, default: "mandatory", limit: 20
      t.boolean :is_half_day, null: false, default: false
      t.text :description
      t.timestamps
    end

    add_index :holidays, [:tenant_id, :holiday_calendar_id, :date], unique: true, name: "idx_holidays_unique"
    TenantRls.enable!(self, :holidays)
  end
end
