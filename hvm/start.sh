#!/bin/bash
# PVM Panel - Start Script
# Starts the panel in the background using nohup

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PID_FILE="$SCRIPT_DIR/pvm-panel.pid"
LOG_FILE="$SCRIPT_DIR/pvm-panel.log"
PYTHON="${PYTHON:-python3}"

cd "$SCRIPT_DIR" || exit 1

# Check if already running
if [ -f "$PID_FILE" ]; then
    PID=$(cat "$PID_FILE")
    if kill -0 "$PID" 2>/dev/null; then
        echo "[PVM] Panel is already running (PID: $PID)"
        exit 0
    else
        echo "[PVM] Stale PID file found, cleaning up..."
        rm -f "$PID_FILE"
    fi
fi

# Load .env if present
if [ -f "$SCRIPT_DIR/.env" ]; then
    set -a
    source "$SCRIPT_DIR/.env"
    set +a
fi

PORT="${PORT:-5000}"

echo "[PVM] Starting PVM Panel on port $PORT..."
nohup "$PYTHON" hvm.py >> "$LOG_FILE" 2>&1 &
PID=$!
echo $PID > "$PID_FILE"

# Wait briefly and confirm it started
sleep 2
if kill -0 "$PID" 2>/dev/null; then
    echo "[PVM] Panel started successfully (PID: $PID)"
    echo "[PVM] Log: $LOG_FILE"
    echo "[PVM] URL: http://0.0.0.0:$PORT"
else
    echo "[PVM] ERROR: Panel failed to start. Check $LOG_FILE"
    rm -f "$PID_FILE"
    exit 1
fi
