class TenantResolver
  EXCLUDED_PATHS = %w[/up /api/v1/auth/register/tenant /api/v1/tenant/check].freeze
  CACHE_TTL = 300 # 5 minutes

  def initialize(app)
    @app = app
    @base_domain = ENV.fetch("BASE_DOMAIN", "lvh.me")
  end

  def call(env)
    request = ActionDispatch::Request.new(env)

    return @app.call(env) if skip_tenant_resolution?(request)

    tenant = resolve_tenant(request)

    unless tenant
      return [
        404,
        { "Content-Type" => "application/json" },
        [ { error: "Tenant not found" }.to_json ]
      ]
    end

    unless tenant.active_or_trial?
      return [
        403,
        { "Content-Type" => "application/json" },
        [ { error: "Tenant account is suspended" }.to_json ]
      ]
    end

    Current.tenant = tenant
    @app.call(env)
  ensure
    Current.reset
  end

  private

  def skip_tenant_resolution?(request)
    EXCLUDED_PATHS.include?(request.path)
  end

  def resolve_tenant(request)
    subdomain = extract_subdomain(request)
    return nil if subdomain.blank?

    find_tenant_by_subdomain(subdomain)
  end

  def extract_subdomain(request)
    # Support X-Tenant-Subdomain header for development/testing
    header_subdomain = request.headers["X-Tenant-Subdomain"]
    return header_subdomain if header_subdomain.present?

    # Extract subdomain by stripping the base domain from the host
    # e.g., acme.lvh.me -> strip "lvh.me" -> "acme"
    #        acme.app.keka.com -> strip "app.keka.com" -> "acme"
    host = request.host # port is excluded automatically
    return nil if host == @base_domain || host == "www.#{@base_domain}"

    suffix = ".#{@base_domain}"
    return nil unless host.end_with?(suffix)

    subdomain = host.chomp(suffix)
    return nil if subdomain.blank? || subdomain.include?(".")

    subdomain
  end

  def find_tenant_by_subdomain(subdomain)
    cached_id = redis&.get(cache_key(subdomain))

    if cached_id
      Tenant.find_by(id: cached_id)
    else
      tenant = Tenant.find_by(subdomain: subdomain)
      redis&.set(cache_key(subdomain), tenant.id, ex: CACHE_TTL) if tenant
      tenant
    end
  end

  def cache_key(subdomain)
    "tenant:subdomain:#{subdomain}"
  end

  def redis
    @redis ||= Redis.new(url: ENV.fetch("REDIS_URL", "redis://localhost:6379/0"))
  rescue Redis::CannotConnectError
    nil
  end
end
