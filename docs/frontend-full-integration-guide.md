# Gamma Kye — Complete Frontend Integration Guide

> 152 API endpoints. This doc covers every one of them with: what page it belongs to, how to integrate, what each role sees, and how to verify.

**Backend URL:** `http://acme.lvh.me:3001/api/v1`
**Frontend URL:** `http://acme.lvh.me:5173`
**Password for all accounts:** `password123`

---

## IMPORTANT: How Authorization Works

The backend handles ALL access control. The frontend should:

1. **On login** — call `GET /auth/me` which returns `permissions: [{resource, action, scope}, ...]`
2. **Store permissions** in auth context
3. **Use permissions to show/hide UI** — but NEVER rely only on frontend checks. The backend will return 403 if unauthorized.
4. **Helper functions needed:**
   - `can(resource, action)` → true if user has ANY scope for this resource+action
   - `canWithScope(resource, action, minScope)` → true if user has at least this scope level
   - `hasGlobalScope(resource, action)` → shorthand for `canWithScope(resource, action, "global")`

**Scope hierarchy:** `global > department > team > self`

Example: A user with `employee:read:department` passes `can("employee", "read")` but fails `hasGlobalScope("employee", "read")`.

---

## IMPLEMENTATION ORDER

Build in this order. Each step depends on the previous.

```
Step 1:  Auth + Layout + Permission system          (foundation)
Step 2:  My Profile + Employee Directory             (employee self-service)
Step 3:  Attendance (clock in/out + calendar)         (daily use feature)
Step 4:  Leaves (apply + balances + requests)         (core HR feature)
Step 5:  Approvals (workflow approve/reject)          (manager feature)
Step 6:  Notifications                                (cross-cutting)
Step 7:  Settings — Organization structure            (admin config)
Step 8:  Settings — Leave config                      (admin config)
Step 9:  Settings — Attendance config                 (admin config)
Step 10: Settings — Roles & Permissions               (admin config)
Step 11: Settings — Users management                  (admin config)
Step 12: Settings — Workflows                         (admin config)
Step 13: Settings — Audit Logs                        (admin config)
Step 14: Employee Management (onboard/promote/etc)    (HR operations)
```

---

## STEP 1: Auth + Layout + Permission System

### Already implemented. Verify:

| Check | How |
|-------|-----|
| Login works | `POST /auth/login` with `admin@acme.com` / `password123` |
| Token stored | Access token in memory/state, refresh token in httpOnly cookie or localStorage |
| Auto-refresh | On 401, call `POST /auth/refresh` with refresh_token, retry original request |
| `/auth/me` called on app load | Returns `user` + `permissions[]` + `tenant` |
| Permissions stored in context | `AuthContext` provides `can()`, `canWithScope()` |
| Sidebar renders per role | See sidebar table below |
| Logout works | `DELETE /auth/logout` + clear tokens + redirect to login |

### Sidebar Visibility Rules

```
Use these exact permission checks:

Dashboard         → always visible
My Profile        → always visible
Attendance        → always visible (all employees have attendance:read:self)
Leaves            → always visible (all employees have leave_request:read:self)
Approvals         → always visible (employees see "My Requests", managers see "Pending")
Employees         → can("employee", "read") — everyone has at least self scope
                    BUT only show "Manage" sub-tab if canWithScope("employee", "read", "department")
Settings section  → only show if ANY of the sub-items are visible
  Organization    → hasGlobalScope("company", "read")
  Leave Config    → can("leave_type", "read")
  Att. Config     → can("shift", "read")
  Roles           → hasGlobalScope("role", "read")
  Users           → canWithScope("user", "read", "department")
  Workflows       → can("workflow", "read")
  Audit Logs      → hasGlobalScope("audit_log", "read")
```

### Verification Matrix

Login as each account and verify sidebar:

| Sidebar Item | admin@ | hr.director@ | hr.manager@ | manager@ | techlead@ | employee1@ |
|---|---|---|---|---|---|---|
| Dashboard | Yes | Yes | Yes | Yes | Yes | Yes |
| My Profile | Yes | Yes | Yes | Yes | Yes | Yes |
| Attendance | Yes | Yes | Yes | Yes | Yes | Yes |
| Leaves | Yes | Yes | Yes | Yes | Yes | Yes |
| Approvals | Yes | Yes | Yes | Yes | Yes | Yes |
| Employees | Yes | Yes | Yes | Yes | Yes | Yes (self only) |
| Settings | Yes | Yes | Yes | No | No | No |
| └ Organization | Yes | Yes (r/w) | No | No | No | No |
| └ Leave Config | Yes | Yes | Yes (read) | No | No | No |
| └ Att. Config | Yes | Yes | Yes (read) | No | No | No |
| └ Roles | Yes | No | No | No | No | No |
| └ Users | Yes | Yes | Yes | No | No | No |
| └ Workflows | Yes | Yes | Yes (read) | No | No | No |
| └ Audit Logs | Yes | Yes | No | No | No | No |

---

## STEP 2: My Profile + Employee Directory

### Page: `/my-profile`

**Who sees it:** All authenticated users

**APIs:**
```
GET  /my_profile                      → employee details + personal_detail
GET  /my_profile/leave_balances       → leave balance cards
GET  /my_profile/attendance_summary   → monthly attendance stats
GET  /my_profile/bank_details         → bank accounts list
GET  /my_profile/documents            → uploaded documents
GET  /my_profile/personal_details     → address, emergency contact, ID numbers
PATCH /my_profile                     → update phone, personal email, photo
PATCH /my_profile/update_personal_details → update address, emergency contact
```

**Page layout hint:**
- Left column: photo, name, employee number, designation, department, location
- Right column: tabs (Overview, Personal, Bank, Documents)
- Overview tab: leave balance cards (colored by leave_type.color_code) + attendance summary (present/absent/late counts)
- Personal tab: current address, permanent address, emergency contact, ID numbers — editable
- Bank tab: list of bank accounts with primary badge
- Documents tab: list with document type badge, verified status, attachment link

**What each role sees:** Same page for everyone — it's your OWN profile. No role differences.

**Verify as employee1@acme.com:**
- Name shows "Neha Patel", employee number "EMP-000006"
- Department "Engineering", Designation "SDE II", Grade "L3 - Senior"
- Leave balances: CL=12, SL=6, EL=15, LOP=0 (no Maternity since gender not set)
- Attendance summary for current month

---

### Page: `/employees` (Directory)

**Who sees it:** All users (scope-filtered by backend)

**APIs:**
```
GET /employees                        → directory list (scoped by role)
GET /employees/:id                    → employee detail (read-only)
GET /employees?department_id=uuid     → filter by department
```

**Page layout hint:**
- Card grid or table view with search and department filter
- Each card: photo, name, designation, department, location, email, phone
- Click card → read-only profile view

**Role differences:**
| Role | What they see |
|------|-------------|
| Employee | Only their own card |
| Dept Manager | Their direct reports + themselves |
| HR Manager | Their department's employees |
| HR Director / Admin | All 8 employees |

**Verify:** Login as `employee1@acme.com` → should see only Neha Patel. Login as `techlead@acme.com` → should see Neha + Arjun (direct reports). Login as `admin@acme.com` → all 8.

---

## STEP 3: Attendance

### Page: `/attendance`

**Who sees it:** All authenticated users

**APIs:**
```
GET  /attendance/today                 → today's record (or null)
GET  /attendance?year=2026&month=4     → monthly records
GET  /attendance/monthly_summary?year=2026&month=4 → summary stats
POST /attendance/clock_in              → clock in (optional: { source: "web" })
POST /attendance/clock_out             → clock out
```

**Page layout hint:**
- Top section: Clock in/out widget
  - If not clocked in: big "Clock In" button with current time
  - If clocked in but not out: "Clock Out" button with running timer (clock_in time → now)
  - If clocked out: show "Completed" with total_hours
  - Show late indicator badge if `is_late: true`
- Middle section: Monthly calendar grid
  - Each day cell colored: green=present, red=absent, blue=on_leave, gray=weekly_off, yellow=holiday, orange=half_day
  - Click a day → show detail (clock in/out times, hours, late status)
  - Prev/Next month navigation
- Bottom section: Monthly summary stats
  - Cards: Present (X days), Absent (X), On Leave (X), Late (X), Total Hours (X), Overtime (X hrs)

**Errors to handle:**
- "Already clocked in" → disable Clock In button after first click
- "Not clocked in" → don't show Clock Out if today's record has no clock_in
- "Already clocked out" → show completed state

**Verify as employee1@acme.com:**
- Should see ~3 past working days as green (seeded attendance)
- Saturday/Sunday should be gray
- Click "Clock In" → status changes, late badge if after 9:15 AM
- Click "Clock Out" → shows total hours

---

### Page: Attendance Regularization (sub-section of `/attendance`)

**APIs:**
```
GET  /attendance_regularizations       → list of my regularization requests
POST /attendance_regularizations       → submit regularization
POST /attendance_regularizations/:id/cancel → cancel pending regularization
```

**Page layout hint:**
- On the calendar, if a day shows "Absent" or has missing punch, show "Request Regularization" link
- Opens form: shows original clock in/out (from attendance_record), input fields for corrected times, reason text field
- Submit → creates regularization + starts workflow → manager gets notified
- My regularization requests list with status badges (pending/approved/rejected)

**Body for creating:**
```json
{
  "attendance_record_id": "uuid-of-the-absent-day",
  "requested_clock_in": "2026-04-10T09:00:00+05:30",
  "requested_clock_out": "2026-04-10T18:00:00+05:30",
  "reason": "Forgot to punch in"
}
```

---

## STEP 4: Leaves

### Page: `/leaves`

**Who sees it:** All authenticated users

**APIs:**
```
GET  /leave_requests/balances          → my leave balances
GET  /leave_requests                   → my leave requests list
GET  /leave_requests/:id              → leave request detail
POST /leave_requests                   → apply for leave
POST /leave_requests/:id/cancel       → cancel pending request
```

**Page layout hint:**
- Top: Leave balance cards — one card per leave type
  - Card shows: name, color (from color_code), used/total (e.g., "3 / 12 used"), progress bar
  - Only show leave types where balance record exists (backend filters by applicability)
- Middle: "Apply for Leave" button → opens form
  - Form: Leave type dropdown (load from balances, show available days), date range picker, half-day toggles for start/end, reason textarea
  - On type select: show current balance
  - On date submit: backend calculates number_of_days (excludes holidays + weekly offs)
  - Submit button disabled if form invalid
- Bottom: Leave requests list
  - Table: leave type (colored badge), dates, days, status (badge), actions
  - Pending requests show "Cancel" button
  - Click row → detail view with workflow timeline (reuse Phase 0 workflow component)

**Apply leave body:**
```json
{
  "leave_type_id": "uuid",
  "start_date": "2026-04-20",
  "end_date": "2026-04-22",
  "start_half": null,
  "end_half": "second_half",
  "reason": "Family event"
}
```

**Errors to show as toast/alert:**
```
"Insufficient balance. Available: 10.0, Requested: 15.0"
"You have an overlapping leave request"
"Leave must be applied 3 days in advance"
"Maximum 5 consecutive days allowed"
"This leave type is only for female employees"
```

**What happens after submission:**
1. Backend creates leave_request with status "pending"
2. Backend starts workflow → assigns to reporting_manager (step 1)
3. Manager gets notification
4. When all steps approved → balance auto-deducted, attendance marked "on_leave"
5. Employee gets notification "Leave approved/rejected"

**Verify as employee1@acme.com:**
- Should see 4 balance cards (CL=12, SL=6, EL=15, LOP=0)
- Should see 1 existing leave request (3 days CL, pending)
- Apply for SL for 1 day → should succeed
- Apply for CL overlapping with existing → should show overlap error
- Apply for 20 days CL → should show insufficient balance error

---

## STEP 5: Approvals

### Page: `/approvals`

**Already implemented in Phase 0. Updates needed for Phase 1:**

**APIs:**
```
GET  /workflow_instances?my_requests=true    → employee's own requests
GET  /workflow_instances?my_pending=true     → items awaiting my approval
GET  /workflow_instances                     → all (admin only)
GET  /workflow_instances/:id                → detail with step timeline
POST /workflow_instances/:id/approve        → approve current step
POST /workflow_instances/:id/reject         → reject current step
POST /workflow_instances/:id/cancel         → cancel workflow
```

**Phase 1 additions:**
- Entity types now include `leave_request` and `attendance_regularization` (in addition to Phase 0 generic ones)
- When displaying an approval item, use `entity_type` to show the right context:
  - `leave_request` → show leave type, dates, days, reason. Link to `/leaves/:entity_id`
  - `attendance_regularization` → show date, requested times, reason. Link to `/attendance`
  - Other → show generic workflow info

**Tab visibility:**
| Tab | Employee | Dept Manager | HR Manager | Admin |
|-----|----------|-------------|-----------|-------|
| My Requests | Yes | Yes | Yes | Yes |
| Pending Approvals | Hidden | Yes | Yes | Yes |
| All | Hidden | Hidden | Hidden | Yes |

**Button visibility on detail page:**
```
Approve/Reject → only if current_step.assigned_to.id === currentUser.id
Cancel         → only if workflow.initiated_by.id === currentUser.id AND status is pending/in_progress
```

**Verify:**
- `techlead@acme.com` → Pending tab → Neha's leave request → can Approve/Reject
- `employee1@acme.com` → My Requests → her leave → can Cancel, cannot Approve
- `admin@acme.com` → All tab → sees everything

---

## STEP 6: Notifications

### Component: Notification Bell (header)

**Already implemented in Phase 0. Verify it still works with Phase 1 data.**

**APIs:**
```
GET   /notifications                    → list with unread_count
GET   /notifications?unread=true        → only unread
PATCH /notifications/:id/mark_read     → mark single as read
POST  /notifications/mark_all_read     → mark all as read
```

**Deep linking by reference_type:**
```
WorkflowInstance          → /approvals/:reference_id
LeaveRequest              → /leaves (show detail of the request)
AttendanceRegularization  → /attendance
```

**Verify as techlead@acme.com:**
- Bell shows unread badge
- Clicking bell shows "Leave request pending" notification
- Clicking notification navigates to approval detail page

---

## STEP 7: Settings — Organization Structure

### Page: `/settings/organization`

**Who sees it:** `hasGlobalScope("company", "read")` → Admin, HR Director

**APIs:**
```
# Companies
GET    /manage/companies          → list
GET    /manage/companies/:id      → detail
POST   /manage/companies          → create
PUT    /manage/companies/:id      → update
DELETE /manage/companies/:id      → delete

# Locations
GET    /manage/locations          → list
POST   /manage/locations          → create
PUT    /manage/locations/:id      → update
DELETE /manage/locations/:id      → delete

# Departments
GET    /manage/departments              → list (supports ?root=true, ?company_id=uuid)
GET    /manage/departments/:id          → detail with sub_departments + head_employee
POST   /manage/departments              → create
PUT    /manage/departments/:id          → update
DELETE /manage/departments/:id          → delete (fails if has employees)
PATCH  /manage/departments/:id/assign_head → assign department head

# Grades
GET    /manage/grades             → list (ordered by rank)
POST   /manage/grades             → create (requires rank)
PUT    /manage/grades/:id         → update
DELETE /manage/grades/:id         → delete (fails if employees assigned)

# Designations
GET    /manage/designations       → list (ordered by level)
POST   /manage/designations       → create
PUT    /manage/designations/:id   → update
DELETE /manage/designations/:id   → delete (fails if employees assigned)

# Business Units
GET    /manage/business_units     → list
POST   /manage/business_units     → create (requires company_id)
PUT    /manage/business_units/:id → update
DELETE /manage/business_units/:id → delete
```

**Page layout hint:**
- Tab bar: Companies | Locations | Departments | Grades | Designations | Business Units
- Each tab: table with CRUD actions
- Departments tab: tree view showing hierarchy (parent → children). Each node shows name, code, head, employee count
- Delete buttons disabled with tooltip "Has employees" if can't delete
- HR Director can read+update but NOT create or delete (show buttons conditionally)

**Verify as admin@acme.com:**
- 1 company, 2 locations, 5 departments (3 root + 2 sub under Engineering), 6 grades, 9 designations
- Create a new department under Engineering → appears in tree
- Try deleting Engineering dept → should fail (has employees)
- Assign department head via dropdown

**Verify as hr.director@acme.com:**
- Can see all tabs
- Can edit existing items
- Cannot see Create/Delete buttons (no create/delete permissions)

**Verify as employee1@acme.com:**
- Cannot access `/settings/organization` at all (no company:read:global)

---

## STEP 8: Settings — Leave Config

### Page: `/settings/leave-config`

**Who sees it:** `can("leave_type", "read")` → Admin, HR Director, HR Manager

**APIs:**
```
# Leave Types
GET    /manage/leave_types              → list
GET    /manage/leave_types/:id          → detail (all config fields)
POST   /manage/leave_types              → create
PUT    /manage/leave_types/:id          → update
DELETE /manage/leave_types/:id          → delete

# Leave Policies
GET    /manage/leave_policies           → list (supports ?leave_type_id=uuid)
GET    /manage/leave_policies/:id       → detail
POST   /manage/leave_policies           → create
PUT    /manage/leave_policies/:id       → update
DELETE /manage/leave_policies/:id       → delete

# Holiday Calendars
GET    /manage/holiday_calendars        → list (supports ?year=2026)
GET    /manage/holiday_calendars/:id    → detail with holidays[]
POST   /manage/holiday_calendars        → create
PUT    /manage/holiday_calendars/:id    → update
DELETE /manage/holiday_calendars/:id    → delete

# Holidays (nested under calendar)
GET    /manage/holiday_calendars/:cal_id/holidays     → list
POST   /manage/holiday_calendars/:cal_id/holidays     → add holiday
PUT    /manage/holiday_calendars/:cal_id/holidays/:id → update
DELETE /manage/holiday_calendars/:cal_id/holidays/:id → remove
```

**Page layout hint:**
- 3 tabs: Leave Types | Leave Policies | Holiday Calendars
- Leave Types: cards with color dot, name, code, key toggles (paid, carry forward, encashable). Click → edit form
- Leave Policies: table grouped by leave type. Shows quota, accrual type, applicability. Click → edit form with advanced settings
- Holiday Calendars: select year → shows calendar grid with marked holidays. Click date → add/edit/delete holiday

**Role differences:**
| Action | HR Manager | HR Director | Admin |
|--------|-----------|-------------|-------|
| View | Yes | Yes | Yes |
| Edit | Yes | Yes | Yes |
| Create/Delete | No | Yes | Yes |

**Verify:**
- 5 leave types: CL (blue), SL (red), EL (green), LOP (gray), ML (pink)
- 5 policies (1 per type), each with annual quota
- 1 holiday calendar with 8 holidays

---

## STEP 9: Settings — Attendance Config

### Page: `/settings/attendance-config`

**Who sees it:** `can("shift", "read")` → Admin, HR Director, HR Manager, Dept Manager

**APIs:**
```
# Shifts
GET    /manage/shifts                   → list
POST   /manage/shifts                   → create
PUT    /manage/shifts/:id              → update
DELETE /manage/shifts/:id              → delete

# Overtime Rules
GET    /manage/overtime_rules           → list
POST   /manage/overtime_rules           → create
PUT    /manage/overtime_rules/:id      → update
```

**Page layout hint:**
- 2 tabs: Shifts | Overtime Rules
- Shifts: table showing name, times (09:00-18:00), grace minutes, full day hours, weekly offs (chips: Sat, Sun), default badge
- Overtime Rules: table showing name, threshold hours, rate multiplier, max daily/monthly hours, holiday rate

**Verify:**
- 1 default shift (General: 9:00-18:00, 15 min grace, Sat-Sun off)
- Dept Manager can only view (read-only), no create/edit/delete buttons

---

## STEP 10: Settings — Roles & Permissions

### Page: `/settings/roles`

**Who sees it:** `hasGlobalScope("role", "read")` → Admin only

**APIs:**
```
GET    /manage/roles                    → list with users_count, permissions_count
GET    /manage/roles/:id               → detail with permissions[]
POST   /manage/roles                    → create custom role (with permission_ids)
PUT    /manage/roles/:id               → update name/description
DELETE /manage/roles/:id               → delete (fails if has users)
PUT    /manage/roles/:id/permissions   → bulk sync permissions
GET    /manage/permissions?grouped=true → all permissions grouped by resource
```

**Page layout hint:**
- Role cards: name, description, users_count, permissions_count. System role badge (non-editable)
- Click role → detail with grouped permission checklist
- System roles: read-only checklist. Custom roles: editable checkboxes + Save button
- Create role: name, description, permission checklist → Submit
- Delete: confirm dialog. Show error if role has users assigned

**Verify:**
- 6 roles: 5 system (Tenant Admin=100, HR Director=57, HR Manager=38, Dept Manager=26, Employee=21) + 1 custom (Report Viewer=2)
- Click Tenant Admin → all 100 checkboxes checked, read-only
- Click Report Viewer → 2 checked, editable
- Create new role with some permissions → appears in list
- Delete Report Viewer → succeeds. Delete system role → fails

---

## STEP 11: Settings — Users

### Page: `/settings/users`

**Who sees it:** `canWithScope("user", "read", "department")` → Admin, HR Director, HR Manager

**APIs:**
```
GET    /manage/users                    → list (supports ?status=active)
GET    /manage/users/:id               → detail with effective permissions[]
PUT    /manage/users/:id               → update first_name, last_name, status
POST   /manage/users/:id/assign_role   → assign role (body: { role_id })
DELETE /manage/users/:id/remove_role   → remove role (body: { role_id })
```

**Page layout hint:**
- Table: name, email, status badge (active=green, inactive=gray, locked=red), role chips, last login
- Filter: status dropdown (All, Active, Inactive, Locked)
- Click user → detail page:
  - Info section: name, email (read-only), status toggle
  - Roles section: current roles as removable chips + "Add Role" dropdown
  - Permissions section: read-only grouped checklist showing effective permissions from all roles

**Safety guards (backend enforces, frontend should also prevent):**
- Can't deactivate your own account (gray out toggle, tooltip: "Cannot deactivate yourself")
- Can't remove the last Tenant Admin role (show warning)
- Can't edit system role assignment if it's the last one of that type

**Verify:**
- 8 users listed with correct roles
- Change employee1 status to inactive → works. Try your own → fails
- Assign "Report Viewer" role to employee2 → appears as chip
- Remove it → chip removed

---

## STEP 12: Settings — Workflows

### Page: `/settings/workflows`

**Who sees it:** `can("workflow", "read")` → Admin, HR Director, HR Manager (read-only)

**APIs:**
```
GET    /manage/workflow_definitions                       → list
GET    /manage/workflow_definitions/:id                   → detail with steps[]
POST   /manage/workflow_definitions                       → create with steps
PUT    /manage/workflow_definitions/:id                   → update
DELETE /manage/workflow_definitions/:id                   → delete
POST   /manage/workflow_definitions/:id/steps            → add step
PUT    /manage/workflow_definitions/:id/steps/:step_id   → update step
DELETE /manage/workflow_definitions/:id/steps/:step_id   → remove step
```

**Page layout hint:**
- List: workflow name, entity type badge, active/inactive toggle, step count
- Detail: step builder showing ordered steps. Each step: step number, approver type dropdown, reject action dropdown, escalation hours input
- Approver type options: `reporting_manager`, `department_head`, `role:RoleName`, `specific_user`

**Verify:**
- 3 definitions: Leave Approval (2 steps), Attendance Regularization (1 step), Expense Approval (1 step)
- HR Manager sees list but no create/edit/delete buttons (read-only permission)

---

## STEP 13: Settings — Audit Logs

### Page: `/settings/audit-logs`

**Who sees it:** `hasGlobalScope("audit_log", "read")` → Admin, HR Director

**APIs:**
```
GET /manage/audit_logs     → list (supports filters + pagination)
GET /manage/audit_logs/:id → detail
```

**Query params:** `resource_type`, `user_id`, `action_filter`, `from`, `to`, `limit`, `offset`

**Page layout hint:**
- Filterable table: date, user, action (badge: create=green, update=blue, delete=red), resource type, changes
- Changes column: JSON diff display (for update: show old → new values)
- Filters bar: resource type dropdown, action dropdown, date range picker, user search
- Pagination: limit=25 per page, Previous/Next buttons using offset

**Verify:** 4 audit log entries. Filter by resource_type=Employee → 2 entries. Filter by action=create → 3 entries.

---

## STEP 14: Employee Management (HR Operations)

### Page: `/settings/employees` or `/employees/manage`

**Who sees it:** `canWithScope("employee", "read", "department")` → Admin, HR Director, HR Manager

**APIs:**
```
# CRUD
GET    /manage/employees                 → list (scoped by role)
GET    /manage/employees?active=true     → active only
GET    /manage/employees?department_id=uuid
GET    /manage/employees/:id            → full detail
POST   /manage/employees                 → onboard new employee
PUT    /manage/employees/:id            → update employee

# Lifecycle actions
POST   /manage/employees/:id/promote        → { designation_id, grade_id, effective_date, remarks }
POST   /manage/employees/:id/transfer       → { department_id, location_id, effective_date, remarks }
POST   /manage/employees/:id/change_manager → { reporting_manager_id, effective_date }
POST   /manage/employees/:id/offboard       → { exit_date, exit_reason }
```

**Onboard employee body:**
```json
{
  "employee": {
    "first_name": "Navya", "last_name": "S", "email_official": "navya@acme.com",
    "company_id": "uuid", "department_id": "uuid", "designation_id": "uuid",
    "grade_id": "uuid", "location_id": "uuid", "date_of_joining": "2026-05-01",
    "employment_type": "full_time", "gender": "female"
  },
  "personal_detail": { "current_address": "...", "emergency_contact_name": "..." },
  "bank_detail": { "bank_name": "HDFC", "account_number": "123", "ifsc_code": "HDFC001" }
}
```

**Page layout hint:**
- Table: photo, name, employee #, designation, department, status badge, actions dropdown
- Active/All toggle, department filter, search
- Click employee → detail page with tabs: Overview, Personal, Bank, Documents, Lifecycle History
- Actions dropdown per employee: Promote, Transfer, Change Manager, Offboard
- "Onboard Employee" button (top right) → multi-step wizard form:
  - Step 1: Basic info (name, email, company, department, designation, grade, location, DOJ)
  - Step 2: Personal details (address, emergency contact)
  - Step 3: Bank details
  - Submit → calls `POST /manage/employees` → auto-creates user account + leave balances + shift

**What onboarding does (backend handles automatically):**
1. Creates User record with email_official as login email
2. Assigns "Employee" role to user
3. Creates Employee record with auto-generated EMP-XXXXXX number
4. Creates EmployeePersonalDetail and BankDetail if provided
5. Creates "joining" lifecycle event
6. Initializes leave balances for all applicable leave types
7. Assigns default shift

**Lifecycle actions:**
- Promote: modal with new designation dropdown, new grade dropdown, effective date, remarks → creates lifecycle event
- Transfer: modal with new department, new location, effective date → creates lifecycle event
- Change Manager: modal with new reporting manager dropdown → creates lifecycle event
- Offboard: modal with exit date, exit reason → deactivates user, cancels pending leaves, ends shift assignment

**Verify as admin@acme.com:**
- 8 employees listed
- Click "Onboard Employee" → fill form → new employee appears with EMP-000009
- Login as the new employee → can see their profile, leave balances (auto-initialized)
- Promote Neha to Tech Lead → lifecycle event created
- Transfer Meera to Engineering → department changes

---

## RESPONSE SHAPES REFERENCE

All list endpoints return `{ plural_key: [...] }`. All detail endpoints return `{ singular_key: {...} }`. Mutations return `{ message: "...", singular_key: {...} }`.

**Pagination:** Only audit_logs has pagination (`limit`, `offset`, returns `total`). All others return full lists.

**Errors:** `{ "error": "message" }` for 401/403/404/422. `{ "errors": { "field": ["messages"] } }` for validation errors.

---

## SEED DATA SUMMARY (for testing)

| Entity | Count | Key Data |
|--------|-------|----------|
| Tenant | 1 | Acme Corporation, enterprise, acme.lvh.me |
| Users | 8 | One per role, password123 |
| Employees | 8 | EMP-000001 through EMP-000008 |
| Companies | 1 | Acme Corp Pvt Ltd |
| Locations | 2 | Bengaluru HQ, Mumbai Office |
| Departments | 5 | Engineering (+ Backend, Frontend), HR, Finance |
| Grades | 6 | L1 through L6 |
| Designations | 9 | Intern through Engineering Manager |
| Shifts | 1 | General 9:00-18:00 |
| Leave Types | 5 | CL=12, SL=6, EL=15, LOP=0, ML=182 |
| Leave Policies | 5 | One per type |
| Leave Balances | ~32 | 4 types x 8 employees |
| Holiday Calendar | 1 | India 2026, 8 holidays |
| Workflow Defs | 3 | Leave (2 steps), Regularization (1), Expense (1) |
| Leave Requests | 2 | Neha=pending, Arjun=approved |
| Attendance Records | ~6 | Last 5 working days for Neha + Arjun |
| Notifications | 4 | Spread across users |
| Audit Logs | 4 | Company/dept/employee actions |
| Permissions | 100 | Across 20 resources |
| Roles | 6 | 5 system + 1 custom |

---

## RE-SEEDING

```bash
docker compose exec web rails db:seed
```

Idempotent. Clears workflow instances, attendance, leaves, notifications, audit logs. Upserts users, employees, org structure.
