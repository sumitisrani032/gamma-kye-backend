class WfhRequestSerializer
  def self.basic(request)
    {
      id: request.id,
      date: request.date,
      reason: request.reason,
      status: request.status,
      approved_at: request.approved_at,
      cancelled_at: request.cancelled_at,
      cancellation_reason: request.cancellation_reason,
      workflow_instance_id: request.workflow_instance_id,
      created_at: request.created_at
    }
  end

  def self.with_employee(request)
    basic(request).merge(employee: EmployeeSerializer.basic(request.employee))
  end
end
