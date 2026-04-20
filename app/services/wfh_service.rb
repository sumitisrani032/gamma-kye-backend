class WfhService
  include WorkflowRequestable

  class WfhError < StandardError; end

  ENTITY_TYPE = "wfh_request".freeze

  class << self
    # ── Required by WorkflowRequestable ──────────────────────
    def error_class      = WfhError
    def record_class     = WfhRequest
    def record_label(r)  = "WFH request for #{r.date}"

    # ── Apply for WFH on a specific date ─────────────────────
    def apply(employee:, date:, reason: nil)
      policy = resolve_and_validate!(employee, date)

      wfh_request = nil

      ActiveRecord::Base.transaction do
        wfh_request = WfhRequest.create!(
          tenant: Current.tenant,
          employee: employee,
          wfh_policy: policy,
          date: date,
          reason: reason,
          status: "pending"
        )

        if policy.requires_approval
          initiate_workflow(wfh_request, employee)
        else
          approve_directly(wfh_request)
        end
      end

      wfh_request
    end

    # ── Cancel ───────────────────────────────────────────────
    # Mirrors LeaveService.cancel:
    #   - pending → cancel + cancel workflow (shared concern)
    #   - approved + future date → cancel + restore attendance work_mode
    #   - approved + past/today → forbidden (employee already worked from home)
    def cancel(wfh_request:, reason: nil)
      case wfh_request.status
      when "pending"
        cancel_request(wfh_request, reason: reason)
      when "approved"
        cancel_approved(wfh_request, reason: reason)
      else
        raise WfhError, "Cannot cancel a #{wfh_request.status} WFH request"
      end
    end

    def cancel_approved(wfh_request, reason:)
      if wfh_request.date <= Date.current
        raise WfhError,
              "Cannot cancel a WFH that has already started. Contact HR if this needs adjustment."
      end

      ActiveRecord::Base.transaction do
        wfh_request.update!(
          status: "cancelled",
          cancelled_at: Time.current,
          cancellation_reason: reason
        )

        restore_attendance_work_mode(wfh_request)

        NotificationService.notify(
          user: wfh_request.employee.user,
          title: "WFH cancelled",
          body: "Your WFH request for #{wfh_request.date} has been cancelled.",
          type: "workflow_complete",
          reference_type: "WfhRequest",
          reference_id: wfh_request.id
        )
      end
    end

    # ── Public: resolve policy for an employee ───────────────
    def policy_for(employee:)
      WfhPolicy.resolve_for(employee: employee)
    end

    # ── Domain-specific: what happens after approval ─────────
    def after_approval(wfh_request)
      AttendanceService.mark_wfh(
        employee: wfh_request.employee,
        date: wfh_request.date,
        source: "request"
      )
    end

    # ── Domain-specific: what happens after rejection ────────
    # No attendance to restore (mark_wfh was never called for rejected requests).
    # Rejection notification is handled by the shared concern.
    def after_rejection(_wfh_request)
      # Intentionally empty.
    end

    # Reverse the work_mode change made by mark_wfh. Only acts on records
    # that were stamped by THIS request (work_mode_source: "request"); leaves
    # records modified by other paths (manual override, permanent WFH) untouched.
    #
    # Pessimistic lock prevents races with concurrent clock-in / clock-out
    # which also writes work_mode_source on the same row.
    def restore_attendance_work_mode(wfh_request)
      AttendanceRecord.transaction do
        record = AttendanceRecord.where(
          tenant: wfh_request.tenant,
          employee: wfh_request.employee,
          date: wfh_request.date
        ).lock.first
        return unless record
        return unless record.work_mode == "wfh" && record.work_mode_source == "request"

        record.update!(work_mode: "office", work_mode_source: "auto")
      end
    end

    private

    # ── Policy resolution + validation ───────────────────────
    def resolve_and_validate!(employee, date)
      unless wfh_enabled?
        raise WfhError, "WFH is not enabled for this organization"
      end

      if employee.permanent_wfh?
        raise WfhError, "You are a permanent WFH employee. No request needed — your attendance is auto-marked as WFH."
      end

      policy = WfhPolicy.resolve_for(employee: employee, date: date)
      raise WfhError, "No WFH policy applicable to you. Contact HR." unless policy

      validate_against_policy!(employee, date, policy)

      policy
    end

    def validate_against_policy!(employee, date, policy)
      if !policy.allowed_on_probation && on_probation?(employee)
        raise WfhError, "WFH is not available during probation period"
      end

      raise WfhError, "Cannot request WFH for past dates" if date < Date.current

      if policy.min_days_advance.positive? && (date - Date.current).to_i < policy.min_days_advance
        raise WfhError, "WFH must be requested #{policy.min_days_advance} day(s) in advance"
      end

      unless policy.allows_day?(date)
        raise WfhError, "WFH is not allowed on #{date.strftime('%A')}s per your policy"
      end

      if policy.max_wfh_per_month.positive?
        used = WfhRequest.where(tenant: Current.tenant, employee: employee)
                         .for_month(date.year, date.month)
                         .where(status: %w[pending approved]).count

        if used >= policy.max_wfh_per_month
          raise WfhError, "Monthly WFH limit reached (#{policy.max_wfh_per_month}/month). Used: #{used}"
        end
      end

      # All cross-request conflict checks (holiday, weekly off, existing leave,
      # existing WFH, existing regularization, worked days) go through the
      # centralized RequestConflictService so behavior stays consistent across
      # leave, WFH, and regularization flows.
      begin
        RequestConflictService.ensure_available!(
          employee: employee, date: date, for_operation: :wfh
        )
      rescue RequestConflictService::ConflictError => e
        raise WfhError, e.message
      end
    end

    def wfh_enabled?
      settings = Current.tenant&.settings || {}
      settings["wfh_enabled"] == true || settings["wfh_enabled"] == "true"
    end

    def on_probation?(employee)
      employee.probation_end_date.present? && employee.probation_end_date > Date.current
    end
  end
end
