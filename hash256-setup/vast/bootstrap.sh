#!/usr/bin/env bash
#
# Bootstrap helper buat jalanin HASH256 miner di Vast.ai
# Dipakai saat lo MANUAL SSH ke instance kalau on-start script gagal.
#
# Usage:
#   curl -fsSL https://raw.githubusercontent.com/historia05/boled21/hash256-setup/hash256-setup/vast/bootstrap.sh | bash
#
# Atau upload ke instance lalu:
#   chmod +x bootstrap.sh
#   RPC_URL=... PRIVATE_KEY=... ./bootstrap.sh
#

set -e

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

info()  { echo -e "${GREEN}[INFO]${NC} $*"; }
err()   { echo -e "${RED}[ERROR]${NC} $*" >&2; }
warn()  { echo -e "${YELLOW}[WARN]${NC} $*"; }

echo "========================================"
echo "  HASH256 Miner Bootstrap - Vast.ai"
echo "========================================"

# Validate env vars
if [ -z "${RPC_URL:-}" ]; then
  err "RPC_URL env var kosong. Jalankan:"
  err "  RPC_URL='https://...' PRIVATE_KEY='0x...' bash bootstrap.sh"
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

# Install deps kalau belum ada
if ! command -v git &>/dev/null; then
  info "Install git..."
  apt-get update -qq && apt-get install -y -qq git curl ca-certificates >/dev/null
fi

if ! command -v node &>/dev/null; then
  info "Install Node.js 22..."
  curl -fsSL https://deb.nodesource.com/setup_22.x | bash - >/dev/null
  apt-get install -y -qq nodejs
fi

if ! command -v pm2 &>/dev/null; then
  info "Install PM2..."
  npm install -g pm2 pm2-logrotate --silent
fi

# Clone / update repo
if [ ! -d /opt/hash256-cli ]; then
  info "Clone hash256-cli..."
  git clone --depth 1 https://github.com/mrfunntastiic/hash256-cli.git /opt/hash256-cli
fi

cd /opt/hash256-cli
info "Install deps..."
npm install --omit=dev --no-audit --no-fund --silent
mkdir -p logs

# Write .env
info "Write .env..."
cat > .env <<EOF
RPC_URL=$RPC_URL
PRIVATE_KEY=$PRIVATE_KEY
EOF
chmod 600 .env

# Write ecosystem config
cat > ecosystem.config.js <<'EOF'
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

# Sanity check - cek state kontrak
info "Check contract state..."
if ! timeout 30 npm run check 2>&1 | head -20; then
  warn "Contract state check gagal/timeout. RPC mungkin lambat, tapi lanjut start miner."
fi

# PM2 setup
pm2 install pm2-logrotate >/dev/null 2>&1 || true
pm2 set pm2-logrotate:max_size 10M >/dev/null 2>&1 || true
pm2 set pm2-logrotate:retain 7 >/dev/null 2>&1 || true

pm2 delete hash-miner 2>/dev/null || true
pm2 start ecosystem.config.js
pm2 save

echo ""
pm2 status
echo ""
echo "========================================"
info "Miner running. Commands:"
echo "  pm2 logs hash-miner       # lihat log"
echo "  pm2 status                # cek status"
echo "  pm2 restart hash-miner    # restart"
echo "========================================"
