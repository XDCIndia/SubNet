#!/bin/bash

# Harvest enodes from running local nodes
# Usage: ./harvest-enodes.sh <count>

COUNT=${1:-5}
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR/.."

source .env 2>/dev/null || true

GETH=${GETH_BINARY:-./geth}
NODES_DIR=${NODES_DIR:-nodes}
PUB_IP=${PUB_IP:-$(curl -s ifconfig.me)}
BASE_P2P=${BASE_P2P_PORT:-30401}

for n in $(seq 1 $COUNT); do
    IPC="$NODES_DIR/node$n/geth.ipc"
    if [ -S "$IPC" ]; then
        ENODE=$($GETH --exec 'admin.nodeInfo.enode' attach "$IPC" 2>/dev/null | tr -d '"' | sed 's/?discport=0//')
        if [ -n "$ENODE" ] && [ "$ENODE" != "null" ]; then
            # Replace localhost/127.0.0.1 with public IP
            ENODE=$(echo "$ENODE" | sed "s/127\.0\.0\.1/$PUB_IP/g" | sed "s/\[::\]/$PUB_IP/g")
            echo "$ENODE"
        fi
    fi
done
