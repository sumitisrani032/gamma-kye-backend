class TenantSerializer
  def self.basic(tenant)
    {
      id: tenant.id,
      name: tenant.name,
      subdomain: tenant.subdomain,
      status: tenant.status,
      plan: tenant.plan
    }
  end

  def self.detailed(tenant)
    basic(tenant).merge(
      domain: tenant.domain,
      settings: tenant.settings
    )
  end

  def self.public_info(tenant)
    {
      exists: true,
      name: tenant.name,
      subdomain: tenant.subdomain,
      status: tenant.status
    }
  end
end
