class EmployeeLifecycleEventSerializer
  def self.basic(event)
    { id: event.id, event_type: event.event_type, event_date: event.event_date,
      effective_date: event.effective_date, description: event.description,
      previous_data: event.previous_data, new_data: event.new_data, remarks: event.remarks,
      created_at: event.created_at }
  end
end
