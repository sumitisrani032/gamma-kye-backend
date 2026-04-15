# Gamma Kye HRMS — Authentication & Users Module

**Status:** Implemented
**Last Updated:** 2026-04-10
**Module:** Auth & User Management
**Backend:** Rails 8.1.3 (API-only) | Ruby 3.3.7 | PostgreSQL 17 | Redis 7

---

# 1. Overview

Gamma Kye is a multitenant HRMS platform. Each company (tenant) gets an isolated workspace accessible via a unique subdomain. Authentication is handled via email/password with JWT-based session management.

---

# 2. Key Decisions

**Multitenancy strategy** — Shared DB, shared schema, tenant_id column
→ Cost-efficient, simple migrations, easy cross-tenant analytics

**Primary key type** — UUID
→ Prevents ID enumeration, safe for distributed systems

**Auth mechanism** — JWT (access + refresh tokens)
→ Stateless, scalable, no server-side session storage

**Token rotation** — Refresh tokens are single-use
→ Mitigates token theft — stolen refresh token becomes useless after one use

**Data isolation** — Application-level scoping + PostgreSQL RLS
→ Defense in depth — even app bugs can't leak cross-tenant data

**Tenant resolution** — Subdomain-based
→ Familiar UX (acme.hrms.com), easy to implement, no path conflicts

---

# 3. Architecture

## Multitenancy Model

PostgreSQL holds three core tables:

- **tenants** — id (UUID), name, subdomain, status, plan, settings
- **users** — id (UUID), tenant_id (FK), email, password, role, status, mfa
- **refresh_tokens** — id (UUID), tenant_id (FK), user_id (FK), token, expires, revoked

Row-Level Security (RLS) is enabled on **users** and **refresh_tokens**.

## Request Lifecycle

Every API request passes through these layers in order:

**Layer 1 — Rack::Cors**
→ Handles CORS preflight (OPTIONS) requests

**Layer 2 — TenantResolver middleware**
→ Extracts subdomain from host (e.g., "acme" from acme.lvh.me)
→ Looks up tenant in Redis cache (5 min TTL), falls back to DB
→ Sets `Current.tenant`
→ Sets PostgreSQL session variable for RLS
→ Rejects suspended tenants with 403

**Layer 3 — ApplicationController**
→ `require_tenant!` ensures tenant context exists
→ `authenticate_user!` decodes JWT, loads user
→ Validates JWT tenant_id matches subdomain tenant
→ Sets `Current.user`

**Layer 4 — Controller Action**
→ Business logic with `current_tenant` and `current_user` helpers

**Layer 5 — Model Layer**
→ `BelongsToTenant` concern adds default_scope by tenant_id
→ Auto-assigns tenant_id on record creation

**Layer 6 — PostgreSQL RLS**
→ Final safety net — DB enforces tenant_id even if app code has a bug

---

# 4. Database Schema

## tenants table

- **id** — UUID, PK, auto-generated
- **name** — VARCHAR(255), NOT NULL — Company display name
- **subdomain** — VARCHAR(100), NOT NULL, UNIQUE — URL identifier (e.g., "acme")
- **domain** — VARCHAR(255), UNIQUE (nullable) — Custom domain (optional)
- **logo_url** — TEXT — Company logo URL
- **status** — VARCHAR, NOT NULL, default: "trial" — Values: `active`, `suspended`, `trial`
- **plan** — VARCHAR, NOT NULL, default: "starter" — Values: `starter`, `professional`, `enterprise`
- **settings** — JSONB, NOT NULL, default: {} — Tenant-specific config (timezone, locale, etc.)
- **created_at** — TIMESTAMP
- **updated_at** — TIMESTAMP

Indexes: `subdomain` (unique), `domain` (unique partial — non-null only), `status`

## users table

- **id** — UUID, PK, auto-generated
- **tenant_id** — UUID, FK → tenants, NOT NULL
- **email** — VARCHAR(255), NOT NULL — Lowercased before save
- **password_digest** — VARCHAR(255), NOT NULL — bcrypt hash
- **first_name** — VARCHAR(100), NOT NULL
- **last_name** — VARCHAR(100), NOT NULL
- **role** — VARCHAR, NOT NULL, default: "employee" — Values: `super_admin`, `admin`, `hr_manager`, `employee`
- **status** — VARCHAR, NOT NULL, default: "active" — Values: `active`, `inactive`, `locked`
- **last_login_at** — TIMESTAMP — Updated on each login
- **mfa_enabled** — BOOLEAN, NOT NULL, default: false — MFA flag (not yet implemented)
- **mfa_secret** — VARCHAR(255) — TOTP secret (not yet implemented)
- **created_at** — TIMESTAMP
- **updated_at** — TIMESTAMP

Indexes: `[tenant_id, email]` (unique composite), `status`
RLS: Enabled — rows filtered by `current_tenant_id()` PG session variable

## refresh_tokens table

- **id** — UUID, PK, auto-generated
- **tenant_id** — UUID, FK → tenants, NOT NULL
- **user_id** — UUID, FK → users, NOT NULL
- **token_digest** — VARCHAR, NOT NULL, UNIQUE — SHA-256 hash of the raw token
- **expires_at** — TIMESTAMP, NOT NULL — 7 days from creation
- **revoked_at** — TIMESTAMP — Set when token is revoked
- **ip_address** — VARCHAR — Client IP at token creation
- **user_agent** — VARCHAR — Client user agent at creation
- **created_at** — TIMESTAMP
- **updated_at** — TIMESTAMP

Indexes: `token_digest` (unique), `expires_at`
RLS: Enabled

---

# 5. User Roles

**Super Admin** (`super_admin`)
→ Created during tenant registration. Full access. First user of a tenant.

**Admin** (`admin`)
→ Manually assigned. Tenant administration.

**HR Manager** (`hr_manager`)
→ Manually assigned. HR operations.

**Employee** (`employee`)
→ Default role for self-registered users. Standard user.

> Note: Role-based authorization (endpoint-level enforcement) is not yet implemented. Roles are stored and included in JWT but not checked on protected endpoints.

---

# 6. Token System

## Access Token (JWT)

- **Algorithm:** HS256
- **Expiry:** 15 minutes
- **Stored in:** Frontend localStorage, sent via `Authorization: Bearer` header
- **Signed with:** `SECRET_KEY_BASE` (Rails credentials)

Payload structure:

```json
{
  "user_id": "4989492f-0826-4ae6-95bc-499dac72b46b",
  "tenant_id": "de926784-cdfe-4cce-af0f-1b872076df50",
  "role": "super_admin",
  "exp": 1775812356,
  "iat": 1775811456,
  "type": "access"
}
```

## Refresh Token

- **Format:** 64-character hex string (SecureRandom)
- **Expiry:** 7 days
- **Storage:** DB stores SHA-256 hash, frontend stores raw token
- **Rotation:** On each use — old token revoked, new token issued
- **Metadata:** Captures IP address and user agent at creation

## Token Lifecycle

1. User logs in or registers → receives access_token (15 min) + refresh_token (7 days)
2. Frontend sends access_token in Authorization header on every API call
3. When access_token expires → frontend gets 401 → calls `/refresh` with refresh_token
4. Backend revokes old refresh_token, issues new access_token + refresh_token pair
5. If refresh_token is also expired or revoked → user must login again
6. On logout → refresh_token is revoked server-side, frontend clears localStorage

---

# 7. API Endpoints

## Public Endpoints (No Auth Required)

---

## POST /api/v1/auth/register/tenant

Creates a new tenant workspace and its first super_admin user.
**No subdomain required.** Called from the main domain.

- **URL:** `http://lvh.me:3001/api/v1/auth/register/tenant`
- **Subdomain:** None
- **Auth:** None

**Request:**

```json
{
  "tenant": {
    "name": "Acme Corporation",
    "subdomain": "acme",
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

**Request fields:**

- `tenant.name` — string, required, max 255 chars
- `tenant.subdomain` — string, required, lowercase alphanumeric and hyphens, unique
- `tenant.domain` — string, optional, custom domain
- `tenant.plan` — string, optional, values: `starter` (default), `professional`, `enterprise`
- `user.email` — string, required, valid email format
- `user.password` — string, required, min 8 chars
- `user.password_confirmation` — string, required, must match password
- `user.first_name` — string, required, max 100 chars
- `user.last_name` — string, required, max 100 chars

**Success Response (201 Created):**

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

**Error Response (422 Unprocessable Entity):**

```json
{
  "errors": {
    "subdomain": ["has already been taken"]
  }
}
```

---

## POST /api/v1/auth/register/user

Creates a new user within the current tenant. Default role: `employee`.

- **URL:** `http://{subdomain}.lvh.me:3001/api/v1/auth/register/user`
- **Subdomain:** Required
- **Auth:** None

**Request:**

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

**Success Response (201 Created):**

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

## POST /api/v1/auth/login

Authenticates a user by email and password.

- **URL:** `http://{subdomain}.lvh.me:3001/api/v1/auth/login`
- **Subdomain:** Required
- **Auth:** None

**Request:**

```json
{
  "email": "admin@acme.com",
  "password": "securepassword"
}
```

**Success Response (200 OK):**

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

**Error Responses:**

- **401** — `{"error": "Invalid email or password"}` — Wrong credentials
- **403** — `{"error": "Account is inactive"}` — User is inactive or locked

---

## POST /api/v1/auth/refresh

Rotates a refresh token and issues a new token pair. Old refresh token is revoked.

- **URL:** `http://{subdomain}.lvh.me:3001/api/v1/auth/refresh`
- **Subdomain:** Required
- **Auth:** None

**Request:**

```json
{
  "refresh_token": "a1b2c3d4..."
}
```

**Success Response (200 OK):**

```json
{
  "tokens": {
    "access_token": "eyJhbGci...",
    "refresh_token": "e5f6g7h8...",
    "expires_in": 900
  }
}
```

**Error Responses:**

- **400** — `{"error": "Refresh token is required"}` — Missing token
- **401** — `{"error": "Invalid or expired refresh token"}` — Token expired, revoked, or invalid
- **403** — `{"error": "Account is inactive"}` — User is inactive or locked

---

## GET /api/v1/tenant/check

Checks if a tenant workspace exists. Used for the "Find your workspace" flow.

- **URL:** `http://lvh.me:3001/api/v1/tenant/check?subdomain=acme`
- **Subdomain:** None
- **Auth:** None

**Query params:**

- `subdomain` — string, required — The subdomain to check

**Response when tenant exists:**

```json
{
  "exists": true,
  "name": "Acme Corporation",
  "subdomain": "acme",
  "status": "active"
}
```

**Response when tenant not found:**

```json
{
  "exists": false,
  "subdomain": "acme"
}
```

---

## Protected Endpoints (Auth Required)

---

## GET /api/v1/tenant

Returns current tenant details.

- **URL:** `http://{subdomain}.lvh.me:3001/api/v1/tenant`
- **Subdomain:** Required
- **Auth:** `Authorization: Bearer <access_token>`

**Success Response (200 OK):**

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

## DELETE /api/v1/auth/logout

Revokes the provided refresh token.

- **URL:** `http://{subdomain}.lvh.me:3001/api/v1/auth/logout`
- **Subdomain:** Required
- **Auth:** `Authorization: Bearer <access_token>`

**Request:**

```json
{
  "refresh_token": "a1b2c3d4..."
}
```

**Success Response (200 OK):**

```json
{
  "message": "Logged out successfully"
}
```

---

# 8. Error Reference

## Tenant Errors (Middleware)

- **404** — `Tenant not found` — Invalid subdomain, or no subdomain on a non-excluded path
- **403** — `Tenant account is suspended` — Tenant status is `suspended`

## Auth Errors (Controller)

- **401** — `Authorization token required` — Missing Authorization header on protected endpoint
- **401** — `Invalid or expired token` — JWT expired, malformed, or tampered
- **401** — `Invalid email or password` — Wrong credentials at login
- **401** — `Invalid or expired refresh token` — Refresh token is expired, revoked, or doesn't exist
- **403** — `Tenant context required` — Endpoint requires tenant but none resolved
- **403** — `Token tenant mismatch` — JWT tenant_id doesn't match the subdomain's tenant
- **403** — `Account is {status}` — User is inactive or locked
- **400** — `Refresh token is required` — Missing refresh_token param on refresh endpoint
- **422** — Validation errors — Invalid fields during registration (field-level errors returned)

---

# 9. Security Measures

**Application-level scoping**
→ `BelongsToTenant` concern adds `default_scope` so all queries are filtered by tenant_id

**JWT tenant verification**
→ Token's tenant_id is checked against the subdomain's tenant — token from tenant A can't be used on tenant B

**PostgreSQL Row-Level Security**
→ RLS enabled on users and refresh_tokens — DB enforces tenant isolation even if app code has a bug

**Password hashing**
→ bcrypt via `has_secure_password` — passwords stored as salted hashes

**Refresh token hashing**
→ Stored as SHA-256 digest in DB — raw token never stored, so DB leak doesn't expose tokens

**Refresh token rotation**
→ Single-use tokens — stolen token detected when legitimate user tries to refresh

**CORS whitelist**
→ `rack-cors` allows only `*.lvh.me` and localhost origins

---

# 10. User Flows

## Flow 1: Tenant Onboarding (New Company)

1. User visits `lvh.me/register`
2. Fills in: company name, subdomain, plan, admin email/password
3. Frontend calls `POST /api/v1/auth/register/tenant` (no subdomain)
4. Backend creates Tenant + first User (super_admin) in one transaction
5. Returns tokens
6. Frontend stores tokens and redirects to `{subdomain}.lvh.me/dashboard`

## Flow 2: Find Your Workspace

1. User visits `lvh.me/login`
2. No subdomain detected → shows "Find your workspace" form
3. User types "acme"
4. Frontend calls `GET /api/v1/tenant/check?subdomain=acme`
5. If exists + active → redirect to `acme.lvh.me/login`
6. If exists + suspended → show "Workspace suspended"
7. If not found → show "Not found. Want to create one?"

## Flow 3: User Self-Registration

1. User visits `acme.lvh.me/register`
2. Middleware resolves "acme" → sets tenant context
3. Fills in: email, password, name
4. Frontend calls `POST /api/v1/auth/register/user`
5. Backend creates User (role: employee, tenant: acme)
6. Returns tokens → user is logged in

## Flow 4: User Login

1. User visits `acme.lvh.me/login`
2. Middleware resolves "acme" → sets tenant context
3. Enters email + password
4. Frontend calls `POST /api/v1/auth/login`
5. Backend verifies credentials within tenant scope
6. Updates last_login_at
7. Returns tokens → user is logged in

## Flow 5: Token Refresh

1. Frontend makes API call → gets 401 (token expired)
2. Frontend calls `POST /api/v1/auth/refresh` with refresh_token
3. Backend revokes old refresh token, issues new pair
4. Frontend retries original API call with new access token

## Flow 6: Logout

1. User clicks logout
2. Frontend calls `DELETE /api/v1/auth/logout` with refresh_token
3. Backend revokes refresh token
4. Frontend clears localStorage → redirects to /login

---

# 11. File Map

**Middleware**

- `lib/middleware/tenant_resolver.rb` — Subdomain extraction, Redis-cached tenant lookup, status check

**Models**

- `app/models/current.rb` — Thread-safe `Current.tenant` and `Current.user` context
- `app/models/tenant.rb` — Tenant model with enums, validations, `has_many :users`
- `app/models/user.rb` — User model with `has_secure_password`, roles, `BelongsToTenant`
- `app/models/refresh_token.rb` — Refresh token with digest storage, expiry, revocation
- `app/models/concerns/belongs_to_tenant.rb` — Reusable concern for tenant scoping on any model

**Services**

- `app/services/jwt_service.rb` — JWT encode/decode, refresh token generation and rotation

**Controllers**

- `app/controllers/application_controller.rb` — `require_tenant!` and `authenticate_user!` guards
- `app/controllers/api/v1/tenants_controller.rb` — `GET /tenant` (show) and `GET /tenant/check` (lookup)
- `app/controllers/api/v1/auth/registrations_controller.rb` — Tenant and user registration
- `app/controllers/api/v1/auth/sessions_controller.rb` — Login, refresh, logout

**Config**

- `lib/tenant_rls.rb` — Helper to enable/disable PostgreSQL RLS in migrations
- `config/initializers/cors.rb` — CORS configuration for `*.lvh.me`

---

# 12. Environment Variables

- `BASE_DOMAIN` — default: `lvh.me` — Base domain for subdomain extraction
- `REDIS_URL` — default: `redis://localhost:6379/0` — Redis connection for tenant caching
- `DB_HOST` — default: `db` — PostgreSQL host
- `SECRET_KEY_BASE` — Rails credentials — JWT signing key
- `RAILS_ENV` — default: `development` — Rails environment

---

# 13. Not Yet Implemented

**Role-based authorization** — Planned
→ Roles stored in JWT but no endpoint-level enforcement yet

**Admin user management** — Planned
→ CRUD users, assign roles, deactivate accounts

**MFA (TOTP)** — Schema ready
→ `mfa_enabled` and `mfa_secret` columns exist, no logic implemented

**Password reset** — Not started
→ Requires email service integration

**Email verification** — Not started
→ Requires email service integration

**Account lockout** — Not started
→ Lock after N failed login attempts

**Audit logging** — Not started
→ Track login attempts, role changes

**Custom domain support** — Schema ready
→ `domain` column exists, middleware currently supports only subdomain resolution

---

# 14. Testing Cheatsheet

**Register a new tenant:**

```bash
curl -X POST http://lvh.me:3001/api/v1/auth/register/tenant \
  -H "Content-Type: application/json" \
  -d '{"tenant": {"name": "Test Co", "subdomain": "test", "plan": "starter"}, "user": {"email": "admin@test.com", "password": "password123", "password_confirmation": "password123", "first_name": "Admin", "last_name": "User"}}'
```

**Check if tenant exists:**

```bash
curl "http://lvh.me:3001/api/v1/tenant/check?subdomain=test"
```

**Login:**

```bash
curl -X POST http://test.lvh.me:3001/api/v1/auth/login \
  -H "Content-Type: application/json" \
  -d '{"email": "admin@test.com", "password": "password123"}'
```

**Access protected endpoint:**

```bash
curl http://test.lvh.me:3001/api/v1/tenant \
  -H "Authorization: Bearer <access_token>"
```

**Register a user within the tenant:**

```bash
curl -X POST http://test.lvh.me:3001/api/v1/auth/register/user \
  -H "Content-Type: application/json" \
  -d '{"user": {"email": "emp@test.com", "password": "password123", "password_confirmation": "password123", "first_name": "Jane", "last_name": "Doe"}}'
```

**Refresh token:**

```bash
curl -X POST http://test.lvh.me:3001/api/v1/auth/refresh \
  -H "Content-Type: application/json" \
  -d '{"refresh_token": "<refresh_token>"}'
```

**Logout:**

```bash
curl -X DELETE http://test.lvh.me:3001/api/v1/auth/logout \
  -H "Authorization: Bearer <access_token>" \
  -H "Content-Type: application/json" \
  -d '{"refresh_token": "<refresh_token>"}'
```
