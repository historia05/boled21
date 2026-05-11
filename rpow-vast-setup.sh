#!/usr/bin/env bash
# rpow-vast-setup.sh
# One-shot setup script for running stablemarkk/rpow_cli_miner on a fresh
# Vast.ai instance (Ubuntu 20.04/22.04 with NVIDIA CUDA base image).
#
# Usage (on the VPS, after SSH-ing in):
#   curl -fsSL <raw-url>/rpow-vast-setup.sh -o setup.sh && bash setup.sh
# or just paste the contents into the shell.

set -euo pipefail

log()  { printf '\033[1;36m[rpow-setup]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[rpow-setup]\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[1;31m[rpow-setup]\033[0m %s\n' "$*" >&2; exit 1; }

REPO_URL="https://github.com/stablemarkk/rpow_cli_miner.git"
REPO_DIR="${HOME}/rpow_cli_miner"

# ---------------------------------------------------------------------------
# 1. APT packages
# ---------------------------------------------------------------------------
log "Updating apt and installing base packages..."
export DEBIAN_FRONTEND=noninteractive
apt-get update -y
apt-get install -y --no-install-recommends \
    git curl ca-certificates build-essential \
    ocl-icd-opencl-dev clinfo tmux pciutils

# ---------------------------------------------------------------------------
# 2. Node.js 20.x via NodeSource
# ---------------------------------------------------------------------------
if ! command -v node >/dev/null 2>&1 || [[ "$(node -v | cut -c2- | cut -d. -f1)" -lt 18 ]]; then
    log "Installing Node.js 20.x..."
    curl -fsSL https://deb.nodesource.com/setup_20.x | bash -
    apt-get install -y nodejs
else
    log "Node.js already present: $(node -v)"
fi

# ---------------------------------------------------------------------------
# 3. Verify NVIDIA driver + OpenCL ICD
# ---------------------------------------------------------------------------
log "Checking nvidia-smi..."
if ! command -v nvidia-smi >/dev/null 2>&1; then
    warn "nvidia-smi not found. If this VPS does NOT have a GPU, that's fine; GPU engine will be skipped."
    HAS_GPU=0
else
    nvidia-smi | head -n 15 || true
    HAS_GPU=1
fi

log "Checking OpenCL ICD registration..."
mkdir -p /etc/OpenCL/vendors
if [[ "$HAS_GPU" == "1" && ! -s /etc/OpenCL/vendors/nvidia.icd ]]; then
    warn "No nvidia.icd found, creating one pointing at libnvidia-opencl.so.1"
    echo "libnvidia-opencl.so.1" > /etc/OpenCL/vendors/nvidia.icd
fi

log "clinfo -l output:"
clinfo -l || warn "clinfo reported no platforms. GPU mining may fail."

# ---------------------------------------------------------------------------
# 4. Clone repo (idempotent)
# ---------------------------------------------------------------------------
if [[ -d "$REPO_DIR/.git" ]]; then
    log "Repo already cloned at $REPO_DIR, pulling latest..."
    git -C "$REPO_DIR" pull --ff-only || warn "git pull failed, continuing with existing checkout"
else
    log "Cloning $REPO_URL -> $REPO_DIR"
    git clone "$REPO_URL" "$REPO_DIR"
fi

cd "$REPO_DIR"
chmod +x build-native.sh build-gpu.sh

# ---------------------------------------------------------------------------
# 5. Build native (CPU) miner
# ---------------------------------------------------------------------------
log "Building native CPU miner..."
./build-native.sh
if [[ -f rpow-native-miner ]]; then
    mv -f rpow-native-miner rpow-native-miner.exe
fi
chmod +x rpow-native-miner.exe
log "Native miner built: $(ls -lh rpow-native-miner.exe | awk '{print $5}')"

# ---------------------------------------------------------------------------
# 6. Build GPU (OpenCL) miner, if we have a GPU
# ---------------------------------------------------------------------------
if [[ "$HAS_GPU" == "1" ]]; then
    log "Building GPU OpenCL miner..."
    if ./build-gpu.sh; then
        if [[ -f rpow-gpu-miner ]]; then
            mv -f rpow-gpu-miner rpow-gpu-miner.exe
        fi
        chmod +x rpow-gpu-miner.exe
        log "GPU miner built: $(ls -lh rpow-gpu-miner.exe | awk '{print $5}')"
    else
        warn "GPU build failed, will fall back to CPU engine."
    fi
else
    warn "Skipping GPU build (no GPU detected)."
fi

# ---------------------------------------------------------------------------
# 7. Quick self-test of the GPU binary (optional, low-difficulty smoke test)
# ---------------------------------------------------------------------------
if [[ -x rpow-gpu-miner.exe ]]; then
    log "Running a 3-second GPU smoke test..."
    ( timeout 3 ./rpow-gpu-miner.exe \
        --prefix 00 --difficulty 1 \
        --batch-size 1048576 --local-size 128 \
        || true ) 2>&1 | tail -n 5
fi

# ---------------------------------------------------------------------------
# 8. Print the next steps for the user
# ---------------------------------------------------------------------------
CPU_THREADS="$(nproc)"
WORKERS="$(( CPU_THREADS > 16 ? 16 : CPU_THREADS ))"

cat <<EOF

============================================================================
  Setup DONE. Repo is at: $REPO_DIR
============================================================================

NEXT STEPS (run these manually so you can interact with the email flow):

  cd $REPO_DIR

  # 1. Request a magic link to your email:
  node rpow-cli.js login --email YOUR_EMAIL@example.com --state .rpow-vps.json

  # 2. Open the email, copy the magic link URL, then:
  node rpow-cli.js complete-login --link "PASTE_MAGIC_LINK_HERE" --state .rpow-vps.json

  # 3. Check you are logged in:
  node rpow-cli.js me --state .rpow-vps.json

  # 4. Start mining inside tmux so it survives SSH disconnects:
  tmux new -s miner
  # then inside tmux:
EOF

if [[ -x rpow-gpu-miner.exe ]]; then
cat <<EOF
  node rpow-cli.js mine --count 1000 --engine gpu \\
       --workers $WORKERS --gpu-batch 2097152 --gpu-local-size 256 \\
       --state .rpow-vps.json

  (detach from tmux with:  Ctrl-B  then  D
   reattach later with:    tmux attach -t miner)
EOF
else
cat <<EOF
  node rpow-cli.js mine --count 1000 --engine native \\
       --workers $WORKERS --state .rpow-vps.json
EOF
fi

cat <<EOF

Tuning tips:
  - Bump --gpu-batch higher (4194304, 8388608) if GPU util is <95%.
  - --gpu-local-size 128 or 256 usually optimal on RTX 3090.
  - --workers controls concurrent submit queues, not GPU threads; 8-16 is fine.

Security:
  - .rpow-vps.json contains your session cookies. Do NOT commit it or leak it.
  - When you are done, run:  rm -f $REPO_DIR/.rpow-vps.json

============================================================================
EOF
