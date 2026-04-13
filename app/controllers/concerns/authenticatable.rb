module Authenticatable
  extend ActiveSupport::Concern

  included do
    before_action :authenticate_user!
  end

  private

  def authenticate_user!
    token = extract_token_from_header
    return render_error("Authorization token required", status: :unauthorized) unless token

    Current.user = AuthenticationService.authenticate_from_token(
      token,
      expected_tenant_id: current_tenant&.id
    )
  rescue AuthenticationService::InvalidToken => e
    render_error(e.message, status: :unauthorized)
  rescue AuthenticationService::AccountNotActive => e
    render_error(e.message, status: :forbidden)
  end

  def current_user
    Current.user
  end

  def extract_token_from_header
    request.headers["Authorization"]&.split(" ")&.last
  end
end
