# Centralized guard for detecting conflicts between leave / WFH / regularization
# requests and other system states (holidays, weekly offs, existing attendance).
#
# ONE place to define the "can I book this date?" rules so all request services
# behave consistently. If you add a new request type, extend here — don't duplicate
# the checks in each service.
#
# Usage:
#   RequestConflictService.ensure_available!(
#     employee: emp, date: date, for_operation: :leave
#   )
#   # raises RequestConflictService::ConflictError with clear message if blocked
#
# Exclude-self (for updates):
#   RequestConflictService.ensure_available!(
#     employee: emp, date: date, for_operation: :leave,
#     exclude: { type: :leave, id: existing_leave_request.id }
#   )
class RequestConflictService
  class ConflictError < StandardError
    attr_reader :conflicts
    def initialize(message, conflicts: [])
      super(message)
      @conflicts = conflicts
    end
  end

  # Every "reservation" type a date can have. Keep keys stable — services and
  # tests reference them.
  TYPE_HOLIDAY        = :holiday
  TYPE_WEEKLY_OFF     = :weekly_off
  TYPE_LEAVE          = :leave
  TYPE_WFH            = :wfh
  TYPE_REGULARIZATION = :regularization
  TYPE_ATTENDANCE     = :attendance

  # For each operation, declare which existing-state types block it.
  # Nil matrix entry = that type does not block.
  # Proc entry = context-sensitive (gets the reservation hash).
  BLOCKING_MATRIX = {
    leave: {
      TYPE_HOLIDAY        => ->(_r) { true },
      TYPE_WEEKLY_OFF     => ->(_r) { true },
      TYPE_LEAVE          => ->(_r) { true },
      TYPE_WFH            => ->(_r) { true },
      TYPE_REGULARIZATION => ->(_r) { true },
      # Block only attendance statuses indicating the employee worked that day.
      # Do NOT block on "on_leave" here — active LEAVE check above already covers
      # that, and a stale on_leave attendance (orphaned after a leave cancel)
      # would otherwise ghost-block a new legitimate application.
      TYPE_ATTENDANCE     => ->(r)  { r[:status].in?(%w[present half_day regularized]) }
    },
    wfh: {
      TYPE_HOLIDAY        => ->(_r) { true },
      TYPE_WEEKLY_OFF     => ->(_r) { true },
      TYPE_LEAVE          => ->(_r) { true },
      TYPE_WFH            => ->(_r) { true },
      # WFH is always for today or future; past-date attendance shouldn't block it.
      # Today's attendance (already clocked in as office) shouldn't block today's
      # WFH request either — user may be requesting retroactive WFH for today.
      # So no attendance check here.
      TYPE_ATTENDANCE     => ->(_r) { false }
    },
    regularization: {
      TYPE_HOLIDAY        => ->(_r) { true },
      TYPE_WEEKLY_OFF     => ->(_r) { true },
      TYPE_LEAVE          => ->(_r) { true },
      # Approved WFH is COMPATIBLE — regularizing a WFH day is the normal flow.
      # Pending WFH is unusual but not blocking (user might have approved-WFH-that-became-pending-cancel).
      TYPE_WFH            => ->(r)  { false },
      TYPE_REGULARIZATION => ->(_r) { true }
      # TYPE_ATTENDANCE check not needed — regularization is initiated from an
      # existing attendance record, so it targets that record specifically.
    }
  }.freeze

  class << self
    # Raise if any blocking conflict exists for this operation on this date.
    def ensure_available!(employee:, date:, for_operation:, exclude: nil)
      operation = for_operation.to_sym
      raise ArgumentError, "Unknown operation: #{operation}" unless BLOCKING_MATRIX.key?(operation)

      reservations = reservations_on(employee: employee, date: date)
      reservations = filter_excluded(reservations, exclude)

      conflicts = reservations.select { |r| blocks?(operation, r) }
      return if conflicts.empty?

      messages = conflicts.map { |c| c[:description] }
      raise ConflictError.new(
        "Cannot proceed — #{messages.join('; ')}",
        conflicts: conflicts
      )
    end

    # Returns list of reservations on a date. Used by ensure_available! and
    # available externally for "why can't I apply?" hints in the UI.
    def reservations_on(employee:, date:)
      reservations = []

      if HolidayService.holiday?(employee: employee, date: date)
        holiday = HolidayService.holidays_for_employee(employee: employee, start_date: date, end_date: date).first
        reservations << { type: TYPE_HOLIDAY, description: "Holiday: #{holiday&.name}", id: holiday&.id }
      end

      if HolidayService.weekly_off?(employee: employee, date: date)
        reservations << { type: TYPE_WEEKLY_OFF, description: "Weekly off" }
      end

      active_leaves_on(employee, date).each do |lr|
        reservations << {
          type: TYPE_LEAVE, id: lr.id, status: lr.status,
          description: "#{lr.status.capitalize} #{lr.leave_type&.name || 'leave'} request"
        }
      end

      if (wfh = active_wfh_on(employee, date))
        reservations << {
          type: TYPE_WFH, id: wfh.id, status: wfh.status,
          description: "#{wfh.status.capitalize} WFH request"
        }
      end

      if (reg = active_regularization_on(employee, date))
        reservations << {
          type: TYPE_REGULARIZATION, id: reg.id, status: reg.status,
          description: "#{reg.status.capitalize} regularization request"
        }
      end

      if (rec = employee.attendance_records.find_by(date: date))
        reservations << {
          type: TYPE_ATTENDANCE, id: rec.id, status: rec.status,
          description: "Attendance marked as #{rec.status.humanize}"
        }
      end

      reservations
    end

    private

    def blocks?(operation, reservation)
      rule = BLOCKING_MATRIX[operation][reservation[:type]]
      return false unless rule
      rule.call(reservation)
    end

    def filter_excluded(reservations, exclude)
      return reservations unless exclude && exclude[:type] && exclude[:id]
      reservations.reject { |r| r[:type] == exclude[:type].to_sym && r[:id] == exclude[:id] }
    end

    def active_leaves_on(employee, date)
      employee.leave_requests
              .where(status: %w[pending approved])
              .where("start_date <= ? AND end_date >= ?", date, date)
              .includes(:leave_type)
    end

    def active_wfh_on(employee, date)
      employee.wfh_requests.where(date: date, status: %w[pending approved]).first
    end

    def active_regularization_on(employee, date)
      record = employee.attendance_records.find_by(date: date)
      return nil unless record
      employee.attendance_regularizations.where(attendance_record: record, status: %w[pending approved]).first
    end
  end
end
