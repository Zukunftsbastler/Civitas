# Civitas — Dev-Makefile
#
# Alle wiederkehrenden Arbeiten in einem Makefile. Der Agent ruft
# `make ci` vor jedem PR, Menschen nutzen `make help`.

.DEFAULT_GOAL := help
SHELL := /bin/bash

# ── Einstiegspunkte ──────────────────────────────────────────────────

.PHONY: help
help:  ## Zeige diese Hilfe
	@awk 'BEGIN {FS = ":.*?## "} /^[a-zA-Z_-]+:.*?## / {printf "  \033[36m%-20s\033[0m %s\n", $$1, $$2}' $(MAKEFILE_LIST)

.PHONY: install
install:  ## Alle Python-Abhängigkeiten via uv installieren
	uv sync --all-packages

.PHONY: install-hooks
install-hooks:  ## Pre-commit-Hooks aktivieren
	uv run pre-commit install

# ── Infrastruktur ────────────────────────────────────────────────────

.PHONY: up
up:  ## Container starten (Postgres, Redis, Qdrant, NATS)
	./infrastructure/scripts/up.sh

.PHONY: down
down:  ## Container stoppen
	./infrastructure/scripts/down.sh

.PHONY: launch-ml
launch-ml:  ## Native ML-Services starten (LLM, Draw Things, ACE-Step, CosyVoice)
	./infrastructure/scripts/launch.sh

.PHONY: stop-ml
stop-ml:  ## Native ML-Services stoppen
	./infrastructure/scripts/stop.sh

# ── Dev-Loop ─────────────────────────────────────────────────────────

.PHONY: install-gateway
install-gateway:  ## Node-Abhängigkeiten für Gateway installieren
	cd services/gateway && npm install

.PHONY: dev
dev:  ## Alle Python-Services im Dev-Modus starten (Hot-Reload)
	@echo "Starting Simworld, Chronicler, Godmode, Observer, ..."
	@echo "(vollständige Implementierung ab M1)"
	uvicorn civitas_simworld.app:app --port 8001 --reload &
	uvicorn civitas_observer.app:app --port 8003 --reload &
	cd services/gateway && npm run dev

.PHONY: nats-setup
nats-setup:  ## NATS JetStream-Streams anlegen (benötigt laufenden NATS)
	uv run python infrastructure/scripts/setup_nats.py

.PHONY: format
format:  ## Code formatieren (ruff)
	uv run ruff format services/

.PHONY: lint
lint:  ## Linter laufen lassen
	uv run ruff check services/
	uv run ruff format --check services/

.PHONY: typecheck
typecheck:  ## Typechecker (mypy strict) auf allen Services
	uv run mypy services/

.PHONY: test
test:  ## Alle Tests laufen lassen (schnell, ohne integration)
	uv run pytest -m "not integration and not slow"

.PHONY: test-integration
test-integration:  ## Integration-Tests (benötigen laufende Infra)
	uv run pytest -m "integration"

.PHONY: test-e2e
test-e2e:  ## End-to-End-Tests (benötigen vollständig laufende Infra + Services)
	uv run pytest -m "integration" tests/e2e/

.PHONY: test-cov
test-cov:  ## Tests mit Coverage-Report
	uv run pytest --cov --cov-report=html --cov-report=term

.PHONY: ci
ci: lint typecheck test  ## Alles was vor einem PR grün sein muss

# ── Saubermachen ─────────────────────────────────────────────────────

.PHONY: clean
clean:  ## Caches und Build-Artefakte löschen
	find . -type d -name "__pycache__" -exec rm -rf {} + 2>/dev/null || true
	find . -type d -name ".pytest_cache" -exec rm -rf {} + 2>/dev/null || true
	find . -type d -name ".mypy_cache" -exec rm -rf {} + 2>/dev/null || true
	find . -type d -name ".ruff_cache" -exec rm -rf {} + 2>/dev/null || true
	rm -rf dist/ build/ htmlcov/ .coverage

.PHONY: reset
reset: down clean  ## Harter Reset — Container stoppen, Caches löschen
	@echo "Civitas zurückgesetzt. 'make up && make install' zum Neustart."

# ── Scaffolding-Helfer ───────────────────────────────────────────────

.PHONY: new-ticket
new-ticket:  ## Leeres Ticket aus Template anlegen (Usage: make new-ticket NAME=MX-NN-kurzer-titel)
	@if [ -z "$(NAME)" ]; then \
		echo "Usage: make new-ticket NAME=MX-NN-kurzer-titel"; \
		exit 1; \
	fi
	cp planning/tickets/_TEMPLATE.md planning/tickets/$(NAME).md
	@echo "Neues Ticket: planning/tickets/$(NAME).md"

.PHONY: new-adr
new-adr:  ## Neues ADR anlegen (Usage: make new-adr NAME=kurzer-titel)
	@if [ -z "$(NAME)" ]; then \
		echo "Usage: make new-adr NAME=kurzer-titel"; \
		exit 1; \
	fi
	@next_num=$$(ls docs/adr/[0-9]*.md 2>/dev/null | wc -l | xargs); \
	next_num=$$(printf "%04d" $$((next_num + 1))); \
	file="docs/adr/$${next_num}-$(NAME).md"; \
	echo "# ADR-$${next_num}: $(NAME)" > $$file; \
	echo "" >> $$file; \
	echo "**Status:** Vorgeschlagen" >> $$file; \
	echo "**Datum:** $$(date +%Y-%m-%d)" >> $$file; \
	echo "" >> $$file; \
	echo "## Kontext" >> $$file; \
	echo "" >> $$file; \
	echo "## Entscheidung" >> $$file; \
	echo "" >> $$file; \
	echo "## Begründung" >> $$file; \
	echo "" >> $$file; \
	echo "## Konsequenzen" >> $$file; \
	echo "Neues ADR: $$file"