#!/usr/bin/env bash
#
# Vast.ai On-Start Script - HASH256 GPU Miner (Rust + OpenCL)
# ===========================================================
# Strategy: "Opsi A" - build from source on the instance.
# Pros: no CI needed, no docker hub.
# Cons: takes 8-15 min on first boot (Rust toolchain + compile).
#
# For faster startup, use the Docker image (Opsi B) via
# `Dockerfile` + `entrypoint.sh` in this folder.
#
# REQUIRED ENV VARS (set di Vast template):
#   RPC_URL         - Ethereum mainnet RPC URL
#   PRIVATE_KEY     - 0x + 64 hex chars (wallet disposable!)
#   PUBLIC_KEY      - SSH public key lo (Vast inject otomatis biasanya)
#
# OPTIONAL ENV VARS:
#   GPU             - "1" to enable GPU mining (default "1")
#   GPU_BATCH       - nonces per dispatch (default 4194304)
#   PRIORITY_GWEI   - EIP-1559 priority fee (default 5.0)
#   MAX_FEE_GWEI    - EIP-1559 max fee ceiling (default 100.0)
#   MINER_THREADS   - CPU threads (default = num_cpus)

set -e

echo "============================================"
echo "  HASH256 GPU Miner - Vast.ai Bootstrap"
echo "============================================"

LOG_FILE="/var/log/onstart.log"
exec > >(tee -a "$LOG_FILE") 2>&1

# --- 1. Validate env ---
if [ -z "${RPC_URL:-}" ]; then
  echo "[ERROR] RPC_URL env var tidak diset."
  exit 1
fi
if [ -z "${PRIVATE_KEY:-}" ]; then
  echo "[ERROR] PRIVATE_KEY env var tidak diset."
  exit 1
fi
if ! [[ "$PRIVATE_KEY" =~ ^0x[a-fA-F0-9]{64}$ ]]; then
  echo "[ERROR] PRIVATE_KEY format invalid (harus 0x + 64 hex chars)."
  exit 1
fi

# --- 2. Check GPU availability ---
echo "[STEP 1/6] Check GPU..."
if command -v nvidia-smi &>/dev/null; then
  nvidia-smi
else
  echo "[WARN] nvidia-smi tidak tersedia. GPU mining mungkin gagal, fallback ke CPU."
fi

# --- 3. Install build deps + OpenCL ICD ---
echo "[STEP 2/6] Install build dependencies..."
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y -qq \
  build-essential \
  pkg-config \
  libssl-dev \
  git \
  curl \
  ca-certificates \
  ocl-icd-opencl-dev \
  opencl-headers \
  clinfo \
  tmux \
  htop \
  >/dev/null

# Verify OpenCL ICD loads
echo "[INFO] OpenCL platforms available:"
clinfo -l || echo "[WARN] clinfo can't enumerate OpenCL. GPU mode may fail."

# --- 4. Install Rust toolchain ---
echo "[STEP 3/6] Install Rust toolchain..."
if ! command -v cargo &>/dev/null; then
  curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y --default-toolchain stable --profile minimal
  # shellcheck disable=SC1091
  . "$HOME/.cargo/env"
fi
. "$HOME/.cargo/env"
rustc --version
cargo --version

# --- 5. Clone + build miner ---
echo "[STEP 4/6] Clone & build hash-miner-rs (release, with gpu feature)..."
cd /opt
if [ ! -d "/opt/hash256-cli-with-gpu" ]; then
  git clone --depth 1 https://github.com/mrfunntastiic/hash256-cli-with-gpu.git
fi
cd /opt/hash256-cli-with-gpu

# Build (this takes a while — Rust + alloy is heavy)
cargo build --release --features gpu
echo "[OK] Build complete: $(ls -lh target/release/hash-miner-rs)"

# --- 6. Write .env ---
echo "[STEP 5/6] Write .env..."
cat > /opt/hash256-cli-with-gpu/.env <<EOF
PRIVATE_KEY=$PRIVATE_KEY
RPC_URL=$RPC_URL
GPU=${GPU:-1}
GPU_BATCH=${GPU_BATCH:-4194304}
PRIORITY_GWEI=${PRIORITY_GWEI:-5.0}
MAX_FEE_GWEI=${MAX_FEE_GWEI:-100.0}
MINER_THREADS=${MINER_THREADS:-}
EOF
chmod 600 /opt/hash256-cli-with-gpu/.env

# --- 7. Create systemd-style run wrapper ---
echo "[STEP 6/6] Setup runner..."
cat > /opt/hash256-cli-with-gpu/run.sh <<'RUNEOF'
#!/usr/bin/env bash
set -e
cd /opt/hash256-cli-with-gpu
# Load env
set -a
. ./.env
set +a
# Run binary
exec ./target/release/hash-miner-rs
RUNEOF
chmod +x /opt/hash256-cli-with-gpu/run.sh

# Install systemd service (Vast runs systemd in most templates)
if command -v systemctl &>/dev/null; then
  cat > /etc/systemd/system/hash-miner.service <<'SVCEOF'
[Unit]
Description=HASH256 GPU Miner
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
User=root
WorkingDirectory=/opt/hash256-cli-with-gpu
ExecStart=/opt/hash256-cli-with-gpu/run.sh
Restart=always
RestartSec=10
StandardOutput=append:/var/log/hash-miner.log
StandardError=append:/var/log/hash-miner.log

[Install]
WantedBy=multi-user.target
SVCEOF

  systemctl daemon-reload
  systemctl enable hash-miner.service
  systemctl start hash-miner.service
  echo "[OK] hash-miner.service started (systemd)"
  sleep 3
  systemctl status hash-miner.service --no-pager || true
else
  # Fallback: use tmux
  echo "[INFO] No systemd, starting miner in tmux..."
  tmux new-session -d -s miner '/opt/hash256-cli-with-gpu/run.sh 2>&1 | tee -a /var/log/hash-miner.log'
  echo "[OK] Miner running in tmux session 'miner'. Attach: tmux attach -t miner"
fi

echo ""
echo "============================================"
echo "  SETUP COMPLETE"
echo "  Check logs: tail -f /var/log/hash-miner.log"
echo "  Or: systemctl status hash-miner"
echo "  Or: tmux attach -t miner"
echo "============================================"
