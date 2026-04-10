require_relative "../../lib/tenant_rls"

class CreateUsers < ActiveRecord::Migration[8.1]
  def change
    create_table :users, id: :uuid do |t|
      t.references :tenant, type: :uuid, null: false, foreign_key: true, index: true
      t.string :email, null: false, limit: 255
      t.string :password_digest, null: false, limit: 255
      t.string :first_name, null: false, limit: 100
      t.string :last_name, null: false, limit: 100
      t.string :role, null: false, default: "employee"
      t.string :status, null: false, default: "active"
      t.datetime :last_login_at
      t.boolean :mfa_enabled, null: false, default: false
      t.string :mfa_secret, limit: 255

      t.timestamps
    end

    add_index :users, [:tenant_id, :email], unique: true
    add_index :users, :status

    TenantRls.enable!(self, :users)
  end
end
