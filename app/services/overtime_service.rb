class OvertimeService
  class << self
    def compute_overtime(employee:, date:, record:)
      rule = OvertimeRule.active.first
      return unless rule

      shift = record.shift || employee.current_shift
      return unless shift

      hours_worked = record.effective_hours || 0
      threshold = shift.full_day_hours.to_f + rule.threshold_hours.to_f
      ot_hours = [ hours_worked - threshold, 0 ].max

      return if ot_hours <= 0

      ot_hours = [ ot_hours, rule.max_daily_ot_hours ].compact.min
      is_holiday = HolidayService.holiday?(employee: employee, date: date)
      multiplier = is_holiday && rule.applicable_on_holidays ? rule.holiday_rate_multiplier : rule.rate_multiplier

      OvertimeRecord.find_or_initialize_by(
        tenant: Current.tenant,
        employee: employee,
        date: date
      ).update!(
        overtime_rule: rule,
        overtime_hours: ot_hours.round(2),
        rate_multiplier: multiplier,
        is_holiday_ot: is_holiday,
        status: "computed"
      )
    end
  end
end
