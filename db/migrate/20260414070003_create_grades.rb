require_relative "../../lib/tenant_rls"

class CreateGrades < ActiveRecord::Migration[8.1]
  def change
    create_table :grades, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :tenant, type: :uuid, null: false, foreign_key: true, index: true
      t.string :name, null: false, limit: 100
      t.string :code, limit: 20
      t.integer :rank, null: false
      t.text :description
      t.string :status, null: false, default: "active", limit: 20
      t.timestamps
    end

    add_index :grades, [:tenant_id, :name], unique: true
    add_index :grades, [:tenant_id, :rank], unique: true
    TenantRls.enable!(self, :grades)
  end
end
