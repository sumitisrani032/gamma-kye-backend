class ApplicationController < ActionController::API
  before_action :require_tenant!

  private

  def current_tenant
    Current.tenant
  end

  def require_tenant!
    render json: { error: "Tenant context required" }, status: :forbidden unless current_tenant
  end
end
