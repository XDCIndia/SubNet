#!/bin/bash

# Check cluster status
# Usage: ./status.sh [blocks|peers|logs|sync]

MODE=${1:-all}
COUNT=5
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR/.."

source .env 2>/dev/null || true

BASE_RPC=${BASE_RPC_PORT:-8501}
GETH=${GETH_BINARY:-./geth}
NODES_DIR=${NODES_DIR:-nodes}
LOGS_DIR=${LOGS_DIR:-logs}

case "$MODE" in
    blocks|all)
        echo "=== Block Numbers ==="
        for n in $(seq 1 $COUNT); do
            RPC=$((BASE_RPC + n - 1))
            BLOCK=$(curl -s -X POST -H 'Content-Type: application/json' \
                --data '{"jsonrpc":"2.0","method":"eth_blockNumber","params":[],"id":1}' \
                "http://127.0.0.1:$RPC" 2>/dev/null | grep -oE '0x[0-9a-f]+' | head -1)
            if [ -n "$BLOCK" ]; then
                DEC=$(printf '%d' "$BLOCK" 2>/dev/null || echo "?")
                echo "Node $n (port $RPC): $BLOCK ($DEC)"
            else
                echo "Node $n (port $RPC): unreachable"
            fi
        done
        echo ""
        ;;
    peers|all)
        echo "=== Peer Counts ==="
        for n in $(seq 1 $COUNT); do
            PEERS=$($GETH --exec "net.peerCount" attach "$NODES_DIR/node$n/geth.ipc" 2>/dev/null || echo "?")
            echo "Node $n: $PEERS peers"
        done
        echo ""
        ;;
    logs)
        echo "=== Recent Logs ==="
        for n in $(seq 1 $COUNT); do
            echo "--- Node $n ---"
            tail -5 "$LOGS_DIR/node$n.log" 2>/dev/null || echo "no log"
        done
        ;;
    sync|all)
        echo "=== Sync Status ==="
        for n in $(seq 1 $COUNT); do
            SYNC=$($GETH --exec "eth.syncing" attach "$NODES_DIR/node$n/geth.ipc" 2>/dev/null || echo "unavailable")
            echo "Node $n: $SYNC"
        done
        ;;
esac
