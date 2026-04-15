# Frontend RBAC Implementation Guide

## How RBAC Works

On login, `GET /auth/me` returns:
```json
{
  "user": {
    "permissions": [
      { "resource": "employee", "action": "read", "scope": "global" },
      { "resource": "employee", "action": "read", "scope": "self" },
      { "resource": "leave_request", "action": "create", "scope": "self" }
    ]
  }
}
```

## Helper Functions Required

```typescript
// Does user have ANY permission for resource+action (regardless of scope)?
function can(resource: string, action: string): boolean

// Does user have at least this scope level for resource+action?
// Scope hierarchy: global > department > team > self
function canWithScope(resource: string, action: string, minScope: string): boolean

// Shorthand for global scope check
function hasGlobal(resource: string, action: string): boolean
// = canWithScope(resource, action, "global")

// Get the best (broadest) scope user has for a resource+action
function getScope(resource: string, action: string): string | null
```

## IMPORTANT: Backend is the source of truth

Frontend permission checks are for **UI rendering only** (show/hide buttons, pages, tabs). The backend independently validates every API call with scope checks. If a user somehow reaches a button they shouldn't see, the API will return 403.

**Never** rely only on frontend checks for security.

---

## COMPLETE PERMISSION MAP — Role by Role

### Tenant Admin (100 permissions) — Full access

Can do everything. No frontend restrictions needed. Show all pages, all buttons, all CRUD operations.

The only things a Tenant Admin can NOT do (backend enforced):
- Modify system roles (name, delete)
- Deactivate their own account
- Remove the last Tenant Admin role

---

### HR Director (57 permissions)

**CAN:**
- View + edit org structure (companies, locations, departments, designations, grades) — but NOT create or delete
- Full CRUD on leave types, leave policies, holiday calendars
- Full CRUD on shifts, overtime rules
- View + manage all employees (global scope) — onboard, promote, transfer, change manager, offboard, set password
- Approve leaves (global)
- View + edit all users
- Manage workflows (CRUD)
- View audit logs
- View reports + export
- Process payroll

**CANNOT:**
- Create or delete companies, departments, designations, grades, locations (only read + update)
- Manage roles (no role:read:global) — cannot assign roles to employees
- Update tenant settings

---

### HR Manager (38 permissions)

**CAN:**
- View org structure (read-only)
- View + update leave types, leave policies, holiday calendars (no create/delete)
- View shifts, overtime rules (read-only)
- View + manage all employees (global scope) — onboard, promote, transfer, change manager, offboard, set password
- Approve leaves (department + global)
- View users (department scope)
- View workflows (read-only)
- View reports (read-only)

**CANNOT:**
- Create or delete org structure items
- Create or delete leave types/policies
- Create or delete shifts
- View audit logs
- Manage roles — cannot assign roles to employees
- View all users (only department)

---

### Department Manager (26 permissions)

**CAN:**
- View org structure references (departments, designations, grades, locations, leave types, shifts, holiday calendars) — read-only, needed for dropdowns and context
- View employees in department + team
- Edit basic employee fields within department (phone, personal details)
- Approve leave requests (team + department)
- Approve attendance regularizations (department)
- Create own leave requests
- View own attendance + payroll
- Upload/delete own files

**CANNOT:**
- Promote, transfer, change manager, offboard any employee (requires global scope)
- Onboard new employees
- Set password or deactivate accounts
- Assign roles
- Access any Settings pages
- Create/edit/delete org structure
- View all employees (only dept/team)
- View users page, workflows, audit logs

---

### Employee (21 permissions)

**CAN:**
- View org structure references (read-only — for dropdowns, profile context)
- View own employee profile
- Update own limited fields (phone, personal email, photo) via My Profile
- Create leave requests (self)
- View own leave requests + balances
- View own attendance
- Clock in/out
- Request attendance regularization (self)
- Upload/delete own files
- View own notifications

**CANNOT:**
- Edit any employee via manage endpoint (update requires department scope minimum)
- Promote, transfer, change manager, offboard anyone (including self)
- Set password or deactivate accounts (including self via manage endpoint)
- Approve anything
- Access any Settings page
- Onboard anyone
- View reports, audit logs, workflows, users, roles

---

## SENSITIVE ACTIONS — Backend Scope Requirements

These actions have strict scope requirements enforced by the backend controller:

| Action | Required Scope | Who Can Do It | Backend Check |
|--------|---------------|---------------|---------------|
| **Employee Directory** | none | ALL authenticated users | No RBAC scope — shows all employees with public fields only |
| **Employee Profile (full)** | `global` or self | Self, HR Mgr, HR Dir, Admin | Backend returns `profile_public` vs `profile_full` based on scope |
| **Manage employees list** | `department` | Dept Mgr, HR Mgr, HR Dir, Admin | `authorize!("employee", "read", scope: "department")` |
| **Edit employee basic fields** | `department` | Dept Mgr (own dept), HR Mgr, HR Dir, Admin | `authorize!("employee", "update", scope: "department")` |
| **Promote** | `global` | HR Mgr, HR Dir, Admin | `authorize!("employee", "update", scope: "global")` |
| **Transfer** | `global` | HR Mgr, HR Dir, Admin | `authorize!("employee", "update", scope: "global")` |
| **Change Manager** | `global` | HR Mgr, HR Dir, Admin | `authorize!("employee", "update", scope: "global")` |
| **Set Password** | `global` | HR Mgr, HR Dir, Admin | `authorize!("employee", "update", scope: "global")` |
| **Update Account Status** | `global` | HR Mgr, HR Dir, Admin | `authorize!("employee", "update", scope: "global")` |
| **Offboard** | any `delete` | HR Mgr, HR Dir, Admin | `authorize!("employee", "delete")` |
| **Onboard** | any `create` | HR Mgr, HR Dir, Admin | `authorize!("employee", "create")` |
| **Assign/Remove Role** | any `assign` | Admin ONLY | `authorize!("role", "assign")` |

**Frontend must match these checks to show/hide buttons correctly.**

---

## PAGE-BY-PAGE RBAC RULES

### Sidebar Visibility

```
Page/Section              Permission Check                         Roles that see it
─────────────────────────────────────────────────────────────────────────────────────
Dashboard                 always                                   ALL
My Profile                always                                   ALL
Attendance                always                                   ALL
Leaves                    always                                   ALL
Approvals                 always                                   ALL
Employee Directory        can("employee", "read")                  ALL (scoped)
─── Settings section ───  show if ANY child visible                Admin, HR Dir, HR Mgr
  Organization            hasGlobal("company", "read")             Admin, HR Dir
  Leave Config            can("leave_type", "read")                Admin, HR Dir, HR Mgr
  Attendance Config       can("shift", "read")                     Admin, HR Dir, HR Mgr, Dept Mgr
  Roles & Permissions     hasGlobal("role", "read")                Admin ONLY
  Users                   canWithScope("user", "read", "dept")     Admin, HR Dir, HR Mgr
  Workflows               can("workflow", "read")                  Admin, HR Dir, HR Mgr
  Audit Logs              hasGlobal("audit_log", "read")           Admin, HR Dir
  Tenant Settings         can("tenant_settings", "read")           Admin ONLY
─── Employee Management ─
  Manage Employees        canWithScope("employee", "read", "dept") Admin, HR Dir, HR Mgr
  Onboard Employee        can("employee", "create")                Admin, HR Dir, HR Mgr
```

---

### Employee Directory Page (`/employees`)

The directory is a **company phonebook** — all employees can see all other employees. This is how Keka and similar HRMS systems work. The RBAC scoping applies to **which fields** you see, not **which employees** you see.

**API:** `GET /employees`

| Feature | Detail |
|---------|--------|
| Page access | All authenticated users |
| Who appears | **ALL active employees** in the tenant (default) |
| Configurable | Admin can set `employee_directory_visibility` in tenant settings: `"all"` (default), `"department_only"`, `"team_only"` |
| Search | `?search=kumar` — searches name, email, employee number |
| Filter by department | `?department_id=uuid` |
| Filter by location | `?location_id=uuid` |
| Filter by designation | `?designation_id=uuid` |
| Pagination | `?page=1&per_page=25` — response includes `pagination: { page, per_page, total, total_pages }` |

**Response fields (same for all roles — directory card):**
```
id, employee_number, full_name, email_official, phone,
designation (name), department (name), location (name), profile_photo_url
```

No sensitive data (DOB, salary, bank, personal email) in directory listing.

**Frontend implementation:**
- Show grid/list of employee cards
- Search input + department/location filter dropdowns
- Pagination controls (prev/next or page numbers)
- Click card → opens profile detail (`GET /employees/:id`)
- NO edit/delete buttons on directory page (read-only for all)

---

### Employee Profile Detail Page (`/employees/:id`)

**Field-level access control** — the backend returns different fields based on who is viewing:

| Viewer | Serializer used | Fields returned |
|--------|----------------|-----------------|
| Employee viewing **another** employee | `profile_public` (15 fields) | name, email, phone, photo, designation, department, location, reporting manager, join date, employment type/status |
| Employee viewing **themselves** | `profile_full` (33 fields) | All above + DOB, gender, marital status, blood group, nationality, grade, business unit, personal email, dates, onboarding status |
| HR Manager / HR Director / Admin | `profile_full` (33 fields) | Same as self-view (full access to all employees) |
| HR via `/manage/employees/:id` | `detailed` (33 + user_account) | Full profile + user account (roles, login status, MFA) |

**What is NEVER returned in the directory/profile endpoints:**
- Bank details (separate API: `/my_profile/bank_details`)
- Salary information (future payroll module)
- Documents (separate API: `/my_profile/documents`)
- User account info (only via `/manage/employees/:id` for HR)

**Frontend: How to detect which view to show:**
```typescript
// The backend already returns the right fields. Just check what you got:
const hasPersonalDetails = 'date_of_birth' in employeeData;
// If true → full profile view. If false → public profile view.
```

**Action buttons on profile:**

| Button | Permission Check | Who sees it |
|---------|-----------------|-------------|
| Edit basic fields | `canWithScope("employee", "update", "department")` | Dept Mgr (own dept), HR Mgr, HR Dir, Admin |
| **Promote** | `hasGlobal("employee", "update")` | HR Mgr, HR Dir, Admin |
| **Transfer** | `hasGlobal("employee", "update")` | HR Mgr, HR Dir, Admin |
| **Change Manager** | `hasGlobal("employee", "update")` | HR Mgr, HR Dir, Admin |
| **Set Password** | `hasGlobal("employee", "update")` | HR Mgr, HR Dir, Admin |
| **Update Account** | `hasGlobal("employee", "update")` | HR Mgr, HR Dir, Admin |
| **Offboard** | `can("employee", "delete")` | HR Mgr, HR Dir, Admin |
| Roles & Access tab | `can("role", "assign")` | Admin ONLY |

**Full matrix — what each role sees on employee detail:**

| Section/Button | Employee (self) | Employee (other) | Dept Manager (own dept) | HR Manager | HR Director | Admin |
|---|---|---|---|---|---|---|
| Name, email, phone, photo | Yes | Yes | Yes | Yes | Yes | Yes |
| Designation, department, location | Yes | Yes | Yes | Yes | Yes | Yes |
| Reporting manager | Yes | Yes | Yes | Yes | Yes | Yes |
| Join date, employment type | Yes | Yes | Yes | Yes | Yes | Yes |
| DOB, gender, marital status | **Yes** | **No** | **No** | **Yes** | **Yes** | **Yes** |
| Blood group, nationality | **Yes** | **No** | **No** | **Yes** | **Yes** | **Yes** |
| Personal email | **Yes** | **No** | **No** | **Yes** | **Yes** | **Yes** |
| Grade, business unit | **Yes** | **No** | **No** | **Yes** | **Yes** | **Yes** |
| Edit basic fields | No | No | **Yes** | Yes | Yes | Yes |
| Promote | No | No | **No** | **Yes** | **Yes** | Yes |
| Transfer | No | No | **No** | **Yes** | **Yes** | Yes |
| Change Manager | No | No | **No** | **Yes** | **Yes** | Yes |
| Offboard | No | No | **No** | **Yes** | **Yes** | Yes |
| Set Password | No | No | **No** | **Yes** | **Yes** | Yes |
| Account status | No | No | **No** | **Yes** | **Yes** | Yes |
| Roles tab | No | No | No | No | No | **Yes** |

### Tenant Directory Visibility Config

Admin can control who sees who in the directory via tenant settings:

```bash
PATCH /manage/tenant_settings
{ "settings": { "employee_directory_visibility": "all" } }
```

| Value | Behavior |
|-------|----------|
| `"all"` (default) | Everyone sees all employees — like Keka |
| `"department_only"` | Employees see only their own department |
| `"team_only"` | Employees see only their direct team (manager + peers + reports) |

This is a **tenant-level** setting, not per-role. It applies equally to all non-HR users. HR/Admin always use `/manage/employees` which has its own RBAC scoping.

---

### My Profile Page (`/my-profile`)

| Element | Permission Check | Show for |
|---------|-----------------|----------|
| Page access | always (requires employee record) | ALL with employee record |
| View all info | always | ALL |
| Edit phone/email/photo | `can("employee", "update")` with self | ALL |
| Edit personal details | `can("employee", "update")` with self | ALL |
| View bank details | always | ALL (own data) |
| View documents | always | ALL (own data) |
| View leave balances | always | ALL (own data) |
| View attendance summary | always | ALL (own data) |

---

### Attendance Page (`/attendance`)

| Element | Permission Check | Show for |
|---------|-----------------|----------|
| Page access | always | ALL |
| Clock In/Out buttons | always (requires employee + shift) | ALL |
| View own calendar | `can("attendance", "read")` with self | ALL |
| View team attendance | `canWithScope("attendance", "read", "department")` | Dept Mgr, HR Mgr, HR Dir, Admin |
| Request regularization | `can("attendance_regularization", "create")` | ALL |
| Approve regularization | `can("attendance_regularization", "approve")` | Dept Mgr (dept), HR Dir (global), Admin |

---

### Leaves Page (`/leaves`)

| Element | Permission Check | Show for |
|---------|-----------------|----------|
| Page access | always | ALL |
| View own balances | `can("leave_request", "read")` with self | ALL |
| Apply for leave button | `can("leave_request", "create")` | ALL |
| View own requests | `can("leave_request", "read")` with self | ALL |
| View team requests | `canWithScope("leave_request", "read", "team")` | Dept Mgr |
| View all requests | `hasGlobal("leave_request", "read")` | HR Mgr, HR Dir, Admin |
| Cancel own request | own request + status=pending | ALL (own only) |

---

### Approvals Page (`/approvals`)

| Tab/Button | Permission Check | Show for |
|-----------|-----------------|----------|
| My Requests tab | always | ALL |
| Pending Approvals tab | has any `approve` permission on any resource | Dept Mgr, HR Mgr, HR Dir, Admin |
| All tab | `hasGlobal("workflow", "read")` | Admin ONLY |
| Approve button | `current_step.assigned_to.id === currentUser.id` | Assigned approver only |
| Reject button | same as Approve | Assigned approver only |
| Cancel button | `workflow.initiated_by.id === currentUser.id` | Initiator only |

---

### Settings — Organization (`/settings/organization`)

| Element | Permission Check | Show for |
|---------|-----------------|----------|
| Page access | `hasGlobal("company", "read")` | Admin, HR Dir |
| View all tabs | `hasGlobal("company", "read")` | Admin, HR Dir |
| **Create** button | `can("{resource}", "create")` | Admin ONLY |
| **Edit** button | `can("{resource}", "update")` | Admin, HR Dir |
| **Delete** button | `can("{resource}", "delete")` | Admin ONLY |

Replace `{resource}` with: `company`, `location`, `department`, `designation`, `grade`, `business_unit`

---

### Settings — Leave Config (`/settings/leave-config`)

| Element | Permission Check | Show for |
|---------|-----------------|----------|
| Page access | `can("leave_type", "read")` | Admin, HR Dir, HR Mgr |
| View leave types | `can("leave_type", "read")` | Admin, HR Dir, HR Mgr |
| **Create** leave type | `can("leave_type", "create")` | Admin, HR Dir |
| **Edit** leave type | `can("leave_type", "update")` | Admin, HR Dir, HR Mgr |
| **Delete** leave type | `can("leave_type", "delete")` | Admin, HR Dir |
| View policies | `can("leave_policy", "read")` | Admin, HR Dir, HR Mgr |
| **Create** policy | `can("leave_policy", "create")` | Admin, HR Dir |
| **Edit** policy | `can("leave_policy", "update")` | Admin, HR Dir, HR Mgr |
| **Delete** policy | `can("leave_policy", "delete")` | Admin, HR Dir |
| View holiday calendars | `can("holiday_calendar", "read")` | Admin, HR Dir, HR Mgr |
| **Create** calendar | `can("holiday_calendar", "create")` | Admin, HR Dir |
| **Add/edit** holidays | `can("holiday_calendar", "update")` | Admin, HR Dir, HR Mgr |
| **Delete** calendar | `can("holiday_calendar", "delete")` | Admin, HR Dir |

---

### Settings — Attendance Config (`/settings/attendance-config`)

| Element | Permission Check | Show for |
|---------|-----------------|----------|
| Page access | `can("shift", "read")` | Admin, HR Dir, HR Mgr, Dept Mgr |
| View shifts | `can("shift", "read")` | ALL above |
| **Create** shift | `can("shift", "create")` | Admin, HR Dir |
| **Edit** shift | `can("shift", "update")` | Admin, HR Dir |
| **Delete** shift | `can("shift", "delete")` | Admin, HR Dir |
| View OT rules | `can("overtime_rule", "read")` | Admin, HR Dir, HR Mgr |
| **Create** OT rule | `can("overtime_rule", "create")` | Admin, HR Dir |
| **Edit** OT rule | `can("overtime_rule", "update")` | Admin, HR Dir |

---

### Settings — Roles (`/settings/roles`)

| Element | Permission Check | Show for |
|---------|-----------------|----------|
| Page access | `hasGlobal("role", "read")` | Admin ONLY |
| View all roles | `can("role", "read")` | Admin |
| **Create** custom role | `can("role", "create")` | Admin |
| **Edit** custom role | `can("role", "update")` AND NOT system role | Admin |
| **Delete** custom role | `can("role", "delete")` AND NOT system role AND no users assigned | Admin |
| **Edit** permissions | `can("role", "update")` AND NOT system role | Admin |
| Assign role to employee | `can("role", "assign")` | Admin |
| System roles | always read-only, no edit/delete buttons | — |

---

### Settings — Users (`/settings/users`)

| Element | Permission Check | Show for |
|---------|-----------------|----------|
| Page access | `canWithScope("user", "read", "department")` | Admin, HR Dir, HR Mgr |
| View all users | scope = "global" | Admin, HR Dir |
| View dept users | scope = "department" | HR Mgr |
| Edit user status | `can("user", "update")` | Admin, HR Dir |
| Cannot deactivate self | backend blocks — gray out button | — |

> **Note:** Prefer managing users from the Employee detail page. This Users page is secondary — for orphan user accounts or edge cases.

---

### Settings — Workflows (`/settings/workflows`)

| Element | Permission Check | Show for |
|---------|-----------------|----------|
| Page access | `can("workflow", "read")` | Admin, HR Dir, HR Mgr (read-only) |
| View definitions | `can("workflow", "read")` | ALL above |
| **Create** workflow | `can("workflow", "create")` | Admin, HR Dir |
| **Edit** workflow/steps | `can("workflow", "update")` | Admin, HR Dir |
| **Delete** workflow | `can("workflow", "delete")` | Admin, HR Dir |

---

### Settings — Audit Logs (`/settings/audit-logs`)

| Element | Permission Check | Show for |
|---------|-----------------|----------|
| Page access | `hasGlobal("audit_log", "read")` | Admin, HR Dir |
| View all logs | `can("audit_log", "read")` | Admin, HR Dir |
| Filter/search | always (within page) | Admin, HR Dir |

---

### Settings — Tenant Settings (`/settings/tenant`)

| Element | Permission Check | Show for |
|---------|-----------------|----------|
| Page access | `can("tenant_settings", "read")` | Admin ONLY |
| View settings | `can("tenant_settings", "read")` | Admin |
| Edit settings | `can("tenant_settings", "update")` | Admin |

---

## SUMMARY: What each role CAN'T see/do

### Employee
```
DIRECTORY:       Can see ALL employees (public fields only: name, email, designation, dept, location)
PROFILE:         Viewing others → public profile only (NO DOB, personal email, blood group, grade)
                 Viewing self → full profile (all personal details)
HIDDEN sidebar:  Settings (all), Manage Employees
HIDDEN buttons:  Onboard, Edit, Promote, Transfer, Change Manager, Offboard, Set Password,
                 Account Status, Assign Role — ALL hidden on every employee
HIDDEN tabs:     Pending Approvals, All Approvals
VISIBLE:         Directory (all employees), own full profile, own attendance, own leaves,
                 own requests, org structure (read-only for dropdowns)
```

### Department Manager
```
DIRECTORY:       Can see ALL employees (same as Employee — it's a phonebook)
PROFILE:         Viewing others → public profile. Viewing self → full profile.
HIDDEN sidebar:  Settings (except Attendance Config read-only)
HIDDEN buttons:  Onboard, Promote, Transfer, Change Manager, Offboard, Set Password,
                 Account Status, Assign Role
HIDDEN tabs:     All Approvals
CAN do:          Edit basic employee fields in own department, Approve team/dept leaves,
                 Approve dept regularizations
VISIBLE:         Directory (all), team leave approvals, own self-service, attendance config (read)
```

### HR Manager
```
HIDDEN sidebar:  Roles, Audit Logs, Tenant Settings
HIDDEN buttons:  Assign Role, Create/Delete org structure, Create/Delete leave types
CAN do:          Onboard, Promote, Transfer, Change Manager, Offboard, Set Password,
                 Account Status — on ANY employee
VISIBLE:         All employees (global), Leave/Att config (read+edit), Users (dept),
                 Workflows (read), Employee management (full lifecycle)
```

### HR Director
```
HIDDEN sidebar:  Roles, Tenant Settings
HIDDEN buttons:  Assign Role, Create/Delete org structure
CAN do:          Everything HR Manager can + Audit Logs, full Workflow CRUD,
                 Leave type/policy CRUD, Shift CRUD, Org structure edit
VISIBLE:         Almost everything except Roles and Tenant Settings
```

### Tenant Admin
```
HIDDEN:          Nothing
VISIBLE:         Everything — all pages, all buttons, all CRUD, all roles
SPECIAL:         Only role that can assign/remove roles on employees
```

---

## MASTER ACCESS MATRIX

Every action, every role, one table:

| Action | Employee | Dept Mgr | HR Mgr | HR Dir | Admin |
|--------|----------|----------|--------|--------|-------|
| **Employee Directory (list)** | ALL | ALL | ALL | ALL | ALL |
| **Employee Profile (view other)** | public fields | public fields | full | full | full |
| **Employee Profile (view self)** | full | full | full | full | full |
| **Edit employee** | — | dept | global | global | global |
| **Onboard** | — | — | Yes | Yes | Yes |
| **Promote** | — | — | Yes | Yes | Yes |
| **Transfer** | — | — | Yes | Yes | Yes |
| **Change Manager** | — | — | Yes | Yes | Yes |
| **Offboard** | — | — | Yes | Yes | Yes |
| **Set Password** | — | — | Yes | Yes | Yes |
| **Account Status** | — | — | Yes | Yes | Yes |
| **Assign Role** | — | — | — | — | Yes |
| **Apply Leave** | Yes | Yes | — | — | Yes |
| **Approve Leave** | — | dept/team | dept/global | global | global |
| **Approve Regularization** | — | dept | — | global | global |
| **Clock In/Out** | Yes | Yes | Yes | Yes | Yes |
| **View Org Settings** | — | — | — | read/edit | full CRUD |
| **Leave Type Config** | — | — | read/edit | full CRUD | full CRUD |
| **Leave Policy Config** | — | — | read/edit | full CRUD | full CRUD |
| **Holiday Config** | — | — | read/edit | full CRUD | full CRUD |
| **Shift Config** | — | read | read | full CRUD | full CRUD |
| **OT Rules Config** | — | — | read | full CRUD | full CRUD |
| **Manage Roles** | — | — | — | — | full CRUD |
| **Manage Users** | — | — | dept | global | global |
| **Manage Workflows** | — | — | read | full CRUD | full CRUD |
| **Audit Logs** | — | — | — | read | read |
| **Tenant Settings** | — | — | — | — | full CRUD |

---

## Frontend Implementation Pattern

```typescript
const SCOPE_ORDER = ["global", "department", "team", "self"];

function can(resource: string, action: string): boolean {
  return permissions.some(p => p.resource === resource && p.action === action);
}

function canWithScope(resource: string, action: string, minScope: string): boolean {
  const minIndex = SCOPE_ORDER.indexOf(minScope);
  return permissions.some(p => 
    p.resource === resource && 
    p.action === action && 
    SCOPE_ORDER.indexOf(p.scope) <= minIndex
  );
}

function hasGlobal(resource: string, action: string): boolean {
  return canWithScope(resource, action, "global");
}

function getScope(resource: string, action: string): string | null {
  const matching = permissions.filter(p => p.resource === resource && p.action === action);
  if (!matching.length) return null;
  return matching.reduce((best, p) => {
    const idx = SCOPE_ORDER.indexOf(p.scope);
    const bestIdx = SCOPE_ORDER.indexOf(best);
    return idx < bestIdx ? p.scope : best;
  }, "self");
}

// Usage examples:
{can("employee", "create") && <Button>Onboard Employee</Button>}
{hasGlobal("employee", "update") && <Button>Promote</Button>}
{canWithScope("employee", "update", "department") && <Button>Edit</Button>}
{hasGlobal("role", "read") && <SidebarItem>Roles</SidebarItem>}
```

---

## Edge Cases

| Scenario | What happens |
|----------|-------------|
| Employee tries to access `/manage/employees/:id/promote` via API | Backend returns 403 — requires `employee:update:global` |
| Dept Manager tries to promote someone in their dept | Backend returns 403 — `employee:update:department` < `global` required |
| Employee tries `/settings/roles` via URL | Backend returns 403. Frontend should show "No permission" page |
| HR Manager tries to assign role | Backend returns 403 — no `role:assign` permission |
| HR Manager tries to delete a leave type | Backend returns 403. Frontend should hide Delete button |
| User has custom role with extra permissions | Frontend checks `can()` — shows what they have. Backend validates independently |
| User's permissions change mid-session | Permissions update on next `/auth/me` call. Redis cache clears server-side within 5 min |
| Admin tries to deactivate own account | Backend returns 403 — "Cannot deactivate your own account" |
| Admin tries to remove last Tenant Admin role | Backend returns 403 — "Cannot remove the last Tenant Admin" |
