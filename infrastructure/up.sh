#!/usr/bin/env bash
# Civitas — Container-Infrastruktur starten
#
# Startet Postgres, Redis, Qdrant, NATS und wartet auf alle Healthchecks.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
COMPOSE_DIR="$PROJECT_ROOT/infrastructure/compose"

cd "$PROJECT_ROOT"

# ── 1. .env vorhanden? ───────────────────────────────────────────────
if [[ ! -f .env ]]; then
    echo "⚠  Keine .env gefunden. Kopiere .env.example → .env und setze POSTGRES_PASSWORD."
    if [[ -f .env.example ]]; then
        cp .env.example .env
        # Zufälliges Passwort setzen
        RANDOM_PASS=$(openssl rand -hex 16)
        # macOS sed braucht -i ''
        if [[ "$OSTYPE" == "darwin"* ]]; then
            sed -i '' "s/POSTGRES_PASSWORD=changeme_in_env_file/POSTGRES_PASSWORD=$RANDOM_PASS/" .env
        else
            sed -i "s/POSTGRES_PASSWORD=changeme_in_env_file/POSTGRES_PASSWORD=$RANDOM_PASS/" .env
        fi
        echo "✓  .env angelegt mit zufälligem POSTGRES_PASSWORD."
    else
        echo "✗  Weder .env noch .env.example vorhanden. Abbruch."
        exit 1
    fi
fi

# Variablen in der aktuellen Shell verfügbar machen
# shellcheck disable=SC1091
set -a
source .env
set +a

# ── 2. OrbStack / Docker prüfen ──────────────────────────────────────
if ! command -v docker >/dev/null 2>&1; then
    echo "✗  docker-CLI nicht gefunden. Installiere OrbStack oder Docker Desktop."
    exit 1
fi

if ! docker info >/dev/null 2>&1; then
    echo "✗  Docker-Daemon nicht erreichbar. Starte OrbStack."
    exit 1
fi

# ── 3. Services starten ──────────────────────────────────────────────
echo "→  Starte Container (Postgres, Redis, Qdrant, NATS)..."
docker compose -f "$COMPOSE_DIR/docker-compose.yml" --env-file .env up -d

# ── 4. Auf Healthchecks warten ───────────────────────────────────────
echo "→  Warte auf Health-Checks..."

SERVICES=(postgres redis qdrant nats)
MAX_WAIT=60
ELAPSED=0

while (( ELAPSED < MAX_WAIT )); do
    ALL_HEALTHY=true
    for svc in "${SERVICES[@]}"; do
        STATUS=$(docker inspect --format='{{.State.Health.Status}}' "civitas-$svc" 2>/dev/null || echo "starting")
        if [[ "$STATUS" != "healthy" ]]; then
            ALL_HEALTHY=false
            break
        fi
    done

    if $ALL_HEALTHY; then
        echo "✓  Alle Services sind healthy."
        docker compose -f "$COMPOSE_DIR/docker-compose.yml" ps
        echo ""
        echo "Nächste Schritte:"
        echo "  - Native ML-Services starten:  ./infrastructure/scripts/launch.sh"
        echo "  - Python-Services installieren: make install"
        exit 0
    fi

    sleep 2
    ELAPSED=$((ELAPSED + 2))
    printf "."
done

echo ""
echo "✗  Services nicht innerhalb von ${MAX_WAIT}s healthy geworden. Logs:"
docker compose -f "$COMPOSE_DIR/docker-compose.yml" ps
docker compose -f "$COMPOSE_DIR/docker-compose.yml" logs --tail=30
exit 1