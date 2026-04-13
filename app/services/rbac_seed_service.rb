class RbacSeedService
  # All platform permissions — add new modules here as they're built.
  # Each new module just needs entries here, no code changes elsewhere.
  PERMISSIONS = [
    # Tenant settings
    { resource: "tenant_settings", action: "read", scope: "global", description: "View tenant settings" },
    { resource: "tenant_settings", action: "update", scope: "global", description: "Update tenant settings" },

    # Role management
    { resource: "role", action: "create", scope: "global", description: "Create roles" },
    { resource: "role", action: "read", scope: "global", description: "View roles" },
    { resource: "role", action: "update", scope: "global", description: "Update roles" },
    { resource: "role", action: "delete", scope: "global", description: "Delete roles" },
    { resource: "role", action: "assign", scope: "global", description: "Assign roles to users" },

    # User management
    { resource: "user", action: "create", scope: "global", description: "Create users (global)" },
    { resource: "user", action: "read", scope: "global", description: "View all users" },
    { resource: "user", action: "read", scope: "department", description: "View users in own department" },
    { resource: "user", action: "read", scope: "self", description: "View own profile" },
    { resource: "user", action: "update", scope: "global", description: "Update any user" },
    { resource: "user", action: "update", scope: "self", description: "Update own profile" },
    { resource: "user", action: "delete", scope: "global", description: "Deactivate any user" },

    # Employee management (future)
    { resource: "employee", action: "create", scope: "global", description: "Create employees" },
    { resource: "employee", action: "read", scope: "global", description: "View all employees" },
    { resource: "employee", action: "read", scope: "department", description: "View department employees" },
    { resource: "employee", action: "read", scope: "team", description: "View team employees" },
    { resource: "employee", action: "read", scope: "self", description: "View own employee record" },
    { resource: "employee", action: "update", scope: "global", description: "Update any employee" },
    { resource: "employee", action: "update", scope: "department", description: "Update department employees" },
    { resource: "employee", action: "update", scope: "self", description: "Update own employee record" },
    { resource: "employee", action: "delete", scope: "global", description: "Delete employees" },

    # Leave management (future)
    { resource: "leave_request", action: "create", scope: "self", description: "Apply for leave" },
    { resource: "leave_request", action: "read", scope: "global", description: "View all leave requests" },
    { resource: "leave_request", action: "read", scope: "department", description: "View department leave requests" },
    { resource: "leave_request", action: "read", scope: "team", description: "View team leave requests" },
    { resource: "leave_request", action: "read", scope: "self", description: "View own leave requests" },
    { resource: "leave_request", action: "approve", scope: "global", description: "Approve any leave request" },
    { resource: "leave_request", action: "approve", scope: "department", description: "Approve department leave requests" },
    { resource: "leave_request", action: "approve", scope: "team", description: "Approve team leave requests" },

    # Attendance (future)
    { resource: "attendance", action: "read", scope: "global", description: "View all attendance" },
    { resource: "attendance", action: "read", scope: "department", description: "View department attendance" },
    { resource: "attendance", action: "read", scope: "self", description: "View own attendance" },
    { resource: "attendance", action: "update", scope: "global", description: "Update any attendance" },

    # Payroll (future)
    { resource: "payroll", action: "process", scope: "global", description: "Process payroll" },
    { resource: "payroll", action: "read", scope: "global", description: "View all payroll records" },
    { resource: "payroll", action: "read", scope: "self", description: "View own payslip" },

    # Reports (future)
    { resource: "report", action: "read", scope: "global", description: "View reports" },
    { resource: "report", action: "export", scope: "global", description: "Export reports" },

    # Workflow management
    { resource: "workflow", action: "create", scope: "global", description: "Create workflow definitions" },
    { resource: "workflow", action: "read", scope: "global", description: "View workflow definitions" },
    { resource: "workflow", action: "update", scope: "global", description: "Update workflow definitions" },
    { resource: "workflow", action: "delete", scope: "global", description: "Delete workflow definitions" },

    # Notifications
    { resource: "notification", action: "read", scope: "self", description: "View own notifications" },

    # File management
    { resource: "file", action: "create", scope: "self", description: "Upload files" },
    { resource: "file", action: "read", scope: "global", description: "View any file" },
    { resource: "file", action: "read", scope: "self", description: "View own uploaded files" },
    { resource: "file", action: "delete", scope: "global", description: "Delete any file" },
    { resource: "file", action: "delete", scope: "self", description: "Delete own uploaded files" },

    # Audit logs
    { resource: "audit_log", action: "read", scope: "global", description: "View audit logs" },
  ].freeze

  # System roles created for every tenant with their permission sets
  SYSTEM_ROLES = {
    "Tenant Admin" => {
      description: "Full access to all modules within the tenant",
      permissions: :all
    },
    "HR Director" => {
      description: "Senior HR leader with global access to all HR modules",
      permissions: -> (perms) {
        perms.select { |p|
          (%w[employee leave_request attendance payroll user report].include?(p[:resource]) && p[:scope] == "global") ||
          (p[:resource] == "workflow" && p[:scope] == "global") ||
          (p[:resource] == "file" && p[:scope] == "global") ||
          (p[:resource] == "audit_log") ||
          (p[:resource] == "notification" && p[:scope] == "self")
        }
      }
    },
    "HR Manager" => {
      description: "Manages HR operations for assigned departments",
      permissions: -> (perms) {
        perms.select { |p|
          (p[:resource].in?(%w[employee leave_request attendance]) && p[:scope].in?(%w[global department])) ||
          (p[:resource] == "user" && p[:action] == "read" && p[:scope] == "department") ||
          (p[:resource] == "report" && p[:action] == "read") ||
          (p[:resource] == "workflow" && p[:action] == "read") ||
          (p[:resource] == "notification" && p[:scope] == "self") ||
          (p[:resource] == "file" && p[:scope] == "self")
        }
      }
    },
    "Department Manager" => {
      description: "Manages their team — approve leaves, view attendance, do reviews",
      permissions: -> (perms) {
        perms.select { |p|
          (p[:resource].in?(%w[employee leave_request attendance]) && p[:scope].in?(%w[team department])) ||
          (p[:resource] == "employee" && p[:action] == "read" && p[:scope] == "self") ||
          (p[:resource] == "leave_request" && p[:action] == "create" && p[:scope] == "self") ||
          (p[:resource] == "payroll" && p[:action] == "read" && p[:scope] == "self") ||
          (p[:resource] == "notification" && p[:scope] == "self") ||
          (p[:resource] == "file" && p[:scope] == "self")
        }
      }
    },
    "Employee" => {
      description: "Standard employee with self-service access",
      permissions: -> (perms) {
        perms.select { |p| p[:scope] == "self" }
      }
    }
  }.freeze

  class << self
    # Seed global permissions — run once, idempotent
    def seed_permissions!
      PERMISSIONS.each do |attrs|
        Permission.find_or_create_by!(
          resource: attrs[:resource],
          action: attrs[:action],
          scope: attrs[:scope]
        ) do |p|
          p.description = attrs[:description]
        end
      end
    end

    # Create default system roles for a tenant — called during tenant registration
    def create_default_roles!(tenant)
      all_permissions = Permission.all.map { |p| { id: p.id, resource: p.resource, action: p.action, scope: p.scope } }

      SYSTEM_ROLES.each do |role_name, config|
        role = tenant.roles.find_or_create_by!(name: role_name) do |r|
          r.description = config[:description]
          r.is_system_role = true
        end

        # Resolve permissions
        perm_ids = if config[:permissions] == :all
                     all_permissions.map { |p| p[:id] }
                   else
                     matched = config[:permissions].call(all_permissions)
                     matched.map { |p| p[:id] }
                   end

        # Sync permissions
        existing_ids = role.role_permissions.pluck(:permission_id)
        new_ids = perm_ids - existing_ids

        new_ids.each do |pid|
          role.role_permissions.create!(permission_id: pid)
        end
      end
    end

    # Assign a role to a user
    def assign_role!(user, role_name)
      role = Role.find_by!(name: role_name, tenant_id: user.tenant_id)
      UserRole.find_or_create_by!(user: user, role: role, tenant: user.tenant)
      AuthorizationService.invalidate_cache(user)
    end
  end
end
