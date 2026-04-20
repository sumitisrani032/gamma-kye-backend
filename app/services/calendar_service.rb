class CalendarService
  class << self
    def monthly(employee:, year:, month:)
      start_date = Date.new(year, month, 1)
      end_date = start_date.end_of_month

      days = build_days(employee, start_date, end_date)

      {
        year: year,
        month: month,
        days: days,
        summary: summarize(days),
        shift: serialize_shift(employee.current_shift)
      }
    end

    def holidays_for_year(employee:, year:)
      HolidayService.holidays_for_employee(
        employee: employee, start_date: Date.new(year, 1, 1), end_date: Date.new(year, 12, 31)
      ).map { |h| serialize_holiday(h) }
    end

    def upcoming_holidays(employee:, limit:)
      HolidayService.holidays_for_employee(
        employee: employee, start_date: Date.current, end_date: Date.current + 365
      ).limit(limit).map { |h| serialize_holiday(h).merge(days_away: (h.date - Date.current).to_i) }
    end

    private

    def build_days(employee, start_date, end_date)
      holidays = load_holidays(employee, start_date, end_date)
      attendance = load_attendance(employee, start_date, end_date)
      leave_dates = load_leave_dates(employee, start_date, end_date)
      wfh_dates = load_wfh_dates(employee, start_date, end_date)
      shift = employee.current_shift

      (start_date..end_date).map do |date|
        build_day(date, shift, holidays[date], attendance[date], leave_dates[date], wfh_dates[date])
      end
    end

    def build_day(date, shift, holiday, attendance, leave, wfh = nil)
      day = { date: date.iso8601, day_name: date.strftime("%A").downcase, day_of_week: date.wday }
      is_weekly_off = shift&.weekly_off?(date) || date.sunday?

      if holiday
        day.merge!(type: "holiday", label: holiday.name, holiday_type: holiday.holiday_type, is_half_day: holiday.is_half_day)
      elsif leave
        day.merge!(type: "on_leave", label: leave[:leave_type], leave_type_code: leave[:leave_type_code],
                   color_code: leave[:color_code], half: leave[:half])
      elsif is_weekly_off
        day.merge!(type: "weekly_off", label: "Weekly Off")
      elsif date > Date.current
        day.merge!(type: "future", label: nil)
        # Show pending WFH for future dates
        day[:wfh_status] = wfh[:status] if wfh
      elsif attendance
        day.merge!(type: attendance.status, clock_in: attendance.clock_in, clock_out: attendance.clock_out,
                   total_hours: attendance.total_hours, is_late: attendance.is_late, late_minutes: attendance.late_minutes)
      else
        day.merge!(type: "absent", label: "No Record")
      end

      # work_mode is only meaningful when the employee actually works that day
      # (present/half_day/regularized/absent on a working day, or a future day
      # with a pending WFH request). On leave/holiday/weekly_off days it's nil
      # so the UI doesn't render a confusing "Office" badge next to "On Leave".
      day[:work_mode] = resolve_work_mode_for_day(day[:type], attendance, wfh)

      day[:actions] = resolve_actions(date, day[:type], attendance, leave, holiday, wfh)
      day
    end

    def resolve_work_mode_for_day(type, attendance, wfh)
      return nil if type.in?(%w[on_leave holiday weekly_off])

      if attendance&.work_mode == "wfh" || wfh&.dig(:status) == "approved"
        "wfh"
      elsif type == "future" && wfh.nil?
        nil  # don't assume office for future days with no attendance yet
      else
        "office"
      end
    end

    def resolve_actions(date, type, attendance, leave, holiday, wfh = nil)
      actions = []
      return actions if date > Date.current + 90

      actions << "apply_leave" if date >= Date.current && !holiday && type != "weekly_off" && !leave
      actions << "regularize" if date <= Date.current && (type == "absent" || attendance&.is_late) && !holiday && type != "weekly_off"

      # WFH action — available for future working days without existing WFH request
      if date >= Date.current && !holiday && type != "weekly_off" && !leave && !wfh
        actions << "request_wfh"
      end

      if date == Date.current
        if !attendance&.clock_in
          actions << "clock_in"
        elsif !attendance&.clock_out
          actions << "clock_out"
        end
      end

      actions.uniq
    end

    def summarize(days)
      {
        total_days: days.size,
        working_days: days.count { |d| d[:type].in?(%w[present half_day absent regularized]) },
        present: days.count { |d| d[:type].in?(%w[present regularized]) },
        absent: days.count { |d| d[:type] == "absent" && d[:date].to_date <= Date.current },
        on_leave: days.count { |d| d[:type] == "on_leave" },
        holidays: days.count { |d| d[:type] == "holiday" },
        weekly_offs: days.count { |d| d[:type] == "weekly_off" },
        half_days: days.count { |d| d[:type] == "half_day" },
        late: days.count { |d| d[:is_late] == true },
        # Only count WFH days that were actual working days (not future, not holiday)
        wfh_days: days.count { |d| d[:work_mode] == "wfh" && d[:type].in?(%w[present half_day regularized]) }
      }
    end

    def load_holidays(employee, start_date, end_date)
      HolidayService.holidays_for_employee(employee: employee, start_date: start_date, end_date: end_date)
                    .index_by(&:date)
    end

    def load_attendance(employee, start_date, end_date)
      employee.attendance_records.where(date: start_date..end_date).index_by(&:date)
    end

    def load_wfh_dates(employee, start_date, end_date)
      employee.wfh_requests.where(date: start_date..end_date, status: %w[pending approved])
              .each_with_object({}) do |req, hash|
                hash[req.date] = { status: req.status, id: req.id }
              end
    end

    def load_leave_dates(employee, start_date, end_date)
      leaves = employee.leave_requests.approved
                       .where("start_date <= ? AND end_date >= ?", end_date, start_date)
                       .includes(:leave_type)

      dates = {}
      leaves.each do |lr|
        (lr.start_date..lr.end_date).each do |d|
          next if d < start_date || d > end_date
          dates[d] = {
            leave_type: lr.leave_type.name, leave_type_code: lr.leave_type.code,
            color_code: lr.leave_type.color_code, half: half_day_for(lr, d)
          }
        end
      end
      dates
    end

    def half_day_for(leave_request, date)
      if date == leave_request.start_date && leave_request.start_half.present?
        leave_request.start_half
      elsif date == leave_request.end_date && leave_request.end_half.present?
        leave_request.end_half
      end
    end

    def serialize_shift(shift)
      return nil unless shift
      { name: shift.name, start_time: shift.start_time&.strftime("%H:%M"),
        end_time: shift.end_time&.strftime("%H:%M"), grace_minutes: shift.grace_minutes,
        weekly_offs: shift.weekly_offs }
    end

    def serialize_holiday(holiday)
      { id: holiday.id, name: holiday.name, date: holiday.date, holiday_type: holiday.holiday_type,
        is_half_day: holiday.is_half_day, description: holiday.description }
    end
  end
end
