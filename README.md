# Gamma Kye — Multi-Tenant HRMS Backend

A production-grade, multi-tenant Human Resource Management System (HRMS) API built with Ruby on Rails for organizations of 50 to 50,000+ employees.

## Tech Stack

| Component | Technology | Version |
|-----------|-----------|---------|
| Framework | Ruby on Rails (API mode) | 8.1.3 |
| Language | Ruby | 3.3.7 |
| Database | PostgreSQL | 17 |
| Cache | Redis | 7 |
| Auth | JWT (access + refresh tokens) | — |
| Container | Docker + Docker Compose | — |
| File Storage | S3-compatible (metadata tracked in DB) | — |

## System Stats

| Metric | Count |
|--------|-------|
| API Endpoints | 197 |
| Database Tables | 44 |
| RBAC Permissions | 121 |
| System Roles | 5 |
| Services | 20+ |

## Architecture

```
Multi-Tenant SaaS → Shared DB, Shared Schema, Tenant ID Isolation
                     + PostgreSQL Row-Level Security (double layer)

Tenant Resolution → Subdomain-based (acme.hrms.com → tenant_id)
                     Cached in Redis (5 min TTL)

Auth → JWT access tokens (15 min) + refresh tokens (7 days)
       bcrypt password hashing, per-tenant user scoping

RBAC → Resource:Action:Scope model
       121 permissions, 5 system roles
       Scope hierarchy: global > department > team > self
       Redis-cached per user (5 min TTL)

Workflows → Generic approval engine
            Entity-agnostic (leave, regularization, documents, expenses)
            Configurable steps: reporting_manager, role-based, specific_user, department_head
```

## Modules

### Phase 0 — Foundation
- Multi-tenant infrastructure (subdomain routing, RLS)
- JWT authentication with refresh tokens
- RBAC engine (roles, permissions, scopes)
- Workflow approval engine (generic, configurable)
- File upload service (S3 metadata)
- Notification system (in-app)
- Audit logging (auto-tracked via Auditable concern)
- Tenant setup wizard (mandatory org setup before app use)

### Phase 1 — Core HR + Leave + Attendance
- Organization structure (companies, locations, departments, designations, grades, business units)
- Employee master (onboarding, lifecycle events, reporting hierarchy)
- Leave management (types, policies, balances, requests with workflow approval)
- Attendance (shifts, clock in/out, regularization, overtime)
- Holiday calendars (location-specific)

### Document Management
- Policy documents (versioning, publishing, employee acknowledgement tracking)
- Employee document collection (requirements, upload, HR verification)
- Compliance reports

---

## Getting Started

### Prerequisites

- Docker Desktop (or Docker Engine + Docker Compose)
- Git

### 1. Clone the Repository

```bash
git clone https://github.com/navyas-stack/gamma-kye-backend.git
cd gamma-kye-backend
```

### 2. Create Environment File

```bash
cp .env.example .env
```

Default `.env` values work for local development. No changes needed.

### 3. Start Services

```bash
docker compose up --build
```

This starts:
- **PostgreSQL 17** on port 5433
- **Redis 7** on port 6380
- **Rails API** on port 3001

Wait for all services to be healthy (check `docker compose ps`).

### 4. Setup Database

```bash
docker compose exec web rails db:create db:migrate db:seed
```

This creates the database, runs all 45+ migrations, and seeds test data.

### 5. Verify

```bash
# Health check
curl http://localhost:3001/up

# Login
curl -s -X POST http://novatech.lvh.me:3001/api/v1/auth/login \
  -H "Content-Type: application/json" \
  -d '{"email":"rajesh.ceo@novatech.com","password":"password123"}'
```

You should get a JSON response with `access_token` and `refresh_token`.

---

## Seed Data

The seed creates a full IT company called **NovaTech Solutions** with:

| Entity | Count |
|--------|-------|
| Company | 1 (NovaTech Solutions Pvt Ltd) |
| Locations | 3 (Bengaluru HQ, Hyderabad, Mumbai) |
| Departments | 9 (6 root + 3 sub under Engineering) |
| Grades | 8 (G1 Intern → G8 VP/CXO) |
| Designations | 23 (SWE Intern → CEO) |
| Employees | 22 (full reporting hierarchy) |
| Shift | 1 (General 09:30-18:30) |
| Leave Types | 7 (CL, SL, EL, LOP, ML, PL, Comp Off) |
| Holidays | 11 (India 2026) |
| Workflows | 3 (Leave, Regularization, Expense) |
| Attendance Records | 132 (22 employees × 6 days) |
| Leave Requests | 4 (pending, step 2, approved, rejected) |

### Test Accounts

**Password for all: `password123`**

| # | Email | Role | Department |
|---|-------|------|-----------|
| 1 | rajesh.ceo@novatech.com | Tenant Admin / CEO | Engineering |
| 2 | sunita.cto@novatech.com | Tenant Admin / CTO | Engineering |
| 3 | meena.hr@novatech.com | HR Director | HR |
| 4 | kavita.hr@novatech.com | HR Manager | HR |
| 5 | pooja.hr@novatech.com | Employee / HR Executive | HR |
| 6 | vikram.vpe@novatech.com | Dept Manager / VP Eng | Engineering |
| 7 | arun.em@novatech.com | Dept Manager / Eng Manager | Backend Eng |
| 8 | deepak.tl@novatech.com | Dept Manager / Tech Lead | Backend Eng |
| 9 | neha.dev@novatech.com | Employee / Sr. SWE | Backend Eng |
| 10 | arjun.dev@novatech.com | Employee / SWE | Backend Eng (HYD) |
| 11-22 | See seed output | Various | QA, DevOps, Product, Finance |

### Organization Chart

```
Rajesh Kapoor (CEO)
├── Sunita Rajan (CTO)
│   ├── Vikram Singh (VP Engineering)
│   │   ├── Arun Mehta (EM, Backend)
│   │   │   └── Deepak Verma (TL)
│   │   │       ├── Neha Patel (Sr. SWE)
│   │   │       ├── Arjun Kumar (SWE) [HYD]
│   │   │       ├── Priya Iyer (SWE)
│   │   │       └── Rahul Gupta (Intern)
│   │   ├── Anita Rao (TL, Frontend) [HYD]
│   │   │   ├── Karan Reddy (Sr. SWE) [HYD]
│   │   │   └── Divya Menon (SWE) [HYD]
│   │   └── Ravi Shankar (QA Lead)
│   │       └── Megha Joshi (Sr. QA)
│   └── Sanjay Mishra (Sr. DevOps)
├── Meena Sharma (HR Director)
│   └── Kavita Desai (HR Manager)
│       └── Pooja Nair (HR Executive)
├── Nisha Agarwal (Sr. PM) [MUM]
│   └── Amit Saxena (Designer) [MUM]
└── Suresh Pillai (Finance Mgr)
    └── Anjali Tiwari (Finance Analyst)
```

---

## Environment Variables

| Variable | Default | Description |
|----------|---------|-------------|
| `RAILS_ENV` | `development` | Environment |
| `SECRET_KEY_BASE` | `dev-secret-key-base` | JWT signing key (**change in production**) |
| `DB_HOST` | `db` | PostgreSQL host |
| `DB_PORT` | `5432` | PostgreSQL port |
| `DB_USERNAME` | `gamma_kye` | Database user |
| `DB_PASSWORD` | `password` | Database password |
| `POSTGRES_DB` | `gamma_kye_backend_development` | Database name |
| `REDIS_URL` | `redis://redis:6379/0` | Redis connection URL |
| `BASE_DOMAIN` | `lvh.me` | Base domain for subdomain routing |
| `CORS_ORIGINS` | `http://localhost:5173,http://localhost:3000` | Allowed CORS origins (comma-separated) |
| `MAILER_FROM` | `from@example.com` | Default sender email |
| `MAILER_HOST` | `localhost` | Mailer URL host |

---

## API Quick Reference

Base URL: `http://{subdomain}.lvh.me:3001/api/v1`

### Auth
```
POST /auth/register/tenant     → Register new company + admin
POST /auth/login               → Login (returns JWT tokens)
POST /auth/refresh             → Refresh access token
GET  /auth/me                  → Current user + permissions + tenant
DELETE /auth/logout             → Revoke refresh token
```

### Tenant Setup (mandatory before app use)
```
GET  /tenant/setup_status      → Which setup steps are done/pending
POST /tenant/complete_setup    → Unlock full app (all 10 steps must be done)
```

### Employee Self-Service
```
GET  /my_profile               → My employee profile + personal details
GET  /employees                → Company directory (all employees, public fields)
GET  /employees/:id            → Profile (field-level access per role)
POST /attendance/clock_in      → Clock in
POST /attendance/clock_out     → Clock out
GET  /leave_requests/balances  → My leave balances
POST /leave_requests           → Apply for leave
GET  /my_documents/requirements → Required documents + upload status
POST /my_documents             → Upload document against requirement
GET  /policy_documents         → Published policies for me
POST /policy_documents/:id/acknowledge → Acknowledge policy
```

### Approvals
```
GET  /workflow_instances?my_pending=true  → My pending approvals
GET  /workflow_instances?my_requests=true → Requests I initiated
POST /workflow_instances/:id/approve     → Approve step
POST /workflow_instances/:id/reject      → Reject step
```

### Notifications
```
GET   /notifications           → List with unread_count
PATCH /notifications/:id/mark_read
POST  /notifications/mark_all_read
```

### Management (`/manage/*` — HR/Admin only)
```
/manage/companies, /manage/locations, /manage/departments,
/manage/designations, /manage/grades, /manage/business_units,
/manage/employees (+ onboard, promote, transfer, offboard),
/manage/leave_types, /manage/leave_policies, /manage/holiday_calendars,
/manage/shifts, /manage/shift_assignments, /manage/overtime_rules,
/manage/roles (+ permissions), /manage/users, /manage/workflow_definitions,
/manage/audit_logs, /manage/tenant_settings,
/manage/policy_documents (+ publish, version, acknowledge report),
/manage/document_requirements, /manage/document_verifications
```

See [docs/api-curl-reference.md](docs/api-curl-reference.md) for complete curl examples.

---

## RBAC System

5 system roles with scope-based permissions:

| Role | Permissions | Access |
|------|------------|--------|
| **Tenant Admin** | 121 (all) | Full system access |
| **HR Director** | 69 | HR ops + audit + workflows + documents |
| **HR Manager** | 47 | HR ops (department scope) + document verification |
| **Department Manager** | 30 | Team management + leave/regularization approvals |
| **Employee** | 25 | Self-service (profile, attendance, leaves, documents) |

Custom roles can be created with any permission combination.

---

## Multi-Tenancy Flow

```
1. Company registers → POST /auth/register/tenant
   → Tenant created (subdomain: "acme")
   → Admin user created (Tenant Admin role)
   → 5 system roles + 121 permissions seeded

2. Admin completes setup wizard (10 mandatory steps):
   Company → Location → Department → Designation → Grade →
   Shift → Leave Type → Leave Policy → Holiday Calendar → Leave Workflow

3. POST /tenant/complete_setup → App unlocked

4. Admin onboards employees → POST /manage/employees
   → User account auto-created
   → Employee role assigned
   → Leave balances initialized
   → Default shift assigned

5. Employees login and use the system
```

---

## Workflow Engine

Generic, entity-agnostic approval system:

```
WorkflowDefinition (template)
  └── WorkflowSteps (ordered chain)
       └── Step 1: reporting_manager → terminate on reject
       └── Step 2: role:HR Manager → terminate on reject

WorkflowInstance (runtime, tied to an entity)
  └── WorkflowStepInstances (runtime step states)
       └── Step 1: approved by Deepak, "Looks good"
       └── Step 2: pending, assigned to Kavita
```

Entity callbacks auto-trigger post-approval logic:
- Leave approved → balance deducted + attendance marked "on_leave"
- Regularization approved → attendance record corrected
- Document approved → status set to "verified"

---

## Project Structure

```
app/
├── controllers/
│   ├── api/v1/                    # Employee self-service endpoints
│   ├── api/v1/manage/             # HR/Admin management endpoints
│   └── concerns/                  # Auth, RBAC, setup guard
├── models/
│   ├── concerns/                  # BelongsToTenant, Auditable
│   └── ...                        # 44 models
├── serializers/                   # Plain Ruby (basic/detailed/directory)
└── services/                      # All business logic (20+ services)

config/routes.rb                   # 197 API endpoints
db/migrate/                        # 45+ migrations
db/seeds.rb                        # NovaTech IT company seed
lib/middleware/tenant_resolver.rb   # Subdomain → tenant_id resolution
lib/tenant_rls.rb                  # PostgreSQL RLS helper
```

---

## Common Commands

```bash
# Start services
docker compose up

# Stop services
docker compose down

# Run migrations
docker compose exec web rails db:migrate

# Seed data
docker compose exec web rails db:seed

# Rails console
docker compose exec web rails c

# View routes
docker compose exec web rails routes | grep api/v1

# Full database reset
docker compose exec db psql -U gamma_kye -d postgres \
  -c "SELECT pg_terminate_backend(pid) FROM pg_stat_activity WHERE datname = 'gamma_kye_backend_development' AND pid != pg_backend_pid();"
docker compose restart web && sleep 3
docker compose exec web rails db:drop db:create db:migrate db:seed

# Clear Redis cache
docker compose exec redis redis-cli FLUSHALL
```

---

## Production Deployment

### Required Environment Variables

```bash
RAILS_ENV=production
SECRET_KEY_BASE=<generate with: rails secret>
DB_HOST=<your-rds-endpoint>
DB_USERNAME=<prod-user>
DB_PASSWORD=<strong-password>
REDIS_URL=redis://<redis-host>:6379/0
BASE_DOMAIN=yourdomain.com
CORS_ORIGINS=https://app.yourdomain.com
MAILER_FROM=noreply@yourdomain.com
```

### DNS

Wildcard DNS record: `*.yourdomain.com → your server IP`

### SSL

Wildcard SSL certificate for `*.yourdomain.com` (Let's Encrypt supported).

### Docker

```bash
docker build -t gamma-kye-backend .
docker run -p 3000:3000 --env-file .env.production gamma-kye-backend
```

### Kamal (included)

```bash
kamal setup
kamal deploy
```

---

## Documentation

| Document | Path |
|----------|------|
| API Curl Reference | [docs/api-curl-reference.md](docs/api-curl-reference.md) |
| Frontend Integration Guide | [docs/frontend-full-integration-guide.md](docs/frontend-full-integration-guide.md) |
| RBAC Implementation Guide | [docs/frontend-rbac-implementation-guide.md](docs/frontend-rbac-implementation-guide.md) |
| Fresh Onboarding Guide | [docs/fresh-company-onboarding-guide.md](docs/fresh-company-onboarding-guide.md) |
| NovaTech Testing Guide | [docs/novatech-testing-guide.md](docs/novatech-testing-guide.md) |
| Document Management | [docs/frontend-document-management.md](docs/frontend-document-management.md) |

---

## License

Proprietary. All rights reserved.
