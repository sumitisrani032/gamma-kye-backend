class AttendanceRegularizationSerializer
  def self.basic(reg)
    {
      id: reg.id,
      date: reg.attendance_record.date,
      original_clock_in: reg.original_clock_in,
      original_clock_out: reg.original_clock_out,
      requested_clock_in: reg.requested_clock_in,
      requested_clock_out: reg.requested_clock_out,
      reason: reg.reason,
      status: reg.status,
      created_at: reg.created_at
    }
  end

  def self.detailed(reg)
    basic(reg).merge(
      workflow_instance_id: reg.workflow_instance_id,
      approved_by: reg.approved_by ? UserSerializer.basic(reg.approved_by) : nil,
      approved_at: reg.approved_at
    )
  end

  def self.with_employee(reg)
    basic(reg).merge(employee: EmployeeSerializer.basic(reg.employee))
  end
end
