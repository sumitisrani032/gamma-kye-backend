class AuditLogSerializer
  def self.basic(log)
    {
      id: log.id,
      action: log.action,
      resource_type: log.resource_type,
      resource_id: log.resource_id,
      changes_data: log.changes_data,
      ip_address: log.ip_address,
      user_agent: log.user_agent,
      user: log.user ? UserSerializer.basic(log.user) : nil,
      created_at: log.created_at
    }
  end
end
