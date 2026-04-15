require_relative "../../lib/tenant_rls"

class CreateNotifications < ActiveRecord::Migration[8.1]
  def change
    create_table :notifications, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :tenant, type: :uuid, null: false, foreign_key: true, index: true
      t.references :user, type: :uuid, null: false, foreign_key: true, index: true
      t.string :title, null: false, limit: 255
      t.text :body
      t.string :notification_type, null: false, limit: 50
      t.string :reference_type, limit: 100
      t.uuid :reference_id
      t.boolean :is_read, null: false, default: false
      t.datetime :read_at
      t.timestamps
    end

    add_index :notifications, [:user_id, :is_read], name: "idx_notifications_user_read"
    add_index :notifications, [:reference_type, :reference_id], name: "idx_notifications_reference"

    TenantRls.enable!(self, :notifications)
  end
end
