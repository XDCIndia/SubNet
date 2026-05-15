#!/bin/bash

# Stop all running nodes
# Usage: ./stop-cluster.sh <count>

COUNT=${1:-5}
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR/.."

source .env 2>/dev/null || true

LOGS_DIR=${LOGS_DIR:-logs}

echo "Stopping $COUNT nodes..."

for i in $(seq 1 $COUNT); do
    PID_FILE="$LOGS_DIR/node$i.pid"
    if [ -f "$PID_FILE" ]; then
        PID=$(cat "$PID_FILE")
        if kill "$PID" 2>/dev/null; then
            echo "Node $i stopped (pid $PID)"
        else
            echo "Node $i not running"
        fi
        rm -f "$PID_FILE"
    else
        echo "Node $i: no pid file"
    fi
done

echo "Done."
