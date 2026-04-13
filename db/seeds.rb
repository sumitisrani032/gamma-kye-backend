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

  # 4. Create default workflow definitions for each tenant
  leave_wf = WorkflowDefinition.find_or_create_by!(tenant: tenant, entity_type: "leave_request") do |wf|
    wf.name = "Leave Approval"
    wf.is_active = true
  end

  if leave_wf.workflow_steps.empty?
    leave_wf.workflow_steps.create!(step_order: 1, approver_type: "reporting_manager", action_on_reject: "terminate")
    leave_wf.workflow_steps.create!(step_order: 2, approver_type: "role:HR Manager", action_on_reject: "terminate")
  end
  puts "    Workflow '#{leave_wf.name}' with #{leave_wf.workflow_steps.count} steps"
end
