class AuthenticationService
  class AuthError < StandardError; end
  class InvalidCredentials < AuthError; end
  class AccountNotActive < AuthError; end
  class InvalidToken < AuthError; end

  class << self
    def register_tenant(tenant_params:, user_params:, request: nil)
      tenant = nil
      user = nil

      ActiveRecord::Base.transaction do
        tenant = Tenant.create!(tenant_params)
        Current.tenant = tenant
        RbacSeedService.create_default_roles!(tenant)
        user = User.create!(user_params)
        RbacSeedService.assign_role!(user, "Tenant Admin")
      end

      tokens = TokenService.issue(user, request: request)

      { tenant: tenant, user: user, tokens: tokens }
    end

    def register_user(user_params:, request: nil)
      user = User.create!(user_params)
      RbacSeedService.assign_role!(user, "Employee")

      tokens = TokenService.issue(user, request: request)

      { user: user, tokens: tokens }
    end

    def login(email:, password:, request: nil)
      user = User.find_by(email: email&.downcase)
      raise InvalidCredentials, "Invalid email or password" unless user&.authenticate(password)
      raise AccountNotActive, "Account is #{user.status}" unless user.active_for_auth?

      user.update_column(:last_login_at, Time.current)
      tokens = TokenService.issue(user, request: request)

      { user: user, tokens: tokens }
    end

    def refresh(raw_token:, request: nil)
      tokens = TokenService.refresh!(raw_token, request: request)
      user = JwtService.decode(tokens[:access_token])

      raise AccountNotActive, "Account is inactive" unless User.find(user[:user_id]).active_for_auth?

      { tokens: tokens }
    end

    def logout(raw_token:)
      TokenService.revoke(raw_token)
    end

    def authenticate_from_token(token, expected_tenant_id:)
      payload = JwtService.decode(token)
      raise InvalidToken, "Invalid or expired token" unless payload
      raise InvalidToken, "Token tenant mismatch" if expected_tenant_id && payload[:tenant_id] != expected_tenant_id

      user = User.find_by(id: payload[:user_id])
      raise InvalidToken, "User not found" unless user
      raise AccountNotActive, "Account is #{user.status}" unless user.active_for_auth?

      user
    end
  end
end
