class CreatePermissions < ActiveRecord::Migration[8.1]
  def change
    create_table :permissions, id: :uuid do |t|
      t.string :resource, null: false, limit: 100
      t.string :action, null: false, limit: 50
      t.string :scope, null: false, default: "self", limit: 20
      t.text :description

      t.timestamps
    end

    add_index :permissions, [:resource, :action, :scope], unique: true
    add_index :permissions, :resource
  end
end
