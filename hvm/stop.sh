#!/bin/bash
# PVM Panel - Stop Script

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PID_FILE="$SCRIPT_DIR/pvm-panel.pid"

if [ ! -f "$PID_FILE" ]; then
    echo "[PVM] Panel is not running (no PID file found)"
    exit 0
fi

PID=$(cat "$PID_FILE")

if kill -0 "$PID" 2>/dev/null; then
    echo "[PVM] Stopping PVM Panel (PID: $PID)..."
    kill -TERM "$PID"

    # Wait up to 10s for graceful shutdown
    for i in $(seq 1 10); do
        if ! kill -0 "$PID" 2>/dev/null; then
            break
        fi
        sleep 1
    done

    # Force kill if still running
    if kill -0 "$PID" 2>/dev/null; then
        echo "[PVM] Force killing..."
        kill -KILL "$PID"
    fi

    rm -f "$PID_FILE"
    echo "[PVM] Panel stopped."
else
    echo "[PVM] Panel is not running (stale PID: $PID)"
    rm -f "$PID_FILE"
fi
