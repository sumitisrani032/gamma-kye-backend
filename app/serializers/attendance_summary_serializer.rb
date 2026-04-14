class AttendanceSummarySerializer
  def self.basic(summary)
    { id: summary.id, year: summary.year, month: summary.month,
      total_working_days: summary.total_working_days, days_present: summary.days_present,
      days_absent: summary.days_absent, days_half_day: summary.days_half_day,
      days_on_leave: summary.days_on_leave, days_holiday: summary.days_holiday,
      days_weekly_off: summary.days_weekly_off, total_hours_worked: summary.total_hours_worked,
      total_overtime_hours: summary.total_overtime_hours,
      late_count: summary.late_count, early_exit_count: summary.early_exit_count }
  end
end
