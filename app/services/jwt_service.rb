class JwtService
  ACCESS_TOKEN_EXPIRY = 15.minutes
  REFRESH_TOKEN_EXPIRY = 7.days

  class << self
    def encode_access_token(user)
      payload = {
        user_id: user.id,
        tenant_id: user.tenant_id,
        roles: user.role_names,
        exp: ACCESS_TOKEN_EXPIRY.from_now.to_i,
        iat: Time.current.to_i,
        type: "access"
      }
      JWT.encode(payload, secret_key, "HS256")
    end

    def decode(token)
      decoded = JWT.decode(token, secret_key, true, { algorithm: "HS256" })
      decoded.first.with_indifferent_access
    rescue JWT::ExpiredSignature, JWT::DecodeError
      nil
    end

    private

    def secret_key
      Rails.application.credentials.secret_key_base || ENV.fetch("SECRET_KEY_BASE")
    end
  end
end
