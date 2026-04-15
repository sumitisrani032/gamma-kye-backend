require_relative "../../lib/tenant_rls"

class CreateHolidayCalendars < ActiveRecord::Migration[8.1]
  def change
    create_table :holiday_calendars, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :tenant, type: :uuid, null: false, foreign_key: true, index: true
      t.string :name, null: false, limit: 255
      t.integer :year, null: false
      t.references :location, type: :uuid, foreign_key: true
      t.boolean :is_active, null: false, default: true
      t.timestamps
    end

    add_index :holiday_calendars, [:tenant_id, :location_id, :year], unique: true, name: "idx_holiday_calendars_unique"
    TenantRls.enable!(self, :holiday_calendars)
  end
end
