require_relative "../../lib/tenant_rls"

class CreateUserRoles < ActiveRecord::Migration[8.1]
  def change
    create_table :user_roles, id: :uuid do |t|
      t.references :tenant, type: :uuid, null: false, foreign_key: true, index: true
      t.references :user, type: :uuid, null: false, foreign_key: true, index: true
      t.references :role, type: :uuid, null: false, foreign_key: true, index: true
      t.datetime :assigned_at, null: false, default: -> { "NOW()" }

      t.timestamps
    end

    add_index :user_roles, [:user_id, :role_id], unique: true

    TenantRls.enable!(self, :user_roles)
  end
end
