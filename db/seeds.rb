# Seed tenants for development

tenants = [
  {
    name: "Acme Corporation",
    subdomain: "acme",
    domain: "acme.hrms.com",
    status: "active",
    plan: "enterprise",
    settings: { timezone: "America/New_York", locale: "en" }
  },
  {
    name: "Globex Industries",
    subdomain: "globex",
    domain: "globex.hrms.com",
    status: "active",
    plan: "professional",
    settings: { timezone: "America/Chicago", locale: "en" }
  },
  {
    name: "Initech",
    subdomain: "initech",
    status: "trial",
    plan: "starter",
    settings: { timezone: "America/Los_Angeles", locale: "en" }
  }
]

tenants.each do |attrs|
  tenant = Tenant.find_or_initialize_by(subdomain: attrs[:subdomain])
  tenant.assign_attributes(attrs)
  tenant.save!
  puts "Tenant '#{tenant.name}' (#{tenant.subdomain}) — #{tenant.status}/#{tenant.plan}"
end
