# ==========================================================
# Authentik Docker Platform
# ==========================================================

SHELL := /bin/bash

COMPOSE := docker compose

# ==========================================================
# Phony Targets
# ==========================================================

.PHONY: help \
	up down restart logs status ps config pull update clean \
	logs-server logs-worker logs-db logs-prometheus \
	bootstrap health validate diag report

# ==========================================================
# Help
# ==========================================================

help:
	@echo "Authentik Docker Platform"
	@echo ""
	@echo "Docker"
	@echo "------"
	@echo "  make bootstrap         Check tools and create .env"
	@echo "  make up                Start Authentik stack"
	@echo "  make down              Stop Authentik stack"
	@echo "  make restart           Restart stack"
	@echo "  make status            Show container status"
	@echo "  make ps                Show container status"
	@echo "  make config            Validate Docker Compose config"
	@echo "  make pull              Pull images"
	@echo "  make update            Pull images and recreate stack"
	@echo "  make clean             Stop stack and remove orphaned containers"
	@echo ""
	@echo "Logging"
	@echo "-------"
	@echo "  make logs              Follow all logs"
	@echo "  make logs-server       Follow Authentik server logs"
	@echo "  make logs-worker       Follow Authentik worker logs"
	@echo "  make logs-db           Follow PostgreSQL logs"
	@echo "  make logs-prometheus   Follow Prometheus logs"
	@echo ""
	@echo "Health / Validation"
	@echo "-------------------"
	@echo "  make health            Run application health checks"
	@echo "  make validate          Validate project files and Compose"
	@echo "  make diag              Show tool versions"
	@echo "  make report            Show status and health report"

# ==========================================================
# Docker
# ==========================================================

bootstrap:
	./scripts/bootstrap.sh

up:
	$(COMPOSE) up -d

down:
	$(COMPOSE) down

restart:
	$(COMPOSE) restart

logs:
	$(COMPOSE) logs -f

status:
	$(COMPOSE) ps

ps:
	$(COMPOSE) ps

config:
	$(COMPOSE) config -q

pull:
	$(COMPOSE) pull

update: pull
	$(COMPOSE) up -d

clean:
	$(COMPOSE) down --remove-orphans

# ==========================================================
# Logs
# ==========================================================

logs-server:
	$(COMPOSE) logs -f server

logs-worker:
	$(COMPOSE) logs -f worker

logs-db:
	$(COMPOSE) logs -f postgresql

logs-prometheus:
	$(COMPOSE) logs -f prometheus

# ==========================================================
# Health / Validation
# ==========================================================

health:
	@echo "Checking Authentik..."
	@curl -fsS http://localhost:9000/-/health/live/ >/dev/null && echo "Authentik live: OK" || echo "Authentik live: FAIL"
	@curl -fsS http://localhost:9000/-/health/ready/ >/dev/null && echo "Authentik ready: OK" || echo "Authentik ready: FAIL"
	@echo ""
	@echo "Checking Monitoring..."
	@curl -fsS http://localhost:9090/-/healthy >/dev/null && echo "Prometheus: OK" || echo "Prometheus: FAIL"

validate:
	./scripts/validate.sh

diag:
	@echo "===== Docker ====="
	@docker --version
	@$(COMPOSE) version

report: status health
	@echo ""
	@echo "Project report complete."
