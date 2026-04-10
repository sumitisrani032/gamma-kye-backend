class ApplicationController < ActionController::API
  before_action :require_tenant!
  before_action :authenticate_user!

  private

  def current_tenant
    Current.tenant
  end

  def current_user
    Current.user
  end

  def require_tenant!
    render json: { error: "Tenant context required" }, status: :forbidden unless current_tenant
  end

  def authenticate_user!
    token = extract_token_from_header
    return render json: { error: "Authorization token required" }, status: :unauthorized unless token

    payload = JwtService.decode(token)
    return render json: { error: "Invalid or expired token" }, status: :unauthorized unless payload
    return render json: { error: "Token tenant mismatch" }, status: :forbidden if payload[:tenant_id] != current_tenant&.id

    user = User.find_by(id: payload[:user_id])
    return render json: { error: "User not found" }, status: :unauthorized unless user
    return render json: { error: "Account is #{user.status}" }, status: :forbidden unless user.active_for_auth?

    Current.user = user
  end

  def extract_token_from_header
    header = request.headers["Authorization"]
    header&.split(" ")&.last
  end
end
