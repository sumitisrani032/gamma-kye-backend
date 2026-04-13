# 1. Seed global permissions
puts "--- Seeding permissions ---"
RbacSeedService.seed_permissions!
puts "  #{Permission.count} permissions seeded"

# 2. Seed tenants
puts "\n--- Seeding tenants ---"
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
  puts "  Tenant '#{tenant.name}' (#{tenant.subdomain}) — #{tenant.status}/#{tenant.plan}"

  # 3. Create default roles for each tenant
  Current.tenant = tenant
  RbacSeedService.create_default_roles!(tenant)
  puts "    #{tenant.roles.count} roles created"
end
