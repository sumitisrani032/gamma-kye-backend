module Api
  module V1
    module Auth
      class SessionsController < Api::BaseController
        skip_before_action :authenticate_user!, only: [ :create, :refresh ]

        def create
          result = AuthenticationService.login(
            email: params[:email],
            password: params[:password],
            request: request
          )

          render_success(
            message: "Login successful",
            user: UserSerializer.basic(result[:user]),
            tokens: result[:tokens]
          )
        rescue AuthenticationService::InvalidCredentials => e
          render_error(e.message, status: :unauthorized)
        rescue AuthenticationService::AccountNotActive => e
          render_error(e.message, status: :forbidden)
        end

        def refresh
          return render_error("Refresh token is required", status: :bad_request) if params[:refresh_token].blank?

          result = AuthenticationService.refresh(
            raw_token: params[:refresh_token],
            request: request
          )

          render_success(tokens: result[:tokens])
        rescue AuthenticationService::InvalidToken => e
          render_error(e.message, status: :unauthorized)
        rescue AuthenticationService::AccountNotActive => e
          render_error(e.message, status: :forbidden)
        end

        # GET /api/v1/auth/me
        def me
          render_success(
            user: UserSerializer.with_permissions(current_user),
            tenant: TenantSerializer.basic(current_tenant)
          )
        end

        def destroy
          AuthenticationService.logout(raw_token: params[:refresh_token])
          render_success(message: "Logged out successfully")
        end
      end
    end
  end
end
