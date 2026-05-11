#!/usr/bin/env bash
#
# Vast.ai On-Start Script - HASH256 Miner (Opsi A: no custom image)
# ===================================================================
# Pakai script ini kalau lo gak mau build Docker image sendiri.
# Paste isi script ini ke template Vast.ai → On-start Script.
# Template Docker Repository: node:22-slim
#
# Required env vars (set di template Vast.ai → Environment Variables):
#   RPC_URL     - Ethereum mainnet RPC URL
#   PRIVATE_KEY - 0x + 64 hex chars

set -e

echo "========================================"
echo "  HASH256 Miner - Vast.ai Bootstrap"
echo "========================================"

# --- 1. Validate env vars ---
if [ -z "${RPC_URL:-}" ]; then
  echo "[ERROR] RPC_URL env var tidak diset di template Vast.ai."
  exit 1
fi

if [ -z "${PRIVATE_KEY:-}" ]; then
  echo "[ERROR] PRIVATE_KEY env var tidak diset di template Vast.ai."
  exit 1
fi

if ! [[ "$PRIVATE_KEY" =~ ^0x[a-fA-F0-9]{64}$ ]]; then
  echo "[ERROR] PRIVATE_KEY format invalid."
  exit 1
fi

# --- 2. Install base packages ---
echo "[STEP 1/5] Install dependencies..."
apt-get update -qq
apt-get install -y -qq git curl ca-certificates >/dev/null

# --- 3. Install PM2 ---
echo "[STEP 2/5] Install PM2..."
npm install -g pm2 pm2-logrotate --silent

# --- 4. Clone repo ---
echo "[STEP 3/5] Clone hash256-cli..."
cd /opt
if [ ! -d "/opt/hash256-cli" ]; then
  git clone --depth 1 https://github.com/mrfunntastiic/hash256-cli.git
fi
cd /opt/hash256-cli
npm install --omit=dev --no-audit --no-fund --silent
mkdir -p logs

# --- 5. Write .env ---
echo "[STEP 4/5] Configure .env..."
cat > /opt/hash256-cli/.env <<EOF
RPC_URL=$RPC_URL
PRIVATE_KEY=$PRIVATE_KEY
EOF
chmod 600 /opt/hash256-cli/.env

# --- 6. PM2 ecosystem config ---
cat > /opt/hash256-cli/ecosystem.config.js <<'EOF'
module.exports = {
  apps: [{
    name: "hash-miner",
    script: "miner.js",
    cwd: "/opt/hash256-cli",
    instances: 1,
    exec_mode: "fork",
    autorestart: true,
    max_restarts: 50,
    restart_delay: 5000,
    max_memory_restart: "500M",
    watch: false,
    time: true,
    out_file: "/opt/hash256-cli/logs/out.log",
    error_file: "/opt/hash256-cli/logs/err.log",
    merge_logs: true
  }]
};
EOF

# --- 7. Start miner ---
echo "[STEP 5/5] Start miner via PM2..."
pm2 install pm2-logrotate >/dev/null 2>&1 || true
pm2 set pm2-logrotate:max_size 10M >/dev/null 2>&1 || true
pm2 set pm2-logrotate:retain 7 >/dev/null 2>&1 || true

pm2 start /opt/hash256-cli/ecosystem.config.js
pm2 save

pm2 status

echo ""
echo "========================================"
echo "  Miner started. Check logs:"
echo "  pm2 logs hash-miner"
echo "========================================"
