class AttendanceService
  class AttendanceError < StandardError; end

  STATES = {
    not_started: "not_started",
    working: "working",
    on_break: "on_break",
    completed: "completed",
    missing_punch: "missing_punch"
  }.freeze

  class << self
    # ── Clock In (starts a new session) ──────────────────────
    def clock_in(employee:, timestamp: Time.current, source: "web", work_mode: nil)
      shift = employee.current_shift
      if shift.nil? && !employee.permanent_wfh?
        raise AttendanceError, "No shift assigned. Contact HR to assign a work shift."
      end

      record = find_or_create_record(employee, timestamp.to_date)

      # Block clock-in on days already locked to a system status. Clocking in would
      # silently overwrite these in recalculate_daily_record (via determine_status),
      # leaving stale leave/holiday records in place but attendance showing "present".
      if record.persisted? && record.status.in?(%w[on_leave holiday])
        raise AttendanceError, clock_in_blocked_message(record.status)
      end

      # Save the record first if it's new (so sessions can be created on it)
      unless record.persisted?
        record.shift = shift
        record.source = source
        record.status = "present"
        record.work_mode = resolve_work_mode(employee, timestamp.to_date, work_mode)
        record.work_mode_source = @resolved_work_mode_source || "auto"
        record.save!
      end

      open_session = record.sessions.open.first
      raise AttendanceError, "Already clocked in. Clock out first before clocking in again." if open_session

      session_number = (record.sessions.maximum(:session_number) || 0) + 1
      is_first_session = session_number == 1

      record.sessions.create!(
        tenant: Current.tenant,
        employee: employee,
        clock_in: timestamp,
        source: source,
        session_number: session_number
      )

      # Update daily record with first clock-in info
      if is_first_session
        record.clock_in = timestamp
        if shift
          shift_start = timestamp.change(hour: shift.start_time.hour, min: shift.start_time.min)
          grace_end = shift_start + shift.grace_minutes.minutes
          if timestamp > grace_end
            record.is_late = true
            record.late_minutes = ((timestamp - shift_start) / 60).round
          end
        end
        record.save!
      end

      record.reload
    end

    # ── Clock Out (closes current open session) ──────────────
    def clock_out(employee:, timestamp: Time.current)
      # Find the open session directly, don't rely on clock-out timestamp's date.
      # A night-shift worker who clocked in at 11pm yesterday and clocks out at
      # 1am today would not be found by date = Date.current.
      open_session = AttendanceSession
                       .joins(:attendance_record)
                       .where(attendance_records: { employee_id: employee.id, tenant_id: Current.tenant&.id })
                       .where(clock_out: nil)
                       .order(clock_in: :desc)
                       .first

      raise AttendanceError, "Not clocked in. No active session to close." unless open_session

      record = open_session.attendance_record

      # Close the session
      open_session.update!(
        clock_out: timestamp,
        hours: ((timestamp - open_session.clock_in) / 3600.0).round(2)
      )

      # Recalculate daily totals from all sessions
      recalculate_daily_record(record, employee, timestamp)
      record.reload
    end

    # ── State for today ──────────────────────────────────────
    def current_state(employee:)
      record = employee.attendance_records.for_date(Date.current).first
      return STATES[:not_started] unless record

      open_session = record.sessions.open.first
      if open_session
        STATES[:working]
      elsif record.sessions.any?
        STATES[:on_break]  # has closed sessions but no open one — could clock in again
      else
        STATES[:not_started]
      end
    end

    # ── Mark system statuses ─────────────────────────────────
    def mark_on_leave(employee:, date:)
      record = find_or_create_record(employee, date)
      record.update!(status: "on_leave", source: "system")
    end

    def mark_holiday(employee:, date:)
      record = find_or_create_record(employee, date)
      record.update!(status: "holiday", source: "system")
    end

    def mark_weekly_off(employee:, date:)
      record = find_or_create_record(employee, date)
      record.update!(status: "weekly_off", source: "system")
    end

    def mark_wfh(employee:, date:, source: "auto")
      record = find_or_create_record(employee, date)
      record.work_mode = "wfh"
      record.work_mode_source = source
      record.save!
      record
    end

    # ── Monthly Summary ──────────────────────────────────────
    def generate_monthly_summary(employee:, year:, month:)
      records = AttendanceRecord.where(employee: employee).for_month(year, month)

      summary = AttendanceSummary.find_or_initialize_by(
        tenant: Current.tenant,
        employee: employee,
        year: year,
        month: month
      )

      summary.assign_attributes(
        total_working_days: records.where(status: %w[present half_day absent on_leave regularized]).count,
        days_present: records.where(status: %w[present regularized]).count,
        days_absent: records.where(status: "absent").count,
        days_half_day: records.where(status: "half_day").count,
        days_on_leave: records.where(status: "on_leave").count,
        days_holiday: records.where(status: "holiday").count,
        days_weekly_off: records.where(status: "weekly_off").count,
        total_hours_worked: records.sum(:effective_hours) || 0,
        total_overtime_hours: (records.sum(:overtime_minutes) || 0) / 60.0,
        late_count: records.where(is_late: true).count,
        early_exit_count: records.where(is_early_departure: true).count
      )

      summary.save!
      summary
    end

    # ── Detect Missing Punches ───────────────────────────────
    def detect_missing_punches(date: Date.yesterday)
      AttendanceSession.where(clock_out: nil)
                       .joins(:attendance_record)
                       .where(attendance_records: { date: date })
                       .includes(:employee, :attendance_record)
                       .each do |session|
        # Auto-close at shift end time
        shift = session.attendance_record.shift || session.employee.current_shift
        if shift
          end_time = session.clock_in.change(hour: shift.end_time.hour, min: shift.end_time.min)
          end_time += 1.day if shift.is_night_shift && end_time < session.clock_in
          session.update!(clock_out: end_time, hours: ((end_time - session.clock_in) / 3600.0).round(2))
          recalculate_daily_record(session.attendance_record, session.employee, end_time)
        end
      end
    end

    private

    def clock_in_blocked_message(status)
      case status
      when "on_leave"
        "You have approved leave today. Cancel the leave request first if you want to work."
      when "holiday"
        "Today is marked as a holiday. Contact HR if you need to work and earn comp-off."
      end
    end

    def resolve_work_mode(employee, date, explicit_mode)
      if explicit_mode.present?
        @resolved_work_mode_source = "manual"
        return explicit_mode
      end
      if employee.permanent_wfh?
        @resolved_work_mode_source = "auto"
        return "wfh"
      end
      if WfhRequest.approved.find_by(tenant: Current.tenant, employee: employee, date: date)
        @resolved_work_mode_source = "request"
        return "wfh"
      end

      @resolved_work_mode_source = "auto"
      "office"
    end

    def find_or_create_record(employee, date)
      AttendanceRecord.find_or_initialize_by(
        tenant: Current.tenant,
        employee: employee,
        date: date
      )
    end

    def recalculate_daily_record(record, employee, last_timestamp)
      sessions = record.sessions.closed.ordered
      return unless sessions.any?

      total_effective = sessions.sum(&:hours).to_f
      first_in = sessions.first.clock_in
      last_out = sessions.last.clock_out

      shift = record.shift || employee.current_shift

      record.clock_in = first_in
      record.clock_out = last_out
      record.total_hours = last_out && first_in ? ((last_out - first_in) / 3600.0).round(2) : nil
      record.effective_hours = total_effective.round(2)

      if shift
        record.status = determine_status(total_effective, shift)

        if last_out && last_out < last_timestamp.change(hour: shift.end_time.hour, min: shift.end_time.min)
          record.is_early_departure = true
        else
          record.is_early_departure = false
        end

        overtime_mins = ((total_effective - shift.full_day_hours.to_f) * 60).round
        record.overtime_minutes = [ overtime_mins, 0 ].max
      end

      record.save!
      OvertimeService.compute_overtime(employee: employee, date: record.date, record: record) if record.overtime_minutes&.positive?
    end

    def determine_status(hours, shift)
      if hours >= shift.full_day_hours.to_f
        "present"
      elsif shift.half_day_hours && hours >= shift.half_day_hours.to_f
        "half_day"
      else
        "absent"
      end
    end
  end
end
