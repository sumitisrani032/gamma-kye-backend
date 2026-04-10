# Gamma Kye Backend

Multitenant HRMS API backend built with Rails (API-only) and Docker.

## Tech Stack

| Component      | Version            |
|----------------|--------------------|
| Ruby           | 3.3.7              |
| Rails          | 8.1.3 (API-only)   |
| PostgreSQL     | 17                 |
| Redis          | 7 (Alpine)         |
| Puma           | 8.0.0              |

## Prerequisites

- [Docker](https://docs.docker.com/get-docker/)
- [Docker Compose](https://docs.docker.com/compose/install/)
- [Make](https://www.gnu.org/software/make/)

## Getting Started

### 1. Clone the repository

```bash
git clone <repository-url>
cd gamma-kye-backend
```

### 2. Full setup (build, start, and create database)

```bash
make setup
```

Or step by step:

```bash
make build        # Build Docker images
make up           # Start all services
make db-create    # Create databases
make db-migrate   # Run migrations
```

The application will be available at **http://lvh.me:3001**.

## Multitenancy

### Architecture

**Strategy: Shared Database, Shared Schema with Tenant ID Isolation**

- Every tenant-scoped table includes a `tenant_id` column
- All queries are automatically scoped by tenant at the application layer
- PostgreSQL Row-Level Security (RLS) enforces isolation at the database level as a safety net
- Tenant context is resolved per-request via subdomain

### Tenant Resolution (URL-based)

Each tenant is identified by its subdomain. The `BASE_DOMAIN` env var (default: `lvh.me`) controls the base domain.

| URL | Extracted Subdomain | Tenant |
|-----|---------------------|--------|
| `acme.lvh.me:3001` | `acme` | Acme Corporation |
| `globex.lvh.me:3001` | `globex` | Globex Industries |
| `lvh.me:3001` | _(none)_ | 404 - Tenant not found |
| `unknown.lvh.me:3001` | `unknown` | 404 - Tenant not found |

In production, set `BASE_DOMAIN` to your real domain:

```
BASE_DOMAIN=app.keka.com  ->  acme.app.keka.com  ->  tenant "acme"
```

For testing without subdomains, use the `X-Tenant-Subdomain` header:

```bash
curl http://localhost:3001/api/v1/tenant -H "X-Tenant-Subdomain: acme"
```

### Request Flow

```
acme.lvh.me:3001/api/v1/employees
       |
       v
  TenantResolver (middleware)
  - Strips BASE_DOMAIN from host -> extracts "acme"
  - Looks up tenant in Redis cache, falls back to DB
  - Sets Current.tenant
  - Rejects suspended tenants (403)
       |
       v
  ApplicationController (before_action)
  - require_tenant! guard
  - current_tenant helper available
       |
       v
  Model Query (BelongsToTenant concern)
  - default_scope adds WHERE tenant_id = '<acme-uuid>'
  - Auto-assigns tenant_id on create
       |
       v
  PostgreSQL RLS (safety net)
  - DB enforces tenant_id = current_tenant_id()
  - Prevents data leaks even if app code has a bug
```

### Tenant Schema

```
tenants
  id: UUID (PK)
  name: VARCHAR(255)
  subdomain: VARCHAR(100) (UNIQUE)
  domain: VARCHAR(255)
  logo_url: TEXT
  status: ENUM('active', 'suspended', 'trial')
  plan: ENUM('starter', 'professional', 'enterprise')
  settings: JSONB
  created_at, updated_at: TIMESTAMP
```

### Adding a New Tenant-Scoped Module

Every new module (Employees, Departments, Leaves, Payroll, etc.) follows the same two-step pattern:

**Step 1: Migration** - add `tenant_id` FK and enable RLS

```ruby
class CreateEmployees < ActiveRecord::Migration[8.1]
  def change
    create_table :employees, id: :uuid do |t|
      t.references :tenant, type: :uuid, null: false, foreign_key: true, index: true
      t.string :first_name, null: false
      t.string :email, null: false
      t.timestamps
    end

    TenantRls.enable!(self, :employees)
  end
end
```

**Step 2: Model** - include the concern

```ruby
class Employee < ApplicationRecord
  include BelongsToTenant
end
```

That's it. The controller needs zero tenant logic:

```ruby
Employee.all          # automatically scoped to current tenant
Employee.create(...)  # tenant_id auto-assigned
```

### Key Files

| File | Purpose |
|------|---------|
| `lib/middleware/tenant_resolver.rb` | Subdomain extraction, Redis-cached lookup, status check |
| `app/models/current.rb` | `Current.tenant` thread-safe context + PG session var for RLS |
| `app/models/concerns/belongs_to_tenant.rb` | Include in any tenant-scoped model |
| `lib/tenant_rls.rb` | Helper to enable/disable RLS on tables in migrations |
| `app/controllers/application_controller.rb` | `current_tenant` helper + `require_tenant!` guard |

### Seed Tenants

Three tenants are seeded for development:

| Subdomain | Name | Status | Plan |
|-----------|------|--------|------|
| `acme` | Acme Corporation | active | enterprise |
| `globex` | Globex Industries | active | professional |
| `initech` | Initech | trial | starter |

```bash
make db-seed
```

## Docker Services

| Service | Description    | Internal Port | Host Port |
|---------|----------------|---------------|-----------|
| web     | Rails API      | 3000          | 3001      |
| db      | PostgreSQL     | 5432          | 5433      |
| redis   | Redis          | 6379          | 6380      |

### Docker Files

- `Dockerfile` - Production multi-stage build (optimized with jemalloc, Thruster, non-root user)
- `Dockerfile.dev` - Development build with volume mounting for hot-reload
- `docker-compose.yml` - Development orchestration using `Dockerfile.dev`

## Make Commands

### Services

| Command | Description |
|---------|-------------|
| `make up` | Start all services |
| `make up-build` | Start with rebuild |
| `make down` | Stop all services |
| `make down-v` | Stop and remove volumes |
| `make restart` | Restart all services |
| `make restart-web` | Restart web only |
| `make ps` | Show running containers |
| `make clean` | Remove containers, volumes, and images |

### Logs and Shell

| Command | Description |
|---------|-------------|
| `make logs` | Tail web logs |
| `make logs-all` | Tail all service logs |
| `make console` | Open Rails console |
| `make shell` | Open bash shell in web container |

### Database

| Command | Description |
|---------|-------------|
| `make db-create` | Create databases |
| `make db-migrate` | Run pending migrations |
| `make db-rollback` | Rollback last migration |
| `make db-seed` | Seed the database |
| `make db-reset` | Drop, recreate, and migrate |
| `make db-setup` | Create, migrate, and seed |

### Testing and Routing

| Command | Description |
|---------|-------------|
| `make test` | Run test suite |
| `make routes` | Show all routes |

### Code Generators

| Command | Example |
|---------|---------|
| `make scaffold` | `make scaffold NAME=post FIELDS="title:string body:text"` |
| `make model` | `make model NAME=user FIELDS="email:string name:string"` |
| `make controller` | `make controller NAME=api/v1/posts` |

### Gems

| Command | Description |
|---------|-------------|
| `make bundle` | Install gems after updating Gemfile |

## Database

- **Development DB**: `gamma_kye_backend_development`
- **Test DB**: `gamma_kye_backend_test`
- **User**: `gamma_kye`
- **Host**: `db` (within Docker network)

## Configuration

- API-only mode is enabled in `config/application.rb` (`config.api_only = true`)
- Database configuration is in `config/database.yml`, using the `DB_HOST` environment variable to resolve the PostgreSQL host
- Redis URL is passed via the `REDIS_URL` environment variable
- `BASE_DOMAIN` controls tenant subdomain extraction (default: `lvh.me`)
- UUID is the default primary key type for all models
- `lvh.me` subdomains are allowed in development via `config.hosts`
