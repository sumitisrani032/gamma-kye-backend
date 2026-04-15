class AttendanceRegularizationService
  class RegularizationError < StandardError; end

  ENTITY_TYPE = "attendance_regularization".freeze

  class << self
    def request(employee:, attendance_record:, clock_in:, clock_out:, reason:)
      regularization = nil

      ActiveRecord::Base.transaction do
        regularization = AttendanceRegularization.create!(
          tenant: Current.tenant,
          employee: employee,
          attendance_record: attendance_record,
          original_clock_in: attendance_record.clock_in,
          original_clock_out: attendance_record.clock_out,
          requested_clock_in: clock_in,
          requested_clock_out: clock_out,
          reason: reason,
          status: "pending"
        )

        definition = WorkflowDefinition.active.for_entity(ENTITY_TYPE).first
        if definition
          instance = begin
            WorkflowService.start(
              definition: definition,
              entity_type: ENTITY_TYPE,
              entity_id: regularization.id,
            initiated_by: employee.user
            )
          rescue WorkflowService::ApproverNotFound => e
            raise RegularizationError, "Cannot submit regularization: #{e.message}. Please contact HR."
          end
          regularization.update!(workflow_instance: instance)
        end
      end

      regularization
    end

    def on_approval(regularization:, approved_by:)
      ActiveRecord::Base.transaction do
        regularization.update!(status: "approved", approved_by: approved_by, approved_at: Time.current)

        record = regularization.attendance_record
        record.update!(
          clock_in: regularization.requested_clock_in,
          clock_out: regularization.requested_clock_out,
          is_regularized: true,
          status: "regularized"
        )
        record.compute_hours!

        NotificationService.notify(
          user: regularization.employee.user,
          title: "Attendance regularization approved",
          body: "Your regularization request for #{record.date} has been approved.",
          type: "workflow_complete",
          reference_type: "AttendanceRegularization",
          reference_id: regularization.id
        )
      end
    end

    def on_rejection(regularization:)
      regularization.update!(status: "rejected")

      NotificationService.notify(
        user: regularization.employee.user,
        title: "Attendance regularization rejected",
        body: "Your regularization request for #{regularization.attendance_record.date} was rejected.",
        type: "workflow_complete",
        reference_type: "AttendanceRegularization",
        reference_id: regularization.id
      )
    end

    def on_workflow_complete(workflow_instance)
      regularization = AttendanceRegularization.find_by(workflow_instance_id: workflow_instance.id)
      return unless regularization

      case workflow_instance.status
      when "approved" then on_approval(regularization: regularization, approved_by: Current.user)
      when "rejected" then on_rejection(regularization: regularization)
      end
    end
  end
end
