#!/bin/bash
set -e

# Start XDC node cluster
# Usage: ./start-cluster.sh <count>

COUNT=${1:-5}
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR/.."

source .env 2>/dev/null || { echo "No .env file found. Run: cp config/env.example .env"; exit 1; }

GETH=${GETH_BINARY:-./geth}
PUB_IP=${PUB_IP:-$(curl -s ifconfig.me)}
NETWORK_ID=${NETWORK_ID:-99999}
ETHSTATS_BASE=${ETHSTATS_BASE:-}
ETHSTATS_PREFIX=${ETHSTATS_PREFIX:-XDC-SubNet-Node}
BASE_P2P=${BASE_P2P_PORT:-30401}
BASE_RPC=${BASE_RPC_PORT:-8501}
BASE_AUTH=${BASE_AUTH_PORT:-9551}
MAX_PEERS=${MAX_PEERS:-25}
SYNC_MODE=${SYNC_MODE:-full}
GC_MODE=${GC_MODE:-archive}
VERBOSITY=${GETH_VERBOSITY:-3}
GASPRICE=${MINER_GASPRICE:-1}

mkdir -p "$LOGS_DIR"

# Read bootnodes
PEERS=""
if [ -f bootnodes.txt ]; then
    PEERS=$(cat bootnodes.txt | tr '\n' ',' | sed 's/,$//')
fi

start_node() {
    local N=$1
    local P2P=$((BASE_P2P + N - 1))
    local RPC=$((BASE_RPC + N - 1))
    local AUTH=$((BASE_AUTH + N - 1))
    local DATA="$NODES_DIR/node$N"
    local PWD_FILE="$PASSWORDS_DIR/node$N.pwd"
    
    if [ ! -f "$PWD_FILE" ]; then
        echo "ERROR: Password file not found: $PWD_FILE"
        exit 1
    fi
    
    local KS_FILE=$(ls "$DATA/keystore/" 2>/dev/null | head -1)
    if [ -z "$KS_FILE" ]; then
        echo "ERROR: No keystore found in $DATA/keystore/"
        exit 1
    fi
    local ADDR=$(echo "$KS_FILE" | awk -F'--' '{print $3}')
    
    local ETHSTATS_ARG=""
    if [ -n "$ETHSTATS_BASE" ]; then
        ETHSTATS_ARG="--ethstats \"${ETHSTATS_PREFIX}${N}:${ETHSTATS_BASE}\""
    fi
    
    local BOOTNODES_ARG=""
    if [ -n "$PEERS" ]; then
        BOOTNODES_ARG="--bootnodes \"$PEERS\""
    fi
    
    echo "Starting node $N (p2p=$P2P rpc=$RPC auth=$AUTH addr=0x$ADDR)"
    
    XDC_MINER_PASSWORD=$(cat "$PWD_FILE") \
    setsid nohup "$GETH" \
        --datadir "$DATA" \
        --networkid "$NETWORK_ID" \
        --port "$P2P" \
        --nat "extip:$PUB_IP" \
        $BOOTNODES_ARG \
        --http --http.addr 0.0.0.0 --http.port "$RPC" \
        --http.api eth,net,web3,debug,txpool,xdpos,admin,miner \
        --http.corsdomain '*' --http.vhosts '*' \
        --ws --ws.addr 0.0.0.0 --ws.port "$RPC" \
        --ws.api eth,net,web3,debug,txpool,xdpos \
        --authrpc.port "$AUTH" \
        --maxpeers "$MAX_PEERS" \
        --datadir.minfreedisk 0 --syncmode "$SYNC_MODE" --gcmode "$GC_MODE" \
        --mine --miner.etherbase "0x$ADDR" \
        --miner.pending.feeRecipient "0x$ADDR" \
        --miner.gasprice "$GASPRICE" \
        --unlock "0x$ADDR" --password "$PWD_FILE" \
        --allow-insecure-unlock \
        $ETHSTATS_ARG \
        --verbosity "$VERBOSITY" \
        > "$LOGS_DIR/node$N.log" 2>&1 < /dev/null &
    echo $! > "$LOGS_DIR/node$N.pid"
}

# Stop existing nodes
for i in $(seq 1 $COUNT); do
    if [ -f "$LOGS_DIR/node$i.pid" ]; then
        kill "$(cat "$LOGS_DIR/node$i.pid")" 2>/dev/null || true
        rm -f "$LOGS_DIR/node$i.pid"
    fi
done

sleep 1

# Start nodes
for i in $(seq 1 $COUNT); do
    start_node $i
    sleep 1
done

# Post-start: add peers via IPC
sleep 8
if [ -f bootnodes.txt ]; then
    for i in $(seq 1 $COUNT); do
        while IFS= read -r enode; do
            [ -z "$enode" ] && continue
            "$GETH" --exec "admin.addPeer('$enode'); admin.addTrustedPeer('$enode')" \
                attach "$NODES_DIR/node$i/geth.ipc" > /dev/null 2>&1 || true
        done < bootnodes.txt
    done
fi

echo "Cluster started. $COUNT nodes running."
echo "Check status: ./scripts/status.sh"
