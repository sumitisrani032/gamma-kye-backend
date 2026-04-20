class AddRankToRoles < ActiveRecord::Migration[8.1]
  def change
    add_column :roles, :rank, :integer, default: 0, null: false
    add_index :roles, [ :tenant_id, :rank ]
  end
end
