#!/bin/bash

# Propose a node as masternode candidate
# Usage: ./propose.sh <node-num> <kyc-hash>

NODE_NUM=$1
KYC_HASH=${2:-kyc}
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR/.."

source .env 2>/dev/null || true

GETH=${GETH_BINARY:-./geth}
NODES_DIR=${NODES_DIR:-nodes}
PASSWORDS_DIR=${PASSWORDS_DIR:-passwords}
BASE_RPC=${BASE_RPC_PORT:-8501}
RPC=$((BASE_RPC + NODE_NUM - 1))

if [ -z "$NODE_NUM" ]; then
    echo "Usage: $0 <node-num> [<kyc-hash>]"
    exit 1
fi

DATA="$NODES_DIR/node$NODE_NUM"
PWD_FILE="$PASSWORDS_DIR/node$NODE_NUM.pwd"
KS_FILE=$(ls "$DATA/keystore/" 2>/dev/null | head -1)
ADDR=$(echo "$KS_FILE" | awk -F'--' '{print $3}')

echo "Proposing node $NODE_NUM (0x$ADDR) with KYC $KYC_HASH"
echo "RPC endpoint: http://127.0.0.1:$RPC"
echo ""
echo "Run this from a funded node:"
echo "  ./send-propose $DATA/keystore/$KS_FILE $PWD_FILE 0x$ADDR $KYC_HASH"
