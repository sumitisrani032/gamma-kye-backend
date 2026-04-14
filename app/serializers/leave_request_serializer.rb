class LeaveRequestSerializer
  def self.basic(req)
    { id: req.id, employee: EmployeeSerializer.basic(req.employee),
      leave_type: LeaveTypeSerializer.basic(req.leave_type),
      start_date: req.start_date, end_date: req.end_date,
      start_half: req.start_half, end_half: req.end_half,
      number_of_days: req.number_of_days, reason: req.reason, status: req.status,
      created_at: req.created_at }
  end

  def self.detailed(req)
    basic(req).merge(
      workflow_instance_id: req.workflow_instance_id,
      approved_by: req.approved_by ? UserSerializer.basic(req.approved_by) : nil,
      approved_at: req.approved_at, cancelled_at: req.cancelled_at,
      cancellation_reason: req.cancellation_reason
    )
  end
end
