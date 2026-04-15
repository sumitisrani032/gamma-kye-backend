You are building the frontend for a multi-tenant HRMS SaaS (React/Next.js). The backend has completed Phase 1: Core HR, Leave Management, and Attendance. Integrate these APIs.

## Context

- Keka/Darwinbox competitor called Gamma Kye
- Subdomain-based multi-tenancy (acme.lvh.me:5173 in dev)
- Auth: JWT access tokens (15 min) + refresh tokens, `Authorization: Bearer <token>`
- Base API URL: `/api/v1`
- `/manage/*` = tenant config (Tenant Admin / HR only)
- `/api/v1/*` = operational (all authenticated users, RBAC-scoped)
- Phase 0 (auth, RBAC, workflows, notifications, audit logs) is already integrated

## Test Accounts (password: password123)

| Email | Role | Employee # | Department |
|-------|------|-----------|------------|
| admin@acme.com | Tenant Admin | EMP-000001 | HR |
| hr.director@acme.com | HR Director | EMP-000002 | HR |
| hr.manager@acme.com | HR Manager | EMP-000003 | HR |
| manager@acme.com | Dept Manager | EMP-000004 | Engineering |
| techlead@acme.com | Dept Manager | EMP-000005 | Engineering |
| employee1@acme.com | Employee | EMP-000006 | Engineering |
| employee2@acme.com | Employee | EMP-000007 | Engineering |
| employee3@acme.com | Employee | EMP-000008 | Finance |

Reporting hierarchy: Vikram (Eng Mgr) → Karan (Tech Lead) → Neha, Arjun

---

## PART 1: Organization Structure (Admin/HR Settings)

All under `/manage/*`. Permission required: `{resource}:read:global` to view, `create/update/delete` for mutations.

### Companies
```
GET    /manage/companies       → { companies: [{ id, name, legal_name, city, state, country, is_primary, status }] }
GET    /manage/companies/:id   → { company: { ...detailed with registration_number, tax_id, address, phone, email, website } }
POST   /manage/companies       → body: { company: { name, legal_name, ... } }
PUT    /manage/companies/:id
DELETE /manage/companies/:id
```

### Locations
```
GET    /manage/locations       → { locations: [{ id, name, code, city, state, country, timezone, is_headquarters, status }] }
GET    /manage/locations/:id   → { location: { ...detailed with address, pincode, latitude, longitude } }
POST   /manage/locations
PUT    /manage/locations/:id
DELETE /manage/locations/:id
```

### Grades
```
GET    /manage/grades          → { grades: [{ id, name, code, rank, description, status }] } (ordered by rank)
POST   /manage/grades          → body: { grade: { name, code, rank, description } }
PUT    /manage/grades/:id
DELETE /manage/grades/:id
```

### Designations
```
GET    /manage/designations    → { designations: [{ id, name, code, level, description, status }] } (ordered by level)
POST   /manage/designations
PUT    /manage/designations/:id
DELETE /manage/designations/:id
```

### Business Units
```
GET    /manage/business_units  → { business_units: [{ id, name, code, description, company_id, status }] }
POST   /manage/business_units
PUT    /manage/business_units/:id
DELETE /manage/business_units/:id
```

### Departments
```
GET    /manage/departments     → { departments: [{ id, name, code, company_id, parent_department_id, head_employee_id, status, employees_count }] }
GET    /manage/departments?root=true              → only root departments (no parent)
GET    /manage/departments?company_id=uuid        → filter by company
GET    /manage/departments/:id → { department: { ...detailed, head_employee: {employee}, sub_departments: [...] } }
POST   /manage/departments
PUT    /manage/departments/:id
DELETE /manage/departments/:id
PATCH  /manage/departments/:id/assign_head → body: { head_employee_id: "uuid" }
```

**What to build:** Settings pages for each org entity. Departments should show tree/hierarchy view with collapsible sub-departments. Department detail should show head employee and child departments.

---

## PART 2: Employee Management

### Admin/HR Employee Management (`/manage/employees`)
```
GET    /manage/employees                → { employees: [{ id, employee_number, first_name, last_name, full_name, email_official, phone, designation: {}, department: {}, employment_status, profile_photo_url }] }
GET    /manage/employees?active=true    → only active employees
GET    /manage/employees?department_id=uuid
GET    /manage/employees/:id            → { employee: { ...full detailed with grade, location, business_unit, reporting_manager, dates, employment_type... } }
POST   /manage/employees                → onboard new employee (auto-creates user account + leave balances + default shift)
PUT    /manage/employees/:id            → update employee
POST   /manage/employees/:id/promote    → body: { designation_id, grade_id, effective_date, remarks }
POST   /manage/employees/:id/transfer   → body: { department_id, location_id, company_id, effective_date, remarks }
POST   /manage/employees/:id/change_manager → body: { reporting_manager_id, effective_date }
POST   /manage/employees/:id/offboard   → body: { exit_date, exit_reason }
```

**Create employee body:**
```json
{
  "employee": {
    "first_name": "Navya", "last_name": "Sharma", "email_official": "navya@acme.com",
    "company_id": "uuid", "department_id": "uuid", "designation_id": "uuid",
    "grade_id": "uuid", "location_id": "uuid", "date_of_joining": "2026-05-01",
    "employment_type": "full_time", "gender": "female", "phone": "9876543210"
  },
  "personal_detail": {
    "current_address": "...", "current_city": "Bengaluru", "emergency_contact_name": "...", "emergency_contact_phone": "..."
  },
  "bank_detail": {
    "bank_name": "HDFC", "account_number": "123456789", "ifsc_code": "HDFC0001234"
  }
}
```

### Employee Directory (all users, RBAC-scoped)
```
GET    /employees              → { employees: [{ id, employee_number, full_name, email_official, phone, designation, department, location, profile_photo_url }] }
GET    /employees/:id          → { employee: { ...detailed } }
```
Scope filtering: global=all, department=own dept, team=direct reports, self=only own record.

### My Profile (self-service)
```
GET    /my_profile                    → { employee: {...}, personal_detail: {...} }
PATCH  /my_profile                    → body: { employee: { phone, email_personal, profile_photo_url } }
GET    /my_profile/personal_details   → { personal_detail: { addresses, emergency_contact, id_numbers } }
PATCH  /my_profile/update_personal_details → body: { personal_detail: { current_address, ... } }
GET    /my_profile/bank_details       → { bank_details: [{ id, bank_name, account_number, ifsc_code, is_primary }] }
GET    /my_profile/documents          → { documents: [{ id, document_type, document_name, verified, attachment: {} }] }
GET    /my_profile/leave_balances     → { leave_balances: [{ leave_type: {name, code, color_code}, year, entitled, accrued, used, balance }] }
GET    /my_profile/attendance_summary → { attendance_summary: { year, month, days_present, days_absent, ... } }
```

**What to build:**
- Employee list page (HR view) with filters, search, bulk actions
- Employee detail page with tabs: Personal, Employment, Bank, Documents, Lifecycle History
- Onboarding form (multi-step wizard)
- Promote/Transfer/Offboard action modals
- Employee directory (card/grid view for all users)
- My Profile page with editable personal details
- Profile sidebar showing leave balances and attendance summary

---

## PART 3: Leave Management

### Leave Config (Admin/HR)
```
GET    /manage/leave_types     → { leave_types: [{ id, name, code, is_paid, is_carry_forward, is_encashable, is_active, color_code }] }
GET    /manage/leave_types/:id → { leave_type: { ...all fields } }
POST   /manage/leave_types
PUT    /manage/leave_types/:id
DELETE /manage/leave_types/:id

GET    /manage/leave_policies     → { leave_policies: [{ id, name, leave_type_id, accrual_type, annual_quota, applicable_to, is_active }] }
GET    /manage/leave_policies/:id → { leave_policy: { ...all fields including applicable_ids, proration settings } }
POST   /manage/leave_policies
PUT    /manage/leave_policies/:id
DELETE /manage/leave_policies/:id

GET    /manage/holiday_calendars     → { holiday_calendars: [{ id, name, year, location, is_active, holidays_count }] }
GET    /manage/holiday_calendars/:id → { holiday_calendar: { ...with holidays: [{ id, name, date, holiday_type, is_half_day }] } }
POST   /manage/holiday_calendars
PUT    /manage/holiday_calendars/:id
DELETE /manage/holiday_calendars/:id

GET    /manage/holiday_calendars/:id/holidays
POST   /manage/holiday_calendars/:id/holidays → body: { holiday: { name, date, holiday_type, is_half_day } }
PUT    /manage/holiday_calendars/:cal_id/holidays/:id
DELETE /manage/holiday_calendars/:cal_id/holidays/:id
```

### Leave Requests (Employee self-service)
```
GET    /leave_requests         → { leave_requests: [{ id, employee: {}, leave_type: {name, code, color_code}, start_date, end_date, number_of_days, reason, status }] }
GET    /leave_requests?status=pending
GET    /leave_requests/:id     → { leave_request: { ...with workflow_instance_id, approved_by, approved_at } }
POST   /leave_requests         → body below
POST   /leave_requests/:id/cancel → body: { reason: "Changed plans" }
GET    /leave_requests/balances → { leave_balances: [{ leave_type: {}, year, entitled, accrued, used, balance }] }
```

**Apply for leave body:**
```json
{
  "leave_type_id": "uuid",
  "start_date": "2026-04-20",
  "end_date": "2026-04-22",
  "start_half": null,
  "end_half": null,
  "reason": "Family function"
}
```
`start_half`/`end_half` can be `"first_half"` or `"second_half"` for half-day leaves.

**Error responses:**
```json
{ "error": "Insufficient balance. Available: 10.0, Requested: 15.0" }
{ "error": "You have an overlapping leave request" }
{ "error": "Leave must be applied 3 days in advance" }
{ "error": "Maximum 5 consecutive days allowed" }
```

**Leave flow:**
1. Employee opens leave form → selects type → sees current balance
2. Picks dates → backend calculates `number_of_days` (excludes holidays/weekoffs)
3. Submits → LeaveService validates balance + policy → creates request + starts workflow
4. Manager approves (via workflow approve endpoint from Phase 0) → balance deducted, attendance marked "on_leave"
5. If rejected → no balance change, employee notified

**What to build:**
- Leave type config page (HR) with color-coded cards
- Leave policy config page (HR) with accrual settings
- Holiday calendar manager (HR) with calendar grid view
- Leave apply form with date picker, type selector, balance preview
- Leave requests list (my requests + team requests for managers)
- Leave balance dashboard (card per leave type showing used/balance with color)

---

## PART 4: Attendance

### Attendance (Employee self-service)
```
GET    /attendance                → { attendance_records: [{ id, date, status, clock_in, clock_out, total_hours, is_late, late_minutes, overtime_minutes }] }
GET    /attendance?year=2026&month=4
GET    /attendance/today          → { attendance: { id, date, status, clock_in, clock_out, ... } | null }
POST   /attendance/clock_in       → { message: "Clocked in", attendance: { ...with is_late, late_minutes } }
POST   /attendance/clock_out      → { message: "Clocked out", attendance: { ...with total_hours, effective_hours } }
GET    /attendance/monthly_summary → { attendance_summary: { year, month, total_working_days, days_present, days_absent, days_on_leave, late_count, total_hours_worked, total_overtime_hours } }
```

**Clock in/out errors:**
```json
{ "error": "Already clocked in" }
{ "error": "Not clocked in" }
{ "error": "Already clocked out" }
```

### Attendance Regularization
```
GET    /attendance_regularizations     → { regularizations: [{ id, date, original_clock_in/out, requested_clock_in/out, reason, status }] }
POST   /attendance_regularizations     → body: { attendance_record_id: "uuid", requested_clock_in: "2026-04-13T09:00:00Z", requested_clock_out: "2026-04-13T18:00:00Z", reason: "Forgot to punch" }
POST   /attendance_regularizations/:id/cancel
```

### Attendance Config (Admin/HR)
```
GET    /manage/shifts          → { shifts: [{ id, name, code, start_time, end_time, grace_minutes, full_day_hours, weekly_offs, is_default, is_active }] }
POST   /manage/shifts
PUT    /manage/shifts/:id
DELETE /manage/shifts/:id

GET    /manage/overtime_rules  → { overtime_rules: [{ id, name, threshold_hours, rate_multiplier, ... }] }
POST   /manage/overtime_rules
PUT    /manage/overtime_rules/:id
```

**What to build:**
- Clock in/out widget on dashboard (big button, shows current status)
- Today's attendance card (clock in time, hours worked so far, late indicator)
- Monthly attendance calendar view (color-coded: green=present, red=absent, blue=leave, gray=holiday/weekoff)
- Attendance summary stats (present count, absent count, late count, OT hours)
- Regularization request form (pick a date with missing punch → enter corrected times + reason)
- Shift config page (HR)
- Overtime rules config (HR)

---

## PART 5: Integration Points

### Leave ↔ Attendance
When leave is approved, attendance records auto-mark as "on_leave" for those dates. The frontend doesn't need to do this — just refresh the attendance view.

### Leave ↔ Workflow
Leave requests auto-start a workflow. The approval flow uses the same Phase 0 workflow instance endpoints:
```
GET  /workflow_instances?my_pending=true   → manager sees pending leave approvals
POST /workflow_instances/:id/approve       → approves leave step
POST /workflow_instances/:id/reject        → rejects leave
```

### Attendance Regularization ↔ Workflow
Same pattern — regularization starts a workflow, manager approves via workflow instance.

### Notifications
Leave submit → notification to approver. Leave approved/rejected → notification to employee. Same for regularization.

---

## PART 6: Navigation Structure

```
Sidebar:
├── Dashboard           (all users)
├── My Profile          (all users — /my_profile)
├── Attendance          (all users — clock in/out, monthly view)
├── Leaves              (all users — apply, view balances, my requests)
├── Approvals           (managers — Phase 0, already built)
├── Employees           (HR/managers — directory + management)
├── ── Onboard          (HR only — /manage/employees/new)
├── Reports             (HR/admin)
├── Settings            (admin/HR)
│   ├── Organization    (companies, locations, departments, grades, designations)
│   ├── Leave Config    (leave types, policies, holiday calendars)
│   ├── Attendance      (shifts, overtime rules)
│   ├── Workflows       (Phase 0, already built)
│   ├── Roles           (Phase 0, already built)
│   ├── Users           (Phase 0, already built)
│   └── Audit Logs      (Phase 0, already built)
```

---

## Seed Data Available for Testing

- 1 company, 2 locations, 6 grades, 9 designations, 5 departments (with hierarchy)
- 8 employees with reporting chain: Manager → Tech Lead → 2 devs, Manager → 1 finance
- 5 leave types (CL=12d, SL=6d, EL=15d, LOP=0, ML=182d) with policies
- Leave balances initialized for all employees
- 8 national holidays for 2026
- 1 default shift (9:00-18:00, Sat-Sun off)
- ~6 attendance records (past 5 working days for 2 employees)
- 1 pending leave request (Neha → pending with Tech Lead Karan)
- 1 approved leave request (Arjun → past)

## Tech Preferences

- Use existing API client with auth interceptor
- Follow existing component patterns
- Reuse Phase 0 components (StatusBadge, notification bell, workflow timeline)
- Add proper loading/error states
- Leave balance cards should use the `color_code` from leave type
- Attendance calendar should be a monthly grid (like Google Calendar)
- Clock in/out should work with a single tap and show real-time status
