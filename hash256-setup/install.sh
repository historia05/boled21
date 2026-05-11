#!/usr/bin/env bash
#
# HASH256 Miner - One-Shot Installer
# Target: Ubuntu 22.04 / 24.04 (fresh VPS)
#
# Usage:
#   wget https://YOUR_URL/install.sh
#   chmod +x install.sh
#   sudo ./install.sh
#

set -euo pipefail

# ----- Style helpers -----
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
CYAN='\033[0;36m'
NC='\033[0m'

info()  { echo -e "${CYAN}[INFO]${NC} $*"; }
ok()    { echo -e "${GREEN}[OK]${NC} $*"; }
warn()  { echo -e "${YELLOW}[WARN]${NC} $*"; }
err()   { echo -e "${RED}[ERROR]${NC} $*" >&2; }

# ----- Config -----
INSTALL_DIR="/opt/hash256-cli"
REPO_URL="https://github.com/mrfunntastiic/hash256-cli.git"
NODE_MAJOR="22"
PM2_APP_NAME="hash-miner"

# ----- Pre-flight checks -----
if [[ $EUID -ne 0 ]]; then
  err "Script ini harus dijalankan sebagai root. Pakai: sudo ./install.sh"
  exit 1
fi

if ! grep -qiE 'ubuntu|debian' /etc/os-release; then
  warn "Script ini dites di Ubuntu/Debian. OS lain mungkin gagal."
  read -rp "Lanjutkan? (y/N): " yn
  [[ "${yn,,}" != "y" ]] && exit 1
fi

# ----- Banner -----
cat <<'BANNER'

  _   _    _    ____  _   _ ____  ____   __
 | | | |  / \  / ___|| | | |___ \| ___| / /_
 | |_| | / _ \ \___ \| |_| | __) |___ \| '_ \
 |  _  |/ ___ \ ___) |  _  |/ __/ ___) | (_) |
 |_| |_/_/   \_\____/|_| |_|_____|____/ \___/

          One-Shot Installer (Ubuntu)

BANNER

info "Target install dir: $INSTALL_DIR"
echo ""

# ----- Step 1: Update system -----
info "Step 1/7: Update sistem..."
apt update -qq
apt upgrade -y -qq
ok "Sistem ter-update."

# ----- Step 2: Install base packages -----
info "Step 2/7: Install base packages (curl, git, nano, ufw, fail2ban)..."
DEBIAN_FRONTEND=noninteractive apt install -y -qq \
  curl git nano ca-certificates gnupg ufw fail2ban
ok "Base packages terinstall."

# ----- Step 3: Install Node.js -----
if command -v node &>/dev/null && node -v | grep -q "^v${NODE_MAJOR}"; then
  ok "Node.js v${NODE_MAJOR} sudah terinstall: $(node -v)"
else
  info "Step 3/7: Install Node.js ${NODE_MAJOR} LTS via NodeSource..."
  curl -fsSL "https://deb.nodesource.com/setup_${NODE_MAJOR}.x" | bash - >/dev/null
  apt install -y -qq nodejs
  ok "Node.js terinstall: $(node -v), npm: $(npm -v)"
fi

# ----- Step 4: Install PM2 -----
if command -v pm2 &>/dev/null; then
  ok "PM2 sudah terinstall: $(pm2 -v)"
else
  info "Step 4/7: Install PM2 globally..."
  npm install -g pm2 --silent
  ok "PM2 terinstall: $(pm2 -v)"
fi

# ----- Step 5: Clone repo -----
info "Step 5/7: Clone repo hash256-cli..."
if [[ -d "$INSTALL_DIR" ]]; then
  warn "$INSTALL_DIR sudah ada."
  read -rp "Hapus dan clone ulang? (y/N): " yn
  if [[ "${yn,,}" == "y" ]]; then
    pm2 delete "$PM2_APP_NAME" 2>/dev/null || true
    rm -rf "$INSTALL_DIR"
  fi
fi

if [[ ! -d "$INSTALL_DIR" ]]; then
  git clone --depth 1 "$REPO_URL" "$INSTALL_DIR"
fi

cd "$INSTALL_DIR"
info "Menjalankan npm install..."
npm install --silent --no-audit --no-fund
ok "Repo & dependencies siap."

# ----- Step 6: Setup .env -----
info "Step 6/7: Setup file .env"
echo ""

if [[ -f "$INSTALL_DIR/.env" ]]; then
  warn "File .env sudah ada."
  read -rp "Overwrite? (y/N): " yn
  [[ "${yn,,}" != "y" ]] && SKIP_ENV=1 || SKIP_ENV=0
else
  SKIP_ENV=0
fi

if [[ "${SKIP_ENV:-0}" -eq 0 ]]; then
  echo ""
  echo "Masukkan konfigurasi wallet & RPC."
  echo "Tekan ENTER di RPC_URL untuk pakai default publik."
  echo ""

  read -rp "RPC_URL [https://ethereum-rpc.publicnode.com]: " RPC_URL
  RPC_URL="${RPC_URL:-https://ethereum-rpc.publicnode.com}"

  # Private key input (hidden)
  while true; do
    read -rsp "PRIVATE_KEY (0x...): " PRIVATE_KEY
    echo ""
    if [[ -z "$PRIVATE_KEY" ]]; then
      err "Private key kosong. Ulangi."
      continue
    fi
    if [[ ! "$PRIVATE_KEY" =~ ^0x[a-fA-F0-9]{64}$ ]]; then
      err "Private key invalid. Harus 0x + 64 hex chars."
      continue
    fi
    break
  done

  cat > "$INSTALL_DIR/.env" <<EOF
RPC_URL=$RPC_URL
PRIVATE_KEY=$PRIVATE_KEY
EOF

  chmod 600 "$INSTALL_DIR/.env"
  ok ".env dibuat & dikunci permission 600."

  unset PRIVATE_KEY
fi

# ----- Step 7: Copy ecosystem config & start with PM2 -----
info "Step 7/7: Setup PM2..."

cat > "$INSTALL_DIR/ecosystem.config.js" <<'EOF'
module.exports = {
  apps: [
    {
      name: "hash-miner",
      script: "miner.js",
      cwd: __dirname,
      instances: 1,
      exec_mode: "fork",
      autorestart: true,
      max_restarts: 50,
      restart_delay: 5000,
      max_memory_restart: "500M",
      watch: false,
      time: true,
      env: {
        NODE_ENV: "production"
      },
      out_file: "./logs/out.log",
      error_file: "./logs/err.log",
      merge_logs: true
    }
  ]
};
EOF

mkdir -p "$INSTALL_DIR/logs"

pm2 delete "$PM2_APP_NAME" 2>/dev/null || true
pm2 start "$INSTALL_DIR/ecosystem.config.js"
pm2 save

# Setup pm2-logrotate
pm2 install pm2-logrotate >/dev/null 2>&1 || true
pm2 set pm2-logrotate:max_size 10M >/dev/null 2>&1 || true
pm2 set pm2-logrotate:retain 7 >/dev/null 2>&1 || true

# Setup auto-start on boot
STARTUP_CMD=$(pm2 startup systemd -u root --hp /root | tail -n 1)
if [[ "$STARTUP_CMD" == sudo* ]] || [[ "$STARTUP_CMD" == env* ]]; then
  eval "$STARTUP_CMD" || true
fi
pm2 save

ok "PM2 configured dengan auto-restart + logrotate."

# ----- Firewall (optional) -----
echo ""
read -rp "Enable firewall UFW (allow SSH only)? (Y/n): " yn
if [[ "${yn,,}" != "n" ]]; then
  ufw allow 22/tcp >/dev/null
  ufw --force enable >/dev/null
  ok "UFW enabled (port 22 allowed)."
fi

# ----- Done -----
echo ""
echo -e "${GREEN}============================================${NC}"
echo -e "${GREEN}  INSTALASI SELESAI${NC}"
echo -e "${GREEN}============================================${NC}"
echo ""
echo "Command yang sering dipakai:"
echo ""
echo "  pm2 status              # cek status miner"
echo "  pm2 logs hash-miner     # lihat log real-time"
echo "  pm2 restart hash-miner  # restart miner"
echo "  pm2 stop hash-miner     # stop miner"
echo "  pm2 monit               # monitor CPU/RAM"
echo ""
echo "Folder install: $INSTALL_DIR"
echo "File .env     : $INSTALL_DIR/.env (chmod 600)"
echo "Log output    : $INSTALL_DIR/logs/"
echo ""
echo "Cek saldo HASH lo:"
echo "  https://etherscan.io/token/0xAC7b5d06fa1e77D08aea40d46cB7C5923A87A0cc"
echo ""
echo "Miner sekarang jalan di background. Happy mining!"
echo ""
