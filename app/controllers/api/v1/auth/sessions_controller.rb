module Api
  module V1
    module Auth
      class SessionsController < ApplicationController
        skip_before_action :authenticate_user!, only: [:create, :refresh]

        # POST /api/v1/auth/login
        def create
          user = User.find_by(email: params[:email]&.downcase)

          unless user&.authenticate(params[:password])
            return render json: { error: "Invalid email or password" }, status: :unauthorized
          end

          unless user.active_for_auth?
            return render json: { error: "Account is #{user.status}" }, status: :forbidden
          end

          user.update_column(:last_login_at, Time.current)

          access_token = JwtService.encode_access_token(user)
          refresh = JwtService.generate_refresh_token(user, request: request)

          render json: {
            message: "Login successful",
            user: user_json(user),
            tokens: {
              access_token: access_token,
              refresh_token: refresh[:raw_token],
              expires_in: JwtService::ACCESS_TOKEN_EXPIRY.to_i
            }
          }
        end

        # POST /api/v1/auth/refresh
        def refresh
          raw_token = params[:refresh_token]
          unless raw_token.present?
            return render json: { error: "Refresh token is required" }, status: :bad_request
          end

          refresh_token = JwtService.find_refresh_token(raw_token)

          unless refresh_token&.usable?
            return render json: { error: "Invalid or expired refresh token" }, status: :unauthorized
          end

          user = refresh_token.user

          unless user.active_for_auth?
            return render json: { error: "Account is #{user.status}" }, status: :forbidden
          end

          # Rotate: revoke old, issue new
          refresh_token.revoke!

          access_token = JwtService.encode_access_token(user)
          new_refresh = JwtService.generate_refresh_token(user, request: request)

          render json: {
            tokens: {
              access_token: access_token,
              refresh_token: new_refresh[:raw_token],
              expires_in: JwtService::ACCESS_TOKEN_EXPIRY.to_i
            }
          }
        end

        # DELETE /api/v1/auth/logout
        def destroy
          raw_token = params[:refresh_token]

          if raw_token.present?
            refresh_token = JwtService.find_refresh_token(raw_token)
            refresh_token&.revoke!
          end

          render json: { message: "Logged out successfully" }
        end

        private

        def user_json(user)
          {
            id: user.id,
            email: user.email,
            first_name: user.first_name,
            last_name: user.last_name,
            role: user.role
          }
        end
      end
    end
  end
end
