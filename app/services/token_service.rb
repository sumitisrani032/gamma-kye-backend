class TokenService
  class << self
    def issue(user, request: nil)
      access_token = JwtService.encode_access_token(user)
      refresh = create_refresh_token(user, request: request)

      {
        access_token: access_token,
        refresh_token: refresh[:raw_token],
        expires_in: JwtService::ACCESS_TOKEN_EXPIRY.to_i
      }
    end

    def refresh!(raw_token, request: nil)
      refresh_token = find_refresh_token!(raw_token)
      user = refresh_token.user

      refresh_token.revoke!

      issue(user, request: request)
    end

    def revoke(raw_token)
      token = find_refresh_token(raw_token)
      token&.revoke!
    end

    private

    def create_refresh_token(user, request: nil)
      raw_token = SecureRandom.hex(32)

      user.refresh_tokens.create!(
        tenant: user.tenant,
        token_digest: digest(raw_token),
        expires_at: JwtService::REFRESH_TOKEN_EXPIRY.from_now,
        ip_address: request&.remote_ip,
        user_agent: request&.user_agent
      )

      { raw_token: raw_token }
    end

    def find_refresh_token(raw_token)
      return nil if raw_token.blank?

      RefreshToken.find_by(token_digest: digest(raw_token))
    end

    def find_refresh_token!(raw_token)
      token = find_refresh_token(raw_token)
      raise AuthenticationService::InvalidToken, "Invalid or expired refresh token" unless token&.usable?

      token
    end

    def digest(raw_token)
      Digest::SHA256.hexdigest(raw_token)
    end
  end
end
