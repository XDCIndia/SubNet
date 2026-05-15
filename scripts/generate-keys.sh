#!/bin/bash
set -e

# Generate keystores for N nodes
# Usage: ./generate-keys.sh <count>

COUNT=${1:-5}
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR/.."

source .env 2>/dev/null || { echo "No .env file found. Run: cp config/env.example .env"; exit 1; }

GETH=${GETH_BINARY:-./geth}
mkdir -p "$NODES_DIR" "$PASSWORDS_DIR" "$KEYSTORES_DIR"

echo "Generating $COUNT keystores..."

for i in $(seq 1 $COUNT); do
    NODE_DIR="$NODES_DIR/node$i"
    PWD_FILE="$PASSWORDS_DIR/node$i.pwd"
    KS_BACKUP="$KEYSTORES_DIR/node$i"
    
    mkdir -p "$NODE_DIR/keystore" "$KS_BACKUP"
    
    # Generate password
    PASSWORD="$(hostname)-node${i}-$(date +%s)"
    echo "$PASSWORD" > "$PWD_FILE"
    
    # Generate keystore in temp dir (geth creates nested keystore/ inside datadir)
    TMPDIR=$(mktemp -d)
    OUTPUT=$($GETH account new --datadir "$TMPDIR" --password "$PWD_FILE" 2>&1)
    ADDRESS=$(echo "$OUTPUT" | grep -oE '0x[0-9a-fA-F]{40}' | head -1 | tr '[:upper:]' '[:lower:]')
    
    if [ -z "$ADDRESS" ]; then
        echo "ERROR: Failed to generate keystore for node $i"
        rm -rf "$TMPDIR"
        exit 1
    fi
    
    # Move keystore from nested path geth creates
    KS_FILE=$(find "$TMPDIR" -name 'UTC--*' -type f | head -1)
    if [ -n "$KS_FILE" ]; then
        mv "$KS_FILE" "$NODE_DIR/keystore/"
        cp "$NODE_DIR/keystore"/UTC--* "$KS_BACKUP/"
    fi
    rm -rf "$TMPDIR"
    
    echo "Node $i: $ADDRESS"
done

echo "Done. Addresses saved above."
