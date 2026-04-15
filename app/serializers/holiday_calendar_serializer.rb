class HolidayCalendarSerializer
  def self.basic(cal)
    { id: cal.id, name: cal.name, year: cal.year,
      location: cal.location ? LocationSerializer.basic(cal.location) : nil,
      is_active: cal.is_active, holidays_count: cal.holidays.size }
  end

  def self.detailed(cal)
    basic(cal).merge(
      holidays: cal.holidays.order(:date).map { |h|
        { id: h.id, name: h.name, date: h.date, holiday_type: h.holiday_type,
          is_half_day: h.is_half_day, description: h.description }
      }
    )
  end
end
