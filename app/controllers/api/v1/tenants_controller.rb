module Api
  module V1
    class TenantsController < Api::BaseController
      skip_before_action :require_tenant!, only: [ :check ]
      skip_before_action :authenticate_user!, only: [ :check ]

      def show
        render_success(
          TenantSerializer.detailed(current_tenant).merge(
            setup_completed: current_tenant.setup_completed?,
            setup_completed_at: current_tenant.setup_completed_at
          )
        )
      end

      def check
        subdomain = params[:subdomain]&.downcase&.strip
        return render_error("Subdomain is required", status: :bad_request) if subdomain.blank?

        tenant = Tenant.find_by(subdomain: subdomain)

        if tenant
          render_success(TenantSerializer.public_info(tenant))
        else
          render_success(exists: false, subdomain: subdomain)
        end
      end

      def setup_status
        render_success(TenantSetupService.status(current_tenant))
      end

      def complete_setup
        TenantSetupService.complete!(current_tenant)
        render_success(
          message: "Organization setup completed! Full access unlocked.",
          tenant: TenantSerializer.detailed(current_tenant).merge(
            setup_completed: true,
            setup_completed_at: current_tenant.setup_completed_at
          )
        )
      rescue TenantSetupService::SetupIncompleteError => e
        render_error(e.message, status: :unprocessable_entity)
      end
    end
  end
end
