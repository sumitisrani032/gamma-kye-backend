require_relative "../../lib/tenant_rls"

class CreateRoles < ActiveRecord::Migration[8.1]
  def change
    create_table :roles, id: :uuid do |t|
      t.references :tenant, type: :uuid, null: false, foreign_key: true, index: true
      t.string :name, null: false, limit: 100
      t.text :description
      t.boolean :is_system_role, null: false, default: false

      t.timestamps
    end

    add_index :roles, [:tenant_id, :name], unique: true

    TenantRls.enable!(self, :roles)
  end
end
