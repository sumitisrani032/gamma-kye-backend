# Complete API Curl Reference

**Base:** `http://acme.lvh.me:3001/api/v1`
**For fresh tenant:** Replace `acme.lvh.me:3001` with `{subdomain}.lvh.me:3001`

Use `$TOKEN` variable — set it after login:
```bash
export TOKEN="your-access-token-here"
```

---

## Data Integrity Rules (Backend Enforced)

These validations are enforced at the model/service level. The backend will reject invalid data.

| Rule | Error Message |
|------|---------------|
| Employee MUST have department | `"Department must exist"` |
| Employee MUST have designation | `"Designation must exist"` |
| Employee MUST have location | `"Location must exist"` |
| Reporting manager cannot be self | `"Reporting manager cannot be yourself"` |
| Reporting chain cannot be circular | `"Reporting manager creates a circular reporting chain"` |
| Leave requires active policy | `"No active leave policy found for {type}. Contact HR."` |
| No overlapping leave requests | `"Overlapping leave request already exists for these dates"` |
| Attendance requires shift assignment | `"No shift assigned. Contact HR to assign a work shift."` |
| Leave policy min/max days enforced | `"Minimum X days required per request"` / `"Maximum X days allowed per request"` |
| Leave policy advance days enforced | `"Leave must be applied X days in advance"` |
| Cannot deactivate own account | `"Cannot deactivate your own account"` |
| Cannot remove last Tenant Admin | `"Cannot remove the last Tenant Admin"` |
| Cannot delete role with users | `"Cannot delete a role that is assigned to users"` |
| Cannot modify system roles | `"Cannot update a system role"` |
| Setup must complete before app use | `"Organization setup required"` (403 with setup_status) |

---

## 1. AUTH (no token needed for login/register)

```bash
# Check if subdomain exists
curl -s GET "http://lvh.me:3001/api/v1/tenant/check?subdomain=acme"

# Register new tenant
curl -s -X POST http://lvh.me:3001/api/v1/auth/register/tenant \
  -H "Content-Type: application/json" \
  -d '{
    "tenant": { "name": "Stark Industries", "subdomain": "stark", "plan": "starter" },
    "user": { "email": "tony@stark.com", "password": "Admin@1234", "password_confirmation": "Admin@1234", "first_name": "Tony", "last_name": "Stark" }
  }'

# User self-registration REMOVED.
# Employees are onboarded by HR via POST /manage/employees (section 16).
# That auto-creates user account + employee record + leave balances + shift.

# Login
curl -s -X POST http://acme.lvh.me:3001/api/v1/auth/login \
  -H "Content-Type: application/json" \
  -d '{ "email": "admin@acme.com", "password": "password123" }'

# Refresh token
curl -s -X POST http://acme.lvh.me:3001/api/v1/auth/refresh \
  -H "Content-Type: application/json" \
  -d '{ "refresh_token": "your-refresh-token" }'

# Get current user + permissions
curl -s http://acme.lvh.me:3001/api/v1/auth/me \
  -H "Authorization: Bearer $TOKEN"

# Logout
curl -s -X DELETE http://acme.lvh.me:3001/api/v1/auth/logout \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{ "refresh_token": "your-refresh-token" }'

# Get tenant info (includes setup_completed flag)
curl -s http://acme.lvh.me:3001/api/v1/tenant \
  -H "Authorization: Bearer $TOKEN"
```

---

## 1b. TENANT SETUP (mandatory for fresh tenants)

> After registering a new tenant, the admin must complete organization setup before
> the full app is unlocked. During setup, only auth + setup config endpoints work.
> All other endpoints return 403 `"Organization setup required"`.

```bash
# Get setup status (which steps are done, which are pending)
curl -s http://acme.lvh.me:3001/api/v1/tenant/setup_status \
  -H "Authorization: Bearer $TOKEN"
# Response:
# {
#   "setup_required": true,
#   "mandatory_steps": [
#     { "key": "company", "label": "Company Details", "completed": false },
#     { "key": "location", "label": "Office Location", "completed": false },
#     { "key": "department", "label": "Departments", "completed": false },
#     { "key": "designation", "label": "Designations", "completed": false },
#     { "key": "grade", "label": "Grades", "completed": false },
#     { "key": "shift", "label": "Work Shift", "completed": false },
#     { "key": "leave_type", "label": "Leave Types", "completed": false },
#     { "key": "leave_policy", "label": "Leave Policies", "completed": false },
#     { "key": "holiday_calendar", "label": "Holiday Calendar", "completed": false },
#     { "key": "leave_workflow", "label": "Leave Approval Flow", "completed": false }
#   ],
#   "optional_steps": [
#     { "key": "overtime_rule", "label": "Overtime Rules", "completed": false },
#     { "key": "business_unit", "label": "Business Units", "completed": false },
#     { "key": "reg_workflow", "label": "Regularization Workflow", "completed": false }
#   ],
#   "progress": { "completed": 0, "total": 10 },
#   "can_complete": false
# }

# Complete setup (only works when all mandatory steps are done)
curl -s -X POST http://acme.lvh.me:3001/api/v1/tenant/complete_setup \
  -H "Authorization: Bearer $TOKEN"
# Success: { "message": "Organization setup completed! Full access unlocked." }
# Error:   { "error": "Pending steps: Company Details, Office Location, ..." }
```

**Setup wizard flow:**
1. Admin registers tenant → redirected to setup wizard
2. Frontend calls `GET /tenant/setup_status` → shows step-by-step wizard
3. Each step uses the `/manage/*` CRUD endpoints (companies, locations, etc.)
4. After each step, frontend re-checks setup_status to update progress
5. When all 10 mandatory steps show `completed: true` → "Complete Setup" button appears
6. `POST /tenant/complete_setup` → unlocks the full application
7. Frontend redirects to dashboard

**Allowed during setup:** auth, tenant, manage/companies, manage/locations, manage/departments, manage/designations, manage/grades, manage/shifts, manage/leave_types, manage/leave_policies, manage/holiday_calendars, manage/workflow_definitions, manage/overtime_rules, manage/permissions, manage/roles, notifications

**Blocked during setup:** employees, leave_requests, attendance, workflow_instances, my_profile, and all other operational endpoints

---

## 2. MY PROFILE

```bash
# Get my employee profile
curl -s http://acme.lvh.me:3001/api/v1/my_profile \
  -H "Authorization: Bearer $TOKEN"

# Update my profile (limited fields)
curl -s -X PATCH http://acme.lvh.me:3001/api/v1/my_profile \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{ "employee": { "phone": "9876543210", "email_personal": "me@gmail.com" } }'

# Get personal details
curl -s http://acme.lvh.me:3001/api/v1/my_profile/personal_details \
  -H "Authorization: Bearer $TOKEN"

# Update personal details
curl -s -X PATCH http://acme.lvh.me:3001/api/v1/my_profile/update_personal_details \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "personal_detail": {
      "current_address": "123 Main St", "current_city": "Mumbai", "current_state": "Maharashtra",
      "current_country": "India", "current_pincode": "400001",
      "emergency_contact_name": "Jane Doe", "emergency_contact_phone": "9876543210",
      "emergency_contact_relation": "Spouse"
    }
  }'

# Get bank details
curl -s http://acme.lvh.me:3001/api/v1/my_profile/bank_details \
  -H "Authorization: Bearer $TOKEN"

# Get documents
curl -s http://acme.lvh.me:3001/api/v1/my_profile/documents \
  -H "Authorization: Bearer $TOKEN"

# Get leave balances
curl -s http://acme.lvh.me:3001/api/v1/my_profile/leave_balances \
  -H "Authorization: Bearer $TOKEN"

# Get attendance summary
curl -s "http://acme.lvh.me:3001/api/v1/my_profile/attendance_summary?year=2026&month=4" \
  -H "Authorization: Bearer $TOKEN"
```

---

## 3. EMPLOYEE DIRECTORY

```bash
# List employees (scoped by role)
curl -s http://acme.lvh.me:3001/api/v1/employees \
  -H "Authorization: Bearer $TOKEN"

# Filter by department
curl -s "http://acme.lvh.me:3001/api/v1/employees?department_id=DEPT_UUID" \
  -H "Authorization: Bearer $TOKEN"

# Get employee detail
curl -s http://acme.lvh.me:3001/api/v1/employees/EMP_UUID \
  -H "Authorization: Bearer $TOKEN"
```

---

## 4. ATTENDANCE

```bash
# Clock in
curl -s -X POST http://acme.lvh.me:3001/api/v1/attendance/clock_in \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{ "source": "web" }'

# Clock out
curl -s -X POST http://acme.lvh.me:3001/api/v1/attendance/clock_out \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json"

# Today's attendance
curl -s http://acme.lvh.me:3001/api/v1/attendance/today \
  -H "Authorization: Bearer $TOKEN"

# Monthly records
curl -s "http://acme.lvh.me:3001/api/v1/attendance?year=2026&month=4" \
  -H "Authorization: Bearer $TOKEN"

# Monthly summary
curl -s "http://acme.lvh.me:3001/api/v1/attendance/monthly_summary?year=2026&month=4" \
  -H "Authorization: Bearer $TOKEN"
```

---

## 5. ATTENDANCE REGULARIZATION

```bash
# List my regularizations
curl -s http://acme.lvh.me:3001/api/v1/attendance_regularizations \
  -H "Authorization: Bearer $TOKEN"

# Submit regularization
curl -s -X POST http://acme.lvh.me:3001/api/v1/attendance_regularizations \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "attendance_record_id": "RECORD_UUID",
    "requested_clock_in": "2026-04-10T09:00:00+05:30",
    "requested_clock_out": "2026-04-10T18:00:00+05:30",
    "reason": "Forgot to punch"
  }'

# Get regularization detail
curl -s http://acme.lvh.me:3001/api/v1/attendance_regularizations/REG_UUID \
  -H "Authorization: Bearer $TOKEN"

# Cancel regularization
curl -s -X POST http://acme.lvh.me:3001/api/v1/attendance_regularizations/REG_UUID/cancel \
  -H "Authorization: Bearer $TOKEN"
```

---

## 6. LEAVE REQUESTS

```bash
# Get my leave balances
curl -s http://acme.lvh.me:3001/api/v1/leave_requests/balances \
  -H "Authorization: Bearer $TOKEN"

# Get balances for specific year
curl -s "http://acme.lvh.me:3001/api/v1/leave_requests/balances?year=2026" \
  -H "Authorization: Bearer $TOKEN"

# List leave requests (scoped by role)
curl -s http://acme.lvh.me:3001/api/v1/leave_requests \
  -H "Authorization: Bearer $TOKEN"

# Filter by status
curl -s "http://acme.lvh.me:3001/api/v1/leave_requests?status=pending" \
  -H "Authorization: Bearer $TOKEN"

# Apply for leave
curl -s -X POST http://acme.lvh.me:3001/api/v1/leave_requests \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "leave_type_id": "LEAVE_TYPE_UUID",
    "start_date": "2026-04-20",
    "end_date": "2026-04-22",
    "start_half": null,
    "end_half": null,
    "reason": "Family function"
  }'

# Apply half-day leave
curl -s -X POST http://acme.lvh.me:3001/api/v1/leave_requests \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "leave_type_id": "LEAVE_TYPE_UUID",
    "start_date": "2026-04-25",
    "end_date": "2026-04-25",
    "start_half": "second_half",
    "reason": "Doctor appointment"
  }'

# Get leave request detail
curl -s http://acme.lvh.me:3001/api/v1/leave_requests/REQUEST_UUID \
  -H "Authorization: Bearer $TOKEN"

# Cancel leave request
curl -s -X POST http://acme.lvh.me:3001/api/v1/leave_requests/REQUEST_UUID/cancel \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{ "reason": "Plans changed" }'
```

**Leave application validation chain (all enforced by backend):**
1. Leave type must exist and be active
2. **Active leave policy must exist** for this type and be applicable to the employee
3. No overlapping pending/approved request for same dates (model + service level)
4. Sufficient leave balance (unless negative balance allowed)
5. Gender restriction check (e.g., maternity leave = female only)
6. Max consecutive days from leave type
7. Min/max days per request from leave policy
8. Advance days required from both leave type and policy
9. Holidays and weekly offs auto-excluded from day count

**What happens after successful submission:**
1. Leave request created (status: pending)
2. Workflow started → first step assigned to reporting_manager
3. Notification sent to approver
4. On full approval → balance deducted, attendance marked "on_leave"
5. On rejection → no balance change, employee notified

---

## 7. WORKFLOW INSTANCES (Approvals)

```bash
# My requests (employee view)
curl -s "http://acme.lvh.me:3001/api/v1/workflow_instances?my_requests=true" \
  -H "Authorization: Bearer $TOKEN"

# Pending approvals (manager view)
curl -s "http://acme.lvh.me:3001/api/v1/workflow_instances?my_pending=true" \
  -H "Authorization: Bearer $TOKEN"

# All workflows (admin view)
curl -s http://acme.lvh.me:3001/api/v1/workflow_instances \
  -H "Authorization: Bearer $TOKEN"

# Filter by status
curl -s "http://acme.lvh.me:3001/api/v1/workflow_instances?status=approved" \
  -H "Authorization: Bearer $TOKEN"

# Get workflow detail
curl -s http://acme.lvh.me:3001/api/v1/workflow_instances/WF_UUID \
  -H "Authorization: Bearer $TOKEN"

# Approve step
curl -s -X POST http://acme.lvh.me:3001/api/v1/workflow_instances/WF_UUID/approve \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{ "comments": "Approved" }'

# Reject step
curl -s -X POST http://acme.lvh.me:3001/api/v1/workflow_instances/WF_UUID/reject \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{ "comments": "Not approved - insufficient reason" }'

# Cancel workflow
curl -s -X POST http://acme.lvh.me:3001/api/v1/workflow_instances/WF_UUID/cancel \
  -H "Authorization: Bearer $TOKEN"
```

---

## 8. NOTIFICATIONS

```bash
# List all notifications
curl -s http://acme.lvh.me:3001/api/v1/notifications \
  -H "Authorization: Bearer $TOKEN"

# Unread only
curl -s "http://acme.lvh.me:3001/api/v1/notifications?unread=true" \
  -H "Authorization: Bearer $TOKEN"

# Mark single as read
curl -s -X PATCH http://acme.lvh.me:3001/api/v1/notifications/NOTIF_UUID/mark_read \
  -H "Authorization: Bearer $TOKEN"

# Mark all as read
curl -s -X POST http://acme.lvh.me:3001/api/v1/notifications/mark_all_read \
  -H "Authorization: Bearer $TOKEN"
```

---

## 9. FILE ATTACHMENTS

```bash
# Create attachment record
curl -s -X POST http://acme.lvh.me:3001/api/v1/attachments \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "attachment": {
      "file_name": "offer_letter.pdf",
      "file_type": "application/pdf",
      "file_size": 245000,
      "s3_key": "tenants/acme/docs/offer_letter.pdf",
      "entity_type": "EmployeeDocument",
      "entity_id": "EMP_UUID"
    }
  }'

# Get attachment
curl -s http://acme.lvh.me:3001/api/v1/attachments/ATTACH_UUID \
  -H "Authorization: Bearer $TOKEN"

# Delete attachment
curl -s -X DELETE http://acme.lvh.me:3001/api/v1/attachments/ATTACH_UUID \
  -H "Authorization: Bearer $TOKEN"
```

---

## 10. MANAGE — COMPANIES

```bash
# List
curl -s http://acme.lvh.me:3001/api/v1/manage/companies \
  -H "Authorization: Bearer $TOKEN"

# Create
curl -s -X POST http://acme.lvh.me:3001/api/v1/manage/companies \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "company": {
      "name": "Stark Industries", "legal_name": "Stark Industries Pvt. Ltd.",
      "registration_number": "U72200MH2024PTC123456", "tax_id": "29AABCS1234F1ZV",
      "country": "India", "city": "Mumbai", "state": "Maharashtra",
      "is_primary": true
    }
  }'

# Get detail
curl -s http://acme.lvh.me:3001/api/v1/manage/companies/COMP_UUID \
  -H "Authorization: Bearer $TOKEN"

# Update
curl -s -X PUT http://acme.lvh.me:3001/api/v1/manage/companies/COMP_UUID \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{ "company": { "name": "Updated Name" } }'

# Delete
curl -s -X DELETE http://acme.lvh.me:3001/api/v1/manage/companies/COMP_UUID \
  -H "Authorization: Bearer $TOKEN"
```

---

## 11. MANAGE — LOCATIONS

```bash
# List
curl -s http://acme.lvh.me:3001/api/v1/manage/locations \
  -H "Authorization: Bearer $TOKEN"

# Create
curl -s -X POST http://acme.lvh.me:3001/api/v1/manage/locations \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "location": {
      "name": "Mumbai HQ", "code": "MUM-HQ", "city": "Mumbai",
      "state": "Maharashtra", "country": "India", "pincode": "400001",
      "timezone": "Asia/Kolkata", "is_headquarters": true
    }
  }'

# Update
curl -s -X PUT http://acme.lvh.me:3001/api/v1/manage/locations/LOC_UUID \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{ "location": { "name": "Updated Name" } }'

# Delete
curl -s -X DELETE http://acme.lvh.me:3001/api/v1/manage/locations/LOC_UUID \
  -H "Authorization: Bearer $TOKEN"
```

---

## 12. MANAGE — GRADES

```bash
# List (ordered by rank)
curl -s http://acme.lvh.me:3001/api/v1/manage/grades \
  -H "Authorization: Bearer $TOKEN"

# Create
curl -s -X POST http://acme.lvh.me:3001/api/v1/manage/grades \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{ "grade": { "name": "L1 - Intern", "code": "L1", "rank": 1, "description": "Entry level" } }'

# Update
curl -s -X PUT http://acme.lvh.me:3001/api/v1/manage/grades/GRADE_UUID \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{ "grade": { "name": "Updated Grade" } }'

# Delete
curl -s -X DELETE http://acme.lvh.me:3001/api/v1/manage/grades/GRADE_UUID \
  -H "Authorization: Bearer $TOKEN"
```

---

## 13. MANAGE — DESIGNATIONS

```bash
# List (ordered by level)
curl -s http://acme.lvh.me:3001/api/v1/manage/designations \
  -H "Authorization: Bearer $TOKEN"

# Create
curl -s -X POST http://acme.lvh.me:3001/api/v1/manage/designations \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{ "designation": { "name": "Software Engineer", "code": "SDE", "level": 2 } }'

# Update / Delete — same pattern as grades
```

---

## 14. MANAGE — BUSINESS UNITS

```bash
# List
curl -s http://acme.lvh.me:3001/api/v1/manage/business_units \
  -H "Authorization: Bearer $TOKEN"

# Create
curl -s -X POST http://acme.lvh.me:3001/api/v1/manage/business_units \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{ "business_unit": { "name": "Product Division", "code": "PROD", "company_id": "COMP_UUID" } }'
```

---

## 15. MANAGE — DEPARTMENTS

```bash
# List all
curl -s http://acme.lvh.me:3001/api/v1/manage/departments \
  -H "Authorization: Bearer $TOKEN"

# Root departments only
curl -s "http://acme.lvh.me:3001/api/v1/manage/departments?root=true" \
  -H "Authorization: Bearer $TOKEN"

# Filter by company
curl -s "http://acme.lvh.me:3001/api/v1/manage/departments?company_id=COMP_UUID" \
  -H "Authorization: Bearer $TOKEN"

# Get detail (includes sub_departments + head_employee)
curl -s http://acme.lvh.me:3001/api/v1/manage/departments/DEPT_UUID \
  -H "Authorization: Bearer $TOKEN"

# Create (with parent for hierarchy)
curl -s -X POST http://acme.lvh.me:3001/api/v1/manage/departments \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "department": {
      "name": "Engineering", "code": "ENG", "company_id": "COMP_UUID",
      "parent_department_id": null
    }
  }'

# Create sub-department
curl -s -X POST http://acme.lvh.me:3001/api/v1/manage/departments \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "department": {
      "name": "Backend Team", "code": "ENG-BE", "company_id": "COMP_UUID",
      "parent_department_id": "ENG_DEPT_UUID"
    }
  }'

# Assign department head
curl -s -X PATCH http://acme.lvh.me:3001/api/v1/manage/departments/DEPT_UUID/assign_head \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{ "head_employee_id": "EMP_UUID" }'

# Update / Delete — same pattern
```

---

## 16. MANAGE — EMPLOYEES

```bash
# List all (scoped by role)
curl -s http://acme.lvh.me:3001/api/v1/manage/employees \
  -H "Authorization: Bearer $TOKEN"

# Active only
curl -s "http://acme.lvh.me:3001/api/v1/manage/employees?active=true" \
  -H "Authorization: Bearer $TOKEN"

# Filter by department
curl -s "http://acme.lvh.me:3001/api/v1/manage/employees?department_id=DEPT_UUID" \
  -H "Authorization: Bearer $TOKEN"

# Get detail
curl -s http://acme.lvh.me:3001/api/v1/manage/employees/EMP_UUID \
  -H "Authorization: Bearer $TOKEN"

# Onboard new employee (creates user account automatically)
curl -s -X POST http://acme.lvh.me:3001/api/v1/manage/employees \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "employee": {
      "first_name": "Peter", "last_name": "Parker",
      "email_official": "peter@acme.com",
      "company_id": "COMP_UUID", "department_id": "DEPT_UUID",
      "designation_id": "DESIG_UUID", "grade_id": "GRADE_UUID",
      "location_id": "LOC_UUID", "date_of_joining": "2026-05-01",
      "employment_type": "full_time", "gender": "male",
      "reporting_manager_id": "MANAGER_EMP_UUID"
    },
    "personal_detail": {
      "current_address": "123 Queens St", "current_city": "Mumbai",
      "emergency_contact_name": "Aunt May", "emergency_contact_phone": "9876543210"
    },
    "bank_detail": {
      "bank_name": "HDFC Bank", "account_number": "123456789",
      "ifsc_code": "HDFC0001234"
    }
  }'

# Onboard existing user as employee (e.g., admin onboarding themselves)
curl -s -X POST http://acme.lvh.me:3001/api/v1/manage/employees \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "user_id": "EXISTING_USER_UUID",
    "employee": {
      "first_name": "Tony", "last_name": "Stark",
      "email_official": "tony@stark.com",
      "company_id": "COMP_UUID", "department_id": "DEPT_UUID",
      "designation_id": "DESIG_UUID", "grade_id": "GRADE_UUID",
      "location_id": "LOC_UUID", "date_of_joining": "2024-01-01",
      "employment_type": "full_time"
    }
  }'

# IMPORTANT: Employee creation requires these fields (backend enforced):
#   - company_id (required)
#   - department_id (required) — must exist in same tenant
#   - designation_id (required) — must exist in same tenant
#   - location_id (required) — must exist in same tenant
#   - email_official (required, valid email)
#   - date_of_joining (required)
#
# What happens on successful onboard:
#   1. User account created (or linked if user_id provided)
#   2. Employee record created with auto-generated EMP-XXXXXX number
#   3. "Employee" role assigned to user
#   4. Leave balances initialized (for all applicable leave types + policies)
#   5. Default shift assigned (if one exists with is_default=true)
#   6. "joining" lifecycle event recorded
#   7. onboarding_status set to "invited" (new user) or "active" (existing user)
#
# Onboarding status flow: invited → password_set → profile_incomplete → active
#
# Validation errors you may see:
#   - "Department must exist" — department_id missing or invalid
#   - "Designation must exist" — designation_id missing or invalid
#   - "Location must exist" — location_id missing or invalid
#   - "User already has an employee record" — user_id already linked to another employee
#   - "Reporting manager cannot be yourself" — reporting_manager_id = own employee id
#   - "Reporting manager creates a circular reporting chain" — A→B→C→A detected

# Update employee
curl -s -X PUT http://acme.lvh.me:3001/api/v1/manage/employees/EMP_UUID \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{ "employee": { "phone": "9876543210", "employment_type": "full_time" } }'

# Promote
curl -s -X POST http://acme.lvh.me:3001/api/v1/manage/employees/EMP_UUID/promote \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "designation_id": "NEW_DESIG_UUID", "grade_id": "NEW_GRADE_UUID",
    "effective_date": "2026-05-01", "remarks": "Outstanding performance"
  }'

# Transfer
curl -s -X POST http://acme.lvh.me:3001/api/v1/manage/employees/EMP_UUID/transfer \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "department_id": "NEW_DEPT_UUID", "location_id": "NEW_LOC_UUID",
    "effective_date": "2026-05-01", "remarks": "Team restructuring"
  }'

# Change reporting manager
curl -s -X POST http://acme.lvh.me:3001/api/v1/manage/employees/EMP_UUID/change_manager \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{ "reporting_manager_id": "NEW_MANAGER_EMP_UUID", "effective_date": "2026-05-01" }'

# Offboard
curl -s -X POST http://acme.lvh.me:3001/api/v1/manage/employees/EMP_UUID/offboard \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{ "exit_date": "2026-04-30", "exit_reason": "Resigned" }'

# --- ROLE & ACCOUNT MANAGEMENT (via employee, no separate Users page needed) ---

# Assign role to employee
curl -s -X POST http://acme.lvh.me:3001/api/v1/manage/employees/EMP_UUID/assign_role \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{ "role_id": "ROLE_UUID" }'

# Remove role from employee
curl -s -X DELETE http://acme.lvh.me:3001/api/v1/manage/employees/EMP_UUID/remove_role \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{ "role_id": "ROLE_UUID" }'

# Update employee's user account status (activate/deactivate/lock)
curl -s -X PATCH http://acme.lvh.me:3001/api/v1/manage/employees/EMP_UUID/update_account \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{ "status": "inactive" }'
```

> **Note:** Employee detail response (`GET /manage/employees/:id`) now includes `user_account` block:
> ```json
> {
>   "employee": {
>     "...all employee fields...",
>     "direct_reports_count": 2,
>     "user_account": {
>       "id": "uuid",
>       "email": "neha@acme.com",
>       "status": "active",
>       "roles": [{ "id": "uuid", "name": "Employee", "is_system_role": true }],
>       "last_login_at": "2026-04-13T...",
>       "mfa_enabled": false
>     }
>   }
> }
> ```
> **Employee is the primary entity.** Role assignment, account status, and user info are all accessible from the employee endpoints. The `/manage/users` endpoints still exist for edge cases (orphan user accounts without employee records).

---

## 17. MANAGE — LEAVE TYPES

```bash
# List
curl -s http://acme.lvh.me:3001/api/v1/manage/leave_types \
  -H "Authorization: Bearer $TOKEN"

# Active only
curl -s "http://acme.lvh.me:3001/api/v1/manage/leave_types?active=true" \
  -H "Authorization: Bearer $TOKEN"

# Create
curl -s -X POST http://acme.lvh.me:3001/api/v1/manage/leave_types \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "leave_type": {
      "name": "Casual Leave", "code": "CL", "is_paid": true,
      "is_carry_forward": false, "is_half_day_allowed": true,
      "is_active": true, "color_code": "#4299E1"
    }
  }'

# Get detail
curl -s http://acme.lvh.me:3001/api/v1/manage/leave_types/LT_UUID \
  -H "Authorization: Bearer $TOKEN"

# Update
curl -s -X PUT http://acme.lvh.me:3001/api/v1/manage/leave_types/LT_UUID \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{ "leave_type": { "max_consecutive_days": 5 } }'

# Delete
curl -s -X DELETE http://acme.lvh.me:3001/api/v1/manage/leave_types/LT_UUID \
  -H "Authorization: Bearer $TOKEN"
```

---

## 18. MANAGE — LEAVE POLICIES

```bash
# List
curl -s http://acme.lvh.me:3001/api/v1/manage/leave_policies \
  -H "Authorization: Bearer $TOKEN"

# Filter by leave type
curl -s "http://acme.lvh.me:3001/api/v1/manage/leave_policies?leave_type_id=LT_UUID" \
  -H "Authorization: Bearer $TOKEN"

# Create
curl -s -X POST http://acme.lvh.me:3001/api/v1/manage/leave_policies \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "leave_policy": {
      "leave_type_id": "LT_UUID", "name": "CL Default Policy",
      "effective_from": "2026-01-01", "accrual_type": "annual",
      "annual_quota": 12, "prorate_on_joining": true,
      "applicable_to": "all", "requires_approval": true
    }
  }'

# Get detail / Update / Delete — same pattern
```

---

## 19. MANAGE — HOLIDAY CALENDARS + HOLIDAYS

```bash
# List calendars
curl -s http://acme.lvh.me:3001/api/v1/manage/holiday_calendars \
  -H "Authorization: Bearer $TOKEN"

# Filter by year
curl -s "http://acme.lvh.me:3001/api/v1/manage/holiday_calendars?year=2026" \
  -H "Authorization: Bearer $TOKEN"

# Create calendar
curl -s -X POST http://acme.lvh.me:3001/api/v1/manage/holiday_calendars \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{ "holiday_calendar": { "name": "India Holidays 2026", "year": 2026 } }'

# Get calendar with holidays
curl -s http://acme.lvh.me:3001/api/v1/manage/holiday_calendars/CAL_UUID \
  -H "Authorization: Bearer $TOKEN"

# Add holiday to calendar
curl -s -X POST http://acme.lvh.me:3001/api/v1/manage/holiday_calendars/CAL_UUID/holidays \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{ "holiday": { "name": "Republic Day", "date": "2026-01-26", "holiday_type": "mandatory" } }'

# List holidays in calendar
curl -s http://acme.lvh.me:3001/api/v1/manage/holiday_calendars/CAL_UUID/holidays \
  -H "Authorization: Bearer $TOKEN"

# Update holiday
curl -s -X PUT http://acme.lvh.me:3001/api/v1/manage/holiday_calendars/CAL_UUID/holidays/HOL_UUID \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{ "holiday": { "name": "Updated Name", "holiday_type": "optional" } }'

# Delete holiday
curl -s -X DELETE http://acme.lvh.me:3001/api/v1/manage/holiday_calendars/CAL_UUID/holidays/HOL_UUID \
  -H "Authorization: Bearer $TOKEN"
```

---

## 20. MANAGE — SHIFTS

```bash
# List
curl -s http://acme.lvh.me:3001/api/v1/manage/shifts \
  -H "Authorization: Bearer $TOKEN"

# Create
curl -s -X POST http://acme.lvh.me:3001/api/v1/manage/shifts \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "shift": {
      "name": "General Shift", "code": "GEN",
      "start_time": "09:00", "end_time": "18:00",
      "grace_minutes": 15, "full_day_hours": 8, "half_day_hours": 4,
      "weekly_offs": ["saturday", "sunday"],
      "is_default": true, "is_active": true
    }
  }'

# Update / Delete — same pattern
```

---

## 21. MANAGE — OVERTIME RULES

```bash
# List
curl -s http://acme.lvh.me:3001/api/v1/manage/overtime_rules \
  -H "Authorization: Bearer $TOKEN"

# Create
curl -s -X POST http://acme.lvh.me:3001/api/v1/manage/overtime_rules \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "overtime_rule": {
      "name": "Standard OT", "threshold_hours": 1,
      "rate_multiplier": 1.5, "max_daily_ot_hours": 4,
      "max_monthly_ot_hours": 40, "applicable_on_holidays": true,
      "holiday_rate_multiplier": 2.0, "is_active": true
    }
  }'
```

---

## 21b. MANAGE — TENANT SETTINGS

```bash
# Get tenant settings
curl -s http://acme.lvh.me:3001/api/v1/manage/tenant_settings \
  -H "Authorization: Bearer $TOKEN"
# Response: { "settings": { "timezone": "Asia/Kolkata", "locale": "en", "currency": "INR", ... } }

# Update tenant settings (merges with existing, only whitelisted keys accepted)
curl -s -X PATCH http://acme.lvh.me:3001/api/v1/manage/tenant_settings \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "settings": {
      "timezone": "Asia/Kolkata",
      "locale": "en",
      "currency": "INR",
      "date_format": "DD/MM/YYYY",
      "time_format": "12h",
      "financial_year_start": "April",
      "employee_number_format": "EMP-XXXXXX",
      "attendance_auto_clockout": false,
      "leave_requires_reason": true,
      "max_leave_advance_days": 30,
      "password_min_length": 8
    }
  }'
```

Allowed setting keys: `timezone`, `locale`, `currency`, `date_format`, `time_format`, `financial_year_start`, `employee_number_format`, `attendance_auto_clockout`, `leave_requires_reason`, `max_leave_advance_days`, `password_min_length`

Required permission: `tenant_settings:read:global` / `tenant_settings:update:global`

---

## 22. MANAGE — ROLES

```bash
# List roles
curl -s http://acme.lvh.me:3001/api/v1/manage/roles \
  -H "Authorization: Bearer $TOKEN"

# Get role with permissions
curl -s http://acme.lvh.me:3001/api/v1/manage/roles/ROLE_UUID \
  -H "Authorization: Bearer $TOKEN"

# Create custom role
curl -s -X POST http://acme.lvh.me:3001/api/v1/manage/roles \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "role": { "name": "Report Viewer", "description": "Can only view reports" },
    "permission_ids": ["PERM_UUID_1", "PERM_UUID_2"]
  }'

# Update role
curl -s -X PUT http://acme.lvh.me:3001/api/v1/manage/roles/ROLE_UUID \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{ "role": { "name": "Updated Name", "description": "Updated description" } }'

# Assign permissions to role (bulk sync — replaces all)
curl -s -X PUT http://acme.lvh.me:3001/api/v1/manage/roles/ROLE_UUID/permissions \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{ "permission_ids": ["PERM_UUID_1", "PERM_UUID_2", "PERM_UUID_3"] }'

# Delete role
curl -s -X DELETE http://acme.lvh.me:3001/api/v1/manage/roles/ROLE_UUID \
  -H "Authorization: Bearer $TOKEN"
```

---

## 23. MANAGE — PERMISSIONS

```bash
# List all (flat)
curl -s http://acme.lvh.me:3001/api/v1/manage/permissions \
  -H "Authorization: Bearer $TOKEN"

# Grouped by resource
curl -s "http://acme.lvh.me:3001/api/v1/manage/permissions?grouped=true" \
  -H "Authorization: Bearer $TOKEN"

# Filter by resource
curl -s "http://acme.lvh.me:3001/api/v1/manage/permissions?resource=employee" \
  -H "Authorization: Bearer $TOKEN"
```

---

## 24. MANAGE — USERS (Secondary — use Employee endpoints for day-to-day)

> **Prefer using employee endpoints for role/account management** (section 16).
> These user endpoints exist for edge cases: orphan user accounts without employee records,
> service accounts, or the initial admin before they onboard themselves as employee.

```bash
# List users
curl -s http://acme.lvh.me:3001/api/v1/manage/users \
  -H "Authorization: Bearer $TOKEN"

# Filter by status
curl -s "http://acme.lvh.me:3001/api/v1/manage/users?status=active" \
  -H "Authorization: Bearer $TOKEN"

# Get user detail with effective permissions
curl -s http://acme.lvh.me:3001/api/v1/manage/users/USER_UUID \
  -H "Authorization: Bearer $TOKEN"

# Update user
curl -s -X PUT http://acme.lvh.me:3001/api/v1/manage/users/USER_UUID \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{ "user": { "status": "inactive" } }'

# Assign role to user
curl -s -X POST http://acme.lvh.me:3001/api/v1/manage/users/USER_UUID/assign_role \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{ "role_id": "ROLE_UUID" }'

# Remove role from user
curl -s -X DELETE http://acme.lvh.me:3001/api/v1/manage/users/USER_UUID/remove_role \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{ "role_id": "ROLE_UUID" }'
```

---

## 25. MANAGE — WORKFLOW DEFINITIONS

```bash
# List
curl -s http://acme.lvh.me:3001/api/v1/manage/workflow_definitions \
  -H "Authorization: Bearer $TOKEN"

# Filter by entity type
curl -s "http://acme.lvh.me:3001/api/v1/manage/workflow_definitions?entity_type=leave_request" \
  -H "Authorization: Bearer $TOKEN"

# Get detail with steps
curl -s http://acme.lvh.me:3001/api/v1/manage/workflow_definitions/WF_DEF_UUID \
  -H "Authorization: Bearer $TOKEN"

# Create with steps
curl -s -X POST http://acme.lvh.me:3001/api/v1/manage/workflow_definitions \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "workflow_definition": {
      "name": "Leave Approval", "entity_type": "leave_request", "is_active": true
    },
    "steps": [
      { "step_order": 1, "approver_type": "reporting_manager", "action_on_reject": "terminate" },
      { "step_order": 2, "approver_type": "role:HR Manager", "action_on_reject": "terminate", "auto_escalation_hours": 48 }
    ]
  }'

# Update definition
curl -s -X PUT http://acme.lvh.me:3001/api/v1/manage/workflow_definitions/WF_DEF_UUID \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{ "workflow_definition": { "is_active": false } }'

# Delete definition
curl -s -X DELETE http://acme.lvh.me:3001/api/v1/manage/workflow_definitions/WF_DEF_UUID \
  -H "Authorization: Bearer $TOKEN"

# Add step
curl -s -X POST http://acme.lvh.me:3001/api/v1/manage/workflow_definitions/WF_DEF_UUID/steps \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{ "step": { "step_order": 3, "approver_type": "specific_user", "approver_value": "USER_UUID", "action_on_reject": "send_back" } }'

# Update step
curl -s -X PUT http://acme.lvh.me:3001/api/v1/manage/workflow_definitions/WF_DEF_UUID/steps/STEP_UUID \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{ "step": { "auto_escalation_hours": 24 } }'

# Delete step
curl -s -X DELETE http://acme.lvh.me:3001/api/v1/manage/workflow_definitions/WF_DEF_UUID/steps/STEP_UUID \
  -H "Authorization: Bearer $TOKEN"
```

---

## 26. MANAGE — AUDIT LOGS

```bash
# List (paginated)
curl -s http://acme.lvh.me:3001/api/v1/manage/audit_logs \
  -H "Authorization: Bearer $TOKEN"

# With filters
curl -s "http://acme.lvh.me:3001/api/v1/manage/audit_logs?resource_type=Employee&action_filter=create&limit=10&offset=0" \
  -H "Authorization: Bearer $TOKEN"

# Filter by user
curl -s "http://acme.lvh.me:3001/api/v1/manage/audit_logs?user_id=USER_UUID" \
  -H "Authorization: Bearer $TOKEN"

# Filter by date range
curl -s "http://acme.lvh.me:3001/api/v1/manage/audit_logs?from=2026-04-01&to=2026-04-30" \
  -H "Authorization: Bearer $TOKEN"

# Get single entry
curl -s http://acme.lvh.me:3001/api/v1/manage/audit_logs/LOG_UUID \
  -H "Authorization: Bearer $TOKEN"
```

---

## QUICK LOGIN HELPER

```bash
# Login and export token in one command
export TOKEN=$(curl -s -X POST http://acme.lvh.me:3001/api/v1/auth/login \
  -H "Content-Type: application/json" \
  -d '{"email":"admin@acme.com","password":"password123"}' \
  | python3 -c "import json,sys; print(json.load(sys.stdin)['tokens']['access_token'])")

echo "Token: $TOKEN"
```
