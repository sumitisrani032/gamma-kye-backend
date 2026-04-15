# API Documentation

Base URL: `http://{subdomain}.lvh.me:3001` (development)

## Authentication

All endpoints except tenant registration require a tenant subdomain in the URL. Protected endpoints require a JWT access token in the `Authorization` header.

```
Authorization: Bearer <access_token>
```

### Token Lifecycle

- **Access token**: expires in 15 minutes, used for API requests
- **Refresh token**: expires in 7 days, used to obtain new access tokens
- Refresh tokens are rotated on use (old revoked, new issued)

---

## Endpoints

### 1. Register Tenant

Creates a new tenant and its first super_admin user. This is the only endpoint that does NOT require a subdomain.

```
POST /api/v1/auth/register/tenant
```

**URL**: `http://lvh.me:3001/api/v1/auth/register/tenant`

**Auth required**: No

**Request body**:

```json
{
  "tenant": {
    "name": "Acme Corporation",
    "subdomain": "acme",
    "domain": "acme.hrms.com",
    "plan": "enterprise"
  },
  "user": {
    "email": "admin@acme.com",
    "password": "securepassword",
    "password_confirmation": "securepassword",
    "first_name": "John",
    "last_name": "Doe"
  }
}
```

| Field | Type | Required | Notes |
|-------|------|----------|-------|
| tenant.name | string | yes | max 255 chars |
| tenant.subdomain | string | yes | lowercase, alphanumeric, hyphens, unique |
| tenant.domain | string | no | custom domain |
| tenant.plan | string | no | `starter` (default), `professional`, `enterprise` |
| user.email | string | yes | valid email |
| user.password | string | yes | min 8 chars |
| user.password_confirmation | string | yes | must match password |
| user.first_name | string | yes | max 100 chars |
| user.last_name | string | yes | max 100 chars |

**Success response** `201 Created`:

```json
{
  "message": "Tenant registered successfully",
  "tenant": {
    "id": "uuid",
    "name": "Acme Corporation",
    "subdomain": "acme",
    "status": "trial",
    "plan": "enterprise"
  },
  "user": {
    "id": "uuid",
    "email": "admin@acme.com",
    "first_name": "John",
    "last_name": "Doe",
    "role": "super_admin"
  },
  "tokens": {
    "access_token": "eyJhbGci...",
    "refresh_token": "a1b2c3d4...",
    "expires_in": 900
  }
}
```

**Error response** `422 Unprocessable Entity`:

```json
{
  "errors": {
    "subdomain": ["has already been taken"]
  }
}
```

---

### 2. Register User

Creates a new user within the current tenant. Requires tenant subdomain in URL.

```
POST /api/v1/auth/register/user
```

**URL**: `http://{subdomain}.lvh.me:3001/api/v1/auth/register/user`

**Auth required**: No (tenant context required via subdomain)

**Request body**:

```json
{
  "user": {
    "email": "jane@acme.com",
    "password": "securepassword",
    "password_confirmation": "securepassword",
    "first_name": "Jane",
    "last_name": "Smith"
  }
}
```

**Success response** `201 Created`:

```json
{
  "message": "User registered successfully",
  "user": {
    "id": "uuid",
    "email": "jane@acme.com",
    "first_name": "Jane",
    "last_name": "Smith",
    "role": "employee"
  },
  "tokens": {
    "access_token": "eyJhbGci...",
    "refresh_token": "a1b2c3d4...",
    "expires_in": 900
  }
}
```

---

### 3. Login

Authenticates a user and returns JWT tokens.

```
POST /api/v1/auth/login
```

**URL**: `http://{subdomain}.lvh.me:3001/api/v1/auth/login`

**Auth required**: No (tenant context required via subdomain)

**Request body**:

```json
{
  "email": "admin@acme.com",
  "password": "securepassword"
}
```

**Success response** `200 OK`:

```json
{
  "message": "Login successful",
  "user": {
    "id": "uuid",
    "email": "admin@acme.com",
    "first_name": "John",
    "last_name": "Doe",
    "role": "super_admin"
  },
  "tokens": {
    "access_token": "eyJhbGci...",
    "refresh_token": "a1b2c3d4...",
    "expires_in": 900
  }
}
```

**Error responses**:

| Status | Body | When |
|--------|------|------|
| 401 | `{"error": "Invalid email or password"}` | Wrong credentials |
| 403 | `{"error": "Account is inactive"}` | User is inactive/locked |

---

### 4. Refresh Token

Exchanges a valid refresh token for a new access token and refresh token pair. The old refresh token is revoked (rotation).

```
POST /api/v1/auth/refresh
```

**URL**: `http://{subdomain}.lvh.me:3001/api/v1/auth/refresh`

**Auth required**: No (tenant context required via subdomain)

**Request body**:

```json
{
  "refresh_token": "a1b2c3d4..."
}
```

**Success response** `200 OK`:

```json
{
  "tokens": {
    "access_token": "eyJhbGci...",
    "refresh_token": "e5f6g7h8...",
    "expires_in": 900
  }
}
```

**Error responses**:

| Status | Body | When |
|--------|------|------|
| 400 | `{"error": "Refresh token is required"}` | Missing token |
| 401 | `{"error": "Invalid or expired refresh token"}` | Token expired/revoked/invalid |
| 403 | `{"error": "Account is inactive"}` | User is inactive/locked |

---

### 5. Logout

Revokes the provided refresh token.

```
DELETE /api/v1/auth/logout
```

**URL**: `http://{subdomain}.lvh.me:3001/api/v1/auth/logout`

**Auth required**: Yes (`Authorization: Bearer <access_token>`)

**Request body or query param**:

```json
{
  "refresh_token": "a1b2c3d4..."
}
```

**Success response** `200 OK`:

```json
{
  "message": "Logged out successfully"
}
```

---

### 6. Get Current Tenant

Returns the current tenant information.

```
GET /api/v1/tenant
```

**URL**: `http://{subdomain}.lvh.me:3001/api/v1/tenant`

**Auth required**: Yes (`Authorization: Bearer <access_token>`)

**Success response** `200 OK`:

```json
{
  "id": "uuid",
  "name": "Acme Corporation",
  "subdomain": "acme",
  "domain": "acme.hrms.com",
  "status": "active",
  "plan": "enterprise",
  "settings": {
    "timezone": "America/New_York",
    "locale": "en"
  }
}
```

---

## Common Error Responses

These errors can be returned by any endpoint:

| Status | Body | When |
|--------|------|------|
| 404 | `{"error": "Tenant not found"}` | Invalid subdomain or no subdomain |
| 403 | `{"error": "Tenant account is suspended"}` | Tenant is suspended |
| 403 | `{"error": "Tenant context required"}` | No tenant in request context |
| 401 | `{"error": "Authorization token required"}` | Missing Authorization header |
| 401 | `{"error": "Invalid or expired token"}` | Expired or malformed JWT |
| 403 | `{"error": "Token tenant mismatch"}` | JWT tenant_id doesn't match subdomain |

---

## User Roles

| Role | Description |
|------|-------------|
| `super_admin` | First user created with tenant, full access |
| `admin` | Tenant administrator |
| `hr_manager` | HR management access |
| `employee` | Default role for new users |

## User Statuses

| Status | Can login? |
|--------|-----------|
| `active` | Yes |
| `inactive` | No |
| `locked` | No |

---

## JWT Access Token Payload

```json
{
  "user_id": "uuid",
  "tenant_id": "uuid",
  "role": "super_admin",
  "exp": 1775812356,
  "iat": 1775811456,
  "type": "access"
}
```

---

## Example: Full Flow

```bash
# 1. Register a new tenant (no subdomain needed)
curl -X POST http://lvh.me:3001/api/v1/auth/register/tenant \
  -H "Content-Type: application/json" \
  -d '{
    "tenant": { "name": "Acme Corp", "subdomain": "acme", "plan": "professional" },
    "user": { "email": "admin@acme.com", "password": "secure123!", "password_confirmation": "secure123!", "first_name": "Admin", "last_name": "User" }
  }'

# 2. Login via tenant subdomain
curl -X POST http://acme.lvh.me:3001/api/v1/auth/login \
  -H "Content-Type: application/json" \
  -d '{ "email": "admin@acme.com", "password": "secure123!" }'

# 3. Access protected endpoint
curl http://acme.lvh.me:3001/api/v1/tenant \
  -H "Authorization: Bearer <access_token>"

# 4. Refresh when access token expires
curl -X POST http://acme.lvh.me:3001/api/v1/auth/refresh \
  -H "Content-Type: application/json" \
  -d '{ "refresh_token": "<refresh_token>" }'

# 5. Logout
curl -X DELETE http://acme.lvh.me:3001/api/v1/auth/logout \
  -H "Authorization: Bearer <access_token>" \
  -H "Content-Type: application/json" \
  -d '{ "refresh_token": "<refresh_token>" }'
```
