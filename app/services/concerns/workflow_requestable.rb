# Shared workflow integration for request-based services.
#
# Any service that creates a request → sends it through the workflow engine
# → handles approval/rejection can include this concern to eliminate boilerplate.
#
# Services MUST define:
#   ENTITY_TYPE   — string matching WorkflowDefinition.entity_type (e.g., "leave_request")
#   error_class   — the service's error class (e.g., LeaveService::LeaveError)
#
# Services MUST implement:
#   after_approval(record)   — domain-specific side effects on approval
#   after_rejection(record)  — domain-specific side effects on rejection
#   record_class             — the ActiveRecord class (e.g., LeaveRequest)
#   record_label(record)     — human-readable label for notifications (e.g., "3 days CL")
#
module WorkflowRequestable
  extend ActiveSupport::Concern

  class_methods do
    # ── Start workflow or auto-approve ───────────────────────
    def initiate_workflow(record, employee)
      definition = WorkflowDefinition.active.for_entity(self::ENTITY_TYPE).first

      unless definition
        approve_directly(record)
        return
      end

      instance = begin
        WorkflowService.start(
          definition: definition,
          entity_type: self::ENTITY_TYPE,
          entity_id: record.id,
          initiated_by: employee.user
        )
      rescue WorkflowService::ApproverNotFound => e
        raise error_class, "Cannot submit request: #{e.message}. Please contact HR."
      end

      record.update!(workflow_instance: instance)

      # If the workflow completed synchronously (e.g. all steps auto-skipped),
      # the callback loaded a fresh copy of the record and updated its status
      # directly in the DB. The in-memory `record` passed by the caller is now
      # stale — reload it so controllers serializing the return value see the
      # final state (approved/rejected) rather than the initial "pending".
      record.reload
    end

    # ── Cancel a pending request ─────────────────────────────
    # Defends against drift between record.status and workflow.status:
    #   - If the record says "pending" but the workflow already finished,
    #     re-trigger the completion callback so the record syncs, then surface
    #     a friendly error explaining the user can't cancel the resolved request.
    def cancel_request(record, reason: nil)
      raise error_class, "Only pending requests can be cancelled" unless record.status == "pending"

      # Self-heal: workflow may have completed without the record sync (legacy
      # data from before the entity_id-based callback fix).
      if record.workflow_instance && record.workflow_instance.status.in?(%w[approved rejected])
        on_workflow_complete(record.workflow_instance)
        record.reload
        raise error_class,
              "This request was already #{record.status}. Refresh the page to see the latest status."
      end

      ActiveRecord::Base.transaction do
        record.update!(status: "cancelled", cancelled_at: Time.current, cancellation_reason: reason)
        begin
          WorkflowService.cancel(instance: record.workflow_instance) if record.workflow_instance
        rescue WorkflowService::InvalidTransition => e
          # Workflow finished between our check and the cancel call — same root cause.
          raise error_class, e.message
        end
      end
    end

    # ── Workflow completion callback (called by WorkflowService) ──
    #
    # IMPORTANT: We look up the record by `entity_id` (not `workflow_instance_id`)
    # because the workflow may complete synchronously inside `initiate_workflow`
    # when all steps auto-skip (e.g. CEO applies for leave — no reporting manager,
    # rank outranks every role step). In that case, the reverse link
    # `record.workflow_instance_id` is still nil at callback time, and a
    # reverse-link lookup would return nil → side effects silently skipped.
    def on_workflow_complete(workflow_instance)
      record = record_class.find_by(id: workflow_instance.entity_id)
      return unless record

      case workflow_instance.status
      when "approved" then handle_approval(record)
      when "rejected" then handle_rejection(record)
      end
    end

    private

    # ── Shared approval flow ─────────────────────────────────
    def handle_approval(record)
      ActiveRecord::Base.transaction do
        record.update!(status: "approved", approved_at: Time.current)
        after_approval(record)

        notify_employee(
          record,
          title: "#{request_type_label} approved",
          body: "Your #{record_label(record)} has been approved."
        )
      end
    end

    # ── Shared rejection flow ────────────────────────────────
    def handle_rejection(record)
      record.update!(status: "rejected")
      after_rejection(record)

      notify_employee(
        record,
        title: "#{request_type_label} rejected",
        body: "Your #{record_label(record)} was rejected."
      )
    end

    # ── Auto-approve (no workflow defined) ───────────────────
    def approve_directly(record)
      record.update!(status: "approved", approved_at: Time.current)
      after_approval(record)
    end

    # ── Notification helper ──────────────────────────────────
    def notify_employee(record, title:, body:)
      NotificationService.notify(
        user: record.employee.user,
        title: title,
        body: body,
        type: "workflow_complete",
        reference_type: record.class.name,
        reference_id: record.id
      )
    end

    # ── Override points (defaults) ───────────────────────────
    def request_type_label
      self::ENTITY_TYPE.humanize.titleize
    end

    def after_rejection(_record)
      # Override in service if needed
    end
  end
end
