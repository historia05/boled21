#!/usr/bin/env bash
#
# Entrypoint for HASH256 GPU miner Docker image (Vast.ai ready).
# - Inject SSH keys from env vars (Vast does this automatically)
# - Validate required env
# - Show GPU & OpenCL info
# - Start miner under supervision

set -e

echo "============================================"
echo "  HASH256 GPU Miner - Container Starting"
echo "============================================"

# --- 1. SSH setup ---
if [ -n "${PUBLIC_KEY:-}" ]; then
  echo "$PUBLIC_KEY" >> /root/.ssh/authorized_keys
  chmod 600 /root/.ssh/authorized_keys
  echo "[OK] SSH key installed (PUBLIC_KEY)."
fi
if [ -n "${SSH_PUBLIC_KEY:-}" ]; then
  echo "$SSH_PUBLIC_KEY" >> /root/.ssh/authorized_keys
  chmod 600 /root/.ssh/authorized_keys
  echo "[OK] SSH key installed (SSH_PUBLIC_KEY)."
fi

# Start sshd
service ssh start 2>/dev/null || /usr/sbin/sshd
echo "[OK] SSH daemon started."

# --- 2. Validate env ---
if [ -z "${RPC_URL:-}" ]; then
  echo "[ERROR] RPC_URL env var tidak diset."
  exit 1
fi
if [ -z "${PRIVATE_KEY:-}" ]; then
  echo "[ERROR] PRIVATE_KEY env var tidak diset."
  exit 1
fi
if ! [[ "$PRIVATE_KEY" =~ ^0x[a-fA-F0-9]{64}$ ]]; then
  echo "[ERROR] PRIVATE_KEY format invalid."
  exit 1
fi

# --- 3. GPU + OpenCL diagnostics ---
echo ""
echo "--- GPU Info ---"
if command -v nvidia-smi &>/dev/null; then
  nvidia-smi --query-gpu=name,driver_version,memory.total,temperature.gpu \
             --format=csv,noheader || echo "[WARN] nvidia-smi query failed"
else
  echo "[WARN] nvidia-smi not found"
fi

echo ""
echo "--- OpenCL Platforms ---"
clinfo -l 2>/dev/null || echo "[WARN] clinfo failed - GPU mode may not work"
echo ""

# --- 4. Export env for miner ---
export RPC_URL PRIVATE_KEY
export GPU="${GPU:-1}"
export GPU_BATCH="${GPU_BATCH:-4194304}"
export PRIORITY_GWEI="${PRIORITY_GWEI:-5.0}"
export MAX_FEE_GWEI="${MAX_FEE_GWEI:-100.0}"

if [ -n "${MINER_THREADS:-}" ]; then
  export MINER_THREADS
fi

echo "--- Miner Config ---"
echo "GPU:           $GPU"
echo "GPU_BATCH:     $GPU_BATCH"
echo "PRIORITY_GWEI: $PRIORITY_GWEI"
echo "MAX_FEE_GWEI:  $MAX_FEE_GWEI"
echo "RPC_URL:       $RPC_URL"
echo ""

# --- 5. Start miner with auto-restart loop ---
cd /opt/hash256-cli-with-gpu

echo "[OK] Starting miner with auto-restart loop..."
echo "Logs: /var/log/hash-miner.log"
echo ""

mkdir -p /var/log

# Run in background, capture logs, auto-restart on crash
(
  while true; do
    echo "[$(date -Iseconds)] Starting miner..." >> /var/log/hash-miner.log
    ./hash-miner-rs 2>&1 | tee -a /var/log/hash-miner.log || true
    echo "[$(date -Iseconds)] Miner exited (code $?), restarting in 10s..." >> /var/log/hash-miner.log
    sleep 10
  done
) &

MINER_PID=$!
echo "[OK] Miner loop PID: $MINER_PID"
echo ""
echo "============================================"
echo "  Container ready. Tailing miner logs..."
echo "  SSH: ssh root@<host> -p <port> -i <key>"
echo "  Logs: tail -f /var/log/hash-miner.log"
echo "============================================"
echo ""

# Tail logs to keep container alive
tail -F /var/log/hash-miner.log
