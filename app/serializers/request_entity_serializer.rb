# Normalizes a single request entity (leave / WFH / regularization) into a
# flat shape so the same card/row UI can render any request type.
#
# Used by:
#   - MyRequestsService (employee's own requests list)
#   - WorkflowInstanceSerializer (approvers see request data inline with workflow)
#
# Keep this as the single source of truth for request card fields.
class RequestEntitySerializer
  class << self
    # Serialize by entity_type + entity_id. Returns nil if the entity no longer exists.
    # Falls back to a minimal shape for unknown entity types (so the response never breaks).
    def from_workflow(entity_type, entity_id)
      case entity_type
      when "leave_request"             then from_leave_request(LeaveRequest.find_by(id: entity_id))
      when "wfh_request"               then from_wfh_request(WfhRequest.find_by(id: entity_id))
      when "attendance_regularization" then from_regularization(AttendanceRegularization.find_by(id: entity_id))
      else
        nil
      end
    end

    # ── Leave ────────────────────────────────────────────────
    def from_leave_request(lr)
      return nil unless lr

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
          leave_type_code: lr.leave_type&.code,
          leave_type_name: lr.leave_type&.name,
          color_code: lr.leave_type&.color_code,
          start_half: lr.start_half,
          end_half: lr.end_half
        }
      }
    end

    # ── WFH ──────────────────────────────────────────────────
    def from_wfh_request(r)
      return nil unless r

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

    # ── Regularization ───────────────────────────────────────
    def from_regularization(reg)
      return nil unless reg

      date = reg.attendance_record&.date
      {
        id: reg.id,
        type: "attendance_regularization",
        title: "Attendance Regularization",
        subtitle: reg.reason,
        start_date: date,
        end_date: date,
        date_range_label: date&.strftime("%d %b %Y"),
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

    private

    def leave_title(lr)
      code = lr.leave_type&.code || "Leave"
      "#{pretty_days(lr.number_of_days)} #{code}"
    end

    def pretty_days(days)
      return "0 days" unless days
      days == days.to_i ? "#{days.to_i} day#{'s' if days.to_i != 1}" : format("%.1f days", days)
    end

    def format_range(start_date, end_date)
      return nil unless start_date && end_date
      return start_date.strftime("%d %b %Y") if start_date == end_date
      "#{start_date.strftime('%d %b')} – #{end_date.strftime('%d %b %Y')}"
    end
  end
end
