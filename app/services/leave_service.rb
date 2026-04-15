class LeaveService
  class LeaveError < StandardError; end
  class InsufficientBalance < LeaveError; end
  class OverlappingRequest < LeaveError; end
  class PolicyViolation < LeaveError; end

  ENTITY_TYPE = "leave_request".freeze

  class << self
    def apply(employee:, leave_type_id:, start_date:, end_date:, start_half: nil, end_half: nil, reason: nil)
      leave_type = LeaveType.find(leave_type_id)

      validate_policy!(employee, leave_type, start_date, end_date)
      validate_no_overlap!(employee, start_date, end_date)

      number_of_days = LeaveBalanceCalculator.calculate_leave_days(
        employee: employee, start_date: start_date, end_date: end_date,
        start_half: start_half, end_half: end_half
      )

      validate_balance!(employee, leave_type, number_of_days)

      leave_request = nil

      ActiveRecord::Base.transaction do
        leave_request = LeaveRequest.create!(
          tenant: Current.tenant,
          employee: employee,
          leave_type: leave_type,
          start_date: start_date,
          end_date: end_date,
          start_half: start_half,
          end_half: end_half,
          number_of_days: number_of_days,
          reason: reason,
          status: "pending"
        )

        start_workflow(leave_request, employee)
      end

      leave_request
    end

    def cancel(leave_request:, reason:)
      raise LeaveError, "Only pending requests can be cancelled" unless leave_request.status == "pending"

      ActiveRecord::Base.transaction do
        leave_request.update!(status: "cancelled", cancelled_at: Time.current, cancellation_reason: reason)

        if leave_request.workflow_instance
          WorkflowService.cancel(instance: leave_request.workflow_instance)
        end
      end
    end

    def on_approval(leave_request:)
      ActiveRecord::Base.transaction do
        leave_request.update!(status: "approved", approved_at: Time.current)

        deduct_balance(leave_request)
        mark_attendance_on_leave(leave_request)

        NotificationService.notify(
          user: leave_request.employee.user,
          title: "Leave request approved",
          body: "Your #{leave_request.leave_type.name} request (#{leave_request.start_date} to #{leave_request.end_date}) has been approved.",
          type: "workflow_complete",
          reference_type: "LeaveRequest",
          reference_id: leave_request.id
        )
      end
    end

    def on_rejection(leave_request:)
      leave_request.update!(status: "rejected")

      NotificationService.notify(
        user: leave_request.employee.user,
        title: "Leave request rejected",
        body: "Your #{leave_request.leave_type.name} request (#{leave_request.start_date} to #{leave_request.end_date}) was rejected.",
        type: "workflow_complete",
        reference_type: "LeaveRequest",
        reference_id: leave_request.id
      )
    end

    def on_workflow_complete(workflow_instance)
      leave_request = LeaveRequest.find_by(workflow_instance_id: workflow_instance.id)
      return unless leave_request

      case workflow_instance.status
      when "approved" then on_approval(leave_request: leave_request)
      when "rejected" then on_rejection(leave_request: leave_request)
      end
    end

    private

    def validate_policy!(employee, leave_type, start_date, end_date)
      # Check that a leave policy exists for this type and is applicable to the employee
      policy = LeavePolicy.active.effective_on(start_date)
                          .where(leave_type: leave_type)
                          .find { |p| p.applicable_to_employee?(employee) }

      raise PolicyViolation, "No active leave policy found for #{leave_type.name}. Contact HR." unless policy

      days = (end_date - start_date).to_i + 1

      if leave_type.min_days_before_application&.positive?
        if (start_date - Date.current).to_i < leave_type.min_days_before_application
          raise PolicyViolation, "Leave must be applied #{leave_type.min_days_before_application} days in advance"
        end
      end

      if leave_type.max_consecutive_days && days > leave_type.max_consecutive_days
        raise PolicyViolation, "Maximum #{leave_type.max_consecutive_days} consecutive days allowed"
      end

      if leave_type.gender_applicable.present? && employee.gender != leave_type.gender_applicable
        raise PolicyViolation, "This leave type is only for #{leave_type.gender_applicable} employees"
      end

      if policy.min_days_per_request && days < policy.min_days_per_request
        raise PolicyViolation, "Minimum #{policy.min_days_per_request} days required per request"
      end

      if policy.max_days_per_request && days > policy.max_days_per_request
        raise PolicyViolation, "Maximum #{policy.max_days_per_request} days allowed per request"
      end

      if policy.advance_days_required&.positive?
        if (start_date - Date.current).to_i < policy.advance_days_required
          raise PolicyViolation, "Leave must be applied #{policy.advance_days_required} days in advance"
        end
      end
    end

    def validate_no_overlap!(employee, start_date, end_date)
      overlapping = LeaveRequest.active.for_employee(employee.id)
                                .in_range(start_date, end_date)
      raise OverlappingRequest, "You have an overlapping leave request" if overlapping.exists?
    end

    def validate_balance!(employee, leave_type, days)
      available = LeaveBalanceCalculator.available_balance(employee: employee, leave_type: leave_type)

      if available < days && !leave_type.is_negative_balance_allowed
        raise InsufficientBalance, "Insufficient balance. Available: #{available}, Requested: #{days}"
      end

      if leave_type.is_negative_balance_allowed && leave_type.max_negative_days
        if (available - days).abs > leave_type.max_negative_days
          raise InsufficientBalance, "Exceeds maximum negative balance of #{leave_type.max_negative_days} days"
        end
      end
    end

    def start_workflow(leave_request, employee)
      definition = WorkflowDefinition.active.for_entity(ENTITY_TYPE).first
      return unless definition

      instance = begin
        WorkflowService.start(
          definition: definition,
          entity_type: ENTITY_TYPE,
          entity_id: leave_request.id,
          initiated_by: employee.user
        )
      rescue WorkflowService::ApproverNotFound => e
        raise LeaveError, "Cannot submit leave: #{e.message}. Please contact HR to assign your reporting manager."
      end

      leave_request.update!(workflow_instance: instance)
    end

    def deduct_balance(leave_request)
      balance = LeaveBalance.find_by(
        employee: leave_request.employee,
        leave_type: leave_request.leave_type,
        year: leave_request.start_date.year
      )
      return unless balance

      balance.with_lock do
        balance.used += leave_request.number_of_days
        balance.recalculate!
      end
    end

    def mark_attendance_on_leave(leave_request)
      (leave_request.start_date..leave_request.end_date).each do |date|
        next unless HolidayService.working_day?(employee: leave_request.employee, date: date)

        AttendanceService.mark_on_leave(employee: leave_request.employee, date: date)
      end
    end
  end
end
