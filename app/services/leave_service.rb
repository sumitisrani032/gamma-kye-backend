class LeaveService
  include WorkflowRequestable

  class LeaveError < StandardError; end
  class InsufficientBalance < LeaveError; end
  class OverlappingRequest < LeaveError; end
  class PolicyViolation < LeaveError; end

  ENTITY_TYPE = "leave_request".freeze

  class << self
    # ── Required by WorkflowRequestable ──────────────────────
    def error_class      = LeaveError
    def record_class     = LeaveRequest
    def record_label(r)  = "#{r.leave_type.name} request (#{r.start_date} to #{r.end_date})"

    # ── Apply for leave ──────────────────────────────────────
    def apply(employee:, leave_type_id:, start_date:, end_date:, start_half: nil, end_half: nil, reason: nil)
      leave_type = LeaveType.find(leave_type_id)

      validate_policy!(employee, leave_type, start_date, end_date)
      validate_no_cross_request_conflicts!(employee, start_date, end_date)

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

        initiate_workflow(leave_request, employee)
      end

      leave_request
    end

    # ── Cancel ───────────────────────────────────────────────
    # Supports two paths:
    #   1. Pending request → cancel + cancel workflow (shared via WorkflowRequestable)
    #   2. Approved request with future start_date → refund balance, unmark attendance, notify
    #      (approved requests that have already started cannot be cancelled — contact HR)
    def cancel(leave_request:, reason:)
      case leave_request.status
      when "pending"
        cancel_request(leave_request, reason: reason)
      when "approved"
        cancel_approved(leave_request, reason: reason)
      else
        raise LeaveError, "Cannot cancel a #{leave_request.status} leave request"
      end
    end

    def cancel_approved(leave_request, reason:)
      if leave_request.start_date <= Date.current
        raise LeaveError,
              "Cannot cancel a leave that has already started. " \
              "Contact HR if you returned early."
      end

      ActiveRecord::Base.transaction do
        leave_request.update!(
          status: "cancelled",
          cancelled_at: Time.current,
          cancellation_reason: reason
        )

        refund_balance(leave_request)
        restore_attendance_from_leave(leave_request)

        NotificationService.notify(
          user: leave_request.employee.user,
          title: "Leave cancelled",
          body: "Your #{record_label(leave_request)} has been cancelled and balance refunded.",
          type: "workflow_complete",
          reference_type: "LeaveRequest",
          reference_id: leave_request.id
        )
      end
    end

    # ── Domain-specific: what happens after approval ─────────
    def after_approval(leave_request)
      deduct_balance(leave_request)
      cancel_conflicting_wfh(leave_request)
      mark_attendance_on_leave(leave_request)
    end

    # ── Domain-specific: what happens after rejection ────────
    # No balance to refund (none was deducted), no attendance to restore.
    # The shared concern already sends a "rejected" notification — this hook
    # is a no-op for leave but documented for clarity.
    def after_rejection(_leave_request)
      # Intentionally empty.
    end

    private

    def validate_policy!(employee, leave_type, start_date, end_date)
      raise PolicyViolation, "Start date cannot be after end date" if start_date > end_date

      # Past-date guard. Only allow back-dated applications for leave types that
      # explicitly opt in (e.g., Sick Leave with doctor's note applied after the fact).
      unless leave_type.allow_backdated_application?
        raise PolicyViolation, "Cannot apply for leave on past dates" if start_date < Date.current
      end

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

    # Delegates all cross-request conflict checks to RequestConflictService
    # so leave, WFH, regularization rules stay in sync and one table of
    # blocking rules is the source of truth.
    def validate_no_cross_request_conflicts!(employee, start_date, end_date)
      (start_date..end_date).each do |date|
        RequestConflictService.ensure_available!(
          employee: employee, date: date, for_operation: :leave
        )
      rescue RequestConflictService::ConflictError => e
        raise OverlappingRequest, "#{e.message} (on #{date.strftime('%d %b %Y')})"
      end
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

    def refund_balance(leave_request)
      balance = LeaveBalance.find_by(
        employee: leave_request.employee,
        leave_type: leave_request.leave_type,
        year: leave_request.start_date.year
      )
      return unless balance

      balance.with_lock do
        balance.used = [ balance.used - leave_request.number_of_days, 0 ].max
        balance.recalculate!
      end
    end

    def restore_attendance_from_leave(leave_request)
      employee = leave_request.employee
      (leave_request.start_date..leave_request.end_date).each do |date|
        record = AttendanceRecord.where(
          tenant: leave_request.tenant,
          employee: employee,
          date: date,
          status: "on_leave"
        ).lock.first
        next unless record

        # Restore to the date's true underlying status. If the date is also
        # a holiday or weekly off, those system states must be preserved —
        # blanket "absent" would lose that information and ghost-block future
        # actions via RequestConflictService.
        new_status =
          if HolidayService.holiday?(employee: employee, date: date)
            "holiday"
          elsif HolidayService.weekly_off?(employee: employee, date: date)
            "weekly_off"
          else
            "absent"
          end

        record.update!(status: new_status, source: "system")
      end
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

    # Leave takes precedence over WFH: when leave is approved for a date,
    # any pending or approved WFH request on that date is cancelled so the
    # employee's attendance reflects "on leave" (not WFH).
    def cancel_conflicting_wfh(leave_request)
      WfhRequest.where(
        tenant: leave_request.tenant,
        employee: leave_request.employee,
        date: leave_request.start_date..leave_request.end_date,
        status: %w[pending approved]
      ).find_each do |wfh|
        wfh.update!(
          status: "cancelled",
          cancelled_at: Time.current,
          cancellation_reason: "Auto-cancelled: leave approved for this date"
        )
        if wfh.workflow_instance && wfh.workflow_instance.status.in?(%w[pending in_progress])
          WorkflowService.cancel(instance: wfh.workflow_instance)
        end
      end
    end
  end
end
