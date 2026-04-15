# Frontend RBAC Integration Guide

## What changed on the backend

A full RBAC (Role-Based Access Control) system has been added. Every user now has roles and granular permissions instead of just a single role string.

**New endpoint:**

```
GET /api/v1/auth/me
Authorization: Bearer <access_token>
```

**Response for Tenant Admin (40 permissions):**

```json
{
  "user": {
    "id": "uuid",
    "email": "admin@acme.com",
    "first_name": "Admin",
    "last_name": "User",
    "role": "super_admin",
    "roles": ["Tenant Admin"],
    "permissions": [
      { "resource": "employee", "action": "create", "scope": "global" },
      { "resource": "employee", "action": "read", "scope": "global" },
      { "resource": "leave_request", "action": "approve", "scope": "global" },
      { "resource": "payroll", "action": "process", "scope": "global" },
      ...
    ]
  },
  "tenant": {
    "id": "uuid",
    "name": "Acme Corporation",
    "subdomain": "acme",
    "status": "active",
    "plan": "enterprise"
  }
}
```

**Response for Employee (8 permissions, all self-scope):**

```json
{
  "user": {
    "id": "uuid",
    "email": "emp@acme.com",
    "role": "employee",
    "roles": ["Employee"],
    "permissions": [
      { "resource": "employee", "action": "read", "scope": "self" },
      { "resource": "employee", "action": "update", "scope": "self" },
      { "resource": "leave_request", "action": "create", "scope": "self" },
      { "resource": "leave_request", "action": "read", "scope": "self" },
      { "resource": "attendance", "action": "read", "scope": "self" },
      { "resource": "payroll", "action": "read", "scope": "self" },
      { "resource": "user", "action": "read", "scope": "self" },
      { "resource": "user", "action": "update", "scope": "self" }
    ]
  },
  "tenant": { ... }
}
```

---

## Permission model

Every permission has three dimensions:

- **resource** — what module (employee, leave_request, attendance, payroll, report, role, user, tenant_settings)
- **action** — what operation (create, read, update, delete, approve, process, export, assign)
- **scope** — how wide (global > department > team > self)

Scope hierarchy: `global` includes `department`, which includes `team`, which includes `self`. If a user has `employee:read:global`, they can read all employees. If they have `employee:read:self`, they can only read their own record.

---

## Default roles created per tenant

- **Tenant Admin** — 40 permissions, all resources, all scopes (everything)
- **HR Director** — 16 permissions, global scope on HR modules
- **HR Manager** — 15 permissions, department scope on HR modules
- **Department Manager** — 11 permissions, team/department scope
- **Employee** — 8 permissions, self scope only

---

## What to implement on frontend

### Step 1: Create permission utility

Create a file that stores and checks permissions. This is the core of frontend RBAC.

```js
// utils/permissions.js

let _permissions = [];

export function setPermissions(permissions) {
  _permissions = permissions;
}

export function getPermissions() {
  return _permissions;
}

export function clearPermissions() {
  _permissions = [];
}

// Check if user has permission for a resource+action
// can("employee", "create")  → true/false
// can("payroll", "process")  → true/false
export function can(resource, action) {
  return _permissions.some(
    (p) => p.resource === resource && p.action === action
  );
}

// Check if user has permission with at least the required scope
// canWithScope("employee", "read", "department") → true if user has global or department scope
export function canWithScope(resource, action, requiredScope) {
  const hierarchy = ["global", "department", "team", "self"];
  const requiredIndex = hierarchy.indexOf(requiredScope);

  return _permissions.some((p) => {
    if (p.resource !== resource || p.action !== action) return false;
    const grantedIndex = hierarchy.indexOf(p.scope);
    return grantedIndex <= requiredIndex;
  });
}

// Get the highest scope the user has for a resource+action
// getScope("employee", "read") → "global" | "department" | "team" | "self" | null
export function getScope(resource, action) {
  const hierarchy = ["global", "department", "team", "self"];
  const matching = _permissions
    .filter((p) => p.resource === resource && p.action === action)
    .map((p) => p.scope);

  return hierarchy.find((s) => matching.includes(s)) || null;
}

// Check if user has any permission for a resource (any action)
// Useful for showing/hiding entire nav sections
// canAccessModule("payroll") → true/false
export function canAccessModule(resource) {
  return _permissions.some((p) => p.resource === resource);
}
```

### Step 2: Fetch permissions after login

Update your auth flow to call `/me` after login and store permissions.

```js
// api/auth.js
import { api } from "../utils/api";
import { tokens } from "../utils/tokens";
import { setPermissions, clearPermissions } from "../utils/permissions";

export async function login({ email, password }) {
  const data = await api.post("/api/v1/auth/login", { email, password });
  tokens.set(data.tokens);

  // Fetch full user profile with permissions
  const profile = await api.get("/api/v1/auth/me");
  setPermissions(profile.user.permissions);

  return { ...data, profile };
}

export async function initSession() {
  // Call on app load if tokens exist in localStorage
  if (!tokens.getAccess()) return null;

  try {
    const profile = await api.get("/api/v1/auth/me");
    setPermissions(profile.user.permissions);
    return profile;
  } catch {
    tokens.clear();
    clearPermissions();
    return null;
  }
}

export async function logout() {
  try {
    await api.delete("/api/v1/auth/logout", {
      refresh_token: tokens.getRefresh(),
    });
  } finally {
    tokens.clear();
    clearPermissions();
    window.location.href = "/login";
  }
}
```

### Step 3: Update AuthContext

```jsx
// contexts/AuthContext.jsx
import { createContext, useContext, useState, useEffect } from "react";
import { initSession } from "../api/auth";
import { can, canAccessModule, getScope } from "../utils/permissions";

const AuthContext = createContext(null);

export function AuthProvider({ children }) {
  const [user, setUser] = useState(null);
  const [tenant, setTenant] = useState(null);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    initSession().then((profile) => {
      if (profile) {
        setUser(profile.user);
        setTenant(profile.tenant);
      }
      setLoading(false);
    });
  }, []);

  const value = {
    user,
    tenant,
    loading,
    isAuthenticated: !!user,
    setUser,
    setTenant,
    // Permission helpers available via context
    can,
    canAccessModule,
    getScope,
  };

  return <AuthContext.Provider value={value}>{children}</AuthContext.Provider>;
}

export const useAuth = () => useContext(AuthContext);
```

### Step 4: Use permissions in components

**Sidebar navigation — show only accessible modules:**

```jsx
import { useAuth } from "../contexts/AuthContext";

function Sidebar() {
  const { canAccessModule } = useAuth();

  const navItems = [
    { label: "Dashboard", path: "/dashboard", show: true },
    { label: "Employees", path: "/employees", show: canAccessModule("employee") },
    { label: "Leaves", path: "/leaves", show: canAccessModule("leave_request") },
    { label: "Attendance", path: "/attendance", show: canAccessModule("attendance") },
    { label: "Payroll", path: "/payroll", show: canAccessModule("payroll") },
    { label: "Reports", path: "/reports", show: canAccessModule("report") },
    { label: "Roles", path: "/settings/roles", show: canAccessModule("role") },
    { label: "Settings", path: "/settings", show: canAccessModule("tenant_settings") },
  ].filter((item) => item.show);

  return (
    <nav>
      {navItems.map((item) => (
        <a key={item.path} href={item.path}>{item.label}</a>
      ))}
    </nav>
  );
}
```

**Action buttons — show only if user has permission:**

```jsx
import { useAuth } from "../contexts/AuthContext";

function EmployeeList() {
  const { can } = useAuth();

  return (
    <div>
      <h1>Employees</h1>

      {can("employee", "create") && (
        <button>Add Employee</button>
      )}

      {/* Table rows */}
      {employees.map((emp) => (
        <tr key={emp.id}>
          <td>{emp.name}</td>
          <td>
            {can("employee", "update") && <button>Edit</button>}
            {can("employee", "delete") && <button>Delete</button>}
          </td>
        </tr>
      ))}
    </div>
  );
}
```

**Leave approval — only for managers:**

```jsx
function LeaveRequestCard({ request }) {
  const { can } = useAuth();

  return (
    <div>
      <p>{request.employee_name} — {request.leave_type}</p>
      <p>{request.start_date} to {request.end_date}</p>

      {can("leave_request", "approve") && (
        <div>
          <button onClick={() => approve(request.id)}>Approve</button>
          <button onClick={() => reject(request.id)}>Reject</button>
        </div>
      )}
    </div>
  );
}
```

**Scope-aware data fetching:**

```jsx
function EmployeePage() {
  const { getScope } = useAuth();
  const scope = getScope("employee", "read");

  // scope tells the frontend what data to expect:
  // "global"     → user sees all employees
  // "department" → user sees only their department's employees
  // "team"       → user sees only their direct reports
  // "self"       → user sees only their own record
  // null         → user has no access (shouldn't reach this page)

  useEffect(() => {
    // The backend handles scope filtering automatically.
    // Frontend just calls the same endpoint — backend returns scoped data.
    fetchEmployees();
  }, []);
}
```

### Step 5: Reusable permission gate component

```jsx
// components/Can.jsx
import { can as checkPermission } from "../utils/permissions";

// Usage: <Can resource="employee" action="create"><button>Add</button></Can>
export function Can({ resource, action, children, fallback = null }) {
  return checkPermission(resource, action) ? children : fallback;
}
```

```jsx
// Usage in any component
import { Can } from "../components/Can";

<Can resource="employee" action="create">
  <button>Add Employee</button>
</Can>

<Can resource="payroll" action="process" fallback={<span>View Only</span>}>
  <button>Process Payroll</button>
</Can>
```

---

## Updated auth flow

```
1. Login
   POST /api/v1/auth/login → get tokens

2. Fetch profile + permissions
   GET /api/v1/auth/me → get user, roles, permissions, tenant

3. Store permissions in memory
   setPermissions(profile.user.permissions)

4. Render UI based on permissions
   can("employee", "create") → show/hide Add button
   canAccessModule("payroll") → show/hide nav item

5. On page refresh
   initSession() → re-fetch /me → restore permissions

6. On logout
   clearPermissions() → clear tokens → redirect
```

---

## Permission reference for frontend

Here are all the permission checks you'll use as modules are built:

**Employees:**
- `can("employee", "create")` — Show "Add Employee" button
- `can("employee", "read")` — Show employees list/page
- `can("employee", "update")` — Show "Edit" button
- `can("employee", "delete")` — Show "Delete" button

**Leave Requests:**
- `can("leave_request", "create")` — Show "Apply for Leave" button
- `can("leave_request", "read")` — Show leaves list
- `can("leave_request", "approve")` — Show "Approve/Reject" buttons

**Attendance:**
- `can("attendance", "read")` — Show attendance page
- `can("attendance", "update")` — Show "Edit Attendance" option

**Payroll:**
- `can("payroll", "read")` — Show payroll/payslip page
- `can("payroll", "process")` — Show "Process Payroll" button

**Reports:**
- `can("report", "read")` — Show reports page
- `can("report", "export")` — Show "Export" button

**Roles & Settings:**
- `can("role", "read")` — Show roles management page
- `can("role", "create")` — Show "Create Role" button
- `can("role", "assign")` — Show "Assign Role" option on user profile
- `can("tenant_settings", "read")` — Show settings page
- `can("tenant_settings", "update")` — Show "Save Settings" button

**Users:**
- `can("user", "create")` — Show "Invite User" button
- `can("user", "read")` — Show users list
- `can("user", "update")` — Show "Edit User" option
- `can("user", "delete")` — Show "Deactivate User" option

---

## Important notes

- The backend enforces permissions on every API call. Even if the frontend shows a button, the backend will return `403 Forbidden` if the user lacks the permission. Frontend permission checks are purely for UX — they don't replace backend security.

- Permissions are cached in Redis for 5 minutes on the backend. If a user's role changes, it takes up to 5 minutes to take effect. The frontend can call `GET /api/v1/auth/me` again to refresh.

- The `scope` field is for future use when modules are built. Right now the backend has the scope hierarchy logic ready. When an employee module is built, the backend will use the scope to filter records automatically — the frontend just calls the same endpoint.
