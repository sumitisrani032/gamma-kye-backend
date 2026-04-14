require_relative "../../lib/tenant_rls"

class CreateCompanies < ActiveRecord::Migration[8.1]
  def change
    create_table :companies, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :tenant, type: :uuid, null: false, foreign_key: true, index: true
      t.string :name, null: false, limit: 255
      t.string :legal_name, limit: 255
      t.string :registration_number, limit: 100
      t.string :tax_id, limit: 100
      t.date :incorporation_date
      t.text :address
      t.string :city, limit: 100
      t.string :state, limit: 100
      t.string :country, limit: 100, null: false, default: "India"
      t.string :pincode, limit: 20
      t.string :phone, limit: 20
      t.string :email, limit: 255
      t.string :website, limit: 255
      t.text :logo_url
      t.boolean :is_primary, null: false, default: false
      t.string :status, null: false, default: "active", limit: 20
      t.timestamps
    end

    add_index :companies, [:tenant_id, :name], unique: true
    TenantRls.enable!(self, :companies)
  end
end
