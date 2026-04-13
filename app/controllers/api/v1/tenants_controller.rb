module Api
  module V1
    class TenantsController < Api::BaseController
      skip_before_action :require_tenant!, only: [:check]
      skip_before_action :authenticate_user!, only: [:check]

      def show
        render_success(TenantSerializer.detailed(current_tenant))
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
    end
  end
end
