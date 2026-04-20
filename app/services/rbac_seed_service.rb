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

    # --- Phase 1: Organization Structure ---
    { resource: "company", action: "create", scope: "global", description: "Create companies" },
    { resource: "company", action: "read", scope: "global", description: "View companies" },
    { resource: "company", action: "update", scope: "global", description: "Update companies" },
    { resource: "company", action: "delete", scope: "global", description: "Delete companies" },

    { resource: "department", action: "create", scope: "global", description: "Create departments" },
    { resource: "department", action: "read", scope: "global", description: "View departments" },
    { resource: "department", action: "update", scope: "global", description: "Update departments" },
    { resource: "department", action: "delete", scope: "global", description: "Delete departments" },

    { resource: "designation", action: "create", scope: "global", description: "Create designations" },
    { resource: "designation", action: "read", scope: "global", description: "View designations" },
    { resource: "designation", action: "update", scope: "global", description: "Update designations" },
    { resource: "designation", action: "delete", scope: "global", description: "Delete designations" },

    { resource: "grade", action: "create", scope: "global", description: "Create grades" },
    { resource: "grade", action: "read", scope: "global", description: "View grades" },
    { resource: "grade", action: "update", scope: "global", description: "Update grades" },
    { resource: "grade", action: "delete", scope: "global", description: "Delete grades" },

    { resource: "location", action: "create", scope: "global", description: "Create locations" },
    { resource: "location", action: "read", scope: "global", description: "View locations" },
    { resource: "location", action: "update", scope: "global", description: "Update locations" },
    { resource: "location", action: "delete", scope: "global", description: "Delete locations" },

    { resource: "business_unit", action: "create", scope: "global", description: "Create business units" },
    { resource: "business_unit", action: "read", scope: "global", description: "View business units" },
    { resource: "business_unit", action: "update", scope: "global", description: "Update business units" },
    { resource: "business_unit", action: "delete", scope: "global", description: "Delete business units" },

    # --- Phase 1: Leave Config ---
    { resource: "leave_type", action: "create", scope: "global", description: "Create leave types" },
    { resource: "leave_type", action: "read", scope: "global", description: "View leave types" },
    { resource: "leave_type", action: "update", scope: "global", description: "Update leave types" },
    { resource: "leave_type", action: "delete", scope: "global", description: "Delete leave types" },

    { resource: "leave_policy", action: "create", scope: "global", description: "Create leave policies" },
    { resource: "leave_policy", action: "read", scope: "global", description: "View leave policies" },
    { resource: "leave_policy", action: "update", scope: "global", description: "Update leave policies" },
    { resource: "leave_policy", action: "delete", scope: "global", description: "Delete leave policies" },

    { resource: "holiday_calendar", action: "create", scope: "global", description: "Create holiday calendars" },
    { resource: "holiday_calendar", action: "read", scope: "global", description: "View holiday calendars" },
    { resource: "holiday_calendar", action: "update", scope: "global", description: "Update holiday calendars" },
    { resource: "holiday_calendar", action: "delete", scope: "global", description: "Delete holiday calendars" },

    # --- Phase 1: Attendance Config ---
    { resource: "shift", action: "create", scope: "global", description: "Create shifts" },
    { resource: "shift", action: "read", scope: "global", description: "View shifts" },
    { resource: "shift", action: "update", scope: "global", description: "Update shifts" },
    { resource: "shift", action: "delete", scope: "global", description: "Delete shifts" },

    { resource: "attendance_regularization", action: "create", scope: "self", description: "Request attendance regularization" },
    { resource: "attendance_regularization", action: "read", scope: "global", description: "View all regularizations" },
    { resource: "attendance_regularization", action: "read", scope: "department", description: "View department regularizations" },
    { resource: "attendance_regularization", action: "read", scope: "self", description: "View own regularizations" },
    { resource: "attendance_regularization", action: "approve", scope: "global", description: "Approve any regularization" },
    { resource: "attendance_regularization", action: "approve", scope: "department", description: "Approve department regularizations" },

    { resource: "overtime_rule", action: "create", scope: "global", description: "Create overtime rules" },
    { resource: "overtime_rule", action: "read", scope: "global", description: "View overtime rules" },
    { resource: "overtime_rule", action: "update", scope: "global", description: "Update overtime rules" },

    # --- Document Management: Policy Documents ---
    { resource: "policy_document", action: "create", scope: "global", description: "Create policy documents" },
    { resource: "policy_document", action: "read", scope: "global", description: "View all policy documents (admin)" },
    { resource: "policy_document", action: "read", scope: "self", description: "View applicable policies" },
    { resource: "policy_document", action: "update", scope: "global", description: "Update policy documents" },
    { resource: "policy_document", action: "delete", scope: "global", description: "Delete policy documents" },
    { resource: "policy_document", action: "publish", scope: "global", description: "Publish policy documents" },

    { resource: "policy_acknowledgement", action: "create", scope: "self", description: "Acknowledge policies" },
    { resource: "policy_acknowledgement", action: "read", scope: "global", description: "View all acknowledgements" },
    { resource: "policy_acknowledgement", action: "read", scope: "self", description: "View own acknowledgements" },

    # --- Document Management: Requirements & Verification ---
    { resource: "document_requirement", action: "create", scope: "global", description: "Create document requirements" },
    { resource: "document_requirement", action: "read", scope: "global", description: "View document requirements (admin)" },
    { resource: "document_requirement", action: "read", scope: "self", description: "View own applicable requirements" },
    { resource: "document_requirement", action: "update", scope: "global", description: "Update document requirements" },
    { resource: "document_requirement", action: "delete", scope: "global", description: "Delete document requirements" },

    { resource: "employee_document", action: "create", scope: "self", description: "Upload own documents" },
    { resource: "employee_document", action: "read", scope: "global", description: "View all employee documents" },
    { resource: "employee_document", action: "read", scope: "department", description: "View dept employee documents" },
    { resource: "employee_document", action: "read", scope: "self", description: "View own documents" },
    { resource: "employee_document", action: "update", scope: "self", description: "Update own documents" },
    { resource: "employee_document", action: "verify", scope: "global", description: "Verify any employee document" },
    { resource: "employee_document", action: "verify", scope: "department", description: "Verify dept employee documents" },

    # --- WFH (integrated into attendance) ---
    { resource: "wfh_request", action: "create", scope: "self", description: "Request WFH" },
    { resource: "wfh_request", action: "read", scope: "global", description: "View all WFH requests" },
    { resource: "wfh_request", action: "read", scope: "department", description: "View department WFH requests" },
    { resource: "wfh_request", action: "read", scope: "team", description: "View team WFH requests" },
    { resource: "wfh_request", action: "read", scope: "self", description: "View own WFH requests" },
    { resource: "wfh_request", action: "approve", scope: "global", description: "Approve any WFH request" },
    { resource: "wfh_request", action: "approve", scope: "department", description: "Approve department WFH requests" },
    { resource: "wfh_request", action: "approve", scope: "team", description: "Approve team WFH requests" },

    # --- WFH Policy Config ---
    { resource: "wfh_policy", action: "create", scope: "global", description: "Create WFH policies" },
    { resource: "wfh_policy", action: "read", scope: "global", description: "View WFH policies" },
    { resource: "wfh_policy", action: "update", scope: "global", description: "Update WFH policies" },
    { resource: "wfh_policy", action: "delete", scope: "global", description: "Delete WFH policies" }
  ].freeze

  # System roles created for every tenant with their permission sets.
  # `rank` is used by WorkflowService to auto-skip role-based approval steps
  # when the initiator outranks the required approver.
  SYSTEM_ROLES = {
    "Tenant Admin" => {
      description: "Full access to all modules within the tenant",
      rank: 100,
      permissions: :all
    },
    "HR Director" => {
      description: "Senior HR leader with global access to all HR modules",
      rank: 80,
      permissions: ->(perms) {
        # Phase 0: core HR resources (global), workflows, files, audit
        # Phase 1: org structure (read/update), leave config (all), attendance config (all), regularization approvals
        perms.select { |p|
          (%w[employee leave_request attendance payroll user report].include?(p[:resource]) && p[:scope] == "global") ||
          (p[:resource] == "workflow" && p[:scope] == "global") ||
          (p[:resource] == "file" && p[:scope] == "global") ||
          (p[:resource] == "audit_log") ||
          (p[:resource] == "notification" && p[:scope] == "self") ||
          # Phase 1: org structure — read + update (not create/delete, that's admin)
          (p[:resource].in?(%w[company department designation grade location business_unit]) && p[:action].in?(%w[read update]) && p[:scope] == "global") ||
          # Phase 1: leave config — full CRUD
          (p[:resource].in?(%w[leave_type leave_policy holiday_calendar]) && p[:scope] == "global") ||
          # Phase 1: attendance config — full CRUD
          (p[:resource].in?(%w[shift overtime_rule]) && p[:scope] == "global") ||
          # Phase 1: attendance regularization — approve globally
          (p[:resource] == "attendance_regularization" && p[:scope] == "global") ||
          # Phase 1: custom fields
          (p[:resource] == "employee_custom_field" && p[:scope] == "global") ||
          # Document Management: full policy + requirement CRUD, global doc verification
          (p[:resource].in?(%w[policy_document document_requirement]) && p[:scope] == "global") ||
          (p[:resource] == "policy_acknowledgement" && p[:action] == "read" && p[:scope] == "global") ||
          (p[:resource] == "employee_document" && p[:scope] == "global") ||
          # WFH: global read + approve + policy CRUD
          (p[:resource] == "wfh_request" && p[:scope] == "global") ||
          (p[:resource] == "wfh_policy" && p[:scope] == "global")
        }
      }
    },
    "HR Manager" => {
      description: "Manages HR operations for assigned departments",
      rank: 60,
      permissions: ->(perms) {
        # Phase 0: employee/leave/attendance at department scope, user read, workflow read
        # Phase 1: org structure read, leave config read, attendance config read, regularization at department
        perms.select { |p|
          (p[:resource].in?(%w[employee leave_request attendance]) && p[:scope].in?(%w[global department])) ||
          (p[:resource] == "user" && p[:action] == "read" && p[:scope] == "department") ||
          (p[:resource] == "report" && p[:action] == "read") ||
          (p[:resource] == "workflow" && p[:action] == "read") ||
          (p[:resource] == "notification" && p[:scope] == "self") ||
          (p[:resource] == "file" && p[:scope] == "self") ||
          # Phase 1: org structure — read only
          (p[:resource].in?(%w[company department designation grade location business_unit]) && p[:action] == "read" && p[:scope] == "global") ||
          # Phase 1: leave config — read + update (not create/delete)
          (p[:resource].in?(%w[leave_type leave_policy holiday_calendar]) && p[:action].in?(%w[read update]) && p[:scope] == "global") ||
          # Phase 1: attendance config — read only
          (p[:resource].in?(%w[shift overtime_rule]) && p[:action] == "read" && p[:scope] == "global") ||
          # Phase 1: attendance regularization — approve at department level
          (p[:resource] == "attendance_regularization" && p[:scope].in?(%w[department self])) ||
          # Document Management: read/update policies, read requirements, verify dept docs
          (p[:resource] == "policy_document" && p[:action].in?(%w[read update]) && p[:scope] == "global") ||
          (p[:resource] == "policy_acknowledgement" && p[:action] == "read" && p[:scope] == "global") ||
          (p[:resource] == "document_requirement" && p[:action] == "read" && p[:scope] == "global") ||
          (p[:resource] == "employee_document" && p[:scope].in?(%w[department self])) ||
          # WFH: department read + approve + policy read
          (p[:resource] == "wfh_request" && p[:scope].in?(%w[department self])) ||
          (p[:resource] == "wfh_policy" && p[:action] == "read" && p[:scope] == "global")
        }
      }
    },
    "Department Manager" => {
      description: "Manages their team — approve leaves, view attendance, do reviews",
      rank: 40,
      permissions: ->(perms) {
        # Phase 0: employee/leave/attendance at team scope
        # Phase 1: org structure read (for dropdowns only — NOT config pages)
        # Removed: leave_type, holiday_calendar, shift read — operational APIs return this inline
        perms.select { |p|
          (p[:resource].in?(%w[employee leave_request attendance]) && p[:scope].in?(%w[team department])) ||
          (p[:resource] == "employee" && p[:action] == "read" && p[:scope] == "self") ||
          (p[:resource] == "leave_request" && p[:action] == "create" && p[:scope] == "self") ||
          (p[:resource] == "payroll" && p[:action] == "read" && p[:scope] == "self") ||
          (p[:resource] == "notification" && p[:scope] == "self") ||
          (p[:resource] == "file" && p[:scope] == "self") ||
          # Phase 1: org structure — read only (for dropdowns when editing team members)
          (p[:resource].in?(%w[department designation grade location]) && p[:action] == "read" && p[:scope] == "global") ||
          # Phase 1: attendance regularization — self + team
          (p[:resource] == "attendance_regularization" && p[:scope].in?(%w[self department])) ||
          # Document Management: view policies + acknowledge, view own docs
          (p[:resource] == "policy_document" && p[:action] == "read" && p[:scope] == "self") ||
          (p[:resource] == "policy_acknowledgement" && p[:scope] == "self") ||
          (p[:resource] == "document_requirement" && p[:action] == "read" && p[:scope] == "self") ||
          (p[:resource] == "employee_document" && p[:scope] == "self") ||
          # WFH: team read + approve + self create
          (p[:resource] == "wfh_request" && p[:scope].in?(%w[team self]))
        }
      }
    },
    "Employee" => {
      description: "Standard employee with self-service access",
      rank: 20,
      permissions: ->(perms) {
        perms.select { |p|
          p[:scope] == "self" ||
          # Org structure read for profile context and dropdowns
          (p[:resource].in?(%w[department designation grade location]) && p[:action] == "read" && p[:scope] == "global")
        }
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
          r.rank = config[:rank] || 0
        end

        # Keep rank in sync for existing system roles (e.g. when we change the hierarchy)
        if config[:rank] && role.rank != config[:rank]
          role.update!(rank: config[:rank])
        end

        # Resolve permissions
        perm_ids = if config[:permissions] == :all
                     all_permissions.map { |p| p[:id] }
        else
                     matched = config[:permissions].call(all_permissions)
                     matched.map { |p| p[:id] }
        end

        # Full sync — add missing, remove stale
        existing_ids = role.role_permissions.pluck(:permission_id)
        to_add = perm_ids - existing_ids
        to_remove = existing_ids - perm_ids

        to_add.each { |pid| role.role_permissions.create!(permission_id: pid) }
        role.role_permissions.where(permission_id: to_remove).destroy_all if to_remove.any?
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
