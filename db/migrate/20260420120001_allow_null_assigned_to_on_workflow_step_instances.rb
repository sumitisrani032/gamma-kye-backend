class AllowNullAssignedToOnWorkflowStepInstances < ActiveRecord::Migration[8.1]
  def change
    change_column_null :workflow_step_instances, :assigned_to_id, true
  end
end
