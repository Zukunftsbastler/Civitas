#!/usr/bin/env bash
# Civitas — Container-Infrastruktur stoppen
#
# Stoppt alle Container. Volumes bleiben erhalten. Für vollen Reset
# inkl. Daten: `docker compose down -v` manuell aufrufen.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
COMPOSE_DIR="$PROJECT_ROOT/infrastructure/compose"

cd "$PROJECT_ROOT"

if [[ -f .env ]]; then
    # shellcheck disable=SC1091
    set -a
    source .env
    set +a
fi

echo "→  Stoppe Container..."
docker compose -f "$COMPOSE_DIR/docker-compose.yml" down

echo "✓  Alle Container gestoppt. Volumes erhalten."
echo "   (Volumes komplett löschen: docker compose down -v)"