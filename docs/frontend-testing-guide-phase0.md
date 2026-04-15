# Frontend Testing Guide — Phase 0

## Setup

**Backend URL:** `http://acme.lvh.me:3001/api/v1`
**Password for all accounts:** `password123`

To login, call:
```
POST /auth/login
Body: { "email": "admin@acme.com", "password": "password123" }
```

Store the `access_token` from response and send it as:
```
Authorization: Bearer <access_token>
```

The `access_token` expires in 15 minutes. Use `POST /auth/refresh` with `refresh_token` to get a new one.

---

## Test Accounts

| Email | Name | Role | What they can see/do |
|-------|------|------|---------------------|
| admin@acme.com | Rahul Sharma | Tenant Admin | Everything — full access to all pages |
| hr.director@acme.com | Priya Mehta | HR Director | Workflows, audit logs, file management |
| hr.manager@acme.com | Anita Gupta | HR Manager | Workflow read, notifications, files |
| manager@acme.com | Vikram Singh | Dept Manager + Employee | Approve leaves, view own requests |
| employee1@acme.com | Neha Patel | Employee | Self-service only, view own requests |
| employee2@acme.com | Arjun Kumar | Employee | Self-service only, view own requests |

---

## Test Flows by Feature

### 1. Authentication

| Step | Action | Expected |
|------|--------|----------|
| 1 | `POST /auth/login` with `admin@acme.com` / `password123` | 200 — returns `user`, `tokens` |
| 2 | `GET /auth/me` with token | 200 — returns user profile + permissions array + tenant info |
| 3 | `POST /auth/login` with wrong password | 401 — `"Invalid email or password"` |
| 4 | `POST /auth/refresh` with `refresh_token` | 200 — returns new token pair |
| 5 | `DELETE /auth/logout` with `refresh_token` | 200 — token revoked |

---

### 2. Role Management (Settings Page)

**Login as:** `admin@acme.com`

| Step | Action | Expected |
|------|--------|----------|
| 1 | `GET /manage/roles` | 200 — 6 roles (5 system + 1 custom "Report Viewer") |
| 2 | `GET /manage/roles/:id` (pick any role) | 200 — role detail with `permissions[]` array |
| 3 | `POST /manage/roles` with `{ "role": { "name": "Test Role", "description": "Testing" } }` | 201 — new custom role created |
| 4 | `PUT /manage/roles/:id` on "Test Role" | 200 — name/description updated |
| 5 | `PUT /manage/roles/:id` on a **system role** | 403 — `"Cannot update a system role"` |
| 6 | `DELETE /manage/roles/:id` on "Test Role" | 200 — deleted |
| 7 | `DELETE /manage/roles/:id` on a **system role** | 403 — `"Cannot delete a system role"` |

**Login as:** `employee1@acme.com`

| Step | Action | Expected |
|------|--------|----------|
| 8 | `GET /manage/roles` | 403 — `"Not authorized to read role"` |

---

### 3. Permission Management

**Login as:** `admin@acme.com`

| Step | Action | Expected |
|------|--------|----------|
| 1 | `GET /manage/permissions` | 200 — flat list of all 51 permissions |
| 2 | `GET /manage/permissions?grouped=true` | 200 — permissions grouped by resource (`employee`, `leave_request`, etc.) |
| 3 | `GET /manage/permissions?resource=employee` | 200 — only employee permissions |
| 4 | Create a custom role, then `PUT /manage/roles/:id/permissions` with some `permission_ids` | 200 — permissions synced to role |

---

### 4. User Management

**Login as:** `admin@acme.com`

| Step | Action | Expected |
|------|--------|----------|
| 1 | `GET /manage/users` | 200 — all 6 users with their roles |
| 2 | `GET /manage/users?status=active` | 200 — only active users |
| 3 | `GET /manage/users/:id` (pick employee1) | 200 — user detail + effective `permissions[]` |
| 4 | `PUT /manage/users/:id` on employee1 with `{ "user": { "status": "inactive" } }` | 200 — user deactivated |
| 5 | `PUT /manage/users/:id` on **your own account** with `{ "user": { "status": "inactive" } }` | 403 — `"Cannot deactivate your own account"` |
| 6 | `POST /manage/users/:id/assign_role` on employee1 with `{ "role_id": "<Report Viewer role id>" }` | 200 — role assigned |
| 7 | `DELETE /manage/users/:id/remove_role` on employee1 with `{ "role_id": "<Report Viewer role id>" }` | 200 — role removed |

> **Important:** If you deactivated employee1 in step 4, reactivate them:
> `PUT /manage/users/:id` with `{ "user": { "status": "active" } }`

---

### 5. Workflow Definitions (Settings Page)

**Login as:** `admin@acme.com`

| Step | Action | Expected |
|------|--------|----------|
| 1 | `GET /manage/workflow_definitions` | 200 — 3 definitions (Leave Approval, Expense Approval, Asset Request) |
| 2 | `GET /manage/workflow_definitions?entity_type=leave_request` | 200 — only Leave Approval |
| 3 | `GET /manage/workflow_definitions/:id` (Leave Approval) | 200 — definition with 2 steps in `steps[]` |
| 4 | `POST /manage/workflow_definitions` with steps (see body below) | 201 — new workflow created |
| 5 | `POST /manage/workflow_definitions/:id/steps` | 201 — step added |
| 6 | `PUT /manage/workflow_definitions/:id/steps/:id` | 200 — step updated |
| 7 | `DELETE /manage/workflow_definitions/:id/steps/:id` | 200 — step removed |
| 8 | `PUT /manage/workflow_definitions/:id` with `{ "workflow_definition": { "is_active": false } }` | 200 — workflow deactivated |

**Create workflow body (step 4):**
```json
{
  "workflow_definition": {
    "name": "Test Workflow",
    "entity_type": "test_entity",
    "is_active": true
  },
  "steps": [
    { "step_order": 1, "approver_type": "specific_user", "approver_value": "<manager user id>", "action_on_reject": "terminate" }
  ]
}
```

---

### 6. Workflow Instances (Approvals Page)

This is the core approval flow. Test from different user perspectives.

#### 6a. Employee view — "My Requests"

**Login as:** `employee1@acme.com` (Neha Patel)

| Step | Action | Expected |
|------|--------|----------|
| 1 | `GET /workflow_instances?my_requests=true` | 200 — 2 instances: 1 leave (in_progress), 1 expense (rejected) |
| 2 | `GET /workflow_instances/:id` on the leave instance | 200 — shows step_instances with step 1 pending, assigned to Vikram Singh |

**Login as:** `employee2@acme.com` (Arjun Kumar)

| Step | Action | Expected |
|------|--------|----------|
| 3 | `GET /workflow_instances?my_requests=true` | 200 — 1 instance: leave at step 2 (in_progress) |
| 4 | `GET /workflow_instances/:id` | 200 — step 1 approved by Vikram, step 2 pending with Anita Gupta |

#### 6b. Manager view — "My Approvals"

**Login as:** `manager@acme.com` (Vikram Singh)

| Step | Action | Expected |
|------|--------|----------|
| 1 | `GET /workflow_instances?my_pending=true` | 200 — 1 instance: Neha's leave request |
| 2 | `POST /workflow_instances/:id/approve` with `{ "comments": "Approved" }` | 200 — step 1 approved, workflow advances to step 2 |
| 3 | `GET /workflow_instances/:id` | 200 — status still `in_progress`, current_step_order now 2, step 2 pending with HR Manager |
| 4 | `GET /workflow_instances?my_pending=true` | 200 — empty array (no more pending for manager) |

#### 6c. HR Manager view — "My Approvals"

**Login as:** `hr.manager@acme.com` (Anita Gupta)

| Step | Action | Expected |
|------|--------|----------|
| 1 | `GET /workflow_instances?my_pending=true` | 200 — 1 or 2 instances pending (Arjun's leave + Neha's if manager approved in 6b) |
| 2 | `POST /workflow_instances/:id/reject` with `{ "comments": "Insufficient balance" }` | 200 — workflow status becomes `rejected`, `completed_at` is set |
| 3 | `GET /workflow_instances/:id` | 200 — status `rejected`, step shows rejected with comments |

#### 6d. Admin view — "All Workflows"

**Login as:** `admin@acme.com`

| Step | Action | Expected |
|------|--------|----------|
| 1 | `GET /workflow_instances` | 200 — all 4 instances across all statuses |
| 2 | `GET /workflow_instances?status=approved` | 200 — only approved instances |
| 3 | `GET /workflow_instances?status=rejected` | 200 — only rejected instances |

#### 6e. Cancel flow

**Login as:** `employee1@acme.com`

| Step | Action | Expected |
|------|--------|----------|
| 1 | `POST /workflow_instances/:id/cancel` on her pending leave | 200 — status becomes `cancelled` |
| 2 | `POST /workflow_instances/:id/cancel` on her rejected expense | 422 — `"Cannot cancel a completed workflow"` |

---

### 7. Notifications

#### 7a. View notifications

**Login as:** `manager@acme.com`

| Step | Action | Expected |
|------|--------|----------|
| 1 | `GET /notifications` | 200 — 3 notifications, `unread_count: 2` |
| 2 | `GET /notifications?unread=true` | 200 — only 2 unread notifications |

**Login as:** `employee1@acme.com`

| Step | Action | Expected |
|------|--------|----------|
| 3 | `GET /notifications` | 200 — 1 notification (expense rejected), `unread_count: 1` |

**Login as:** `admin@acme.com`

| Step | Action | Expected |
|------|--------|----------|
| 4 | `GET /notifications` | 200 — 1 notification (welcome system message) |

#### 7b. Mark read

**Login as:** `manager@acme.com`

| Step | Action | Expected |
|------|--------|----------|
| 1 | `PATCH /notifications/:id/mark_read` (pick an unread one) | 200 — marked as read |
| 2 | `GET /notifications` | 200 — `unread_count` decreased by 1 |
| 3 | `POST /notifications/mark_all_read` | 200 — all marked read |
| 4 | `GET /notifications` | 200 — `unread_count: 0` |

#### 7c. Notification → deep link

Each notification with `reference_type` + `reference_id` should link to the relevant page:

| reference_type | Frontend route |
|---------------|----------------|
| `WorkflowInstance` | `/approvals/:reference_id` or `/requests/:reference_id` |

---

### 8. File Attachments

**Login as:** `admin@acme.com`

| Step | Action | Expected |
|------|--------|----------|
| 1 | `POST /attachments` with body below | 201 — attachment record created |
| 2 | `GET /attachments/:id` | 200 — attachment metadata |
| 3 | `DELETE /attachments/:id` | 200 — deleted |

**Create attachment body (step 1):**
```json
{
  "attachment": {
    "file_name": "test_document.pdf",
    "file_type": "application/pdf",
    "file_size": 50000,
    "s3_key": "tenants/acme/test/test_document.pdf"
  }
}
```

> Note: Actual S3 upload is not wired yet. This just records metadata. The `s3_key` is what the frontend would get after uploading to S3 via presigned URL.

**Login as:** `employee1@acme.com`

| Step | Action | Expected |
|------|--------|----------|
| 4 | `POST /attachments` | 201 — can upload |
| 5 | `DELETE /attachments/:id` on own file | 200 — deleted |
| 6 | `DELETE /attachments/:id` on someone else's file | 403 — forbidden |

---

### 9. Audit Logs

**Login as:** `admin@acme.com`

| Step | Action | Expected |
|------|--------|----------|
| 1 | `GET /manage/audit_logs` | 200 — 8 audit log entries, `total: 8` |
| 2 | `GET /manage/audit_logs?resource_type=User` | 200 — only User-related logs |
| 3 | `GET /manage/audit_logs?action_filter=create` | 200 — only create actions |
| 4 | `GET /manage/audit_logs?limit=2&offset=0` | 200 — first 2 entries |
| 5 | `GET /manage/audit_logs?limit=2&offset=2` | 200 — next 2 entries (pagination) |
| 6 | `GET /manage/audit_logs/:id` | 200 — single log detail |

**Login as:** `employee1@acme.com`

| Step | Action | Expected |
|------|--------|----------|
| 7 | `GET /manage/audit_logs` | 403 — `"Not authorized to read audit_log"` |

---

## Full End-to-End Flow (Happy Path)

This simulates a real user journey across all Phase 0 features:

```
1. Admin logs in (POST /auth/login)
2. Admin checks tenant info (GET /auth/me)
3. Admin views roles (GET /manage/roles)
4. Admin creates a custom role with specific permissions
   (POST /manage/roles with permission_ids)
5. Admin views users (GET /manage/users)
6. Admin assigns custom role to employee1
   (POST /manage/users/:id/assign_role)
7. Admin creates a new workflow definition with 2 steps
   (POST /manage/workflow_definitions)
8. Admin views audit trail of all actions
   (GET /manage/audit_logs)
9. Admin logs out (DELETE /auth/logout)

10. Employee1 logs in
11. Employee1 checks notifications (GET /notifications)
12. Employee1 views their requests (GET /workflow_instances?my_requests=true)
13. Employee1 uploads a document (POST /attachments)
14. Employee1 marks notification as read (PATCH /notifications/:id/mark_read)

15. Manager logs in
16. Manager checks pending approvals (GET /workflow_instances?my_pending=true)
17. Manager views instance detail (GET /workflow_instances/:id)
18. Manager approves the step (POST /workflow_instances/:id/approve)
19. Manager checks — no more pending (GET /workflow_instances?my_pending=true → empty)

20. HR Manager logs in
21. HR Manager sees the request at step 2 (GET /workflow_instances?my_pending=true)
22. HR Manager approves final step (POST /workflow_instances/:id/approve)
23. Workflow is now fully approved (status: "approved")
```

---

## Seed Data Summary

| Entity | Count | Details |
|--------|-------|---------|
| Tenant | 1 | Acme Corporation (enterprise plan) |
| Users | 6 | One per role (see table above) |
| System Roles | 5 | Tenant Admin, HR Director, HR Manager, Dept Manager, Employee |
| Custom Roles | 1 | Report Viewer (2 permissions) |
| Permissions | 51 | Across 12 resources |
| Workflow Definitions | 3 | Leave Approval (2 steps), Expense Approval (1 step), Asset Request (inactive) |
| Workflow Instances | 4 | 2 in_progress, 1 approved, 1 rejected |
| Notifications | 7 | Spread across manager, HR, employees, admin |
| Attachments | 4 | PDFs and images for testing |
| Audit Logs | 8 | Creates, updates across different resources and users |

---

## Re-seeding

If you need to reset the test data:

```bash
docker compose exec web rails db:seed
```

This is idempotent — it clears workflow instances, notifications, attachments, and audit logs, then recreates them. Users and roles are upserted.
