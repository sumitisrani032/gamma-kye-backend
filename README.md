# Gamma Kye Backend

Rails API-only backend application running in Docker.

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

The application will be available at **http://localhost:3001**.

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
