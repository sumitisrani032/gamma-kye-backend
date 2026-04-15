# Phase 0 Completion — Workflows, Files, Notifications, Audit Logs

**Date:** April 2026
**Branch:** `feature/phase0-workflows-files-audit-notifications`

---

## Overview

This completes the remaining Phase 0 foundation tables:

| Component | Tables | Purpose |
|-----------|--------|---------|
| Workflow Engine | `workflow_definitions`, `workflow_steps`, `workflow_instances`, `workflow_step_instances` | Generic, configurable approval engine |
| File Management | `attachments` | S3-backed file metadata (polymorphic) |
| Notifications | `notifications` | In-app notification queue |
| Audit Logging | `audit_logs` | Immutable change trail with IP/user-agent |

**Total: 7 new tables, 7 models, 3 services, 6 controllers, 5 serializers, 1 model concern**

---

## Database Schema

### workflow_definitions
| Column | Type | Notes |
|--------|------|-------|
| id | UUID | PK |
| tenant_id | UUID | FK → tenants, RLS enabled |
| name | VARCHAR(255) | e.g., "Leave Approval" |
| entity_type | VARCHAR(100) | e.g., "leave_request", "expense_claim" |
| is_active | BOOLEAN | Default: true |

### workflow_steps
| Column | Type | Notes |
|--------|------|-------|
| id | UUID | PK |
| workflow_definition_id | UUID | FK → workflow_definitions |
| step_order | INT | Unique per definition |
| approver_type | VARCHAR(50) | `specific_user`, `role:RoleName`, `reporting_manager`, `department_head` |
| approver_value | VARCHAR(255) | User ID for specific_user |
| action_on_reject | VARCHAR(20) | `terminate`, `send_back`, `skip` |
| auto_escalation_hours | INT | Nullable — auto-escalate after N hours |

### workflow_instances
| Column | Type | Notes |
|--------|------|-------|
| id | UUID | PK |
| workflow_definition_id | UUID | FK → workflow_definitions |
| tenant_id | UUID | FK → tenants, RLS enabled |
| entity_type | VARCHAR(100) | Polymorphic entity type |
| entity_id | UUID | Polymorphic entity ID |
| initiated_by | UUID | FK → users |
| current_step_order | INT | Tracks current position |
| status | VARCHAR(20) | `pending`, `in_progress`, `approved`, `rejected`, `cancelled` |
| completed_at | TIMESTAMP | Set when workflow finishes |

### workflow_step_instances
| Column | Type | Notes |
|--------|------|-------|
| id | UUID | PK |
| workflow_instance_id | UUID | FK → workflow_instances |
| workflow_step_id | UUID | FK → workflow_steps |
| assigned_to | UUID | FK → users |
| status | VARCHAR(20) | `pending`, `approved`, `rejected`, `skipped`, `escalated` |
| comments | TEXT | Approver's comment |
| acted_at | TIMESTAMP | When action was taken |

### attachments
| Column | Type | Notes |
|--------|------|-------|
| id | UUID | PK |
| tenant_id | UUID | FK → tenants, RLS enabled |
| uploaded_by | UUID | FK → users |
| file_name | VARCHAR(255) | Original file name |
| file_type | VARCHAR(50) | MIME type |
| file_size | BIGINT | Bytes |
| s3_key | TEXT | S3 object key |
| entity_type | VARCHAR(100) | Polymorphic |
| entity_id | UUID | Polymorphic |

> **Note:** Doc schema uses table name `files`. We use `attachments` to avoid Ruby `File` class conflict.

### notifications
| Column | Type | Notes |
|--------|------|-------|
| id | UUID | PK |
| tenant_id | UUID | FK → tenants, RLS enabled |
| user_id | UUID | FK → users |
| title | VARCHAR(255) | Notification title |
| body | TEXT | Notification body |
| notification_type | VARCHAR(50) | `workflow_action`, `workflow_complete`, `info`, `warning`, `system` |
| reference_type | VARCHAR(100) | Polymorphic |
| reference_id | UUID | Polymorphic |
| is_read | BOOLEAN | Default: false |
| read_at | TIMESTAMP | When marked read |

> **Note:** Doc schema uses `type` column. We use `notification_type` to avoid Rails STI conflict.

### audit_logs
| Column | Type | Notes |
|--------|------|-------|
| id | UUID | PK |
| tenant_id | UUID | FK → tenants, RLS enabled |
| user_id | UUID | FK → users (nullable for system actions) |
| action | VARCHAR(50) | `create`, `update`, `destroy`, custom actions |
| resource_type | VARCHAR(100) | Model class name |
| resource_id | UUID | Record ID |
| changes_data | JSONB | Diff of old → new values |
| ip_address | INET | Request IP |
| user_agent | TEXT | Browser/client info |
| created_at | TIMESTAMP | Immutable — no updated_at |

> **Note:** Doc schema uses `changes` column. We use `changes_data` to avoid ActiveRecord `changes` method conflict.

---

## Architecture

### Workflow Engine

The workflow engine is generic and entity-agnostic. Any module can plug into it:

```
WorkflowDefinition (template)
  └── WorkflowSteps (ordered approval chain)

WorkflowInstance (runtime — tied to an entity like leave_request #456)
  └── WorkflowStepInstances (runtime step states)
```

**Approver Resolution:**
- `specific_user` — fixed user ID
- `role:RoleName` — first user with that role in the tenant
- `reporting_manager` — resolved from employee hierarchy (Phase 1)
- `department_head` — resolved from department (Phase 1)

**Rejection Actions:**
- `terminate` — workflow ends as rejected
- `send_back` — goes back to previous step
- `skip` — skips current step, advances forward

### Auditable Concern

Include `Auditable` in any model to auto-log create/update/destroy:

```ruby
class Employee < ApplicationRecord
  include Auditable
  # ...
end
```

Logs capture: user, IP, user-agent, and JSON diff of changes.

### Notification Service

Programmatic notifications — call from any service:

```ruby
NotificationService.notify(
  user: approver,
  title: "Leave request pending",
  type: "workflow_action",
  reference_type: "WorkflowInstance",
  reference_id: instance.id
)
```

---

## New RBAC Permissions

| Resource | Actions | Roles with Access |
|----------|---------|-------------------|
| workflow | create, read, update, delete | Tenant Admin, HR Director |
| notification | read (self) | All roles |
| file | create (self), read (global/self), delete (global/self) | Varies by role |
| audit_log | read (global) | Tenant Admin, HR Director |

---

## File Structure

```
app/
  models/
    workflow_definition.rb
    workflow_step.rb
    workflow_instance.rb
    workflow_step_instance.rb
    attachment.rb
    notification.rb
    audit_log.rb
    concerns/
      auditable.rb
  
  services/
    workflow_service.rb
    notification_service.rb
    audit_log_service.rb
  
  serializers/
    workflow_definition_serializer.rb
    workflow_instance_serializer.rb
    notification_serializer.rb
    attachment_serializer.rb
    audit_log_serializer.rb
  
  controllers/
    api/v1/
      workflow_instances_controller.rb
      notifications_controller.rb
      attachments_controller.rb
      manage/
        workflow_definitions_controller.rb
        workflow_steps_controller.rb
        audit_logs_controller.rb

db/migrate/
  20260413070001_create_workflow_definitions.rb
  20260413070002_create_workflow_steps.rb
  20260413070003_create_workflow_instances.rb
  20260413070004_create_workflow_step_instances.rb
  20260413070005_create_attachments.rb
  20260413070006_create_notifications.rb
  20260413070007_create_audit_logs.rb
```
