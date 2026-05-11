# HASH256 GPU Miner - Docker image for Vast.ai
#
# Multi-stage build:
#   Stage 1: builder — compile Rust binary with OpenCL support
#   Stage 2: runtime — NVIDIA CUDA base with OpenCL ICD, minimal size
#
# Build:
#   docker build -t USERNAME/hash256-gpu-miner:latest .
#
# Push:
#   docker push USERNAME/hash256-gpu-miner:latest
#
# Run locally (test, requires NVIDIA docker):
#   docker run --rm -it --gpus all \
#     -e RPC_URL="https://eth.llamarpc.com" \
#     -e PRIVATE_KEY="0x..." \
#     -e GPU=1 \
#     USERNAME/hash256-gpu-miner:latest

# =====================================================
# Stage 1: Builder
# =====================================================
FROM rust:1.82-slim-bookworm AS builder

RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        build-essential \
        pkg-config \
        libssl-dev \
        ocl-icd-opencl-dev \
        opencl-headers \
        git \
        ca-certificates \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /build

# Clone repo (ubah ke COPY kalau lo fork)
RUN git clone --depth 1 https://github.com/mrfunntastiic/hash256-cli-with-gpu.git .

# Build with GPU feature enabled
RUN cargo build --release --features gpu

# =====================================================
# Stage 2: Runtime
# =====================================================
# Base: NVIDIA CUDA 12 runtime on Ubuntu 22.04.
# Punya OpenCL ICD + NVIDIA driver interface pre-installed.
FROM nvidia/cuda:12.4.0-runtime-ubuntu22.04

RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        ca-certificates \
        curl \
        openssh-server \
        libssl3 \
        ocl-icd-libopencl1 \
        clinfo \
        tmux \
        htop \
        bash \
    && rm -rf /var/lib/apt/lists/*

# SSH setup (Vast.ai butuh SSH connectivity)
RUN mkdir -p /var/run/sshd /root/.ssh && \
    chmod 700 /root/.ssh && \
    sed -i 's/#PermitRootLogin.*/PermitRootLogin prohibit-password/' /etc/ssh/sshd_config && \
    sed -i 's/#PasswordAuthentication.*/PasswordAuthentication no/' /etc/ssh/sshd_config

WORKDIR /opt/hash256-cli-with-gpu

# Copy binary + kernel source (kernel source dibutuhkan karena include_str! sudah compile-in,
# tapi kita copy anyway buat reference)
COPY --from=builder /build/target/release/hash-miner-rs ./hash-miner-rs
COPY --from=builder /build/src/keccak_kernel.cl ./src/keccak_kernel.cl

# Entrypoint
COPY entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod +x /usr/local/bin/entrypoint.sh ./hash-miner-rs

EXPOSE 22

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
