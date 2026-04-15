You are working on a multi-tenant HRMS SaaS frontend (React/Next.js). The backend team has completed role, permission, and user management APIs. I need you to integrate these into the frontend settings/admin panel.

## Context

- This is a Keka/Darwinbox competitor called Gamma Kye
- Multi-tenant: each tenant has a subdomain (e.g., acme.lvh.me in dev)
- Auth: JWT access tokens (15 min) + refresh tokens (7 days), sent as `Authorization: Bearer <token>`
- Base API URL: `/api/v1`
- `/manage/*` endpoints are tenant-scoped config (Tenant Admin / HR only)
- The user's permissions come from `GET /auth/me` as `permissions: [{resource, action, scope}, ...]`

## System Roles (pre-created per tenant)

| Role | Who | Access Level |
|------|-----|-------------|
| Tenant Admin | Org owner/admin | Full access to everything |
| HR Director | Senior HR | Global HR access + workflow + audit logs |
| HR Manager | HR operations | Department-level HR access |
| Department Manager | Team lead | Team/department scope |
| Employee | Normal user | Self-service only |

System roles CANNOT be edited or deleted. Custom roles CAN be created, edited, deleted.

## Permission Model

Permissions follow a `resource:action:scope` pattern.

Scopes hierarchy: `global > department > team > self`
- global — access all records in the tenant
- department — access records in user's department
- team — access records of user's direct reports
- self — access own record only

51 permissions across these resources: tenant_settings, role, user, employee, leave_request, attendance, payroll, report, workflow, notification, file, audit_log

## New Backend APIs

### 1. Role Management

**List Roles**
```
GET /manage/roles
```
Response:
```json
{
  "roles": [
    {
      "id": "uuid",
      "name": "Tenant Admin",
      "description": "Full access to all modules within the tenant",
      "is_system_role": true,
      "users_count": 1,
      "permissions_count": 51,
      "created_at": "2026-04-13T10:00:00Z"
    },
    {
      "id": "uuid",
      "name": "Custom Role",
      "description": "A custom role",
      "is_system_role": false,
      "users_count": 3,
      "permissions_count": 12,
      "created_at": "2026-04-13T12:00:00Z"
    }
  ]
}
```
Required permission: `role:read:global`

---

**Get Role Detail (with permissions)**
```
GET /manage/roles/:id
```
Response:
```json
{
  "role": {
    "id": "uuid",
    "name": "HR Manager",
    "description": "Manages HR operations for assigned departments",
    "is_system_role": true,
    "users_count": 2,
    "permissions_count": 15,
    "created_at": "2026-04-13T10:00:00Z",
    "permissions": [
      {
        "id": "uuid",
        "resource": "employee",
        "action": "read",
        "scope": "global",
        "key": "employee:read:global",
        "description": "View all employees"
      }
    ]
  }
}
```

---

**Create Custom Role**
```
POST /manage/roles
```
Body:
```json
{
  "role": {
    "name": "Recruitment Lead",
    "description": "Manages hiring for specific departments"
  },
  "permission_ids": ["uuid1", "uuid2", "uuid3"]
}
```
Required permission: `role:create:global`

---

**Update Role**
```
PUT /manage/roles/:id
```
Body:
```json
{
  "role": {
    "name": "Updated Name",
    "description": "Updated description"
  }
}
```
- Returns `403` if trying to update a system role
- Required permission: `role:update:global`

---

**Delete Role**
```
DELETE /manage/roles/:id
```
- Returns `403` if system role
- Returns `422` if role is still assigned to users
- Required permission: `role:delete:global`

---

**Assign Permissions to Role (bulk sync)**
```
PUT /manage/roles/:id/permissions
```
Body:
```json
{
  "permission_ids": ["uuid1", "uuid2", "uuid3"]
}
```
This replaces all existing permissions with the provided set. Omitted permissions are removed.
- Returns `403` if system role
- Required permission: `role:update:global`

---

### 2. Permission List

**List All Permissions**
```
GET /manage/permissions
```
Query params:
| Param | Type | Description |
|-------|------|-------------|
| grouped | `"true"` | Group permissions by resource |
| resource | string | Filter by resource (e.g., `employee`) |

**Flat response:**
```json
{
  "permissions": [
    {
      "id": "uuid",
      "resource": "employee",
      "action": "create",
      "scope": "global",
      "key": "employee:create:global",
      "description": "Create employees"
    }
  ]
}
```

**Grouped response** (`?grouped=true`):
```json
{
  "permissions": {
    "employee": [
      { "id": "uuid", "resource": "employee", "action": "create", "scope": "global", "key": "employee:create:global", "description": "Create employees" },
      { "id": "uuid", "resource": "employee", "action": "read", "scope": "global", "key": "employee:read:global", "description": "View all employees" }
    ],
    "leave_request": [
      { "id": "uuid", "resource": "leave_request", "action": "create", "scope": "self", "key": "leave_request:create:self", "description": "Apply for leave" }
    ]
  }
}
```
Required permission: `role:read:global`

---

### 3. User Management

**List Users**
```
GET /manage/users
```
Query params:
| Param | Type | Description |
|-------|------|-------------|
| status | string | Filter: `active`, `inactive`, `locked` |

Response:
```json
{
  "users": [
    {
      "id": "uuid",
      "email": "john@acme.com",
      "first_name": "John",
      "last_name": "Doe",
      "status": "active",
      "roles": [
        { "id": "uuid", "name": "Employee", "is_system_role": true },
        { "id": "uuid", "name": "Department Manager", "is_system_role": true }
      ],
      "last_login_at": "2026-04-13T09:00:00Z",
      "created_at": "2026-04-01T10:00:00Z"
    }
  ]
}
```
Required permission: `user:read:global` or `user:read:department`

---

**Get User Detail**
```
GET /manage/users/:id
```
Response includes the user's effective permissions:
```json
{
  "user": { ... },
  "permissions": [
    { "resource": "employee", "action": "read", "scope": "global" }
  ]
}
```

---

**Update User**
```
PUT /manage/users/:id
```
Body:
```json
{
  "user": {
    "first_name": "John",
    "last_name": "Doe",
    "status": "inactive"
  }
}
```
- Cannot deactivate your own account (returns `403`)
- Required permission: `user:update:global`

---

**Assign Role to User**
```
POST /manage/users/:id/assign_role
```
Body:
```json
{
  "role_id": "uuid"
}
```
Required permission: `role:assign:global`

---

**Remove Role from User**
```
DELETE /manage/users/:id/remove_role
```
Body/Params:
```json
{
  "role_id": "uuid"
}
```
- Cannot remove the last Tenant Admin (returns `403`)
- Required permission: `role:assign:global`

---

## What to Build

### Settings > Roles & Permissions Page

Only show if user has `role:read:global` permission.

1. **Roles List View**
   - Table/cards showing all roles with name, description, users_count, permissions_count
   - Badge for system roles (non-editable)
   - "Create Role" button
   - Click role → detail view

2. **Role Detail / Edit View**
   - Role name and description (editable for custom roles, read-only for system roles)
   - Permissions checklist grouped by resource (use `GET /manage/permissions?grouped=true`)
   - Each resource is a collapsible section showing its action+scope combinations as checkboxes
   - "Save Permissions" button calls `PUT /manage/roles/:id/permissions` with selected permission IDs
   - Show which users have this role

3. **Create Role Modal/Page**
   - Name, description inputs
   - Permission selector (same grouped checklist)
   - On save → `POST /manage/roles` with `permission_ids`

4. **Delete Role**
   - Confirm dialog
   - Show error if role has users assigned

### Settings > User Management Page

Only show if user has `user:read:global` or `user:read:department` permission.

1. **Users List View**
   - Table: name, email, status (badge), roles (chips/tags), last login
   - Filter by status dropdown
   - Click user → detail view

2. **User Detail View**
   - User info (name, email, status)
   - Status toggle (active/inactive/locked) — calls `PUT /manage/users/:id`
   - Roles section: current roles as removable chips
   - "Add Role" dropdown to assign new roles → calls `POST /manage/users/:id/assign_role`
   - Remove role → calls `DELETE /manage/users/:id/remove_role`
   - Show effective permissions (read-only, computed from all roles)

### Permission Checklist Component (Reusable)

Build this as a reusable component — it will be used in:
- Role creation
- Role permission editing
- User detail view (read-only mode)

Structure:
```
[ ] Employee
    [x] create — global
    [x] read — global
    [x] read — department
    [ ] read — team
    [x] read — self
    [x] update — global
    [ ] delete — global

[ ] Leave Request
    [x] create — self
    [x] read — global
    ...
```

Props:
- `permissions` — all available permissions (from API)
- `selectedIds` — currently selected permission IDs
- `onChange(ids)` — callback when selection changes
- `readOnly` — disable checkboxes (for viewing effective permissions)

## Error Handling

```json
{ "error": "Cannot delete a system role" }                    // 403
{ "error": "Cannot delete a role that is assigned to users" } // 422
{ "error": "Cannot deactivate your own account" }             // 403
{ "error": "Cannot remove the last Tenant Admin role" }       // 403
```

## UI/UX Notes

- System roles should be visually distinct (badge, different background) and not show edit/delete actions
- When assigning permissions, highlight which permissions are "dangerous" (global scope on sensitive resources)
- After role permission changes, the affected users' permissions update on their next API call (Redis cache invalidated server-side)
- The permission grouped view makes it easy to do "select all employee permissions" type operations

## Tech Preferences

- Use your existing API client/axios setup with the auth interceptor
- Follow existing component patterns in the codebase
- Use existing UI library/design system already in the project
- Add proper loading states and error handling
