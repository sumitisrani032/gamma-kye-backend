class WorkflowService
  class WorkflowError < StandardError; end
  class InvalidTransition < WorkflowError; end
  class ApproverNotFound < WorkflowError; end

  class << self
    # Start a new workflow instance for an entity
    def start(definition:, entity_type:, entity_id:, initiated_by:)
      raise WorkflowError, "Workflow definition is not active" unless definition.active?
      raise WorkflowError, "Workflow has no steps defined" if definition.workflow_steps.empty?

      instance = nil

      ActiveRecord::Base.transaction do
        instance = WorkflowInstance.create!(
          workflow_definition: definition,
          tenant: Current.tenant,
          entity_type: entity_type,
          entity_id: entity_id,
          initiated_by: initiated_by,
          current_step_order: 1,
          status: "in_progress"
        )

        create_next_step_instance(instance, 1)
      end

      instance
    end

    # Approve the current pending step
    def approve_step(step_instance:, user:, comments: nil)
      ActiveRecord::Base.transaction do
        # Lock the row first so concurrent approve/reject calls serialize.
        # validate_can_act! is then re-checked under the lock to prevent the
        # race where two requests both pass the initial check before either updates.
        step_instance.lock!
        validate_can_act!(step_instance, user)

        step_instance.update!(
          status: "approved",
          comments: comments,
          acted_at: Time.current
        )

        audit_workflow_action(step_instance.workflow_instance, "approve_step",
                              user: user, step: step_instance, comments: comments)

        advance_workflow(step_instance.workflow_instance)
      end

      step_instance.workflow_instance.reload
    end

    # Reject the current pending step
    def reject_step(step_instance:, user:, comments: nil)
      ActiveRecord::Base.transaction do
        step_instance.lock!
        validate_can_act!(step_instance, user)

        step_instance.update!(
          status: "rejected",
          comments: comments,
          acted_at: Time.current
        )

        audit_workflow_action(step_instance.workflow_instance, "reject_step",
                              user: user, step: step_instance, comments: comments)

        handle_rejection(step_instance)
      end

      step_instance.workflow_instance.reload
    end

    # Cancel an active workflow.
    # Idempotent: if already cancelled, no-op. If already approved/rejected, raises
    # so callers can surface a clean 422 explaining the state mismatch.
    def cancel(instance:)
      return instance if instance.status == "cancelled"

      if instance.status.in?(%w[approved rejected])
        raise InvalidTransition,
              "This workflow has already been #{instance.status} and cannot be cancelled."
      end

      ActiveRecord::Base.transaction do
        instance.workflow_step_instances.pending.update_all(status: "skipped")
        instance.update!(status: "cancelled", completed_at: Time.current)

        audit_workflow_action(instance, "cancel_workflow", user: Current.user)
      end

      instance
    end

    # Per-entity cancellation handlers. Each entity type knows how to cancel
    # itself AND its workflow (services already handle both via cancel_request).
    # When a user cancels via the workflow detail page, we route through the
    # entity service so business rules (balance refund, attendance restore,
    # WFH→office reversal) all fire.
    ENTITY_CANCEL_HANDLERS = {
      "leave_request" => ->(instance, reason) {
        record = LeaveRequest.find_by(id: instance.entity_id)
        LeaveService.cancel(leave_request: record, reason: reason) if record
      },
      "wfh_request" => ->(instance, reason) {
        record = WfhRequest.find_by(id: instance.entity_id)
        WfhService.cancel(wfh_request: record, reason: reason) if record
      },
      "attendance_regularization" => ->(instance, reason) {
        record = AttendanceRegularization.find_by(id: instance.entity_id)
        AttendanceRegularizationService.cancel(regularization: record, reason: reason) if record
      }
    }.freeze

    # Cancel a workflow AND its underlying entity together.
    # Use this from controllers — it ensures entity + workflow stay in sync
    # so the My Requests view never lags behind the workflow detail view.
    def cancel_with_entity(instance:, reason: nil)
      handler = ENTITY_CANCEL_HANDLERS[instance.entity_type]
      if handler
        handler.call(instance, reason)
      else
        # Unknown entity type — fall back to workflow-only cancel.
        cancel(instance: instance)
      end
      instance.reload
    end

    def audit_workflow_action(instance, action, user:, step: nil, comments: nil)
      AuditLogService.log(
        action: action,
        resource_type: "WorkflowInstance",
        resource_id: instance.id,
        user: user,
        changes_data: {
          entity_type: instance.entity_type,
          entity_id: instance.entity_id,
          step_order: step&.workflow_step&.step_order,
          comments: comments
        }.compact
      )
    end

    # Resolve who should approve a given step
    def resolve_approver(step, instance)
      excluded_ids = excluded_approver_ids(instance)

      user = case step.approver_type
      when "specific_user"
             resolve_specific_user(step)
      when /\Arole:/
             resolve_role_approver(step, instance, excluded_ids)
      when "reporting_manager"
             resolve_reporting_manager(instance)
      when "department_head"
             resolve_department_head(instance)
      else
             raise WorkflowError, "Unknown approver type: #{step.approver_type}"
      end

      if excluded_ids.include?(user.id)
        raise ApproverNotFound,
              "Cannot assign approval to #{user.full_name} — they initiated this request or have already acted on it. " \
              "Please configure a different approver in the workflow."
      end

      user
    end

    def excluded_approver_ids(instance)
      ids = [ instance.initiated_by_id ]
      ids += instance.workflow_step_instances
                     .where.not(status: %w[pending skipped])
                     .pluck(:assigned_to_id)
      ids.compact.uniq
    end

    def resolve_specific_user(step)
      user = User.find_by(id: step.approver_value)
      raise ApproverNotFound, "User #{step.approver_value} not found" unless user
      user
    end

    def resolve_role_approver(step, instance, excluded_ids)
      role_name = step.approver_type.sub("role:", "")

      # Distinguish "role doesn't exist at all" from "role exists but no eligible user".
      # Different root causes, different remediation by HR.
      role = Role.find_by(tenant_id: instance.tenant_id, name: role_name)
      unless role
        raise ApproverNotFound,
              "Workflow references role '#{role_name}' which does not exist in this tenant. " \
              "Either create the role or update the workflow step to use an existing role."
      end

      user = User.active
                 .joins(:roles)
                 .where(roles: { id: role.id })
                 .where.not(id: excluded_ids)
                 .first
      unless user
        raise ApproverNotFound,
              "No eligible active user with role '#{role_name}' found (excluding the requester and previous approvers). " \
              "Please assign this role to another user or update the workflow."
      end
      user
    end

    def resolve_reporting_manager(instance)
      employee = Employee.find_by(user_id: instance.initiated_by_id)
      raise ApproverNotFound, "Employee record not found for initiator" unless employee
      manager = employee.reporting_manager
      raise ApproverNotFound, "Reporting manager not assigned" unless manager
      ensure_active_approver!(manager.user, "reporting manager")
      manager.user
    end

    def resolve_department_head(instance)
      employee = Employee.find_by(user_id: instance.initiated_by_id)
      raise ApproverNotFound, "Employee record not found for initiator" unless employee
      dept = employee.department
      raise ApproverNotFound, "Department not assigned" unless dept
      head = dept.head_employee
      raise ApproverNotFound, "Department head not assigned" unless head
      ensure_active_approver!(head.user, "department head")
      head.user
    end

    def ensure_active_approver!(user, label)
      return if user&.status == "active"
      raise ApproverNotFound,
            "The configured #{label} is inactive or deactivated. Please assign a different one."
    end

    private

    def validate_can_act!(step_instance, user)
      raise InvalidTransition, "Step is not pending" unless step_instance.pending?
      raise InvalidTransition, "You are not assigned to this step" unless step_instance.assigned_to_id == user.id
    end

    ENTITY_CALLBACKS = {
      "leave_request" => ->(instance) { LeaveService.on_workflow_complete(instance) },
      "attendance_regularization" => ->(instance) { AttendanceRegularizationService.on_workflow_complete(instance) },
      "employee_document_submission" => ->(instance) { DocumentCollectionService.on_workflow_complete(instance) },
      "wfh_request" => ->(instance) { WfhService.on_workflow_complete(instance) }
    }.freeze

    # Callback errors MUST propagate. The outer transaction in approve_step /
    # reject_step depends on this to roll back the workflow status update when
    # a side effect (balance deduction, attendance marking) fails. Silencing
    # errors here produces workflows marked "approved" with no side effects.
    def trigger_entity_callback(instance)
      callback = ENTITY_CALLBACKS[instance.entity_type]
      return unless callback

      begin
        callback.call(instance)
      rescue => e
        Rails.logger.error("Workflow callback failed for #{instance.entity_type} (#{instance.id}): #{e.class}: #{e.message}")
        raise
      end
    end

    def advance_workflow(instance)
      next_order = instance.current_step_order + 1
      next_step = instance.workflow_definition.workflow_steps.find_by(step_order: next_order)

      if next_step
        instance.update!(current_step_order: next_order)
        create_next_step_instance(instance, next_order)
      else
        instance.update!(status: "approved", completed_at: Time.current)
        trigger_entity_callback(instance)
      end
    end

    def handle_rejection(step_instance)
      instance = step_instance.workflow_instance
      action = step_instance.workflow_step.action_on_reject

      case action
      when "terminate"
        instance.update!(status: "rejected", completed_at: Time.current)
        trigger_entity_callback(instance)
      when "send_back"
        prev_order = [ instance.current_step_order - 1, 1 ].max
        instance.update!(current_step_order: prev_order)
        create_next_step_instance(instance, prev_order, for_send_back: true)
      when "skip"
        advance_workflow(instance)
      end
    end

    def create_next_step_instance(instance, step_order, for_send_back: false)
      step = instance.workflow_definition.workflow_steps.find_by!(step_order: step_order)

      # Send-back routes back to the original approver of that step.
      # Skip-check and exclusion logic do not apply.
      if for_send_back
        assignee = previous_assignee_for(instance, step) || resolve_approver(step, instance)
        return create_pending_step(instance, step, assignee)
      end

      skip_reason = should_skip?(step, instance)
      if skip_reason
        record_skipped_step(instance, step, skip_reason)
        advance_workflow(instance)
        return
      end

      assignee = resolve_approver(step, instance)
      create_pending_step(instance, step, assignee)
    end

    def record_skipped_step(instance, step, reason)
      WorkflowStepInstance.create!(
        workflow_instance: instance,
        workflow_step: step,
        status: "skipped",
        comments: reason,
        acted_at: Time.current
      )
    end

    # Returns a human-readable skip reason, or nil if step should be assigned.
    def should_skip?(step, instance)
      if skip_step_for_senior_initiator?(step, instance)
        return "Auto-skipped: initiator already holds an equal or more senior role."
      end

      if step.approver_type == "reporting_manager" && initiator_has_no_manager?(instance)
        return "Auto-skipped: initiator has no reporting manager assigned."
      end

      if step.approver_type == "department_head" && initiator_is_department_head?(instance)
        return "Auto-skipped: initiator is the department head."
      end

      nil
    end

    def initiator_has_no_manager?(instance)
      employee = Employee.find_by(user_id: instance.initiated_by_id)
      return true unless employee
      employee.reporting_manager_id.blank?
    end

    def initiator_is_department_head?(instance)
      employee = Employee.find_by(user_id: instance.initiated_by_id)
      return false unless employee&.department
      employee.department.head_employee_id == employee.id
    end

    def create_pending_step(instance, step, assignee)
      step_instance = WorkflowStepInstance.create!(
        workflow_instance: instance,
        workflow_step: step,
        assigned_to: assignee,
        status: "pending"
      )
      notify_approver(instance, step_instance)
      step_instance
    end

    # Find the last non-pending assignee who acted on a step at this order.
    # Used for send-back so we route to the original approver.
    def previous_assignee_for(instance, step)
      prior = instance.workflow_step_instances
                      .where(workflow_step_id: step.id)
                      .where.not(status: "pending")
                      .where.not(assigned_to_id: nil)
                      .order(created_at: :desc)
                      .first
      prior&.assigned_to
    end

    # Only applies to role-based steps. Reporting-manager and department-head
    # steps are NOT auto-skipped — those reflect org structure, not role seniority.
    #
    # Ranks come from the `roles.rank` column (per-tenant, configurable).
    # A rank of 0 means "never outranks anyone", which is the default for custom roles.
    def skip_step_for_senior_initiator?(step, instance)
      return false unless step.approver_type.start_with?("role:")

      required_role_name = step.approver_type.sub("role:", "")
      required_role = Role.find_by(tenant_id: instance.tenant_id, name: required_role_name)
      return false unless required_role && required_role.rank.positive?

      initiator_rank = initiator_highest_rank(instance.initiated_by)
      initiator_rank >= required_role.rank
    end

    def initiator_highest_rank(user)
      user.roles.maximum(:rank) || 0
    end

    def notify_approver(instance, step_instance)
      initiator = instance.initiated_by
      initiator_name = initiator.employee&.full_name || initiator.full_name
      request_label = instance.entity_type.humanize.titleize

      NotificationService.notify(
        user: step_instance.assigned_to,
        title: "#{request_label} pending approval",
        body: "#{initiator_name} has submitted a #{request_label.downcase}. Please review.",
        type: "workflow_action",
        reference_type: "WorkflowInstance",
        reference_id: instance.id
      )
    rescue => e
      Rails.logger.error("Failed to notify approver for workflow #{instance.id}: #{e.message}")
    end
  end
end
