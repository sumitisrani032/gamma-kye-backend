require_relative "../../lib/tenant_rls"

class CreateBusinessUnits < ActiveRecord::Migration[8.1]
  def change
    create_table :business_units, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :tenant, type: :uuid, null: false, foreign_key: true, index: true
      t.references :company, type: :uuid, null: false, foreign_key: true, index: true
      t.string :name, null: false, limit: 255
      t.string :code, limit: 50
      t.text :description
      t.uuid :head_employee_id
      t.string :status, null: false, default: "active", limit: 20
      t.timestamps
    end

    add_index :business_units, [:tenant_id, :name], unique: true
    TenantRls.enable!(self, :business_units)
  end
end
