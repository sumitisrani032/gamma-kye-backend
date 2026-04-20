class WorkflowService
  class WorkflowError < StandardError; end
  class InvalidTransition < WorkflowError; end
  class ApproverNotFound < WorkflowError; end

  # Seniority ranks for system roles. Higher rank = more senior.
  # When initiator's highest rank >= a role-based step's required rank, that step is auto-skipped.
  ROLE_RANKS = {
    "Tenant Admin"       => 100,
    "HR Director"        => 80,
    "HR Manager"         => 60,
    "Department Manager" => 40,
    "Employee"           => 20
  }.freeze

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
      validate_can_act!(step_instance, user)

      ActiveRecord::Base.transaction do
        step_instance.update!(
          status: "approved",
          comments: comments,
          acted_at: Time.current
        )

        advance_workflow(step_instance.workflow_instance)
      end

      step_instance.workflow_instance.reload
    end

    # Reject the current pending step
    def reject_step(step_instance:, user:, comments: nil)
      validate_can_act!(step_instance, user)

      ActiveRecord::Base.transaction do
        step_instance.update!(
          status: "rejected",
          comments: comments,
          acted_at: Time.current
        )

        handle_rejection(step_instance)
      end

      step_instance.workflow_instance.reload
    end

    # Cancel an active workflow
    def cancel(instance:)
      raise InvalidTransition, "Cannot cancel a completed workflow" if instance.completed?

      ActiveRecord::Base.transaction do
        instance.workflow_step_instances.pending.update_all(status: "skipped")
        instance.update!(status: "cancelled", completed_at: Time.current)
      end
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
      user = User.joins(:roles)
                 .where(roles: { name: role_name, tenant_id: instance.tenant_id })
                 .where.not(id: excluded_ids)
                 .first
      unless user
        raise ApproverNotFound,
              "No eligible user with role '#{role_name}' found (excluding the requester and previous approvers). " \
              "Please assign this role to another user or update the workflow."
      end
      user
    end

    def resolve_reporting_manager(instance)
      employee = Employee.find_by(user_id: instance.initiated_by_id)
      raise ApproverNotFound, "Employee record not found for initiator" unless employee
      manager = employee.reporting_manager
      raise ApproverNotFound, "Reporting manager not assigned" unless manager
      manager.user
    end

    def resolve_department_head(instance)
      employee = Employee.find_by(user_id: instance.initiated_by_id)
      raise ApproverNotFound, "Employee record not found for initiator" unless employee
      dept = employee.department
      raise ApproverNotFound, "Department not assigned" unless dept
      head = dept.head_employee
      raise ApproverNotFound, "Department head not assigned" unless head
      head.user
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

    def trigger_entity_callback(instance)
      callback = ENTITY_CALLBACKS[instance.entity_type]
      callback&.call(instance)
    rescue => e
      Rails.logger.error("Workflow callback failed for #{instance.entity_type}: #{e.message}")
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
        create_next_step_instance(instance, prev_order)
      when "skip"
        advance_workflow(instance)
      end
    end

    def create_next_step_instance(instance, step_order)
      step = instance.workflow_definition.workflow_steps.find_by!(step_order: step_order)

      if skip_step_for_senior_initiator?(step, instance)
        WorkflowStepInstance.create!(
          workflow_instance: instance,
          workflow_step: step,
          status: "skipped",
          comments: "Auto-skipped: initiator already holds an equal or more senior role.",
          acted_at: Time.current
        )
        advance_workflow(instance)
        return
      end

      assignee = resolve_approver(step, instance)

      step_instance = WorkflowStepInstance.create!(
        workflow_instance: instance,
        workflow_step: step,
        assigned_to: assignee,
        status: "pending"
      )

      notify_approver(instance, step_instance)
      step_instance
    end

    # Only applies to role-based steps. Reporting-manager and department-head
    # steps are NOT auto-skipped — those reflect org structure, not role seniority.
    def skip_step_for_senior_initiator?(step, instance)
      return false unless step.approver_type.start_with?("role:")

      required_role = step.approver_type.sub("role:", "")
      required_rank = ROLE_RANKS[required_role]
      return false unless required_rank

      initiator_rank = initiator_highest_rank(instance.initiated_by)
      return false unless initiator_rank

      initiator_rank >= required_rank
    end

    def initiator_highest_rank(user)
      user.roles.pluck(:name).filter_map { |n| ROLE_RANKS[n] }.max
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
