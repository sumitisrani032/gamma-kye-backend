class HolidayService
  class << self
    def holidays_for_employee(employee:, start_date:, end_date:)
      calendars = HolidayCalendar.active
                    .where("year >= ? AND year <= ?", start_date.year, end_date.year)
                    .where(location_id: [ employee.location_id, nil ])

      Holiday.where(holiday_calendar: calendars)
             .where(date: start_date..end_date)
             .order(:date)
    end

    def holiday?(employee:, date:)
      holidays_for_employee(employee: employee, start_date: date, end_date: date).exists?
    end

    def weekly_off?(employee:, date:)
      shift = employee.current_shift
      return date.saturday? || date.sunday? unless shift

      shift.weekly_off?(date)
    end

    def working_day?(employee:, date:)
      !holiday?(employee: employee, date: date) && !weekly_off?(employee: employee, date: date)
    end

    def working_days_between(employee:, start_date:, end_date:)
      holiday_dates = holidays_for_employee(employee: employee, start_date: start_date, end_date: end_date)
                        .pluck(:date).to_set

      (start_date..end_date).count do |date|
        !holiday_dates.include?(date) && !weekly_off?(employee: employee, date: date)
      end
    end
  end
end
