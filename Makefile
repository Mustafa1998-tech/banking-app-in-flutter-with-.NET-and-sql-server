.PHONY: help build up down logs clean test-backend test-frontend security-scan deploy-staging deploy-production

# Default target
help: ## Show this help message
	@echo "Available commands:"
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-20s\033[0m %s\n", $$1, $$2}'

# Development commands
dev-setup: ## Set up development environment
	@echo "Setting up development environment..."
	@if [ ! -f .env ]; then cp .env.example .env; echo "Created .env file from .env.example"; fi
	@echo "Environment setup complete!"

build: ## Build all Docker images
	@echo "Building Docker images..."
	docker-compose build

up: ## Start all services
	@echo "Starting services..."
	docker-compose up -d

down: ## Stop all services
	@echo "Stopping services..."
	docker-compose down

logs: ## Show logs for all services
	docker-compose logs -f

logs-backend: ## Show logs for backend service
	docker-compose logs -f backend

logs-frontend: ## Show logs for frontend service
	docker-compose logs -f frontend

logs-db: ## Show logs for database service
	docker-compose logs -f sqlserver

clean: ## Clean up Docker resources
	@echo "Cleaning up Docker resources..."
	docker-compose down -v
	docker system prune -f

# Testing commands
test-backend: ## Run backend tests
	@echo "Running backend tests..."
	cd backend/BankingApi && dotnet test

test-frontend: ## Run frontend tests
	@echo "Running frontend tests..."
	flutter test

test: test-backend test-frontend ## Run all tests

# Production commands
build-prod: ## Build production images
	@echo "Building production images..."
	docker-compose -f docker-compose.yml -f docker-compose.prod.yml build

up-prod: ## Start production services
	@echo "Starting production services..."
	docker-compose -f docker-compose.yml -f docker-compose.prod.yml up -d

# Security commands
security-scan: ## Run security scan on Docker images
	@echo "Running security scan..."
	trivy image banking-app-backend:latest
	trivy image banking-app-frontend:latest

# Database commands
db-backup: ## Backup database
	@echo "Creating database backup..."
	docker exec banking-sqlserver /opt/mssql-tools/bin/sqlcmd -S localhost -U sa -P BankingApp123! -Q "BACKUP DATABASE BankingDb TO DISK = '/backups/banking_backup_$(shell date +%Y%m%d_%H%M%S).bak'"

db-restore: ## Restore database (usage: make db-restore BACKUP_FILE=backup.bak)
	@if [ -z "$(BACKUP_FILE)" ]; then echo "Usage: make db-restore BACKUP_FILE=backup.bak"; exit 1; fi
	@echo "Restoring database from $(BACKUP_FILE)..."
	docker exec banking-sqlserver /opt/mssql-tools/bin/sqlcmd -S localhost -U sa -P BankingApp123! -Q "RESTORE DATABASE BankingDb FROM DISK = '/backups/$(BACKUP_FILE)' WITH REPLACE"

# Deployment commands
deploy-staging: ## Deploy to staging environment
	@echo "Deploying to staging..."
	# Add your staging deployment commands here

deploy-production: ## Deploy to production environment
	@echo "Deploying to production..."
	# Add your production deployment commands here

# Utility commands
shell-backend: ## Open shell in backend container
	docker exec -it banking-backend /bin/bash

shell-db: ## Open shell in database container
	docker exec -it banking-sqlserver /bin/bash

status: ## Show status of all services
	docker-compose ps

health: ## Check health of all services
	@echo "Checking service health..."
	@echo "Backend health:"
	@curl -s http://localhost:5208/ops/health | jq . || echo "Backend not responding"
	@echo "Frontend health:"
	@curl -s http://localhost:3000/health || echo "Frontend not responding"
