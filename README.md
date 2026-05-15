# XDC SubNet Node Launcher

Quickly spin up XDPoS V1 private-chain nodes on any server.

## Prerequisites

- Linux server with public IP
- `geth` binary with PR #598 (state-root divergence) and PR #601 (V1 fork-recovery race) fixes
- `genesis.json` matching your private chain
- SSH access to an existing canonical node (for bootnode discovery)

## Quick Start

```bash
git clone https://github.com/XDCIndia/SubNet.git
cd SubNet

# 1. Place your geth binary and genesis.json
cp /path/to/your/geth ./
cp /path/to/your/genesis.json ./

# 2. Configure
cp config/env.example .env
# Edit .env with your server's public IP, ethstats credentials, etc.

# 3. Generate keystores for N nodes
./scripts/generate-keys.sh 5

# 4. Initialize datadirs
./scripts/init-genesis.sh 5

# 5. Fetch bootnodes from canonical cluster
./scripts/fetch-bootnodes.sh root@canonical-server:12141 /root/workspace/xdc-private

# 6. Start cluster
./scripts/start-cluster.sh 5
```

## Directory Layout

```
SubNet/
├── geth                  # XDC geth binary (you provide)
├── genesis.json          # Chain genesis (you provide)
├── .env                  # Server-specific config
├── bootnodes.txt         # Canonical cluster enodes
├── nodes/
│   ├── node1/
│   │   ├── keystore/     # Account keystore
│   │   └── ...           # Chaindata (after init)
│   ├── node2/
│   └── ...
├── passwords/
│   ├── node1.pwd
│   └── ...
├── keystores/            # Backup of all keystores
├── logs/                 # Runtime logs
└── scripts/
    ├── generate-keys.sh
    ├── init-genesis.sh
    ├── fetch-bootnodes.sh
    ├── start-cluster.sh
    ├── stop-cluster.sh
    ├── status.sh
    └── add-peers.sh
```

## Environment Variables (.env)

| Variable | Description | Example |
|----------|-------------|---------|
| `PUB_IP` | Server public IP | `135.181.117.109` |
| `NETWORK_ID` | Chain ID | `99999` |
| `ETHSTATS_BASE` | Ethstats credentials | `xdc_openscan_stats_2026@stats.xdcindia.com:443` |
| `ETHSTATS_PREFIX` | Node name prefix | `XDC-Hetz2-Propose-Node` |
| `BASE_P2P_PORT` | Starting P2P port | `30401` |
| `BASE_RPC_PORT` | Starting RPC port | `8501` |
| `BASE_AUTH_PORT` | Starting auth RPC port | `9551` |
| `MAX_PEERS` | Max peers per node | `25` |
| `GETH_VERBOSITY` | Log level | `3` |

## Sync Monitoring

```bash
# Check block numbers
./scripts/status.sh

# Check peer counts
./scripts/status.sh peers

# Tail logs
./scripts/status.sh logs
```

## Adding to Existing Cluster

After your nodes are synced, harvest their enodes and add them to the canonical cluster's bootnodes:

```bash
./scripts/harvest-enodes.sh 5 > my-enodes.txt
# Copy my-enodes.txt to your canonical server and append to its bootnodes
```

## Proposing Masternodes

Once synced and funded, propose via the validator contract:

```bash
# From a funded node:
./scripts/propose.sh <node-num> <kyc-hash>
```

## License

MIT
