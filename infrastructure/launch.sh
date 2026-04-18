#!/usr/bin/env bash
# Civitas — Native ML-Services starten
#
# Dieses Script startet alle Modelle, die Metal/GPU-Zugriff brauchen,
# als native macOS-Prozesse (nicht in Containern, siehe ADR-0002).
#
# Services:
#   - mlx_lm.server (3 Instanzen: fast/medium/large, Ports 8080-8082)
#   - mlx_lm.server (embeddings, Port 8090)
#   - Draw Things (Port 7860, muss manuell über die App gestartet werden)
#   - ACE-Step 1.5 (Port 7861)
#   - CosyVoice / Fun-CosyVoice 3 (Port 7862)
#
# Modelle werden lazy geladen — der erste Request nach Start dauert
# länger. Scripts schreiben PIDs nach infrastructure/scripts/.pids/
# damit stop.sh sie sauber beenden kann.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
PIDS_DIR="$SCRIPT_DIR/.pids"
LOGS_DIR="$PROJECT_ROOT/data/logs/ml-services"

mkdir -p "$PIDS_DIR" "$LOGS_DIR"
cd "$PROJECT_ROOT"

# ── .env laden ───────────────────────────────────────────────────────
if [[ -f .env ]]; then
    # shellcheck disable=SC1091
    set -a
    source .env
    set +a
fi

# Defaults falls nicht in .env
LLM_FAST_PORT="${LLM_FAST_PORT:-8080}"
LLM_MEDIUM_PORT="${LLM_MEDIUM_PORT:-8081}"
LLM_LARGE_PORT="${LLM_LARGE_PORT:-8082}"
EMBEDDING_PORT="${EMBEDDING_PORT:-8090}"

LLM_FAST_MODEL="${LLM_FAST_MODEL:-mlx-community/Qwen3-4B-Instruct-4bit}"
LLM_MEDIUM_MODEL="${LLM_MEDIUM_MODEL:-mlx-community/Qwen3-14B-Instruct-4bit}"
LLM_LARGE_MODEL="${LLM_LARGE_MODEL:-mlx-community/Qwen3-32B-Instruct-4bit}"
EMBEDDING_MODEL="${EMBEDDING_MODEL:-mlx-community/bge-m3-mlx}"

DRAW_THINGS_URL="${DRAW_THINGS_URL:-http://localhost:7860}"
ACE_STEP_URL="${ACE_STEP_URL:-http://localhost:7861}"
COSYVOICE_URL="${COSYVOICE_URL:-http://localhost:7862}"

# ── Hilfsfunktionen ──────────────────────────────────────────────────

is_port_in_use() {
    lsof -iTCP:"$1" -sTCP:LISTEN -t >/dev/null 2>&1
}

wait_for_port() {
    local port=$1
    local name=$2
    local max_wait=${3:-60}
    local elapsed=0
    while (( elapsed < max_wait )); do
        if is_port_in_use "$port"; then
            echo "  ✓  $name erreichbar auf Port $port"
            return 0
        fi
        sleep 1
        elapsed=$((elapsed + 1))
        printf "."
    done
    echo ""
    echo "  ✗  $name nicht innerhalb ${max_wait}s auf Port $port verfügbar"
    return 1
}

check_binary() {
    local bin=$1
    local hint=$2
    if ! command -v "$bin" >/dev/null 2>&1; then
        echo "  ✗  $bin nicht gefunden. Hinweis: $hint"
        return 1
    fi
    return 0
}

# ── Voraussetzungen prüfen ───────────────────────────────────────────

echo "→  Prüfe Voraussetzungen..."

MISSING=false
if ! check_binary python3 "install via https://www.python.org"; then MISSING=true; fi
if [[ "$MISSING" == "true" ]]; then
    echo "✗  Voraussetzungen nicht erfüllt. Abbruch."
    exit 1
fi

# Python-Venv für ML-Services
MLENV="$PROJECT_ROOT/.mlenv"
if [[ ! -d "$MLENV" ]]; then
    echo "→  Lege ML-Venv an ($MLENV) und installiere mlx-lm..."
    python3 -m venv "$MLENV"
    # shellcheck disable=SC1091
    source "$MLENV/bin/activate"
    pip install --quiet --upgrade pip
    pip install --quiet mlx-lm mlx-embeddings
    deactivate
    echo "  ✓  ML-Venv bereit."
fi

# ── 1. Drei LLM-Instanzen starten ────────────────────────────────────

start_mlx_server() {
    local name=$1
    local port=$2
    local model=$3
    local pidfile="$PIDS_DIR/llm-$name.pid"
    local logfile="$LOGS_DIR/llm-$name.log"

    if [[ -f "$pidfile" ]] && kill -0 "$(cat "$pidfile")" 2>/dev/null; then
        echo "  •  LLM $name läuft bereits (PID $(cat "$pidfile")), skip."
        return 0
    fi

    if is_port_in_use "$port"; then
        echo "  ⚠  Port $port belegt, aber keine verwaltete PID. Bitte prüfen."
        return 1
    fi

    echo "→  Starte LLM-Server [$name]: $model → :$port"
    # shellcheck disable=SC1091
    source "$MLENV/bin/activate"
    nohup mlx_lm.server \
        --model "$model" \
        --host 127.0.0.1 \
        --port "$port" \
        > "$logfile" 2>&1 &
    echo $! > "$pidfile"
    deactivate

    wait_for_port "$port" "LLM-$name" 90 || return 1
}

echo ""
echo "→  Starte LLM-Server (lazy model loading, erste Requests sind langsam)..."
start_mlx_server "fast"   "$LLM_FAST_PORT"   "$LLM_FAST_MODEL"
start_mlx_server "medium" "$LLM_MEDIUM_PORT" "$LLM_MEDIUM_MODEL"
start_mlx_server "large"  "$LLM_LARGE_PORT"  "$LLM_LARGE_MODEL"

# ── 2. Embedding-Server ──────────────────────────────────────────────

start_embedding_server() {
    local port=$1
    local model=$2
    local pidfile="$PIDS_DIR/embeddings.pid"
    local logfile="$LOGS_DIR/embeddings.log"

    if [[ -f "$pidfile" ]] && kill -0 "$(cat "$pidfile")" 2>/dev/null; then
        echo "  •  Embedding-Server läuft bereits, skip."
        return 0
    fi

    if is_port_in_use "$port"; then
        echo "  ⚠  Port $port belegt, skip."
        return 1
    fi

    echo "→  Starte Embedding-Server: $model → :$port"
    # shellcheck disable=SC1091
    source "$MLENV/bin/activate"
    # mlx-embeddings stellt einen OpenAI-kompatiblen /v1/embeddings bereit
    nohup python -m mlx_embeddings.server \
        --model "$model" \
        --host 127.0.0.1 \
        --port "$port" \
        > "$logfile" 2>&1 &
    echo $! > "$pidfile"
    deactivate

    wait_for_port "$port" "Embeddings" 60 || return 1
}

echo ""
start_embedding_server "$EMBEDDING_PORT" "$EMBEDDING_MODEL" || \
    echo "  ⚠  Embedding-Server konnte nicht gestartet werden (non-fatal für M0)"

# ── 3. Externe Apps (Draw Things, ACE-Step, CosyVoice) ───────────────

echo ""
echo "→  Prüfe externe ML-Apps..."

check_http_endpoint() {
    local url=$1
    local name=$2
    local hint=$3
    if curl -sSf --max-time 3 "$url" >/dev/null 2>&1; then
        echo "  ✓  $name erreichbar unter $url"
    else
        echo "  ⚠  $name unter $url nicht erreichbar."
        echo "      $hint"
    fi
}

# Draw Things: muss manuell gestartet werden (Mac App Store App)
check_http_endpoint "$DRAW_THINGS_URL" "Draw Things" \
    "Öffne Draw Things.app und aktiviere unter Einstellungen → API den HTTP-Server auf Port 7860."

# ACE-Step: hat ein eigenes start-Script
ACE_STEP_DIR="${ACE_STEP_DIR:-$HOME/tools/ACE-Step-1.5}"
if [[ -d "$ACE_STEP_DIR" && -f "$ACE_STEP_DIR/start_api_server_macos.sh" ]]; then
    ACE_PIDFILE="$PIDS_DIR/ace-step.pid"
    if [[ -f "$ACE_PIDFILE" ]] && kill -0 "$(cat "$ACE_PIDFILE")" 2>/dev/null; then
        echo "  •  ACE-Step läuft bereits."
    elif is_port_in_use 7861; then
        echo "  •  Port 7861 bereits in Benutzung (fremd gestartet)."
    else
        echo "→  Starte ACE-Step 1.5 (MLX-Backend)..."
        (
            cd "$ACE_STEP_DIR"
            nohup ./start_api_server_macos.sh > "$LOGS_DIR/ace-step.log" 2>&1 &
            echo $! > "$ACE_PIDFILE"
        )
        wait_for_port 7861 "ACE-Step" 120 || \
            echo "  ⚠  ACE-Step Start dauerte zu lange (non-fatal für M0)"
    fi
else
    check_http_endpoint "$ACE_STEP_URL" "ACE-Step 1.5" \
        "Erwartet Clone unter $ACE_STEP_DIR. Setze ACE_STEP_DIR in .env oder starte ACE-Step manuell."
fi

# CosyVoice / Fun-CosyVoice: meist über Conda-Env gestartet
check_http_endpoint "$COSYVOICE_URL" "CosyVoice" \
    "Starte CosyVoice manuell. Siehe docs/setup/COSYVOICE.md (folgt in M3)."

echo ""
echo "✓  Native ML-Services bereit (oder dokumentiert, was manuell gebraucht wird)."
echo ""
echo "Status:"
echo "  LLM fast   (http://localhost:$LLM_FAST_PORT)   $LLM_FAST_MODEL"
echo "  LLM medium (http://localhost:$LLM_MEDIUM_PORT) $LLM_MEDIUM_MODEL"
echo "  LLM large  (http://localhost:$LLM_LARGE_PORT)  $LLM_LARGE_MODEL"
echo "  Embeddings (http://localhost:$EMBEDDING_PORT)  $EMBEDDING_MODEL"
echo ""
echo "Logs: $LOGS_DIR/"
echo "Stop: ./infrastructure/scripts/stop.sh"