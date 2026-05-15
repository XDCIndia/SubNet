#!/bin/bash

# Add peers to all local nodes from a file
# Usage: ./add-peers.sh <enodes-file> <count>

PEERS_FILE=${1:-bootnodes.txt}
COUNT=${2:-5}
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR/.."

source .env 2>/dev/null || true

GETH=${GETH_BINARY:-./geth}
NODES_DIR=${NODES_DIR:-nodes}

if [ ! -f "$PEERS_FILE" ]; then
    echo "ERROR: Peers file not found: $PEERS_FILE"
    exit 1
fi

echo "Adding peers from $PEERS_FILE to $COUNT nodes..."

for n in $(seq 1 $COUNT); do
    IPC="$NODES_DIR/node$n/geth.ipc"
    if [ -S "$IPC" ]; then
        while IFS= read -r enode; do
            [ -z "$enode" ] && continue
            $GETH --exec "admin.addPeer('$enode'); admin.addTrustedPeer('$enode')" \
                attach "$IPC" > /dev/null 2>&1 || true
        done < "$PEERS_FILE"
        echo "Node $n: peers added"
    else
        echo "Node $n: IPC not available"
    fi
done
