class JwtService
  ACCESS_TOKEN_EXPIRY = 15.minutes
  REFRESH_TOKEN_EXPIRY = 7.days

  class << self
    def encode_access_token(user)
      payload = {
        user_id: user.id,
        tenant_id: user.tenant_id,
        role: user.role,
        exp: ACCESS_TOKEN_EXPIRY.from_now.to_i,
        iat: Time.current.to_i,
        type: "access"
      }
      JWT.encode(payload, secret_key, "HS256")
    end

    def decode(token)
      decoded = JWT.decode(token, secret_key, true, { algorithm: "HS256" })
      decoded.first.with_indifferent_access
    rescue JWT::ExpiredSignature
      nil
    rescue JWT::DecodeError
      nil
    end

    def generate_refresh_token(user, request: nil)
      raw_token = SecureRandom.hex(32)
      token_digest = Digest::SHA256.hexdigest(raw_token)

      refresh_token = user.refresh_tokens.create!(
        tenant: user.tenant,
        token_digest: token_digest,
        expires_at: REFRESH_TOKEN_EXPIRY.from_now,
        ip_address: request&.remote_ip,
        user_agent: request&.user_agent
      )

      { raw_token: raw_token, record: refresh_token }
    end

    def find_refresh_token(raw_token)
      token_digest = Digest::SHA256.hexdigest(raw_token)
      RefreshToken.find_by(token_digest: token_digest)
    end

    private

    def secret_key
      Rails.application.credentials.secret_key_base || ENV.fetch("SECRET_KEY_BASE")
    end
  end
end
