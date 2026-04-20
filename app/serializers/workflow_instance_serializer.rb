class WorkflowInstanceSerializer
  def self.basic(instance)
    {
      id: instance.id,
      workflow_definition_id: instance.workflow_definition_id,
      entity_type: instance.entity_type,
      entity_id: instance.entity_id,
      current_step_order: instance.current_step_order,
      status: instance.status,
      initiated_by: UserSerializer.basic(instance.initiated_by),
      created_at: instance.created_at,
      completed_at: instance.completed_at,
      # Request summary — lets the UI render the same card shape used on
      # the My Requests page without an extra fetch. Falls through to nil
      # for unknown entity types or deleted entities.
      entity: RequestEntitySerializer.from_workflow(instance.entity_type, instance.entity_id)
    }
  end

  def self.detailed(instance)
    basic(instance).merge(
      workflow_name: instance.workflow_definition.name,
      step_instances: instance.workflow_step_instances.includes(:workflow_step, :assigned_to).map { |si| step_instance(si) }
    )
  end

  def self.step_instance(si)
    {
      id: si.id,
      step_order: si.workflow_step.step_order,
      approver_type: si.workflow_step.approver_type,
      assigned_to: UserSerializer.basic(si.assigned_to),
      status: si.status,
      comments: si.comments,
      acted_at: si.acted_at
    }
  end
end
