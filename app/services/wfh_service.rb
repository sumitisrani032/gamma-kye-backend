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
    def cancel(wfh_request:, reason: nil)
      cancel_request(wfh_request, reason: reason)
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

      check_date_conflicts!(employee, date)

      existing = WfhRequest.active.find_by(tenant: Current.tenant, employee: employee, date: date)
      raise WfhError, "You already have a WFH request for this date" if existing
    end

    def wfh_enabled?
      settings = Current.tenant&.settings || {}
      settings["wfh_enabled"] == true || settings["wfh_enabled"] == "true"
    end

    def on_probation?(employee)
      employee.probation_end_date.present? && employee.probation_end_date > Date.current
    end

    def check_date_conflicts!(employee, date)
      if HolidayService.holiday?(employee: employee, date: date)
        raise WfhError, "Cannot request WFH on a holiday"
      end

      on_leave = employee.leave_requests.approved
                         .where("start_date <= ? AND end_date >= ?", date, date).exists?
      raise WfhError, "You have approved leave on this date" if on_leave

      shift = employee.current_shift
      if shift&.weekly_off?(date) || date.sunday?
        raise WfhError, "Cannot request WFH on a weekly off day"
      end
    end
  end
end
