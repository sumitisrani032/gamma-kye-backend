module Authorizable
  extend ActiveSupport::Concern

  included do
    rescue_from AuthorizationService::AccessDenied, with: :render_forbidden
  end

  private

  # Use in before_action or inline in controller actions
  #
  # Examples:
  #   before_action -> { authorize!("employee", "create") }, only: [:create]
  #   before_action -> { authorize!("leave_request", "approve", scope: "department") }
  #
  #   def index
  #     authorize!("employee", "read")
  #     scope = authorization_scope("employee", "read")
  #     # scope is "global", "department", "team", or "self"
  #   end
  #
  def authorize!(resource, action, scope: nil)
    AuthorizationService.authorize!(
      current_user,
      resource: resource,
      action: action,
      required_scope: scope
    )
  end

  # Returns the highest scope the current user has for a resource+action
  # Useful for filtering records based on scope
  def authorization_scope(resource, action)
    AuthorizationService.resolve_scope(current_user, resource: resource, action: action)
  end

  # Check permission without raising
  def can?(resource, action, scope: nil)
    AuthorizationService.can?(current_user, resource: resource, action: action, required_scope: scope)
  end

  def render_forbidden(exception)
    render_error(exception.message, status: :forbidden)
  end
end
