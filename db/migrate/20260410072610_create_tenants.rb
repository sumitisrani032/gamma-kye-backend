class CreateTenants < ActiveRecord::Migration[8.1]
  def change
    create_table :tenants, id: :uuid do |t|
      t.string :name, null: false, limit: 255
      t.string :subdomain, null: false, limit: 100
      t.string :domain, limit: 255
      t.text :logo_url
      t.string :status, null: false, default: "trial"
      t.string :plan, null: false, default: "starter"
      t.jsonb :settings, null: false, default: {}

      t.timestamps
    end

    add_index :tenants, :subdomain, unique: true
    add_index :tenants, :domain, unique: true, where: "domain IS NOT NULL"
    add_index :tenants, :status
  end
end
