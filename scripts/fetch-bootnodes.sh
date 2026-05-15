#!/bin/bash
set -e

# Fetch bootnodes from canonical cluster
# Usage: ./fetch-bootnodes.sh <ssh-host> <remote-dir>
# Example: ./fetch-bootnodes.sh root@65.21.27.213:12141 /root/workspace/xdc-private

SSH_HOST=$1
REMOTE_DIR=$2
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR/.."

if [ -z "$SSH_HOST" ] || [ -z "$REMOTE_DIR" ]; then
    echo "Usage: $0 <ssh-host> <remote-dir>"
    echo "Example: $0 root@65.21.27.213:12141 /root/workspace/xdc-private"
    exit 1
fi

echo "Fetching enodes from $SSH_HOST..."

# Try to get enodes from running nodes
BOOTNODES_FILE="bootnodes.txt"
> "$BOOTNODES_FILE"

# Extract enodes from canonical cluster's nodeInfo
for n in 1 2 3 4; do
    ENODE=$(ssh "$SSH_HOST" "cd $REMOTE_DIR && ./geth --exec 'admin.nodeInfo.enode' attach nodes/node$n/geth.ipc 2>/dev/null" | tr -d '"' | sed 's/?discport=0//')
    if [ -n "$ENODE" ] && [ "$ENODE" != "null" ]; then
        echo "$ENODE" >> "$BOOTNODES_FILE"
        echo "Found node$n: ${ENODE:0:80}..."
    fi
done

if [ ! -s "$BOOTNODES_FILE" ]; then
    echo "WARNING: Could not fetch enodes from running nodes."
    echo "Trying static bootnodes file on remote..."
    ssh "$SSH_HOST" "cat $REMOTE_DIR/bootnodes.txt 2>/dev/null || cat $REMOTE_DIR/hetz1-enodes.txt 2>/dev/null" > "$BOOTNODES_FILE" || true
fi

if [ -s "$BOOTNODES_FILE" ]; then
    echo "Bootnodes saved to $BOOTNODES_FILE ($(wc -l < "$BOOTNODES_FILE") entries)"
else
    echo "ERROR: Could not fetch any bootnodes."
    exit 1
fi
