class AuthorizationService
  class AccessDenied < StandardError
    attr_reader :resource, :action

    def initialize(resource:, action:, message: nil)
      @resource = resource
      @action = action
      super(message || "Not authorized to #{action} #{resource}")
    end
  end

  CACHE_TTL = 300 # 5 minutes

  class << self
    # Main authorization check — called from controllers
    #
    # Usage:
    #   AuthorizationService.authorize!(current_user, resource: "employee", action: "create")
    #   AuthorizationService.authorize!(current_user, resource: "employee", action: "read", scope: "department")
    #
    def authorize!(user, resource:, action:, required_scope: nil)
      permissions = permissions_for(user)
      matching = permissions.select { |p| p[:resource] == resource && p[:action] == action }

      raise AccessDenied.new(resource: resource, action: action) if matching.empty?

      return matching.first if required_scope.nil?

      scoped = matching.find { |p| scope_sufficient?(p[:scope], required_scope) }
      raise AccessDenied.new(resource: resource, action: action) unless scoped

      scoped
    end

    # Check without raising — returns true/false
    def can?(user, resource:, action:, required_scope: nil)
      authorize!(user, resource: resource, action: action, required_scope: required_scope)
      true
    rescue AccessDenied
      false
    end

    # Returns the highest scope the user has for a resource+action
    # e.g., "global", "department", "team", or "self"
    def resolve_scope(user, resource:, action:)
      permissions = permissions_for(user)
      matching = permissions.select { |p| p[:resource] == resource && p[:action] == action }

      return nil if matching.empty?

      scopes = matching.map { |p| p[:scope] }
      SCOPE_HIERARCHY.find { |s| scopes.include?(s) }
    end

    # Load all permissions for a user (cached in Redis)
    def permissions_for(user)
      cached = read_cache(user)
      return cached if cached

      permissions = load_permissions(user)
      write_cache(user, permissions)
      permissions
    end

    # Clear cache when roles/permissions change
    def invalidate_cache(user)
      redis&.del(cache_key(user))
    end

    private

    # global > department > team > self
    SCOPE_HIERARCHY = %w[global department team self].freeze

    def scope_sufficient?(granted_scope, required_scope)
      granted_index = SCOPE_HIERARCHY.index(granted_scope) || SCOPE_HIERARCHY.length
      required_index = SCOPE_HIERARCHY.index(required_scope) || SCOPE_HIERARCHY.length
      granted_index <= required_index
    end

    def load_permissions(user)
      Permission
        .joins(role_permissions: { role: :user_roles })
        .where(user_roles: { user_id: user.id })
        .distinct
        .pluck(:resource, :action, :scope)
        .map { |r, a, s| { resource: r, action: a, scope: s } }
    end

    def cache_key(user)
      "rbac:user:#{user.id}:permissions"
    end

    def read_cache(user)
      data = redis&.get(cache_key(user))
      return nil unless data

      JSON.parse(data, symbolize_names: true)
    rescue JSON::ParserError
      nil
    end

    def write_cache(user, permissions)
      redis&.set(cache_key(user), permissions.to_json, ex: CACHE_TTL)
    end

    def redis
      @redis ||= Redis.new(url: ENV.fetch("REDIS_URL", "redis://localhost:6379/0"))
    rescue Redis::CannotConnectError
      nil
    end
  end
end
