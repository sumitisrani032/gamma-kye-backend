# Fresh Company Onboarding — Complete E2E Test Guide

> No seed data. You are a new company signing up for the first time. This guide walks through every feature in the order a real company would use them.

**Start from:** `http://lvh.me:5173`

---

## PHASE 1: Company Registration

### Step 1 — Register Your Tenant

```
Page:  http://lvh.me:5173/register
API:   POST /auth/register/tenant
```

Fill the form:
- Company name: **Stark Industries**
- Subdomain: **stark**
- Admin name: **Tony Stark**
- Email: **tony@stark.com**
- Password: **Admin@1234**

What happens on submit:
- Backend creates a Tenant (subdomain: stark, plan: starter, status: trial)
- Creates User (tony@stark.com, Tenant Admin role)
- Creates 5 system roles with all 100 permissions auto-distributed
- Returns JWT tokens → auto-login
- Redirects to: `http://stark.lvh.me:5173/dashboard`

**Verify:**
- Dashboard loads with "Stark Industries" in header
- User shows "Tony Stark / Tenant Admin"
- Sidebar shows ALL items (admin has full access)
- Notification bell shows 0

> At this point: 1 tenant, 1 user, 5 roles, 100 permissions, 0 employees, 0 everything else.

---

## PHASE 2: Set Up Organization Structure

> Tony (Tenant Admin) needs to configure the company before onboarding anyone.

### Step 2 — Create the Company Entity

```
Page:  /settings/organization → Companies tab
API:   POST /manage/companies
```

Create company:
- Name: **Stark Industries**
- Legal name: **Stark Industries Pvt. Ltd.**
- Tax ID: **29AABCS1234F1ZV**
- Country: India, City: Mumbai, State: Maharashtra
- Is primary: **true**

**Verify:** Company appears in the list. This is the legal entity employees will be assigned to.

### Step 3 — Create Office Locations

```
Page:  /settings/organization → Locations tab
API:   POST /manage/locations (call twice)
```

Create 2 locations:

| Name | Code | City | State | Timezone | Is HQ |
|------|------|------|-------|----------|-------|
| Mumbai HQ | MUM-HQ | Mumbai | Maharashtra | Asia/Kolkata | Yes |
| Bengaluru Office | BLR | Bengaluru | Karnataka | Asia/Kolkata | No |

**Verify:** 2 locations listed.

### Step 4 — Create Grades (Seniority Levels)

```
Page:  /settings/organization → Grades tab
API:   POST /manage/grades (call for each)
```

| Name | Code | Rank |
|------|------|------|
| Intern | G1 | 1 |
| Junior | G2 | 2 |
| Mid | G3 | 3 |
| Senior | G4 | 4 |
| Lead | G5 | 5 |
| Director | G6 | 6 |

**Verify:** 6 grades listed, ordered by rank.

### Step 5 — Create Designations (Job Titles)

```
Page:  /settings/organization → Designations tab
API:   POST /manage/designations (call for each)
```

| Name | Level |
|------|-------|
| Intern | 1 |
| Software Engineer | 2 |
| Senior Software Engineer | 3 |
| Tech Lead | 4 |
| Engineering Manager | 5 |
| HR Executive | 2 |
| HR Manager | 4 |
| CEO | 6 |

**Verify:** 8 designations listed.

### Step 6 — Create Departments

```
Page:  /settings/organization → Departments tab
API:   POST /manage/departments (call for each, parent departments first)
```

Create in order (parent first, then children):

| Name | Code | Parent | Company |
|------|------|--------|---------|
| Engineering | ENG | — | Stark Industries |
| Human Resources | HR | — | Stark Industries |
| Finance | FIN | — | Stark Industries |
| Backend Team | ENG-BE | Engineering | Stark Industries |
| Frontend Team | ENG-FE | Engineering | Stark Industries |

**Verify:** 5 departments. Engineering shows 2 sub-departments in tree view. No department heads yet (we need employees first).

---

## PHASE 3: Configure Shift & Attendance

> Before onboarding employees, set up the default work shift.

### Step 7 — Create Default Shift

```
Page:  /settings/attendance-config → Shifts tab
API:   POST /manage/shifts
```

Create:
- Name: **General Shift**
- Code: GEN
- Start time: **09:00**
- End time: **18:00**
- Grace minutes: **15**
- Full day hours: **8**
- Half day hours: **4**
- Weekly offs: **["saturday", "sunday"]**
- Is default: **true**
- Is active: **true**

**Verify:** 1 shift created with "Default" badge. When employees are onboarded, they'll auto-get this shift.

### Step 8 — Create Overtime Rule (optional)

```
Page:  /settings/attendance-config → Overtime Rules tab
API:   POST /manage/overtime_rules
```

Create:
- Name: **Standard OT**
- Threshold hours: **1** (OT starts 1 hour after shift ends)
- Rate multiplier: **1.5**
- Max daily OT hours: **4**
- Holiday rate: **2.0**

**Verify:** 1 overtime rule. This will auto-trigger when employees clock out late.

---

## PHASE 4: Configure Leave System

### Step 9 — Create Leave Types

```
Page:  /settings/leave-config → Leave Types tab
API:   POST /manage/leave_types (call for each)
```

| Name | Code | Paid | Carry Forward | Max CF Days | Color |
|------|------|------|--------------|-------------|-------|
| Casual Leave | CL | Yes | No | 0 | #4299E1 (blue) |
| Sick Leave | SL | Yes | No | 0 | #F56565 (red) |
| Earned Leave | EL | Yes | Yes | 10 | #48BB78 (green) |
| Loss of Pay | LOP | No | No | 0 | #A0AEC0 (gray) |

Set is_negative_balance_allowed=true, max_negative_days=30 for LOP.

**Verify:** 4 leave types with color dots in the list.

### Step 10 — Create Leave Policies

```
Page:  /settings/leave-config → Leave Policies tab
API:   POST /manage/leave_policies (call for each)
```

| Name | Leave Type | Annual Quota | Accrual | Applicable To |
|------|-----------|-------------|---------|--------------|
| CL Default Policy | Casual Leave | 12 | annual | all |
| SL Default Policy | Sick Leave | 6 | annual | all |
| EL Default Policy | Earned Leave | 15 | monthly | all |
| LOP Policy | Loss of Pay | 0 | annual | all |

Set effective_from: 2026-01-01, prorate_on_joining: true for all.

**Verify:** 4 policies. When employees are onboarded, their leave balances will auto-initialize based on these policies.

### Step 11 — Create Holiday Calendar

```
Page:  /settings/leave-config → Holiday Calendars tab
API:   POST /manage/holiday_calendars
       POST /manage/holiday_calendars/:id/holidays (call for each holiday)
```

Create calendar:
- Name: **India Holidays 2026**
- Year: **2026**
- Location: (leave empty for global)

Add holidays:

| Name | Date | Type |
|------|------|------|
| Republic Day | 2026-01-26 | mandatory |
| Independence Day | 2026-08-15 | mandatory |
| Gandhi Jayanti | 2026-10-02 | mandatory |
| Diwali | 2026-10-20 | mandatory |
| Christmas | 2026-12-25 | mandatory |

**Verify:** Calendar shows 5 holidays. These dates will be excluded from leave day calculations and marked as holidays in attendance.

---

## PHASE 5: Configure Approval Workflows

### Step 12 — Create Leave Approval Workflow

```
Page:  /settings/workflows
API:   POST /manage/workflow_definitions (with steps)
```

Create:
```json
{
  "workflow_definition": {
    "name": "Leave Approval",
    "entity_type": "leave_request",
    "is_active": true
  },
  "steps": [
    { "step_order": 1, "approver_type": "reporting_manager", "action_on_reject": "terminate" },
    { "step_order": 2, "approver_type": "role:HR Manager", "action_on_reject": "terminate" }
  ]
}
```

### Step 13 — Create Attendance Regularization Workflow

```json
{
  "workflow_definition": {
    "name": "Attendance Regularization",
    "entity_type": "attendance_regularization",
    "is_active": true
  },
  "steps": [
    { "step_order": 1, "approver_type": "reporting_manager", "action_on_reject": "terminate" }
  ]
}
```

**Verify:** 2 workflow definitions. Leave has 2 steps (manager → HR), regularization has 1 step (manager).

---

## PHASE 6: Onboard the Admin as Employee

> Tony has a User account but no Employee record. He needs one to use attendance, leaves, etc.

### Step 14 — Onboard Tony as Employee (Link Existing User)

```
Page:  /settings/employees → "Onboard Employee"
API:   POST /manage/employees
```

Body — note the `user_id` field to link to the existing admin user:
```json
{
  "user_id": "<tony's user ID from /auth/me>",
  "employee": {
    "first_name": "Tony", "last_name": "Stark",
    "email_official": "tony@stark.com",
    "company_id": "<Stark Industries ID>",
    "department_id": "<Engineering ID>",
    "designation_id": "<CEO ID>",
    "grade_id": "<Director G6 ID>",
    "location_id": "<Mumbai HQ ID>",
    "date_of_joining": "2024-01-01",
    "employment_type": "full_time",
    "gender": "male"
  }
}
```

What happens:
- Links Tony's existing user to new Employee record (EMP-000001)
- Creates "joining" lifecycle event
- Initializes leave balances (CL=12, SL=6, EL=15 prorated, LOP=0)
- Assigns default shift (General Shift)
- Does NOT create a new user (uses existing)

**Verify:**
- Go to My Profile → shows Tony Stark, EMP-000001, CEO, Engineering
- Leave balances visible
- Can now clock in/out

---

## PHASE 7: Onboard HR Manager

### Step 15 — Onboard Pepper Potts as HR Manager

```
API: POST /manage/employees
```

This time WITHOUT `user_id` — a new user account is auto-created:
```json
{
  "employee": {
    "first_name": "Pepper", "last_name": "Potts",
    "email_official": "pepper@stark.com",
    "company_id": "<Stark Industries>",
    "department_id": "<Human Resources>",
    "designation_id": "<HR Manager>",
    "grade_id": "<Lead G5>",
    "location_id": "<Mumbai HQ>",
    "date_of_joining": "2024-02-01",
    "employment_type": "full_time",
    "gender": "female"
  }
}
```

What happens:
- Creates User (pepper@stark.com) with temporary password
- Assigns "Employee" role to user
- Creates Employee (EMP-000002)
- Initializes leave balances + default shift

### Step 16 — Assign HR Manager Role to Pepper

```
Page:  /settings/users → click Pepper Potts
API:   POST /manage/users/:pepper_user_id/assign_role
Body:  { "role_id": "<HR Manager role ID>" }
```

**Verify:** Pepper now has 2 roles: Employee + HR Manager.

### Step 17 — Set Pepper as HR Department Head

```
API: PATCH /manage/departments/:hr_dept_id/assign_head
Body: { "head_employee_id": "<pepper's employee ID>" }
```

---

## PHASE 8: Onboard Engineering Team

### Step 18 — Onboard Happy Hogan (Engineering Manager)

```
POST /manage/employees → same pattern, department: Engineering, designation: Engineering Manager
Then: POST /manage/users/:happy_user_id/assign_role → "Department Manager" role
Then: PATCH /manage/departments/:eng_dept_id/assign_head → Happy as head
```

### Step 19 — Onboard Peter Parker (Software Engineer)

```
POST /manage/employees → department: Engineering (Backend Team), designation: Software Engineer
Set reporting_manager_id: <Happy's employee ID>
```

### Step 20 — Onboard MJ Watson (Software Engineer)

```
POST /manage/employees → same team, same manager
```

**Now you have:**
- Tony Stark — CEO / Tenant Admin (EMP-000001)
- Pepper Potts — HR Manager (EMP-000002)
- Happy Hogan — Engineering Manager / Dept Manager (EMP-000003)
- Peter Parker — Software Engineer / Employee (EMP-000004)
- MJ Watson — Software Engineer / Employee (EMP-000005)

**Reporting chain:** Peter → Happy, MJ → Happy

---

## PHASE 9: Employee Daily Usage — Attendance

### Step 21 — Peter Clocks In

```
Logout Tony. Login as peter@stark.com / (password from onboarding — or reset)
Page:  /attendance
API:   POST /attendance/clock_in
```

**Verify:**
- Clock In button visible, current time shown
- After clicking: shows "Clocked In at 09:XX"
- If after 09:15 → late badge appears with late_minutes
- Calendar today cell: no color yet (waiting for clock out)

### Step 22 — Peter Clocks Out

```
API: POST /attendance/clock_out
```

**Verify:**
- Shows total hours (e.g., 8.5 hours)
- Calendar today: green (present)
- If hours > 9 (shift 8 + threshold 1): overtime record auto-created
- Monthly summary: 1 day present

### Step 23 — Verify Today's Record

```
API: GET /attendance/today
```

Shows: clock_in, clock_out, total_hours, status=present, is_late true/false.

---

## PHASE 10: Employee Daily Usage — Apply for Leave

### Step 24 — Peter Checks Leave Balances

```
Page:  /leaves
API:   GET /leave_requests/balances
```

**Verify:** 4 cards — CL (12 or prorated), SL (6), EL (prorated since mid-year), LOP (0).

### Step 25 — Peter Applies for Casual Leave

```
API: POST /leave_requests
Body: {
  "leave_type_id": "<CL type ID>",
  "start_date": "2026-04-20",
  "end_date": "2026-04-22",
  "reason": "Going to aunt's house"
}
```

What happens:
1. Backend validates: no overlap, sufficient balance, policy rules
2. Calculates number_of_days: 3 (Mon-Wed, no holidays or weekends in that range)
3. Creates leave_request (status: pending)
4. Finds "Leave Approval" workflow → starts it
5. Step 1: resolves reporting_manager → Peter's manager is Happy → assigns step to Happy
6. Creates notification for Happy: "Peter Parker applied for 3 days CL"

**Verify:**
- Leave request appears in list with "Pending" badge
- Balance NOT deducted yet (only on approval)
- Notification bell: Happy gets notified (check by logging in as Happy)

### Step 26 — Peter Tries Bad Requests (Error Testing)

```
# Overlapping dates
POST /leave_requests → same dates as above → "You have an overlapping leave request"

# Insufficient balance
POST /leave_requests → CL for 20 days → "Insufficient balance. Available: 12.0, Requested: 20.0"

# Try applying leave for yesterday
POST /leave_requests → start_date in past, if min_days_before_application is set → policy error
```

---

## PHASE 11: Manager Approves Leave

### Step 27 — Happy Reviews Pending Approvals

```
Login as happy@stark.com
Page:  /approvals → "Pending Approvals" tab
API:   GET /workflow_instances?my_pending=true
```

**Verify:** Peter's leave request visible. Click it → detail page.

### Step 28 — Happy Approves Step 1

```
API: POST /workflow_instances/:id/approve
Body: { "comments": "Have fun!" }
```

What happens:
1. Step 1 marked as "approved" by Happy
2. Workflow advances to Step 2
3. Step 2 assigned to someone with "HR Manager" role → Pepper Potts
4. Notification sent to Pepper
5. Overall status still "in_progress"

**Verify:**
- Step timeline: Step 1 = approved (Happy), Step 2 = pending (Pepper)
- Happy's pending list: Peter's request is gone (no longer his step)

### Step 29 — Pepper Approves Step 2

```
Login as pepper@stark.com
Page:  /approvals → Pending tab → Peter's leave
API:   POST /workflow_instances/:id/approve
Body: { "comments": "Approved" }
```

What happens:
1. Step 2 marked as "approved"
2. No more steps → workflow status = "approved"
3. **Backend auto-triggers LeaveService.on_approval:**
   - Leave request status → "approved"
   - Leave balance: CL used +3, balance reduced by 3
   - Attendance: April 20, 21, 22 auto-marked as "on_leave"
4. Notification sent to Peter: "Your leave request was approved"

**Verify:**
- Workflow fully approved
- Peter's Pending Approvals: empty for Pepper

---

## PHASE 12: Verify Post-Approval Effects

### Step 30 — Peter Checks His Updated State

```
Login as peter@stark.com
```

**Leave balances (GET /leave_requests/balances):**
- CL was 12, now should be **9** (12 - 3 days approved)

**Leave requests (GET /leave_requests):**
- The request status is now "approved" with approved_at timestamp

**Attendance calendar (GET /attendance?year=2026&month=4):**
- April 20, 21, 22 should show as **blue (on_leave)** — auto-marked by backend

**Notifications (GET /notifications):**
- "Your CL request was approved" notification present

---

## PHASE 13: Attendance Regularization

### Step 31 — MJ Forgot to Clock In Yesterday

MJ has no attendance record for yesterday → shows as "Absent" on calendar.

```
Login as mj@stark.com
Page:  /attendance → click the absent day
API:   POST /attendance_regularizations
Body: {
  "attendance_record_id": "<the absent day's record ID>",
  "requested_clock_in": "2026-04-12T09:00:00+05:30",
  "requested_clock_out": "2026-04-12T18:00:00+05:30",
  "reason": "Biometric was not working"
}
```

> Note: If no attendance_record exists for that day, you may need to first create one. The backend creates a record on clock_in, but for a missed day there's no record. The regularization endpoint expects an existing record. You might need to check this — if the day has no record, the frontend should show "No Record" and the flow would need adjustment.

What happens:
1. Creates regularization request (pending)
2. Starts workflow → Step 1: reporting_manager (Happy)
3. Happy gets notification

### Step 32 — Happy Approves the Regularization

```
Login as happy@stark.com → Approvals → Pending → MJ's regularization
POST /workflow_instances/:id/approve
```

What happens:
1. Backend auto-triggers AttendanceRegularizationService.on_approval
2. Attendance record updated: clock_in/out set to corrected times, status → "regularized"
3. Hours recomputed
4. MJ gets notification

**Verify as MJ:** Yesterday now shows green (regularized) instead of red (absent).

---

## PHASE 14: Employee Lifecycle — Promote & Transfer

### Step 33 — Promote Peter

```
Login as tony@stark.com (admin) or pepper@stark.com (HR)
Page:  /employees → Peter Parker → Actions → Promote
API:   POST /manage/employees/:peter_id/promote
Body: {
  "designation_id": "<Senior Software Engineer ID>",
  "grade_id": "<Senior G4 ID>",
  "effective_date": "2026-05-01",
  "remarks": "Outstanding performance in Q1"
}
```

**Verify:**
- Peter's designation: Senior Software Engineer (was Software Engineer)
- Peter's grade: G4 - Senior (was G3 - Mid)
- Lifecycle events tab: shows "promotion" event with previous_data/new_data

### Step 34 — Transfer MJ to Frontend Team

```
API: POST /manage/employees/:mj_id/transfer
Body: {
  "department_id": "<Frontend Team ID>",
  "effective_date": "2026-05-01",
  "remarks": "Moving to frontend team"
}
```

**Verify:**
- MJ's department: Frontend Team (was Backend Team / Engineering)
- Lifecycle event: "transfer" with old/new department

### Step 35 — Change Peter's Reporting Manager

```
API: POST /manage/employees/:peter_id/change_manager
Body: {
  "reporting_manager_id": "<tony's employee ID>",
  "effective_date": "2026-05-01"
}
```

**Verify:**
- Peter now reports to Tony (was Happy)
- Lifecycle event: "manager_change"
- Next time Peter applies for leave → workflow goes to Tony (not Happy)

---

## PHASE 15: Offboarding

### Step 36 — Offboard MJ

```
Login as tony@stark.com
API: POST /manage/employees/:mj_id/offboard
Body: {
  "exit_date": "2026-04-30",
  "exit_reason": "Resigned - better opportunity"
}
```

What happens:
1. MJ's employment_status → "relieved", date_of_exit set
2. MJ's user account → status "inactive"
3. Any pending leave requests → cancelled
4. Active shift assignment → ended

**Verify:**
- Employee list: MJ shows "Relieved" badge
- Filter "Active only" → MJ disappears
- Try logging in as mj@stark.com → **fails** with "Account is inactive"
- MJ's employee record still visible for historical reference

---

## PHASE 16: Cross-Role Access Verification

### Step 37 — Verify Peter's Access (Employee)

```
Login as peter@stark.com
```

| Action | Expected |
|--------|----------|
| Sidebar | Dashboard, My Profile, Attendance, Leaves, Approvals, Employees — NO Settings |
| /employees | Sees only himself (self scope) |
| /leaves | His own leave requests and balances only |
| /attendance | His own records only |
| /approvals | "My Requests" tab only, no "Pending" tab |
| Access /settings/organization → | Blocked / "No permission" |
| Access /manage/employees → | 403 from backend |

### Step 38 — Verify Happy's Access (Department Manager)

```
Login as happy@stark.com
```

| Action | Expected |
|--------|----------|
| Sidebar | + Approvals shows "Pending" tab |
| /employees | Sees team: Peter (direct report). NOT Pepper, NOT Tony |
| /approvals → Pending | Sees leave/regularization requests from his team |
| /settings | Nothing (no settings access) |

### Step 39 — Verify Pepper's Access (HR Manager)

```
Login as pepper@stark.com
```

| Action | Expected |
|--------|----------|
| Sidebar | + Settings (Organization read, Leave Config, Att Config, Users, Workflows) |
| /employees | Sees HR department employees (scope: department) |
| /manage/employees | Sees HR department employees |
| /settings/organization | Can view all tabs, can edit, CANNOT create or delete |
| /settings/leave-config | Can view and edit types/policies, CANNOT create or delete |
| /settings/roles | NOT visible (no role:read:global permission) |
| /settings/audit-logs | NOT visible |

### Step 40 — Verify Tony's Access (Tenant Admin)

```
Login as tony@stark.com
```

| Action | Expected |
|--------|----------|
| Everything | Full access to all pages, all CRUD operations |
| /settings/roles | Can see, create, edit, delete custom roles |
| /settings/audit-logs | Full history of all actions |
| /manage/employees | All employees visible + onboard/promote/transfer/offboard |

---

## SUMMARY CHECKLIST

| # | Phase | What's Tested | Pass? |
|---|-------|-------------|-------|
| 1 | Registration | Tenant + admin user creation, subdomain routing | |
| 2 | Org Setup | Companies, locations, grades, designations, departments | |
| 3 | Att Config | Default shift, overtime rules | |
| 4 | Leave Config | Leave types, policies, holiday calendar | |
| 5 | Workflows | Leave + regularization workflow definitions | |
| 6 | Admin Onboard | Link existing user to employee record | |
| 7-8 | Team Onboard | HR + Engineering team, roles, dept heads, reporting chain | |
| 9 | Clock In/Out | Real-time attendance with late detection | |
| 10 | Leave Apply | Balance check, policy validation, workflow trigger | |
| 11 | Manager Approve | Step 1 approval, workflow advance to step 2 | |
| 12 | HR Approve | Final approval, auto balance deduction, auto attendance marking | |
| 13 | Post-Approval | Balance reduced, attendance shows on_leave, notification received | |
| 14 | Regularization | Submit → approve → attendance corrected | |
| 15 | Promote/Transfer | Lifecycle events, designation/department change | |
| 16 | Offboard | User deactivated, leaves cancelled, login blocked | |
| 17 | Role Access | Each role sees correct pages and data scope | |

If all 17 phases pass, the entire application works end-to-end from a completely fresh state.
