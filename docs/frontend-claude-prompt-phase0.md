You are working on a multi-tenant HRMS SaaS frontend (React/Next.js). The backend team has completed Phase 0 foundation APIs. I need you to integrate these new endpoints into the frontend.

## Context

- This is a Keka/Darwinbox competitor called Gamma Kye
- Multi-tenant: each tenant has a subdomain (e.g., acme.lvh.me in dev)
- Auth: JWT access tokens (15 min) + refresh tokens (7 days)
- The user is already authenticated — access token is stored and sent as `Authorization: Bearer <token>`
- The `/auth/me` endpoint returns the user's permissions array like `[{resource: "workflow", action: "read", scope: "global"}, ...]` — use these to conditionally show/hide UI elements
- Base API URL: `/api/v1`

## URL Namespace Convention

- `/api/v1/manage/*` — Tenant-level config (only Tenant Admin / HR roles)
- `/api/v1/*` — Operational endpoints (all authenticated users)
- `/api/v1/admin/*` — Reserved for future global platform admin (DO NOT use)

## New Backend APIs to Integrate

### 1. Notifications (all users)

```
GET    /notifications              — list (supports ?unread=true)
PATCH  /notifications/:id/mark_read — mark single as read
POST   /notifications/mark_all_read — mark all as read
```

Response includes `unread_count` alongside the notifications array.

Notification shape:
```json
{
  "id": "uuid",
  "title": "string",
  "body": "string",
  "notification_type": "string",
  "reference_type": "string",
  "reference_id": "uuid",
  "is_read": false,
  "read_at": null,
  "created_at": "2026-04-13T10:30:00Z"
}
```

notification_type values: "workflow_action", "workflow_complete", "info", "warning", "system"

**What to build:**
- Notification bell icon in the top nav with unread badge count
- Dropdown/panel showing recent notifications
- Click notification → deep-link to relevant page using reference_type + reference_id mapping
- "Mark all as read" button
- Poll every 30-60 seconds OR use the count from the last API call

### 2. Approvals Inbox (managers, HR)

```
GET    /workflow_instances                — list (supports ?my_pending=true&status=...)
GET    /workflow_instances/:id            — detail with step history
POST   /workflow_instances/:id/approve    — body: { comments: "..." }
POST   /workflow_instances/:id/reject     — body: { comments: "..." }
POST   /workflow_instances/:id/cancel
```

Workflow instance shape:
```json
{
  "id": "uuid",
  "workflow_definition_id": "uuid",
  "entity_type": "leave_request",
  "entity_id": "uuid",
  "current_step_order": 1,
  "status": "in_progress",
  "initiated_by": {
    "id": "uuid",
    "email": "john@acme.com",
    "first_name": "John",
    "last_name": "Doe",
    "roles": ["Employee"]
  },
  "created_at": "2026-04-13T10:00:00Z",
  "completed_at": null,
  "step_instances": [
    {
      "id": "uuid",
      "step_order": 1,
      "approver_type": "reporting_manager",
      "assigned_to": { "id": "uuid", "email": "...", "first_name": "...", "last_name": "...", "roles": [] },
      "status": "approved",
      "comments": "Looks good",
      "acted_at": "2026-04-13T11:00:00Z"
    }
  ]
}
```

status values: "pending", "in_progress", "approved", "rejected", "cancelled"

**What to build:**
- Approvals page/dashboard — use `?my_pending=true` to show items needing current user's action
- Each approval card shows: entity type, who requested it, which step, when
- Detail view showing the full step timeline (who approved/rejected at each step)
- Approve/Reject buttons with a comments textarea
- Cancel button (only for the initiator or admin)
- Status badge colors: pending=yellow, in_progress=blue, approved=green, rejected=red, cancelled=gray

### 3. Workflow Definition Builder (Tenant Admin / HR only)

Only show this section if user has permission `workflow:read:global`.

```
GET    /manage/workflow_definitions                  — list
GET    /manage/workflow_definitions/:id              — detail with steps
POST   /manage/workflow_definitions                  — create with steps
PUT    /manage/workflow_definitions/:id              — update
DELETE /manage/workflow_definitions/:id              — delete
POST   /manage/workflow_definitions/:wf_id/steps     — add step
PUT    /manage/workflow_definitions/:wf_id/steps/:id — update step
DELETE /manage/workflow_definitions/:wf_id/steps/:id — delete step
```

Approver types: "specific_user", "role:RoleName", "reporting_manager", "department_head"
Reject actions: "terminate", "send_back", "skip"

**What to build:**
- Settings page listing workflow definitions (filterable by entity_type)
- Create/edit form: name, entity_type (dropdown), is_active toggle
- Step builder: ordered list of steps, each with approver_type selector, action_on_reject selector, optional auto_escalation_hours
- Drag-to-reorder steps (update step_order)
- Active/inactive toggle per workflow

### 4. Audit Log Viewer (Tenant Admin / HR Director only)

Only show if user has permission `audit_log:read:global`.

```
GET /manage/audit_logs       — list with filters
GET /manage/audit_logs/:id   — detail
```

Query params: resource_type, resource_id, user_id, action_filter, from, to, limit, offset

Audit log shape:
```json
{
  "id": "uuid",
  "action": "update",
  "resource_type": "User",
  "resource_id": "uuid",
  "changes_data": {
    "status": ["active", "inactive"]
  },
  "ip_address": "192.168.1.1",
  "user_agent": "Mozilla/5.0...",
  "user": { "id": "uuid", "email": "...", "first_name": "...", "last_name": "...", "roles": [] },
  "created_at": "2026-04-13T10:00:00Z"
}
```

**What to build:**
- Filterable table: filter by resource type, user, action, date range
- Pagination using limit/offset
- changes_data displayed as a diff view (show old → new values for updates)
- Link resource_type + resource_id to the actual record page where possible

### 5. File Attachments (used by other features)

```
POST   /attachments      — create record after S3 upload
GET    /attachments/:id  — get metadata
DELETE /attachments/:id  — delete
```

**What to build:**
- Reusable FileUpload component (will be used by employee documents, expense receipts, etc.)
- For now: just the API integration layer and a generic upload component
- Actual S3 presigned URL flow will be added later — for now just record metadata

## Error Handling

All errors come as either:
- `{ "error": "message" }` — single error (401, 403, 404, 422)
- `{ "errors": { "field": ["messages"] } }` — validation errors (422)

## Permission-Based UI

The user's permissions are returned from `GET /auth/me` as:
```json
{
  "user": { "..." : "..." },
  "permissions": [
    { "resource": "workflow", "action": "read", "scope": "global" },
    { "resource": "notification", "action": "read", "scope": "self" }
  ]
}
```

Use these to:
- Show/hide the Workflow Definitions settings page (needs workflow:read:global)
- Show/hide the Audit Logs page (needs audit_log:read:global)
- Show/hide approve/reject buttons on workflows (check if current user matches assigned_to)
- Show/hide delete button on attachments (needs file:delete:global or own file)

## Tech Preferences

- Use your existing API client/axios setup with the auth interceptor
- Follow existing component patterns in the codebase
- Use existing UI library/design system already in the project
- Add proper loading states and error handling
- Make the notification and approval components reusable — they'll be used across many modules (leave, expenses, etc.)
