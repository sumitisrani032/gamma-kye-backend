module Api
  module V1
    module Auth
      class RegistrationsController < ApplicationController
        skip_before_action :require_tenant!, only: [:create_tenant]
        skip_before_action :authenticate_user!, only: [:create_tenant, :create_user]

        # POST /api/v1/auth/register/tenant
        # Signs up a new tenant + creates the first admin user
        def create_tenant
          ActiveRecord::Base.transaction do
            @tenant = Tenant.new(tenant_params)
            unless @tenant.save
              return render json: { errors: @tenant.errors }, status: :unprocessable_entity
            end

            Current.tenant = @tenant

            @user = User.new(user_params.merge(role: "super_admin"))
            unless @user.save
              raise ActiveRecord::Rollback
            end
          end

          if @user&.persisted?
            tokens = generate_tokens(@user)
            render json: {
              message: "Tenant registered successfully",
              tenant: tenant_json(@tenant),
              user: user_json(@user),
              tokens: tokens
            }, status: :created
          else
            errors = @user&.errors || {}
            render json: { errors: errors }, status: :unprocessable_entity
          end
        end

        # POST /api/v1/auth/register/user
        # Signs up a new user within the current tenant (tenant context required)
        def create_user
          @user = User.new(user_params)

          if @user.save
            tokens = generate_tokens(@user)
            render json: {
              message: "User registered successfully",
              user: user_json(@user),
              tokens: tokens
            }, status: :created
          else
            render json: { errors: @user.errors }, status: :unprocessable_entity
          end
        end

        private

        def tenant_params
          params.require(:tenant).permit(:name, :subdomain, :domain, :plan)
        end

        def user_params
          params.require(:user).permit(:email, :password, :password_confirmation, :first_name, :last_name)
        end

        def generate_tokens(user)
          access_token = JwtService.encode_access_token(user)
          refresh = JwtService.generate_refresh_token(user, request: request)
          {
            access_token: access_token,
            refresh_token: refresh[:raw_token],
            expires_in: JwtService::ACCESS_TOKEN_EXPIRY.to_i
          }
        end

        def tenant_json(tenant)
          {
            id: tenant.id,
            name: tenant.name,
            subdomain: tenant.subdomain,
            status: tenant.status,
            plan: tenant.plan
          }
        end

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
