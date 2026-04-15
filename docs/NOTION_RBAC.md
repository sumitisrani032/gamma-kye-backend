# Gamma Kye HRMS — RBAC System

**Status:** Implemented
**Last Updated:** 2026-04-13
**Module:** Role-Based Access Control (RBAC)
**Backend:** Rails 8.1.3 | PostgreSQL 17 | Redis 7

---

# 1. Overview

The RBAC system controls what each user can do within their tenant. It uses a **Permission = Resource + Action + Scope** model. Permissions are global definitions. Roles are tenant-specific and map to sets of permissions. Users are assigned one or more roles.

The system is designed so that **adding new modules requires zero code changes to the RBAC engine** — just add permission seed records and use `authorize!` in controllers.

---

# 2. Core Concepts

**Permission** — A single capability defined by three dimensions:
- **Resource** — what module (employee, leave_request, payroll, etc.)
- **Action** — what operation (create, read, update, delete, approve, process, export, assign)
- **Scope** — how wide the access is (global, department, team, self)

**Role** — A named collection of permissions. Each tenant gets default system roles. Tenants can create custom roles.

**Scope Hierarchy** — A higher scope includes all lower scopes:
- `global` — all records in the tenant
- `department` — records in the user's department(s)
- `team` — records for the user's direct reports
- `self` — only the user's own record

If a user has `employee:read:global`, they automatically satisfy checks for `employee:read:department`, `employee:read:team`, and `employee:read:self`.

---

# 3. Database Schema

## permissions (global, not tenant-scoped)

- **id** — UUID, PK
- **resource** — VARCHAR(100), NOT NULL — e.g., "employee", "leave_request"
- **action** — VARCHAR(50), NOT NULL — e.g., "create", "read", "approve"
- **scope** — VARCHAR(20), NOT NULL, default: "self" — Values: global, department, team, self
- **description** — TEXT
- **created_at, updated_at** — TIMESTAMP

Unique index: [resource, action, scope]

## roles (tenant-scoped, RLS enabled)

- **id** — UUID, PK
- **tenant_id** — UUID, FK → tenants, NOT NULL
- **name** — VARCHAR(100), NOT NULL
- **description** — TEXT
- **is_system_role** — BOOLEAN, default: false — true for default roles, prevents deletion
- **created_at** — TIMESTAMP

Unique index: [tenant_id, name]

## role_permissions (join table)

- **id** — UUID, PK
- **role_id** — UUID, FK → roles, NOT NULL
- **permission_id** — UUID, FK → permissions, NOT NULL
- **created_at, updated_at** — TIMESTAMP

Unique index: [role_id, permission_id]

## user_roles (tenant-scoped, RLS enabled)

- **id** — UUID, PK
- **tenant_id** — UUID, FK → tenants, NOT NULL
- **user_id** — UUID, FK → users, NOT NULL
- **role_id** — UUID, FK → roles, NOT NULL
- **assigned_at** — TIMESTAMP, default: NOW()
- **created_at, updated_at** — TIMESTAMP

Unique index: [user_id, role_id]

---

# 4. Default System Roles

These 5 roles are auto-created for every new tenant during registration.

## Tenant Admin — 40 permissions (full access)

Every permission across all resources and scopes.

- **attendance** — read:department, read:global, read:self, update:global
- **employee** — create:global, delete:global, read:department, read:global, read:self, read:team, update:department, update:global, update:self
- **leave_request** — approve:department, approve:global, approve:team, create:self, read:department, read:global, read:self, read:team
- **payroll** — process:global, read:global, read:self
- **report** — export:global, read:global
- **role** — assign:global, create:global, delete:global, read:global, update:global
- **tenant_settings** — read:global, update:global
- **user** — create:global, delete:global, read:department, read:global, read:self, update:global, update:self

## HR Director — 16 permissions (global scope on HR modules)

- **attendance** — read:global, update:global
- **employee** — create:global, delete:global, read:global, update:global
- **leave_request** — approve:global, read:global
- **payroll** — process:global, read:global
- **report** — export:global, read:global
- **user** — create:global, delete:global, read:global, update:global

## HR Manager — 15 permissions (department scope on HR modules)

- **attendance** — read:global, read:department, update:global
- **employee** — create:global, delete:global, read:department, read:global, update:global, update:department
- **leave_request** — approve:global, approve:department, read:global, read:department
- **report** — read:global
- **user** — read:department

## Department Manager — 11 permissions (team/department scope)

- **attendance** — read:department
- **employee** — read:department, read:self, read:team, update:department
- **leave_request** — approve:team, approve:department, create:self, read:department, read:team
- **payroll** — read:self

## Employee — 8 permissions (self scope only)

- **attendance** — read:self
- **employee** — read:self, update:self
- **leave_request** — create:self, read:self
- **payroll** — read:self
- **user** — read:self, update:self

---

# 5. All Permissions (40 total)

## tenant_settings (2)

- tenant_settings:read:global — View tenant settings
- tenant_settings:update:global — Update tenant settings

## role (5)

- role:create:global — Create roles
- role:read:global — View roles
- role:update:global — Update roles
- role:delete:global — Delete roles
- role:assign:global — Assign roles to users

## user (7)

- user:create:global — Create users (global)
- user:read:global — View all users
- user:read:department — View users in own department
- user:read:self — View own profile
- user:update:global — Update any user
- user:update:self — Update own profile
- user:delete:global — Deactivate any user

## employee (9)

- employee:create:global — Create employees
- employee:read:global — View all employees
- employee:read:department — View department employees
- employee:read:team — View team employees
- employee:read:self — View own employee record
- employee:update:global — Update any employee
- employee:update:department — Update department employees
- employee:update:self — Update own employee record
- employee:delete:global — Delete employees

## leave_request (8)

- leave_request:create:self — Apply for leave
- leave_request:read:global — View all leave requests
- leave_request:read:department — View department leave requests
- leave_request:read:team — View team leave requests
- leave_request:read:self — View own leave requests
- leave_request:approve:global — Approve any leave request
- leave_request:approve:department — Approve department leave requests
- leave_request:approve:team — Approve team leave requests

## attendance (4)

- attendance:read:global — View all attendance
- attendance:read:department — View department attendance
- attendance:read:self — View own attendance
- attendance:update:global — Update any attendance

## payroll (3)

- payroll:process:global — Process payroll
- payroll:read:global — View all payroll records
- payroll:read:self — View own payslip

## report (2)

- report:read:global — View reports
- report:export:global — Export reports

---

# 6. API Endpoint

## GET /api/v1/auth/me

Returns the current user's profile, RBAC roles, full permissions list, and tenant info. This is the single source of truth for the frontend to know what the user can do.

- **URL:** `http://{subdomain}.lvh.me:3001/api/v1/auth/me`
- **Auth:** `Authorization: Bearer <access_token>`

**Response for Tenant Admin:**

```json
{
  "user": {
    "id": "9f4d1496-433b-4972-ab4e-ebc0d3a56172",
    "email": "norman@oscorp.com",
    "first_name": "Norman",
    "last_name": "Osborn",
    "roles": ["Tenant Admin"],
    "permissions": [
      { "resource": "employee", "action": "create", "scope": "global" },
      { "resource": "employee", "action": "read", "scope": "global" },
      { "resource": "leave_request", "action": "approve", "scope": "global" },
      { "resource": "payroll", "action": "process", "scope": "global" },
      { "resource": "role", "action": "assign", "scope": "global" },
      { "resource": "tenant_settings", "action": "update", "scope": "global" }
    ]
  },
  "tenant": {
    "id": "e8a933c2-b1dc-473f-a1d9-8701be73a00f",
    "name": "Oscorp",
    "subdomain": "oscorp",
    "status": "trial",
    "plan": "professional"
  }
}
```

(40 permissions total — truncated above for readability)

**Response for Employee:**

```json
{
  "user": {
    "id": "e77e7ef9-f254-49ea-9042-e98a6f7b983f",
    "email": "harry@oscorp.com",
    "first_name": "Harry",
    "last_name": "Osborn",
    "roles": ["Employee"],
    "permissions": [
      { "resource": "attendance", "action": "read", "scope": "self" },
      { "resource": "employee", "action": "read", "scope": "self" },
      { "resource": "employee", "action": "update", "scope": "self" },
      { "resource": "leave_request", "action": "create", "scope": "self" },
      { "resource": "leave_request", "action": "read", "scope": "self" },
      { "resource": "payroll", "action": "read", "scope": "self" },
      { "resource": "user", "action": "read", "scope": "self" },
      { "resource": "user", "action": "update", "scope": "self" }
    ]
  },
  "tenant": { ... }
}
```

---

# 7. Authorization Flow

## How it works on every API request

```
1. User sends request with JWT
     GET /api/v1/employees
     Authorization: Bearer eyJ...

2. TenantResolver middleware
     → Resolves subdomain → Sets Current.tenant

3. Authenticatable concern
     → Decodes JWT → Loads user → Sets Current.user

4. Authorizable concern (in the controller)
     → authorize!("employee", "read")
     → Loads user's permissions (cached in Redis, 5 min TTL)
     → Checks: does any permission match resource="employee", action="read"?
     → If scope matters: checks scope hierarchy (global > department > team > self)
     → Allow → continue to controller action
     → Deny → return 403 Forbidden

5. Controller action runs with scoped data
```

## How scope resolution works

When a controller needs to filter records by the user's scope:

```
authorize!("employee", "read")
scope = authorization_scope("employee", "read")

scope == "global"     → Employee.all (all employees in tenant)
scope == "department" → Employee.where(department: current_user.departments)
scope == "team"       → Employee.where(manager: current_user)
scope == "self"       → Employee.where(id: current_user.employee_id)
```

The `authorization_scope` method returns the highest scope the user has. The controller/service then uses it to filter records.

---

# 8. Real-Time Test Results

All tests run against the live development environment on 2026-04-13.

## Test 1: Tenant registration creates default roles

**Request:**

```bash
curl -X POST http://lvh.me:3001/api/v1/auth/register/tenant \
  -H "Content-Type: application/json" \
  -d '{"tenant": {"name": "Oscorp", "subdomain": "oscorp", "plan": "professional"}, "user": {"email": "norman@oscorp.com", "password": "goblin2026!", "password_confirmation": "goblin2026!", "first_name": "Norman", "last_name": "Osborn"}}'
```

**Result:** 201 Created

**Verified:** 5 system roles created for the new tenant:
- Tenant Admin (40 permissions)
- HR Director (16 permissions)
- HR Manager (15 permissions)
- Department Manager (11 permissions)
- Employee (8 permissions)

Norman was auto-assigned the "Tenant Admin" role.

## Test 2: User registration assigns Employee role

**Request:**

```bash
curl -X POST http://oscorp.lvh.me:3001/api/v1/auth/register/user \
  -H "Content-Type: application/json" \
  -d '{"user": {"email": "harry@oscorp.com", "password": "spider2026!", "password_confirmation": "spider2026!", "first_name": "Harry", "last_name": "Osborn"}}'
```

**Result:** 201 Created

**Verified:** Harry was auto-assigned the "Employee" role with 8 self-scope permissions.

## Test 3: Tenant Admin — full access via /me

**Request:**

```bash
TOKEN=$(curl -s -X POST http://oscorp.lvh.me:3001/api/v1/auth/login \
  -H "Content-Type: application/json" \
  -d '{"email":"norman@oscorp.com","password":"goblin2026!"}' | python3 -c "import sys,json; print(json.load(sys.stdin)['tokens']['access_token'])")

curl http://oscorp.lvh.me:3001/api/v1/auth/me -H "Authorization: Bearer $TOKEN"
```

**Result:**
- roles: ["Tenant Admin"]
- permissions: 40 total
- Has global access to every resource

## Test 4: Employee — restricted access via /me

**Request:**

```bash
TOKEN=$(curl -s -X POST http://oscorp.lvh.me:3001/api/v1/auth/login \
  -H "Content-Type: application/json" \
  -d '{"email":"harry@oscorp.com","password":"spider2026!"}' | python3 -c "import sys,json; print(json.load(sys.stdin)['tokens']['access_token'])")

curl http://oscorp.lvh.me:3001/api/v1/auth/me -H "Authorization: Bearer $TOKEN"
```

**Result:**
- roles: ["Employee"]
- permissions: 8 total, all self-scope
- attendance:read:self
- employee:read:self, employee:update:self
- leave_request:create:self, leave_request:read:self
- payroll:read:self
- user:read:self, user:update:self

## Test 5: Permission checks (backend rails runner)

Tested using `AuthorizationService.can?` directly:

**Norman (Tenant Admin):**
- Can create employees? **true**
- Can process payroll? **true**
- Can manage roles? **true**

**Harry (Employee):**
- Can read own profile? **true**
- Can read all users? **false**
- Can create employees? **false**
- Can process payroll? **false**
- Can apply for leave? **true**
- Can approve leaves? **false**
- Employee read scope: **self**

## Test 6: Role permission comparison

| Permission | Tenant Admin | HR Director | HR Manager | Dept Manager | Employee |
|---|---|---|---|---|---|
| employee:create:global | Yes | Yes | Yes | No | No |
| employee:read:global | Yes | Yes | Yes | No | No |
| employee:read:department | Yes | No | Yes | Yes | No |
| employee:read:self | Yes | No | No | Yes | Yes |
| leave_request:approve:global | Yes | Yes | Yes | No | No |
| leave_request:approve:team | Yes | No | No | Yes | No |
| leave_request:create:self | Yes | No | No | Yes | Yes |
| payroll:process:global | Yes | Yes | No | No | No |
| payroll:read:self | Yes | No | No | Yes | Yes |
| role:assign:global | Yes | No | No | No | No |
| tenant_settings:update:global | Yes | No | No | No | No |
| report:export:global | Yes | Yes | No | No | No |

---

# 9. How Future Modules Use RBAC

When building a new module (e.g., expenses), there are only two things to do:

**Step 1:** Add permission records in `RbacSeedService::PERMISSIONS`:

```ruby
{ resource: "expense", action: "create", scope: "self", description: "Submit expenses" },
{ resource: "expense", action: "read", scope: "global", description: "View all expenses" },
{ resource: "expense", action: "read", scope: "self", description: "View own expenses" },
{ resource: "expense", action: "approve", scope: "department", description: "Approve department expenses" },
```

**Step 2:** Add `authorize!` in the controller:

```ruby
class Api::V1::ExpensesController < Api::BaseController
  before_action -> { authorize!("expense", "create") }, only: [:create]
  before_action -> { authorize!("expense", "approve") }, only: [:approve]

  def index
    authorize!("expense", "read")
    scope = authorization_scope("expense", "read")
    # scope = "global" | "department" | "self"
    # use scope to filter records
  end
end
```

No changes needed to:
- AuthorizationService
- Authorizable concern
- RBAC models
- Redis caching logic
- Frontend permission utility

The frontend just uses the same `can("expense", "create")` pattern.

---

# 10. Caching

User permissions are cached in Redis with a 5-minute TTL.

- **Cache key:** `rbac:user:{user_id}:permissions`
- **TTL:** 300 seconds (5 minutes)
- **Invalidated:** When a user's role is changed via `RbacSeedService.assign_role!`
- **Fallback:** If Redis is unavailable, permissions are loaded directly from PostgreSQL on every request

---

# 11. File Map

**Models:**
- `app/models/permission.rb` — Global permission definitions (resource + action + scope)
- `app/models/role.rb` — Tenant-scoped roles with system role flag
- `app/models/role_permission.rb` — Role to Permission join
- `app/models/user_role.rb` — User to Role join (tenant-scoped)

**Services:**
- `app/services/authorization_service.rb` — Permission checking, scope resolution, Redis cache
- `app/services/rbac_seed_service.rb` — Seeds permissions, creates default roles, assigns roles

**Controller concerns:**
- `app/controllers/concerns/authorizable.rb` — `authorize!`, `can?`, `authorization_scope` helpers

**Serializers:**
- `app/serializers/user_serializer.rb` — `with_permissions` method returns user + roles + permissions

---

# 12. Not Yet Implemented

**Role management API** — Not started
→ CRUD endpoints for creating custom roles, assigning permissions to roles, assigning roles to users

**Custom roles** — Schema ready
→ Tenants can create non-system roles. The model supports it, but no API exists yet.

**Scope-based record filtering** — Logic ready, not wired
→ `authorization_scope` returns the scope, but no module uses it yet (no employees/leaves module)

**Permission caching on frontend** — Guide provided
→ Frontend needs to call `GET /me` and store permissions. Guide is in FRONTEND_RBAC_INTEGRATION.md

---

# 13. Testing Cheatsheet

**Register a new tenant (roles auto-created):**

```bash
curl -X POST http://lvh.me:3001/api/v1/auth/register/tenant \
  -H "Content-Type: application/json" \
  -d '{"tenant": {"name": "Test Co", "subdomain": "test", "plan": "starter"}, "user": {"email": "admin@test.com", "password": "password123", "password_confirmation": "password123", "first_name": "Admin", "last_name": "User"}}'
```

**Register an employee (Employee role auto-assigned):**

```bash
curl -X POST http://test.lvh.me:3001/api/v1/auth/register/user \
  -H "Content-Type: application/json" \
  -d '{"user": {"email": "emp@test.com", "password": "password123", "password_confirmation": "password123", "first_name": "Jane", "last_name": "Doe"}}'
```

**Login and get token:**

```bash
TOKEN=$(curl -s -X POST http://test.lvh.me:3001/api/v1/auth/login \
  -H "Content-Type: application/json" \
  -d '{"email":"admin@test.com","password":"password123"}' \
  | python3 -c "import sys,json; print(json.load(sys.stdin)['tokens']['access_token'])")
```

**Fetch user profile with permissions:**

```bash
curl http://test.lvh.me:3001/api/v1/auth/me \
  -H "Authorization: Bearer $TOKEN"
```

**Verify via rails runner:**

```bash
docker compose exec web rails runner '
Current.tenant = Tenant.find_by(subdomain: "test")
user = User.find_by(email: "admin@test.com")
puts "Roles: #{user.roles.pluck(:name)}"
puts "Permissions: #{AuthorizationService.permissions_for(user).count}"
puts "Can create employees? #{AuthorizationService.can?(user, resource: "employee", action: "create")}"
'
```
