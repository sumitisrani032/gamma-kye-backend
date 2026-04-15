class NotificationService
  class << self
    def notify(user:, title:, body: nil, type:, reference_type: nil, reference_id: nil)
      Notification.create!(
        tenant: Current.tenant,
        user: user,
        title: title,
        body: body,
        notification_type: type,
        reference_type: reference_type,
        reference_id: reference_id
      )
    end

    def mark_read(notification)
      notification.mark_read!
    end

    def mark_all_read(user)
      Notification.where(user: user).unread.update_all(is_read: true, read_at: Time.current)
    end

    def unread_count(user)
      Notification.where(user: user).unread.count
    end

    # Notify a user about a pending workflow step
    def notify_workflow_pending(step_instance)
      instance = step_instance.workflow_instance

      notify(
        user: step_instance.assigned_to,
        title: "Action required: #{instance.entity_type.humanize} approval",
        body: "You have a pending #{instance.entity_type.humanize} to review (Step #{step_instance.workflow_step.step_order}).",
        type: "workflow_action",
        reference_type: "WorkflowInstance",
        reference_id: instance.id
      )
    end

    # Notify initiator about workflow completion
    def notify_workflow_completed(instance)
      notify(
        user: instance.initiated_by,
        title: "#{instance.entity_type.humanize} #{instance.status}",
        body: "Your #{instance.entity_type.humanize} request has been #{instance.status}.",
        type: "workflow_complete",
        reference_type: "WorkflowInstance",
        reference_id: instance.id
      )
    end
  end
end
