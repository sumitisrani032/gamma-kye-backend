# Aggregates all requests an employee has submitted — leave, WFH, attendance
# regularization — into a single normalized list for the "My Requests" page.
#
# Each entry has the same shape so the frontend can render one list without
# caring about the underlying model.
class MyRequestsService
  SUPPORTED_TYPES = %w[leave_request wfh_request attendance_regularization].freeze

  class << self
    # Returns an array of normalized request hashes, newest first.
    def fetch(employee:, status: nil, type: nil, from: nil, to: nil)
      types = Array(type).presence || SUPPORTED_TYPES
      types &= SUPPORTED_TYPES  # filter to supported

      rows = []
      rows.concat(leave_requests(employee, status, from, to)) if types.include?("leave_request")
      rows.concat(wfh_requests(employee, status, from, to))   if types.include?("wfh_request")
      rows.concat(regularizations(employee, status, from, to)) if types.include?("attendance_regularization")

      rows.sort_by { |r| r[:submitted_at] }.reverse
    end

    private

    def leave_requests(employee, status, from, to)
      scope = employee.leave_requests.includes(:leave_type, :workflow_instance)
      scope = scope.where(status: status) if status.present?
      scope = scope.where("end_date >= ?", from)   if from.present?
      scope = scope.where("start_date <= ?", to)   if to.present?

      scope.map do |lr|
        {
          id: lr.id,
          type: "leave_request",
          title: leave_title(lr),
          subtitle: lr.reason,
          start_date: lr.start_date,
          end_date: lr.end_date,
          date_range_label: format_range(lr.start_date, lr.end_date),
          number_of_days: lr.number_of_days,
          status: lr.status,
          submitted_at: lr.created_at,
          approved_at: lr.approved_at,
          cancelled_at: lr.cancelled_at,
          workflow_instance_id: lr.workflow_instance_id,
          meta: {
            leave_type_code: lr.leave_type.code,
            leave_type_name: lr.leave_type.name,
            color_code: lr.leave_type.color_code,
            start_half: lr.start_half,
            end_half: lr.end_half
          }
        }
      end
    end

    def wfh_requests(employee, status, from, to)
      scope = employee.wfh_requests.includes(:wfh_policy, :workflow_instance)
      scope = scope.where(status: status) if status.present?
      scope = scope.where("date >= ?", from) if from.present?
      scope = scope.where("date <= ?", to)   if to.present?

      scope.map do |r|
        {
          id: r.id,
          type: "wfh_request",
          title: "Work From Home",
          subtitle: r.reason,
          start_date: r.date,
          end_date: r.date,
          date_range_label: r.date.strftime("%d %b %Y"),
          number_of_days: 1,
          status: r.status,
          submitted_at: r.created_at,
          approved_at: r.approved_at,
          cancelled_at: r.cancelled_at,
          workflow_instance_id: r.workflow_instance_id,
          meta: {
            policy_name: r.wfh_policy&.name
          }
        }
      end
    end

    def regularizations(employee, status, from, to)
      scope = employee.attendance_regularizations.includes(:attendance_record, :workflow_instance)
      scope = scope.where(status: status) if status.present?
      if from.present? || to.present?
        scope = scope.joins(:attendance_record)
        scope = scope.where("attendance_records.date >= ?", from) if from.present?
        scope = scope.where("attendance_records.date <= ?", to)   if to.present?
      end

      scope.map do |reg|
        date = reg.attendance_record.date
        {
          id: reg.id,
          type: "attendance_regularization",
          title: "Attendance Regularization",
          subtitle: reg.reason,
          start_date: date,
          end_date: date,
          date_range_label: date.strftime("%d %b %Y"),
          number_of_days: 1,
          status: reg.status,
          submitted_at: reg.created_at,
          approved_at: reg.approved_at,
          cancelled_at: nil,
          workflow_instance_id: reg.workflow_instance_id,
          meta: {
            original_clock_in: reg.original_clock_in,
            original_clock_out: reg.original_clock_out,
            requested_clock_in: reg.requested_clock_in,
            requested_clock_out: reg.requested_clock_out
          }
        }
      end
    end

    def leave_title(lr)
      "#{pretty_days(lr.number_of_days)} #{lr.leave_type.code}"
    end

    def pretty_days(days)
      days == days.to_i ? "#{days.to_i} day#{'s' if days.to_i != 1}" : format("%.1f days", days)
    end

    def format_range(start_date, end_date)
      return start_date.strftime("%d %b %Y") if start_date == end_date
      "#{start_date.strftime('%d %b')} – #{end_date.strftime('%d %b %Y')}"
    end
  end
end
