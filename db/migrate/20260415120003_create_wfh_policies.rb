class CreateWfhPolicies < ActiveRecord::Migration[8.1]
  def change
    create_table :wfh_policies, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :tenant, type: :uuid, null: false, foreign_key: true
      t.string :name, limit: 100, null: false
      t.text :description
      t.boolean :requires_approval, null: false, default: true
      t.integer :max_wfh_per_month, null: false, default: 0
      t.integer :min_days_advance, null: false, default: 0
      t.boolean :allowed_on_probation, null: false, default: false
      t.jsonb :allowed_days, null: false, default: []
      t.string :applicable_to, limit: 20, null: false, default: "all"
      t.jsonb :applicable_ids, null: false, default: []
      t.integer :priority, null: false, default: 0
      t.date :effective_from, null: false
      t.date :effective_to
      t.boolean :is_active, null: false, default: true
      t.timestamps
    end

    add_index :wfh_policies, [ :tenant_id, :name ], unique: true
    add_index :wfh_policies, [ :tenant_id, :is_active ]
  end
end
