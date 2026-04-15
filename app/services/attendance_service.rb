class AttendanceService
  class AttendanceError < StandardError; end

  class << self
    def clock_in(employee:, timestamp: Time.current, source: "web")
      record = find_or_create_record(employee, timestamp.to_date)
      raise AttendanceError, "Already clocked in" if record.clock_in.present?

      shift = employee.current_shift
      raise AttendanceError, "No shift assigned. Contact HR to assign a work shift." unless shift

      record.shift = shift
      record.clock_in = timestamp
      record.source = source
      record.status = "present"

      if shift
        shift_start = timestamp.change(hour: shift.start_time.hour, min: shift.start_time.min)
        grace_end = shift_start + shift.grace_minutes.minutes
        if timestamp > grace_end
          record.is_late = true
          record.late_minutes = ((timestamp - shift_start) / 60).round
        end
      end

      record.save!
      record
    end

    def clock_out(employee:, timestamp: Time.current)
      record = AttendanceRecord.find_by!(employee: employee, date: timestamp.to_date)
      raise AttendanceError, "Not clocked in" unless record.clock_in.present?
      raise AttendanceError, "Already clocked out" if record.clock_out.present?

      record.clock_out = timestamp
      record.total_hours = ((timestamp - record.clock_in) / 3600.0).round(2)
      record.effective_hours = record.total_hours

      shift = record.shift || employee.current_shift
      if shift
        record.status = determine_status(record.effective_hours, shift)
        if record.clock_out < timestamp.change(hour: shift.end_time.hour, min: shift.end_time.min)
          record.is_early_departure = true
        end

        overtime_mins = ((record.effective_hours - shift.full_day_hours.to_f) * 60).round
        record.overtime_minutes = [ overtime_mins, 0 ].max
      end

      record.save!
      OvertimeService.compute_overtime(employee: employee, date: timestamp.to_date, record: record) if record.overtime_minutes.positive?
      record
    end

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

    def generate_monthly_summary(employee:, year:, month:)
      records = AttendanceRecord.where(employee: employee)
                                .for_month(year, month)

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

    private

    def find_or_create_record(employee, date)
      AttendanceRecord.find_or_initialize_by(
        tenant: Current.tenant,
        employee: employee,
        date: date
      )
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
