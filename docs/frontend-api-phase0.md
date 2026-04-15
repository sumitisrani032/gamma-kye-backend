# Frontend API Reference — Phase 0 (Workflows, Files, Notifications, Audit Logs)

**Base URL:** `https://{subdomain}.{domain}/api/v1`
**Auth:** All endpoints require `Authorization: Bearer <access_token>` header.

---

## 1. Workflow Definitions (Tenant Management)

> All `/manage/*` endpoints are tenant-scoped — they manage config for the current tenant.
> The `/admin/*` namespace is reserved for future global platform admin.

### List Workflow Definitions

```
GET /manage/workflow_definitions
```

**Query Params:**
| Param | Type | Description |
|-------|------|-------------|
| entity_type | string | Filter by entity type (e.g., `leave_request`) |

**Response:**
```json
{
  "workflow_definitions": [
    {
      "id": "uuid",
      "name": "Leave Approval",
      "entity_type": "leave_request",
      "is_active": true,
      "steps_count": 2,
      "created_at": "2026-04-13T10:00:00Z"
    }
  ]
}
```

**Required Permission:** `workflow:read:global`

---

### Get Workflow Definition

```
GET /manage/workflow_definitions/:id
```

**Response:**
```json
{
  "workflow_definition": {
    "id": "uuid",
    "name": "Leave Approval",
    "entity_type": "leave_request",
    "is_active": true,
    "steps_count": 2,
    "created_at": "2026-04-13T10:00:00Z",
    "steps": [
      {
        "id": "uuid",
        "step_order": 1,
        "approver_type": "reporting_manager",
        "approver_value": null,
        "action_on_reject": "terminate",
        "auto_escalation_hours": null
      },
      {
        "id": "uuid",
        "step_order": 2,
        "approver_type": "role:HR Manager",
        "approver_value": null,
        "action_on_reject": "terminate",
        "auto_escalation_hours": 48
      }
    ]
  }
}
```

---

### Create Workflow Definition

```
POST /manage/workflow_definitions
```

**Body:**
```json
{
  "workflow_definition": {
    "name": "Leave Approval",
    "entity_type": "leave_request",
    "is_active": true
  },
  "steps": [
    {
      "step_order": 1,
      "approver_type": "reporting_manager",
      "action_on_reject": "terminate"
    },
    {
      "step_order": 2,
      "approver_type": "role:HR Manager",
      "action_on_reject": "terminate",
      "auto_escalation_hours": 48
    }
  ]
}
```

**Required Permission:** `workflow:create:global`

---

### Update Workflow Definition

```
PUT /manage/workflow_definitions/:id
```

**Body:**
```json
{
  "workflow_definition": {
    "name": "Updated Name",
    "is_active": false
  }
}
```

**Required Permission:** `workflow:update:global`

---

### Delete Workflow Definition

```
DELETE /manage/workflow_definitions/:id
```

**Required Permission:** `workflow:delete:global`

> Will fail if workflow has active instances.

---

### Add Step to Workflow

```
POST /manage/workflow_definitions/:workflow_definition_id/steps
```

**Body:**
```json
{
  "step": {
    "step_order": 3,
    "approver_type": "specific_user",
    "approver_value": "user-uuid",
    "action_on_reject": "send_back",
    "auto_escalation_hours": 24
  }
}
```

**Approver Types:**
| Type | Value | Description |
|------|-------|-------------|
| `specific_user` | User UUID | Fixed approver |
| `role:RoleName` | — | First user with that role (e.g., `role:HR Manager`) |
| `reporting_manager` | — | Employee's direct manager (Phase 1) |
| `department_head` | — | Department head (Phase 1) |

**Reject Actions:**
| Action | Behavior |
|--------|----------|
| `terminate` | Workflow ends as rejected |
| `send_back` | Returns to previous step |
| `skip` | Skips current step, advances |

---

### Update / Delete Step

```
PUT    /manage/workflow_definitions/:workflow_definition_id/steps/:id
DELETE /manage/workflow_definitions/:workflow_definition_id/steps/:id
```

---

## 2. Workflow Instances (Runtime)

### List Workflow Instances

```
GET /workflow_instances
```

**Query Params:**
| Param | Type | Description |
|-------|------|-------------|
| status | string | Filter: `pending`, `in_progress`, `approved`, `rejected`, `cancelled` |
| entity_type | string | Filter by entity type |
| entity_id | string | Filter by entity ID (requires entity_type) |
| my_pending | `"true"` | Show only instances with a step pending for current user |

**Response:**
```json
{
  "workflow_instances": [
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
      "completed_at": null
    }
  ]
}
```

> **Frontend tip:** Use `my_pending=true` to build an "Approvals" inbox.

---

### Get Workflow Instance Detail

```
GET /workflow_instances/:id
```

**Response:**
```json
{
  "workflow_instance": {
    "id": "uuid",
    "workflow_definition_id": "uuid",
    "entity_type": "leave_request",
    "entity_id": "uuid",
    "current_step_order": 2,
    "status": "in_progress",
    "workflow_name": "Leave Approval",
    "initiated_by": { "id": "uuid", "email": "...", "first_name": "...", "last_name": "...", "roles": [] },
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
      },
      {
        "id": "uuid",
        "step_order": 2,
        "approver_type": "role:HR Manager",
        "assigned_to": { "id": "uuid", "email": "...", "first_name": "...", "last_name": "...", "roles": [] },
        "status": "pending",
        "comments": null,
        "acted_at": null
      }
    ]
  }
}
```

---

### Approve Current Step

```
POST /workflow_instances/:id/approve
```

**Body:**
```json
{
  "comments": "Approved — valid request"
}
```

**Response:**
```json
{
  "message": "Step approved",
  "workflow_instance": { ... }
}
```

**Errors:**
- `422` — "Step is not pending" / "You are not assigned to this step"

---

### Reject Current Step

```
POST /workflow_instances/:id/reject
```

**Body:**
```json
{
  "comments": "Insufficient leave balance"
}
```

---

### Cancel Workflow

```
POST /workflow_instances/:id/cancel
```

**Errors:**
- `422` — "Cannot cancel a completed workflow"

---

## 3. Notifications

### List Notifications

```
GET /notifications
```

**Query Params:**
| Param | Type | Description |
|-------|------|-------------|
| unread | `"true"` | Only unread notifications |

**Response:**
```json
{
  "notifications": [
    {
      "id": "uuid",
      "title": "Action required: Leave request approval",
      "body": "You have a pending Leave request to review (Step 1).",
      "notification_type": "workflow_action",
      "reference_type": "WorkflowInstance",
      "reference_id": "uuid",
      "is_read": false,
      "read_at": null,
      "created_at": "2026-04-13T10:30:00Z"
    }
  ],
  "unread_count": 5
}
```

**Notification Types:**
| Type | When |
|------|------|
| `workflow_action` | A step is assigned to you |
| `workflow_complete` | A workflow you initiated is finished |
| `info` | General information |
| `warning` | Warnings |
| `system` | System notifications |

> **Frontend tip:** Use `reference_type` + `reference_id` to deep-link to the relevant page.

---

### Mark Notification as Read

```
PATCH /notifications/:id/mark_read
```

---

### Mark All as Read

```
POST /notifications/mark_all_read
```

---

## 4. File Attachments

### Create Attachment Record

```
POST /attachments
```

**Body:**
```json
{
  "attachment": {
    "file_name": "offer_letter.pdf",
    "file_type": "application/pdf",
    "file_size": 245000,
    "s3_key": "tenants/acme/employees/123/offer_letter.pdf",
    "entity_type": "EmployeeDocument",
    "entity_id": "uuid"
  }
}
```

**Response:**
```json
{
  "message": "File recorded",
  "attachment": {
    "id": "uuid",
    "file_name": "offer_letter.pdf",
    "file_type": "application/pdf",
    "file_size": 245000,
    "entity_type": "EmployeeDocument",
    "entity_id": "uuid",
    "uploaded_by": { "id": "uuid", "email": "...", "first_name": "...", "last_name": "...", "roles": [] },
    "created_at": "2026-04-13T10:00:00Z"
  }
}
```

> **Frontend flow:** Upload file directly to S3 (presigned URL), then call this endpoint to record metadata.

---

### Get Attachment

```
GET /attachments/:id
```

---

### Delete Attachment

```
DELETE /attachments/:id
```

**Required Permission:** `file:delete:global` or own file with `file:delete:self`

---

## 5. Audit Logs (Tenant Management)

### List Audit Logs

```
GET /manage/audit_logs
```

**Query Params:**
| Param | Type | Description |
|-------|------|-------------|
| resource_type | string | Filter by model (e.g., `User`, `Role`) |
| resource_id | string | Filter by record ID |
| user_id | string | Filter by who made the change |
| action_filter | string | Filter by action (`create`, `update`, `destroy`) |
| from | datetime | Start date |
| to | datetime | End date |
| limit | int | Default: 50 |
| offset | int | Default: 0 |

**Response:**
```json
{
  "audit_logs": [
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
  ],
  "total": 150
}
```

**Required Permission:** `audit_log:read:global`

---

### Get Audit Log Entry

```
GET /manage/audit_logs/:id
```

---

## Error Responses

All endpoints return errors in this format:

```json
{
  "error": "Error message here"
}
```

Or for validation errors:

```json
{
  "errors": {
    "name": ["can't be blank"],
    "entity_type": ["can't be blank"]
  }
}
```

**HTTP Status Codes:**
| Code | Meaning |
|------|---------|
| 200 | Success |
| 201 | Created |
| 400 | Bad request (missing params) |
| 401 | Unauthorized (invalid/missing token) |
| 403 | Forbidden (insufficient permissions) |
| 404 | Not found |
| 422 | Validation error / invalid state transition |

---

## Frontend Implementation Notes

### Approvals Inbox
Use `GET /workflow_instances?my_pending=true` to build the approvals dashboard. Each item links to the entity (leave request, expense claim, etc.) via `entity_type` + `entity_id`.

### Notification Bell
Poll `GET /notifications?unread=true` or use the `unread_count` field. Deep-link using `reference_type` + `reference_id`.

### File Upload Flow
1. Request a presigned S3 URL from backend (endpoint TBD — needs S3 integration)
2. Upload file directly to S3 from browser
3. Call `POST /attachments` with the S3 key and metadata
4. Store the returned `attachment.id` on the parent entity

### Audit Log Viewer (Admin Panel)
Build a filterable table using the query params. Show `changes_data` as a diff view (old value → new value).

### Auto-Auditing
Models that include the `Auditable` concern auto-log changes. The frontend doesn't need to do anything — just query the audit logs to see the trail.
