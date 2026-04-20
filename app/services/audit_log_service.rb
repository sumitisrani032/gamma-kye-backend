class AuditLogService
  class << self
    # Audit failures must NEVER crash a business operation, but they MUST be
    # noisy enough to trigger alerts. Log at ERROR (not WARN) and include
    # full context so on-call can reconstruct the missing entry.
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
      Rails.logger.error(
        "[AUDIT_FAILURE] action=#{action} resource=#{resource_type}##{resource_id} " \
        "tenant=#{Current.tenant&.id} user=#{(user || Current.user)&.id} " \
        "error=#{e.class}: #{e.message}"
      )
      nil
    end
  end
end
