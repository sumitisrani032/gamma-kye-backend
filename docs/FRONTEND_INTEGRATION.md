# Frontend Integration Guide

## Setup

### Base URL Pattern

```
Development: http://{subdomain}.lvh.me:3001
Production:  https://{subdomain}.hrms.com
```

The subdomain identifies the tenant. Extract it from `window.location.hostname`:

```js
// utils/tenant.js
export function getSubdomain() {
  const host = window.location.hostname; // e.g., "acme.lvh.me"
  const baseDomain = import.meta.env.VITE_BASE_DOMAIN || "lvh.me";
  const suffix = `.${baseDomain}`;

  if (!host.endsWith(suffix)) return null;
  const subdomain = host.replace(suffix, "");
  return subdomain.includes(".") ? null : subdomain;
}

export function getApiBaseUrl() {
  const port = window.location.port ? `:${window.location.port}` : "";
  return `${window.location.protocol}//${window.location.hostname}${port}`;
}
```

---

## API Client

### Token Storage

```js
// utils/tokens.js
const ACCESS_TOKEN_KEY = "access_token";
const REFRESH_TOKEN_KEY = "refresh_token";

export const tokens = {
  getAccess: () => localStorage.getItem(ACCESS_TOKEN_KEY),
  getRefresh: () => localStorage.getItem(REFRESH_TOKEN_KEY),

  set: ({ access_token, refresh_token }) => {
    localStorage.setItem(ACCESS_TOKEN_KEY, access_token);
    localStorage.setItem(REFRESH_TOKEN_KEY, refresh_token);
  },

  clear: () => {
    localStorage.removeItem(ACCESS_TOKEN_KEY);
    localStorage.removeItem(REFRESH_TOKEN_KEY);
  },
};
```

### API Client with Auto-Refresh

```js
// utils/api.js
import { getApiBaseUrl } from "./tenant";
import { tokens } from "./tokens";

const API_BASE = getApiBaseUrl();

async function request(path, options = {}) {
  const url = `${API_BASE}${path}`;
  const headers = {
    "Content-Type": "application/json",
    ...options.headers,
  };

  const accessToken = tokens.getAccess();
  if (accessToken) {
    headers["Authorization"] = `Bearer ${accessToken}`;
  }

  let response = await fetch(url, { ...options, headers });

  // Auto-refresh on 401
  if (response.status === 401 && tokens.getRefresh()) {
    const refreshed = await refreshTokens();
    if (refreshed) {
      headers["Authorization"] = `Bearer ${tokens.getAccess()}`;
      response = await fetch(url, { ...options, headers });
    } else {
      tokens.clear();
      window.location.href = "/login";
      return;
    }
  }

  const data = await response.json();

  if (!response.ok) {
    throw { status: response.status, ...data };
  }

  return data;
}

async function refreshTokens() {
  try {
    const response = await fetch(`${API_BASE}/api/v1/auth/refresh`, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ refresh_token: tokens.getRefresh() }),
    });

    if (!response.ok) return false;

    const data = await response.json();
    tokens.set(data.tokens);
    return true;
  } catch {
    return false;
  }
}

// Convenience methods
export const api = {
  get: (path) => request(path, { method: "GET" }),
  post: (path, body) =>
    request(path, { method: "POST", body: JSON.stringify(body) }),
  put: (path, body) =>
    request(path, { method: "PUT", body: JSON.stringify(body) }),
  patch: (path, body) =>
    request(path, { method: "PATCH", body: JSON.stringify(body) }),
  delete: (path, body) =>
    request(path, {
      method: "DELETE",
      body: body ? JSON.stringify(body) : undefined,
    }),
};
```

---

## Auth API Calls

### 1. Register Tenant

Called from the main domain (no subdomain). After success, redirect user to their new subdomain.

```js
// api/auth.js
import { tokens } from "../utils/tokens";

const MAIN_DOMAIN = import.meta.env.VITE_BASE_DOMAIN || "lvh.me";
const PORT = window.location.port ? `:${window.location.port}` : "";
const PROTOCOL = window.location.protocol;

export async function registerTenant({ tenant, user }) {
  const response = await fetch(
    `${PROTOCOL}//${MAIN_DOMAIN}${PORT}/api/v1/auth/register/tenant`,
    {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ tenant, user }),
    }
  );

  const data = await response.json();
  if (!response.ok) throw { status: response.status, ...data };

  // Store tokens
  tokens.set(data.tokens);

  // Redirect to the new tenant subdomain
  const subdomain = data.tenant.subdomain;
  window.location.href = `${PROTOCOL}//${subdomain}.${MAIN_DOMAIN}${PORT}/dashboard`;

  return data;
}
```

### 2. Register User (within a tenant)

```js
import { api } from "../utils/api";
import { tokens } from "../utils/tokens";

export async function registerUser({ email, password, password_confirmation, first_name, last_name }) {
  const data = await api.post("/api/v1/auth/register/user", {
    user: { email, password, password_confirmation, first_name, last_name },
  });

  tokens.set(data.tokens);
  return data;
}
```

### 3. Login

```js
import { api } from "../utils/api";
import { tokens } from "../utils/tokens";

export async function login({ email, password }) {
  const data = await api.post("/api/v1/auth/login", { email, password });
  tokens.set(data.tokens);
  return data;
}
```

### 4. Logout

```js
import { api } from "../utils/api";
import { tokens } from "../utils/tokens";

export async function logout() {
  try {
    await api.delete("/api/v1/auth/logout", {
      refresh_token: tokens.getRefresh(),
    });
  } finally {
    tokens.clear();
    window.location.href = "/login";
  }
}
```

### 5. Get Current Tenant

```js
import { api } from "../utils/api";

export async function getCurrentTenant() {
  return api.get("/api/v1/tenant");
}
```

---

## React Examples

### Auth Context

```jsx
// contexts/AuthContext.jsx
import { createContext, useContext, useState, useEffect } from "react";
import { tokens } from "../utils/tokens";
import { getCurrentTenant } from "../api/auth";

const AuthContext = createContext(null);

export function AuthProvider({ children }) {
  const [user, setUser] = useState(null);
  const [tenant, setTenant] = useState(null);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    const init = async () => {
      const accessToken = tokens.getAccess();
      if (accessToken) {
        try {
          // Decode JWT to get user info (no verification needed client-side)
          const payload = JSON.parse(atob(accessToken.split(".")[1]));
          setUser({ id: payload.user_id, role: payload.role });

          const tenantData = await getCurrentTenant();
          setTenant(tenantData);
        } catch {
          tokens.clear();
        }
      }
      setLoading(false);
    };
    init();
  }, []);

  const value = {
    user,
    tenant,
    loading,
    isAuthenticated: !!user,
    setUser,
    setTenant,
  };

  return <AuthContext.Provider value={value}>{children}</AuthContext.Provider>;
}

export const useAuth = () => useContext(AuthContext);
```

### Login Page

```jsx
// pages/LoginPage.jsx
import { useState } from "react";
import { login } from "../api/auth";
import { useAuth } from "../contexts/AuthContext";
import { getSubdomain } from "../utils/tenant";

export default function LoginPage() {
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [error, setError] = useState("");
  const { setUser } = useAuth();
  const subdomain = getSubdomain();

  // If no subdomain, show "enter your workspace" form
  if (!subdomain) {
    return <WorkspaceFinder />;
  }

  const handleSubmit = async (e) => {
    e.preventDefault();
    setError("");
    try {
      const data = await login({ email, password });
      setUser(data.user);
      window.location.href = "/dashboard";
    } catch (err) {
      setError(err.error || "Login failed");
    }
  };

  return (
    <form onSubmit={handleSubmit}>
      <h1>Login to {subdomain}</h1>
      {error && <p style={{ color: "red" }}>{error}</p>}
      <input type="email" value={email} onChange={(e) => setEmail(e.target.value)} placeholder="Email" required />
      <input type="password" value={password} onChange={(e) => setPassword(e.target.value)} placeholder="Password" required />
      <button type="submit">Login</button>
    </form>
  );
}

function WorkspaceFinder() {
  const [subdomain, setSubdomain] = useState("");
  const baseDomain = import.meta.env.VITE_BASE_DOMAIN || "lvh.me";
  const port = window.location.port ? `:${window.location.port}` : "";

  const handleSubmit = (e) => {
    e.preventDefault();
    window.location.href = `${window.location.protocol}//${subdomain}.${baseDomain}${port}/login`;
  };

  return (
    <form onSubmit={handleSubmit}>
      <h1>Find your workspace</h1>
      <div>
        <input value={subdomain} onChange={(e) => setSubdomain(e.target.value.toLowerCase())} placeholder="your-company" required />
        <span>.{baseDomain}</span>
      </div>
      <button type="submit">Continue</button>
    </form>
  );
}
```

### Tenant Registration Page

```jsx
// pages/RegisterTenantPage.jsx
import { useState } from "react";
import { registerTenant } from "../api/auth";

export default function RegisterTenantPage() {
  const [form, setForm] = useState({
    tenantName: "",
    subdomain: "",
    plan: "starter",
    email: "",
    password: "",
    passwordConfirmation: "",
    firstName: "",
    lastName: "",
  });
  const [error, setError] = useState("");

  const handleChange = (e) =>
    setForm({ ...form, [e.target.name]: e.target.value });

  const handleSubmit = async (e) => {
    e.preventDefault();
    setError("");
    try {
      await registerTenant({
        tenant: {
          name: form.tenantName,
          subdomain: form.subdomain.toLowerCase(),
          plan: form.plan,
        },
        user: {
          email: form.email,
          password: form.password,
          password_confirmation: form.passwordConfirmation,
          first_name: form.firstName,
          last_name: form.lastName,
        },
      });
      // registerTenant() handles redirect to subdomain
    } catch (err) {
      setError(JSON.stringify(err.errors || err.error || "Registration failed"));
    }
  };

  return (
    <form onSubmit={handleSubmit}>
      <h1>Create your workspace</h1>
      {error && <p style={{ color: "red" }}>{error}</p>}

      <h2>Company</h2>
      <input name="tenantName" value={form.tenantName} onChange={handleChange} placeholder="Company Name" required />
      <input name="subdomain" value={form.subdomain} onChange={handleChange} placeholder="subdomain" required />
      <select name="plan" value={form.plan} onChange={handleChange}>
        <option value="starter">Starter</option>
        <option value="professional">Professional</option>
        <option value="enterprise">Enterprise</option>
      </select>

      <h2>Admin Account</h2>
      <input name="firstName" value={form.firstName} onChange={handleChange} placeholder="First Name" required />
      <input name="lastName" value={form.lastName} onChange={handleChange} placeholder="Last Name" required />
      <input name="email" type="email" value={form.email} onChange={handleChange} placeholder="Email" required />
      <input name="password" type="password" value={form.password} onChange={handleChange} placeholder="Password" required />
      <input name="passwordConfirmation" type="password" value={form.passwordConfirmation} onChange={handleChange} placeholder="Confirm Password" required />

      <button type="submit">Create Workspace</button>
    </form>
  );
}
```

### Protected Route

```jsx
// components/ProtectedRoute.jsx
import { Navigate } from "react-router-dom";
import { useAuth } from "../contexts/AuthContext";

export default function ProtectedRoute({ children }) {
  const { isAuthenticated, loading } = useAuth();

  if (loading) return <div>Loading...</div>;
  if (!isAuthenticated) return <Navigate to="/login" />;

  return children;
}
```

---

## Frontend Routing Strategy

```
lvh.me:5173                    -> Landing page / Register tenant
lvh.me:5173/register           -> Tenant registration form
acme.lvh.me:5173/login         -> Login page (tenant resolved from subdomain)
acme.lvh.me:5173/register      -> User registration (within tenant)
acme.lvh.me:5173/dashboard     -> Protected dashboard
```

### Vite Config for Subdomain Development

```js
// vite.config.js
export default {
  server: {
    host: "0.0.0.0",
    port: 5173,
    // Allow all lvh.me subdomains
    allowedHosts: [".lvh.me"],
  },
};
```

### Environment Variables

```env
# .env.development
VITE_BASE_DOMAIN=lvh.me
VITE_API_PORT=3001
```

---

## Testing with cURL

```bash
# 1. Register tenant (no subdomain)
curl -X POST http://lvh.me:3001/api/v1/auth/register/tenant \
  -H "Content-Type: application/json" \
  -d '{
    "tenant": {"name": "Test Co", "subdomain": "test", "plan": "starter"},
    "user": {"email": "admin@test.com", "password": "password123", "password_confirmation": "password123", "first_name": "Admin", "last_name": "User"}
  }'

# 2. Login
curl -X POST http://test.lvh.me:3001/api/v1/auth/login \
  -H "Content-Type: application/json" \
  -d '{"email": "admin@test.com", "password": "password123"}'

# 3. Use access token
curl http://test.lvh.me:3001/api/v1/tenant \
  -H "Authorization: Bearer <paste_access_token>"

# 4. Refresh
curl -X POST http://test.lvh.me:3001/api/v1/auth/refresh \
  -H "Content-Type: application/json" \
  -d '{"refresh_token": "<paste_refresh_token>"}'

# 5. Logout
curl -X DELETE http://test.lvh.me:3001/api/v1/auth/logout \
  -H "Authorization: Bearer <paste_access_token>" \
  -H "Content-Type: application/json" \
  -d '{"refresh_token": "<paste_refresh_token>"}'
```

---

## Error Handling Map

| API Error | HTTP Status | Frontend Action |
|-----------|-------------|-----------------|
| `Tenant not found` | 404 | Redirect to workspace finder |
| `Tenant account is suspended` | 403 | Show "account suspended" page |
| `Authorization token required` | 401 | Attempt refresh, else redirect to login |
| `Invalid or expired token` | 401 | Attempt refresh, else redirect to login |
| `Token tenant mismatch` | 403 | Clear tokens, redirect to login |
| `Invalid email or password` | 401 | Show error on login form |
| `Account is inactive` | 403 | Show "account deactivated" message |
| Validation errors (422) | 422 | Show field-level errors on form |
