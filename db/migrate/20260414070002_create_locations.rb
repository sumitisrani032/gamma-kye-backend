require_relative "../../lib/tenant_rls"

class CreateLocations < ActiveRecord::Migration[8.1]
  def change
    create_table :locations, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :tenant, type: :uuid, null: false, foreign_key: true, index: true
      t.string :name, null: false, limit: 255
      t.string :code, limit: 50
      t.text :address
      t.string :city, limit: 100
      t.string :state, limit: 100
      t.string :country, limit: 100, null: false, default: "India"
      t.string :pincode, limit: 20
      t.string :timezone, null: false, limit: 50, default: "Asia/Kolkata"
      t.decimal :latitude, precision: 10, scale: 7
      t.decimal :longitude, precision: 10, scale: 7
      t.boolean :is_headquarters, null: false, default: false
      t.string :status, null: false, default: "active", limit: 20
      t.timestamps
    end

    add_index :locations, [:tenant_id, :name], unique: true
    TenantRls.enable!(self, :locations)
  end
end
