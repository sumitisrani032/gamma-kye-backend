module Api
  module V1
    class AttendanceController < Api::BaseController
      def index
        employee = current_user.employee
        return render_error("Employee profile not found", status: :not_found) unless employee

        records = employee.attendance_records.order(date: :desc)
        records = records.for_month(params[:year].to_i, params[:month].to_i) if params[:year].present? && params[:month].present?

        # Attendance log is a historical view: only show past + today by default.
        # Future-dated rows exist only as side effects of approved leave/WFH and
        # belong on the calendar, not the attendance log. Opt in with ?include_future=true
        # for cases that need them (e.g. admin reports).
        unless params[:include_future] == "true"
          records = records.where("date <= ?", Date.current)
        end

        records = records.limit(params.fetch(:limit, 31).to_i)

        render_success(attendance_records: records.map { |r| AttendanceRecordSerializer.basic(r) })
      end

      def today
        employee = current_user.employee
        return render_error("Employee profile not found", status: :not_found) unless employee

        record = employee.attendance_records.for_date(Date.current).includes(:sessions).first

        render_success(
          state: AttendanceService.current_state(employee: employee),
          attendance: record ? AttendanceRecordSerializer.detailed(record) : nil
        )
      end

      def clock_in
        employee = current_user.employee
        return render_error("Employee profile not found", status: :not_found) unless employee

        record = AttendanceService.clock_in(
          employee: employee,
          timestamp: parse_timestamp(params[:timestamp]),
          source: params.fetch(:source, "web"),
          work_mode: params[:work_mode]
        )
        render_success(message: "Clocked in", attendance: AttendanceRecordSerializer.basic(record))
      rescue AttendanceService::AttendanceError, ArgumentError => e
        render_error(e.message, status: :unprocessable_entity)
      end

      def clock_out
        employee = current_user.employee
        return render_error("Employee profile not found", status: :not_found) unless employee

        record = AttendanceService.clock_out(
          employee: employee,
          timestamp: parse_timestamp(params[:timestamp])
        )
        render_success(message: "Clocked out", attendance: AttendanceRecordSerializer.basic(record))
      rescue AttendanceService::AttendanceError, ArgumentError => e
        render_error(e.message, status: :unprocessable_entity)
      end

      def monthly_summary
        employee = current_user.employee
        return render_error("Employee profile not found", status: :not_found) unless employee

        year = params.fetch(:year, Date.current.year).to_i
        month = params.fetch(:month, Date.current.month).to_i
        summary = AttendanceService.generate_monthly_summary(employee: employee, year: year, month: month)
        render_success(attendance_summary: AttendanceSummarySerializer.basic(summary))
      end

      # ── WFH (integrated into attendance) ───────────────────
      def request_wfh
        employee = current_user.employee
        return render_error("Employee profile not found", status: :not_found) unless employee

        wfh_request = WfhService.apply(
          employee: employee,
          date: Date.parse(params[:date]),
          reason: params[:reason]
        )

        render_created(
          message: wfh_request.status == "approved" ? "WFH marked for #{wfh_request.date}" : "WFH request submitted for approval",
          wfh_request: WfhRequestSerializer.basic(wfh_request)
        )
      rescue WfhService::WfhError => e
        render_error(e.message, status: :unprocessable_entity)
      end

      def cancel_wfh
        employee = current_user.employee
        return render_error("Employee profile not found", status: :not_found) unless employee

        wfh_request = employee.wfh_requests.find(params[:id])
        WfhService.cancel(wfh_request: wfh_request, reason: params[:reason])
        render_success(message: "WFH request cancelled", wfh_request: WfhRequestSerializer.basic(wfh_request.reload))
      rescue WfhService::WfhError => e
        render_error(e.message, status: :unprocessable_entity)
      end

      def wfh_requests
        employee = current_user.employee
        return render_error("Employee profile not found", status: :not_found) unless employee

        requests = employee.wfh_requests.order(date: :desc)
        requests = requests.where(status: params[:status]) if params[:status].present?
        requests = requests.for_month(params[:year].to_i, params[:month].to_i) if params[:year].present? && params[:month].present?

        render_success(wfh_requests: requests.map { |r| WfhRequestSerializer.basic(r) })
      end

      def wfh_policy
        employee = current_user.employee
        return render_error("Employee profile not found", status: :not_found) unless employee

        policy = WfhService.policy_for(employee: employee)

        if policy
          render_success(wfh_policy: WfhPolicySerializer.employee_view(policy))
        else
          render_success(wfh_policy: nil, message: "No WFH policy applicable to you")
        end
      end

      private

      # Parse a client-supplied timestamp safely. ArgumentError is rescued in
      # the action and converted to a 422 instead of bubbling up as a 500.
      def parse_timestamp(value)
        return Time.current if value.blank?
        Time.parse(value.to_s)
      rescue ArgumentError
        raise ArgumentError, "Invalid timestamp format: #{value.inspect}. Use ISO 8601."
      end
    end
  end
end
