class AttendanceRecordSerializer
  def self.basic(record)
    { id: record.id, date: record.date, status: record.status,
      work_mode: record.work_mode, work_mode_source: record.work_mode_source,
      clock_in: record.clock_in, clock_out: record.clock_out,
      total_hours: record.total_hours, effective_hours: record.effective_hours,
      source: record.source, is_late: record.is_late, late_minutes: record.late_minutes,
      is_early_departure: record.is_early_departure, overtime_minutes: record.overtime_minutes,
      is_regularized: record.is_regularized, remarks: record.remarks,
      sessions_count: record.sessions.size }
  end

  def self.detailed(record)
    basic(record).merge(
      sessions: record.sessions.ordered.map { |s|
        { id: s.id, session_number: s.session_number,
          clock_in: s.clock_in, clock_out: s.clock_out,
          hours: s.hours, source: s.source, open: s.open? }
      }
    )
  end

  def self.with_employee(record)
    basic(record).merge(employee: EmployeeSerializer.basic(record.employee))
  end
end
