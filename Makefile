.PHONY: build up down restart logs console db-create db-migrate db-rollback db-seed db-reset test routes bundle shell ps clean

# Build the Docker images
build:
	docker compose build

# Start all services
up:
	docker compose up -d

# Start with build
up-build:
	docker compose up -d --build

# Stop all services
down:
	docker compose down

# Stop and remove volumes
down-v:
	docker compose down -v

# Restart all services
restart:
	docker compose restart

# Restart web only
restart-web:
	docker compose restart web

# View web logs
logs:
	docker compose logs web -f

# View all logs
logs-all:
	docker compose logs -f

# Rails console
console:
	docker compose exec web rails console

# Database commands
db-create:
	docker compose exec web rails db:create

db-migrate:
	docker compose exec web rails db:migrate

db-rollback:
	docker compose exec web rails db:rollback

db-seed:
	docker compose exec web rails db:seed

db-reset:
	docker compose exec web rails db:reset

db-setup: db-create db-migrate db-seed

# Run tests
test:
	docker compose exec web rails test

# Show routes
routes:
	docker compose exec web rails routes

# Install gems
bundle:
	docker compose exec web bundle install

# Open a bash shell in the web container
shell:
	docker compose exec web bash

# Show running containers
ps:
	docker compose ps

# Generate a scaffold (usage: make scaffold NAME=model_name FIELDS="field:type field:type")
scaffold:
	docker compose exec web rails generate scaffold $(NAME) $(FIELDS)

# Generate a model (usage: make model NAME=model_name FIELDS="field:type field:type")
model:
	docker compose exec web rails generate model $(NAME) $(FIELDS)

# Generate a controller (usage: make controller NAME=controller_name)
controller:
	docker compose exec web rails generate controller $(NAME)

# Full setup from scratch
setup: build up db-setup
	@echo "Setup complete. App running at http://localhost:3001"

# Clean everything (containers, volumes, images)
clean:
	docker compose down -v --rmi local
