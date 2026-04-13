module Api
  module V1
    module Auth
      class RegistrationsController < Api::BaseController
        skip_before_action :require_tenant!, only: [:create_tenant]
        skip_before_action :authenticate_user!, only: [:create_tenant, :create_user]

        def create_tenant
          result = AuthenticationService.register_tenant(
            tenant_params: tenant_params,
            user_params: user_params,
            request: request
          )

          render_created(
            message: "Tenant registered successfully",
            tenant: TenantSerializer.basic(result[:tenant]),
            user: UserSerializer.basic(result[:user]),
            tokens: result[:tokens]
          )
        rescue ActiveRecord::RecordInvalid => e
          render_validation_errors(e.record)
        end

        def create_user
          result = AuthenticationService.register_user(
            user_params: user_params,
            request: request
          )

          render_created(
            message: "User registered successfully",
            user: UserSerializer.basic(result[:user]),
            tokens: result[:tokens]
          )
        rescue ActiveRecord::RecordInvalid => e
          render_validation_errors(e.record)
        end

        private

        def tenant_params
          params.require(:tenant).permit(:name, :subdomain, :domain, :plan)
        end

        def user_params
          params.require(:user).permit(:email, :password, :password_confirmation, :first_name, :last_name)
        end
      end
    end
  end
end
