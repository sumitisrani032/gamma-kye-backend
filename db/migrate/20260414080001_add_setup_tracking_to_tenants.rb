class AddSetupTrackingToTenants < ActiveRecord::Migration[8.1]
  def change
    add_column :tenants, :setup_completed_at, :datetime
    add_column :tenants, :setup_steps, :jsonb, null: false, default: {}
  end
end
