#!/usr/bin/env bash
#
# Entrypoint untuk Docker image hash256-miner di Vast.ai
# - Setup SSH authorized_keys dari env var PUBLIC_KEY (Vast.ai inject-kan SSH key lo)
# - Write .env dari env vars RPC_URL & PRIVATE_KEY
# - Start PM2 + miner
# - Keep container alive

set -e

echo "========================================"
echo "  HASH256 Miner - Container Starting"
echo "========================================"

# 1. Setup SSH (Vast.ai butuh SSH agar lo bisa connect)
if [ -n "${PUBLIC_KEY:-}" ]; then
  echo "$PUBLIC_KEY" >> /root/.ssh/authorized_keys
  chmod 600 /root/.ssh/authorized_keys
  echo "[OK] SSH key installed from PUBLIC_KEY env."
fi

# Vast.ai juga kadang inject SSH_PUBLIC_KEY
if [ -n "${SSH_PUBLIC_KEY:-}" ]; then
  echo "$SSH_PUBLIC_KEY" >> /root/.ssh/authorized_keys
  chmod 600 /root/.ssh/authorized_keys
  echo "[OK] SSH key installed from SSH_PUBLIC_KEY env."
fi

# Start SSH daemon
service ssh start || /usr/sbin/sshd
echo "[OK] SSH daemon started."

# 2. Validate required env vars
if [ -z "${RPC_URL:-}" ]; then
  echo "[ERROR] RPC_URL env var tidak diset!"
  echo "Set di Vast.ai template → Environment Variables."
  exit 1
fi

if [ -z "${PRIVATE_KEY:-}" ]; then
  echo "[ERROR] PRIVATE_KEY env var tidak diset!"
  echo "Set di Vast.ai template → Environment Variables."
  exit 1
fi

# Validate private key format
if ! [[ "$PRIVATE_KEY" =~ ^0x[a-fA-F0-9]{64}$ ]]; then
  echo "[ERROR] PRIVATE_KEY format invalid (harus 0x + 64 hex chars)."
  exit 1
fi

# 3. Write .env
cat > /opt/hash256-cli/.env <<EOF
RPC_URL=$RPC_URL
PRIVATE_KEY=$PRIVATE_KEY
EOF
chmod 600 /opt/hash256-cli/.env
echo "[OK] .env written and locked."

# 4. Setup PM2 log rotation
pm2 install pm2-logrotate >/dev/null 2>&1 || true
pm2 set pm2-logrotate:max_size 10M >/dev/null 2>&1 || true
pm2 set pm2-logrotate:retain 7 >/dev/null 2>&1 || true

# 5. Start miner
cd /opt/hash256-cli
pm2 start ecosystem.config.js
pm2 save
echo "[OK] Miner started via PM2."

# 6. Show status
pm2 status
echo ""
echo "========================================"
echo "  Container ready. Tailing logs..."
echo "  SSH ke container: pm2 logs hash-miner"
echo "========================================"

# 7. Keep container alive dan tail logs
pm2 logs --lines 0 --raw
