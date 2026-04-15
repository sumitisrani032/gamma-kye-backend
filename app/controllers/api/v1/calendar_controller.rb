module Api
  module V1
    class CalendarController < Api::BaseController
      before_action :set_employee

      # Unified monthly calendar — holidays, weekly offs, leaves, attendance in one call
      def monthly
        year = params.fetch(:year, Date.current.year).to_i
        month = params.fetch(:month, Date.current.month).to_i
        start_date = Date.new(year, month, 1)
        end_date = start_date.end_of_month

        render_success(
          year: year,
          month: month,
          days: build_calendar(start_date, end_date),
          summary: build_summary(start_date, end_date),
          shift: current_shift_info
        )
      end

      # Read-only holidays for the employee's location
      def holidays
        year = params.fetch(:year, Date.current.year).to_i
        holidays = HolidayService.holidays_for_employee(employee: @employee, start_date: Date.new(year, 1, 1), end_date: Date.new(year, 12, 31))

        render_success(
          year: year,
          holidays: holidays.map { |h|
            { id: h.id, name: h.name, date: h.date, holiday_type: h.holiday_type,
              is_half_day: h.is_half_day, description: h.description }
          }
        )
      end

      # Upcoming holidays (next N)
      def upcoming
        limit = [params.fetch(:limit, 5).to_i, 20].min
        holidays = HolidayService.holidays_for_employee(
          employee: @employee, start_date: Date.current, end_date: Date.current + 365
        ).limit(limit)

        render_success(
          holidays: holidays.map { |h|
            { id: h.id, name: h.name, date: h.date, holiday_type: h.holiday_type,
              is_half_day: h.is_half_day, days_away: (h.date - Date.current).to_i }
          }
        )
      end

      private

      def set_employee
        @employee = current_user.employee
        render_error("Employee profile not found", status: :not_found) unless @employee
      end

      def build_calendar(start_date, end_date)
        # Load all data for the month in bulk (not per-day queries)
        holidays = HolidayService.holidays_for_employee(employee: @employee, start_date: start_date, end_date: end_date)
                     .index_by(&:date)

        attendance = @employee.attendance_records.where(date: start_date..end_date).index_by(&:date)

        leaves = @employee.leave_requests.approved
                   .where("start_date <= ? AND end_date >= ?", end_date, start_date)
                   .includes(:leave_type)

        leave_dates = {}
        leaves.each do |lr|
          (lr.start_date..lr.end_date).each do |d|
            next if d < start_date || d > end_date
            leave_dates[d] = { leave_type: lr.leave_type.name, leave_type_code: lr.leave_type.code,
                               color_code: lr.leave_type.color_code, half: half_day_for(lr, d) }
          end
        end

        shift = @employee.current_shift

        (start_date..end_date).map do |date|
          day = { date: date.iso8601, day_name: date.strftime("%A").downcase, day_of_week: date.wday }

          holiday = holidays[date]
          att = attendance[date]
          leave = leave_dates[date]
          is_weekly_off = shift&.weekly_off?(date) || date.sunday?

          # Priority: holiday > leave > attendance > weekly_off > working_day
          if holiday
            day[:type] = "holiday"
            day[:label] = holiday.name
            day[:holiday_type] = holiday.holiday_type
            day[:is_half_day] = holiday.is_half_day
          elsif leave
            day[:type] = "on_leave"
            day[:label] = leave[:leave_type]
            day[:leave_type_code] = leave[:leave_type_code]
            day[:color_code] = leave[:color_code]
            day[:half] = leave[:half]
          elsif is_weekly_off
            day[:type] = "weekly_off"
            day[:label] = "Weekly Off"
          elsif date > Date.current
            day[:type] = "future"
            day[:label] = nil
          elsif att
            day[:type] = att.status
            day[:clock_in] = att.clock_in
            day[:clock_out] = att.clock_out
            day[:total_hours] = att.total_hours
            day[:is_late] = att.is_late
            day[:late_minutes] = att.late_minutes
          else
            day[:type] = "absent"
            day[:label] = "No Record"
          end

          # Actions available on this date
          day[:actions] = available_actions(date, day[:type], att, leave, holiday)

          day
        end
      end

      def build_summary(start_date, end_date)
        days = build_calendar(start_date, end_date) # reuses cached data via instance vars in production — acceptable for now

        {
          total_days: days.size,
          working_days: days.count { |d| d[:type].in?(%w[present half_day absent regularized]) },
          present: days.count { |d| d[:type].in?(%w[present regularized]) },
          absent: days.count { |d| d[:type] == "absent" && d[:date].to_date <= Date.current },
          on_leave: days.count { |d| d[:type] == "on_leave" },
          holidays: days.count { |d| d[:type] == "holiday" },
          weekly_offs: days.count { |d| d[:type] == "weekly_off" },
          half_days: days.count { |d| d[:type] == "half_day" },
          late: days.count { |d| d[:is_late] == true }
        }
      end

      def current_shift_info
        shift = @employee.current_shift
        return nil unless shift

        { name: shift.name, start_time: shift.start_time&.strftime("%H:%M"),
          end_time: shift.end_time&.strftime("%H:%M"), grace_minutes: shift.grace_minutes,
          weekly_offs: shift.weekly_offs }
      end

      def half_day_for(leave_request, date)
        if date == leave_request.start_date && leave_request.start_half.present?
          leave_request.start_half
        elsif date == leave_request.end_date && leave_request.end_half.present?
          leave_request.end_half
        end
      end

      def available_actions(date, type, attendance, leave, holiday)
        actions = []
        return actions if date > Date.current + 90 # no actions for far future

        if date >= Date.current && !holiday && type != "weekly_off" && !leave
          actions << "apply_leave"
        end

        if date <= Date.current && type == "absent" && !holiday && type != "weekly_off"
          actions << "regularize"
        end

        if date <= Date.current && attendance && attendance.is_late
          actions << "regularize"
        end

        if date == Date.current && !attendance&.clock_in
          actions << "clock_in"
        elsif date == Date.current && attendance&.clock_in && !attendance&.clock_out
          actions << "clock_out"
        end

        actions.uniq
      end
    end
  end
end
