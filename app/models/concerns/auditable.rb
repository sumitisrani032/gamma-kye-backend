module Auditable
  extend ActiveSupport::Concern

  included do
    after_create { log_audit("create") }
    after_update { log_audit("update") }
    after_destroy { log_audit("destroy") }
  end

  private

  def log_audit(action)
    return unless Current.tenant

    AuditLog.create!(
      tenant: Current.tenant,
      user: Current.user,
      action: action,
      resource_type: self.class.name,
      resource_id: id,
      changes_data: audit_changes(action),
      ip_address: Current.ip_address,
      user_agent: Current.user_agent
    )
  rescue => e
    Rails.logger.error("Audit log failed: #{e.message}")
  end

  def audit_changes(action)
    case action
    when "create"
      attributes.except("created_at", "updated_at")
    when "update"
      saved_changes.except("created_at", "updated_at")
    when "destroy"
      { deleted: true, id: id }
    end
  end
end
