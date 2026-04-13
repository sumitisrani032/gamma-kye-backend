class WorkflowDefinitionSerializer
  def self.basic(definition)
    {
      id: definition.id,
      name: definition.name,
      entity_type: definition.entity_type,
      is_active: definition.is_active,
      steps_count: definition.steps_count,
      created_at: definition.created_at
    }
  end

  def self.detailed(definition)
    basic(definition).merge(
      steps: definition.workflow_steps.map { |s| step(s) }
    )
  end

  def self.step(step)
    {
      id: step.id,
      step_order: step.step_order,
      approver_type: step.approver_type,
      approver_value: step.approver_value,
      action_on_reject: step.action_on_reject,
      auto_escalation_hours: step.auto_escalation_hours
    }
  end
end
