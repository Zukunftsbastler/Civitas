#!/usr/bin/env bash
# Civitas — Native ML-Services stoppen
#
# Beendet alle Prozesse, deren PIDs launch.sh unter .pids/ abgelegt hat.
# Lässt extern gestartete Apps (Draw Things, manuell gestartete CosyVoice)
# unberührt.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PIDS_DIR="$SCRIPT_DIR/.pids"

if [[ ! -d "$PIDS_DIR" ]]; then
    echo "Keine verwalteten ML-Prozesse gefunden."
    exit 0
fi

STOPPED=0
for pidfile in "$PIDS_DIR"/*.pid; do
    [[ -e "$pidfile" ]] || continue
    pid=$(cat "$pidfile")
    name=$(basename "$pidfile" .pid)

    if kill -0 "$pid" 2>/dev/null; then
        echo "→  Stoppe $name (PID $pid)..."
        kill "$pid"

        # Wait up to 10s for graceful shutdown
        for _ in {1..10}; do
            if ! kill -0 "$pid" 2>/dev/null; then
                break
            fi
            sleep 1
        done

        # Force-kill if still running
        if kill -0 "$pid" 2>/dev/null; then
            echo "  ⚠  $name reagiert nicht, sende SIGKILL..."
            kill -9 "$pid" 2>/dev/null || true
        fi

        STOPPED=$((STOPPED + 1))
    fi
    rm -f "$pidfile"
done

echo "✓  $STOPPED Services gestoppt."
echo "   (Draw Things und manuell gestartete CosyVoice-Instanzen bleiben unberührt.)"