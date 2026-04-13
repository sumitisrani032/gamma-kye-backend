class ApplicationController < ActionController::API
  include TenantScoped
  include Authenticatable

  private

  def render_success(data = nil, status: :ok, **kwargs)
    body = data || kwargs
    render json: body, status: status
  end

  def render_error(message, status:)
    render json: { error: message }, status: status
  end
end
