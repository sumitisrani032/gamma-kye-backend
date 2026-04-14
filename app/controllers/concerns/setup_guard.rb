module SetupGuard
  extend ActiveSupport::Concern

  included do
    before_action :enforce_setup_completion!
  end

  private

  def enforce_setup_completion!
    return unless Current.tenant
    return if Current.tenant.setup_completed?
    return if TenantSetupService.setup_allowed_path?(request.path)

    render json: {
      error: "Organization setup required",
      setup_status: TenantSetupService.status(Current.tenant)
    }, status: :forbidden
  end
end
