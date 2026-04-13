class CreateWorkflowStepInstances < ActiveRecord::Migration[8.1]
  def change
    create_table :workflow_step_instances, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :workflow_instance, type: :uuid, null: false, foreign_key: true, index: true
      t.references :workflow_step, type: :uuid, null: false, foreign_key: true, index: true
      t.references :assigned_to, type: :uuid, null: false, foreign_key: { to_table: :users }
      t.string :status, null: false, limit: 20, default: "pending"
      t.text :comments
      t.datetime :acted_at
      t.timestamps
    end

    add_index :workflow_step_instances, :status
  end
end
