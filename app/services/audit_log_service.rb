class AuditLogService
  class << self
    def log(action:, resource_type:, resource_id: nil, changes_data: {}, user: nil)
      AuditLog.create!(
        tenant: Current.tenant,
        user: user || Current.user,
        action: action,
        resource_type: resource_type,
        resource_id: resource_id,
        changes_data: changes_data,
        ip_address: Current.ip_address,
        user_agent: Current.user_agent
      )
    rescue => e
      Rails.logger.error("AuditLogService failed: #{e.message}")
    end
  end
end
