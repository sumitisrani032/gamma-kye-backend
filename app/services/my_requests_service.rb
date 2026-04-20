# Aggregates all requests an employee has submitted — leave, WFH, attendance
# regularization — into a single normalized list for the "My Requests" page.
#
# Normalization shape is defined in RequestEntitySerializer so the same card
# format is reused for approvers (via WorkflowInstanceSerializer).
class MyRequestsService
  SUPPORTED_TYPES = %w[leave_request wfh_request attendance_regularization].freeze

  class << self
    # Returns an array of normalized request hashes, newest first.
    def fetch(employee:, status: nil, type: nil, from: nil, to: nil)
      types = Array(type).presence || SUPPORTED_TYPES
      types &= SUPPORTED_TYPES

      rows = []
      rows.concat(leave_rows(employee, status, from, to)) if types.include?("leave_request")
      rows.concat(wfh_rows(employee, status, from, to))   if types.include?("wfh_request")
      rows.concat(reg_rows(employee, status, from, to))   if types.include?("attendance_regularization")

      rows.sort_by { |r| r[:submitted_at] }.reverse
    end

    private

    def leave_rows(employee, status, from, to)
      scope = employee.leave_requests.includes(:leave_type, :workflow_instance)
      scope = scope.where(status: status) if status.present?
      scope = scope.where("end_date >= ?", from) if from.present?
      scope = scope.where("start_date <= ?", to) if to.present?
      scope.map { |lr| RequestEntitySerializer.from_leave_request(lr) }
    end

    def wfh_rows(employee, status, from, to)
      scope = employee.wfh_requests.includes(:wfh_policy, :workflow_instance)
      scope = scope.where(status: status) if status.present?
      scope = scope.where("date >= ?", from) if from.present?
      scope = scope.where("date <= ?", to) if to.present?
      scope.map { |r| RequestEntitySerializer.from_wfh_request(r) }
    end

    def reg_rows(employee, status, from, to)
      scope = employee.attendance_regularizations.includes(:attendance_record, :workflow_instance)
      scope = scope.where(status: status) if status.present?
      if from.present? || to.present?
        scope = scope.joins(:attendance_record)
        scope = scope.where("attendance_records.date >= ?", from) if from.present?
        scope = scope.where("attendance_records.date <= ?", to) if to.present?
      end
      scope.map { |reg| RequestEntitySerializer.from_regularization(reg) }
    end
  end
end
