class AttendanceRegularizationService
  include WorkflowRequestable

  class RegularizationError < StandardError; end

  ENTITY_TYPE = "attendance_regularization".freeze

  class << self
    # ── Required by WorkflowRequestable ──────────────────────
    def error_class      = RegularizationError
    def record_class     = AttendanceRegularization
    def record_label(r)  = "regularization request for #{r.attendance_record.date}"

    # Statuses that must not be overwritten by regularization.
    # On-leave, holiday, weekly-off, comp-off are protected system states.
    PROTECTED_STATUSES = %w[on_leave holiday weekly_off comp_off].freeze
    REGULARIZABLE_STATUSES = %w[absent present half_day].freeze

    # ── Request regularization ───────────────────────────────
    def request(employee:, attendance_record:, clock_in:, clock_out:, reason:)
      raise RegularizationError, "Attendance record not found" if attendance_record.nil? || !attendance_record.persisted?
      raise RegularizationError, "You can only regularize your own attendance" if attendance_record.employee_id != employee.id

      validate_record_is_regularizable!(attendance_record)
      validate_times!(clock_in, clock_out)
      validate_no_cross_request_conflicts!(employee, attendance_record.date)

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

        initiate_workflow(regularization, employee)
      end

      regularization
    end

    # ── Cancel ───────────────────────────────────────────────
    def cancel(regularization:, reason: nil)
      cancel_request(regularization, reason: reason)
    end

    # ── Domain-specific: what happens after rejection ────────
    # The original attendance record is left untouched — the employee's actual
    # attendance still stands as it was (absent / late present). Rejection
    # notification is handled by the shared concern.
    def after_rejection(_regularization)
      # Intentionally empty.
    end

    # ── Domain-specific: what happens after approval ─────────
    def after_approval(regularization)
      record = regularization.attendance_record

      # Re-check — status may have changed between request and approval (e.g.,
      # HR marked the day as holiday/on_leave after the request was submitted).
      if PROTECTED_STATUSES.include?(record.status)
        raise RegularizationError,
              "Cannot regularize attendance: the day is now marked as #{record.status.humanize}. " \
              "Regularization is rejected to preserve leave/holiday records."
      end

      record.update!(
        clock_in: regularization.requested_clock_in,
        clock_out: regularization.requested_clock_out,
        is_regularized: true,
        status: "regularized"
      )
      record.compute_hours!
    end

    private

    def validate_record_is_regularizable!(record)
      if PROTECTED_STATUSES.include?(record.status)
        raise RegularizationError,
              "Cannot regularize a day marked as #{record.status.humanize}. " \
              "Apply for leave cancellation or contact HR if this is incorrect."
      end

      unless REGULARIZABLE_STATUSES.include?(record.status) || record.status == "regularized"
        raise RegularizationError,
              "This day's status (#{record.status}) is not eligible for regularization."
      end
    end

    def validate_times!(clock_in, clock_out)
      raise RegularizationError, "Clock-in time is required" if clock_in.blank?
      raise RegularizationError, "Clock-out time is required" if clock_out.blank?
      raise RegularizationError, "Clock-out must be after clock-in" if clock_out <= clock_in
    end

    # Delegates to RequestConflictService so leave/WFH/regularization share
    # one matrix of blocking rules — no drift between services.
    def validate_no_cross_request_conflicts!(employee, date)
      RequestConflictService.ensure_available!(
        employee: employee, date: date, for_operation: :regularization
      )
    rescue RequestConflictService::ConflictError => e
      raise RegularizationError, e.message
    end
  end
end
