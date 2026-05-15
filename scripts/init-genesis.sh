#!/bin/bash
set -e

# Initialize datadirs with genesis
# Usage: ./init-genesis.sh <count>

COUNT=${1:-5}
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR/.."

source .env 2>/dev/null || { echo "No .env file found. Run: cp config/env.example .env"; exit 1; }

GETH=${GETH_BINARY:-./geth}
GENESIS=${GENESIS_FILE:-genesis.json}

if [ ! -f "$GETH" ]; then
    echo "ERROR: geth binary not found at $GETH"
    exit 1
fi

if [ ! -f "$GENESIS" ]; then
    echo "ERROR: genesis.json not found at $GENESIS"
    exit 1
fi

echo "Initializing $COUNT nodes with genesis..."

for i in $(seq 1 $COUNT); do
    NODE_DIR="$NODES_DIR/node$i"
    mkdir -p "$NODE_DIR"
    
    echo -n "Node $i: "
    $GETH --datadir "$NODE_DIR" init "$GENESIS" 2>&1 | grep "Successfully wrote genesis state" || {
        echo "FAILED"
        exit 1
    }
done

echo "All nodes initialized."
