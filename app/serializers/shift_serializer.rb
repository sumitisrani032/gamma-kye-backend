class ShiftSerializer
  def self.basic(shift)
    { id: shift.id, name: shift.name, code: shift.code,
      start_time: shift.start_time&.strftime("%H:%M"), end_time: shift.end_time&.strftime("%H:%M"),
      grace_minutes: shift.grace_minutes, full_day_hours: shift.full_day_hours,
      half_day_hours: shift.half_day_hours, is_night_shift: shift.is_night_shift,
      weekly_offs: shift.weekly_offs, is_flexible: shift.is_flexible,
      is_default: shift.is_default, is_active: shift.is_active }
  end
end
