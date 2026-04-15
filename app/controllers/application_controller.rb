class ApplicationController < ActionController::API
  include TenantScoped
  include Authenticatable
  include SetupGuard

  before_action :set_request_context

  private

  def set_request_context
    Current.ip_address = request.remote_ip
    Current.user_agent = request.user_agent
  end

  def render_success(data = nil, status: :ok, **kwargs)
    body = data || kwargs
    render json: body, status: status
  end

  def render_error(message, status:)
    render json: { error: message }, status: status
  end
end
