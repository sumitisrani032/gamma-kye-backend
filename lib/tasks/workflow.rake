namespace :workflow do
  desc "Escalate pending approval steps that are past their auto_escalation_hours threshold"
  task escalate_stale_steps: :environment do
    now = Time.current
    escalated = 0
    notified = 0

    WorkflowStepInstance.pending
                        .joins(:workflow_step)
                        .where.not(workflow_steps: { auto_escalation_hours: nil })
                        .where.not(workflow_steps: { auto_escalation_hours: 0 })
                        .includes(:workflow_instance, :workflow_step, :assigned_to)
                        .find_each do |step|
      hours = step.workflow_step.auto_escalation_hours
      next unless (now - step.created_at) >= hours.hours

      # Re-notify the approver — they've had it in their queue too long.
      # Future improvement: route to backup approver after N more escalations.
      if step.assigned_to
        NotificationService.notify(
          user: step.assigned_to,
          title: "Reminder: approval pending for #{hours}+ hours",
          body: "You have a pending #{step.workflow_instance.entity_type.humanize.downcase} " \
                "approval from #{step.created_at.strftime('%d %b %H:%M')}. Please review.",
          type: "workflow_action",
          reference_type: "WorkflowInstance",
          reference_id: step.workflow_instance_id
        )
        notified += 1
      end

      # Mark escalated so we don't notify again the same day (idempotent).
      # When we get a proper state machine, use a dedicated `escalation_count` column.
      unless step.status == "escalated"
        step.update_columns(status: "escalated", updated_at: now)
        escalated += 1
      end
    end

    puts "Escalation sweep: notified #{notified}, escalated #{escalated}"
  end
end
