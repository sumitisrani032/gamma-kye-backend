module Api
  module V1
    class TenantsController < ApplicationController
      skip_before_action :require_tenant!, only: [:check]
      skip_before_action :authenticate_user!, only: [:check]

      # GET /api/v1/tenant
      def show
        render json: {
          id: current_tenant.id,
          name: current_tenant.name,
          subdomain: current_tenant.subdomain,
          domain: current_tenant.domain,
          status: current_tenant.status,
          plan: current_tenant.plan,
          settings: current_tenant.settings
        }
      end

      # GET /api/v1/tenant/check?subdomain=acme
      def check
        subdomain = params[:subdomain]&.downcase&.strip

        if subdomain.blank?
          return render json: { error: "Subdomain is required" }, status: :bad_request
        end

        tenant = Tenant.find_by(subdomain: subdomain)

        if tenant
          render json: {
            exists: true,
            name: tenant.name,
            subdomain: tenant.subdomain,
            status: tenant.status
          }
        else
          render json: { exists: false, subdomain: subdomain }
        end
      end
    end
  end
end
