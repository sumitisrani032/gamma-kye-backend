module TenantScoped
  extend ActiveSupport::Concern

  included do
    before_action :require_tenant!
  end

  private

  def current_tenant
    Current.tenant
  end

  def require_tenant!
    render_error("Tenant context required", status: :forbidden) unless current_tenant
  end
end
