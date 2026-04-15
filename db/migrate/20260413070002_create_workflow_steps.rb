class CreateWorkflowSteps < ActiveRecord::Migration[8.1]
  def change
    create_table :workflow_steps, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :workflow_definition, type: :uuid, null: false, foreign_key: true, index: true
      t.integer :step_order, null: false
      t.string :approver_type, null: false, limit: 50
      t.string :approver_value, limit: 255
      t.string :action_on_reject, null: false, limit: 20, default: "terminate"
      t.integer :auto_escalation_hours
      t.timestamps
    end

    add_index :workflow_steps, [:workflow_definition_id, :step_order],
              unique: true, name: "idx_workflow_steps_def_order"
  end
end
