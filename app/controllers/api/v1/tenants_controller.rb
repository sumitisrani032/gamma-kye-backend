module Api
  module V1
    class TenantsController < ApplicationController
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
    end
  end
end
