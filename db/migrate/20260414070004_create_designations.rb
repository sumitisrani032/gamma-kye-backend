require_relative "../../lib/tenant_rls"

class CreateDesignations < ActiveRecord::Migration[8.1]
  def change
    create_table :designations, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :tenant, type: :uuid, null: false, foreign_key: true, index: true
      t.string :name, null: false, limit: 255
      t.string :code, limit: 50
      t.integer :level
      t.text :description
      t.string :status, null: false, default: "active", limit: 20
      t.timestamps
    end

    add_index :designations, [:tenant_id, :name], unique: true
    TenantRls.enable!(self, :designations)
  end
end
