#!/bin/bash
# PVM Panel - Status Script

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PID_FILE="$SCRIPT_DIR/pvm-panel.pid"
LOG_FILE="$SCRIPT_DIR/pvm-panel.log"

echo "========================================"
echo "  PVM Panel - Status"
echo "========================================"

if [ -f "$PID_FILE" ]; then
    PID=$(cat "$PID_FILE")
    if kill -0 "$PID" 2>/dev/null; then
        echo "  Status : RUNNING"
        echo "  PID    : $PID"
        # Show memory usage
        MEM=$(ps -o rss= -p "$PID" 2>/dev/null | awk '{printf "%.1f MB", $1/1024}')
        echo "  Memory : $MEM"
        # Show uptime
        START=$(ps -o lstart= -p "$PID" 2>/dev/null)
        echo "  Started: $START"
    else
        echo "  Status : STOPPED (stale PID file)"
    fi
else
    echo "  Status : STOPPED"
fi

# Load .env for port
if [ -f "$SCRIPT_DIR/.env" ]; then
    PORT=$(grep -E '^PORT=' "$SCRIPT_DIR/.env" | cut -d= -f2 | tr -d ' ')
fi
PORT="${PORT:-5000}"
echo "  Port   : $PORT"

# Show last 10 log lines
if [ -f "$LOG_FILE" ]; then
    echo ""
    echo "--- Last 10 log lines ---"
    tail -n 10 "$LOG_FILE"
fi
echo "========================================"
