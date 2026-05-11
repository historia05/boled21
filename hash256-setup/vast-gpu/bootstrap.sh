#!/usr/bin/env bash
#
# Manual recovery/setup script — jalankan kalau on-start gagal atau lo mau
# re-install manual setelah SSH ke instance Vast.ai.
#
# Usage:
#   RPC_URL="https://..." PRIVATE_KEY="0x..." bash bootstrap.sh
#
# Or one-shot:
#   curl -fsSL https://raw.githubusercontent.com/historia05/boled21/hash256-setup/hash256-setup/vast-gpu/bootstrap.sh \
#     | RPC_URL="..." PRIVATE_KEY="0x..." bash

set -e

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

info()  { echo -e "${GREEN}[INFO]${NC} $*"; }
err()   { echo -e "${RED}[ERROR]${NC} $*" >&2; }
warn()  { echo -e "${YELLOW}[WARN]${NC} $*"; }

echo "================================================"
echo "  HASH256 GPU Miner Bootstrap (Vast.ai)"
echo "================================================"

# --- Validate ---
if [ -z "${RPC_URL:-}" ]; then
  err "RPC_URL env var kosong."
  err "Usage: RPC_URL='...' PRIVATE_KEY='0x...' bash bootstrap.sh"
  exit 1
fi
if [ -z "${PRIVATE_KEY:-}" ]; then
  err "PRIVATE_KEY env var kosong."
  exit 1
fi
if ! [[ "$PRIVATE_KEY" =~ ^0x[a-fA-F0-9]{64}$ ]]; then
  err "PRIVATE_KEY format invalid (harus 0x + 64 hex)."
  exit 1
fi

# --- Install deps ---
info "Install build deps..."
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y -qq \
  build-essential pkg-config libssl-dev \
  git curl ca-certificates \
  ocl-icd-opencl-dev opencl-headers clinfo \
  tmux htop >/dev/null

# --- GPU check ---
info "Check GPU..."
if command -v nvidia-smi &>/dev/null; then
  nvidia-smi --query-gpu=name,driver_version --format=csv,noheader
else
  warn "nvidia-smi not found — mungkin bukan GPU instance"
fi

info "OpenCL platforms:"
clinfo -l 2>/dev/null || warn "clinfo gagal"

# --- Install Rust ---
if ! command -v cargo &>/dev/null; then
  info "Install Rust toolchain..."
  curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | \
    sh -s -- -y --default-toolchain stable --profile minimal
  # shellcheck disable=SC1091
  . "$HOME/.cargo/env"
fi
. "$HOME/.cargo/env"
info "Rust: $(rustc --version)"

# --- Clone + build ---
cd /opt
if [ ! -d "/opt/hash256-cli-with-gpu" ]; then
  info "Clone repo..."
  git clone --depth 1 https://github.com/mrfunntastiic/hash256-cli-with-gpu.git
fi
cd /opt/hash256-cli-with-gpu

info "Build (ini butuh 5-15 menit, sabar)..."
cargo build --release --features gpu

# --- Config ---
info "Write .env..."
cat > .env <<EOF
PRIVATE_KEY=$PRIVATE_KEY
RPC_URL=$RPC_URL
GPU=${GPU:-1}
GPU_BATCH=${GPU_BATCH:-4194304}
PRIORITY_GWEI=${PRIORITY_GWEI:-5.0}
MAX_FEE_GWEI=${MAX_FEE_GWEI:-100.0}
${MINER_THREADS:+MINER_THREADS=$MINER_THREADS}
EOF
chmod 600 .env

# --- Run wrapper ---
cat > run.sh <<'RUNEOF'
#!/usr/bin/env bash
set -e
cd /opt/hash256-cli-with-gpu
set -a
. ./.env
set +a
exec ./target/release/hash-miner-rs
RUNEOF
chmod +x run.sh

# --- Systemd or tmux ---
if command -v systemctl &>/dev/null && [ -d /etc/systemd/system ]; then
  info "Setup systemd service..."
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
  systemctl restart hash-miner.service
  sleep 2
  systemctl status hash-miner.service --no-pager || true
  info "Service started. Logs: journalctl -u hash-miner -f"
else
  info "No systemd, using tmux..."
  tmux kill-session -t miner 2>/dev/null || true
  tmux new-session -d -s miner '/opt/hash256-cli-with-gpu/run.sh 2>&1 | tee -a /var/log/hash-miner.log'
  info "Tmux session 'miner' started. Attach: tmux attach -t miner"
fi

echo ""
echo "================================================"
info "SETUP COMPLETE"
echo "  Commands:"
echo "    tail -f /var/log/hash-miner.log         # lihat log"
echo "    systemctl status hash-miner             # cek status (systemd)"
echo "    systemctl restart hash-miner            # restart"
echo "    tmux attach -t miner                    # attach live (tmux)"
echo "================================================"
