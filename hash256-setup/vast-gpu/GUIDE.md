# HASH256 GPU Miner di Vast.ai - Deployment Guide

> Guide untuk deploy [mrfunntastiic/hash256-cli-with-gpu](https://github.com/mrfunntastiic/hash256-cli-with-gpu) di Vast.ai dengan GPU acceleration.

---

## Alur Deployment

Ada 3 strategi, urut dari paling mudah:

| Strategi | Startup time | Kompleksitas | Cocok untuk |
|---|---|---|---|
| **A. On-start build** (default) | 10-15 menit (build Rust) | Rendah | Single instance, eksperimen |
| **B. Docker image** | 1-2 menit (pull) | Sedang (butuh Docker Hub) | Multiple instances, production |
| **C. Pre-built binary** | ~30 detik (download) | Tinggi (butuh CI) | Power user |

Gue kasih **Strategi A** sebagai default. Strategi B ada Dockerfile-nya kalau lo mau.

---

## STEP 1: Persiapan (sama seperti Vast.ai CPU, bedanya wallet)

### 1.1 SSH key
```bash
ssh-keygen -t ed25519 -C "vast-hash256-gpu" -f ~/.ssh/vast_gpu
cat ~/.ssh/vast_gpu.pub  # copy
```

### 1.2 Wallet disposable
- Buat wallet BARU di Metamask (atau tool lain)
- Kirim **0.01-0.02 ETH** (mining GPU lebih sering submit tx = butuh gas lebih)
- Simpan private key

### 1.3 RPC URL
Untuk GPU miner, RPC yang stabil WAJIB (miner sering call):
- **Recommended: Alchemy** - daftar di alchemy.com, bikin Ethereum Mainnet app
- Alternatif: Infura, QuickNode
- Last resort (gratis): `https://eth.llamarpc.com` (sering rate-limit)

### 1.4 Vast.ai account
- Daftar di cloud.vast.ai
- Enable 2FA
- Top up **$20** (GPU instance mahal, buffer lebih besar)
- Account > Keys > paste SSH public key

---

## STEP 2: Strategi A - On-start Build (RECOMMENDED untuk mulai)

### 2.1 Bikin Template

Templates > New Template:

```
Template Name      : hash256-gpu-miner
Image Path/Tag     : nvidia/cuda:12.4.0-devel-ubuntu22.04
Launch Mode        : SSH
Docker Options     : -p 22:22 --gpus all --restart unless-stopped
Disk Space         : 20 GB
```

> **Penting**: pilih image `nvidia/cuda:*devel*` (bukan runtime), karena butuh header untuk compile Rust.
> Alternatif: `nvidia/cuda:12.4.0-cudnn-runtime-ubuntu22.04` + tambahin apt di on-start.

**On-start Script** — paste isi file `onstart.sh` ini:

Atau ambil dari raw GitHub:
```
https://raw.githubusercontent.com/historia05/boled21/hash256-setup/hash256-setup/vast-gpu/onstart.sh
```

**Environment Variables** (klik + Add):

| Name | Value | Required |
|---|---|---|
| `RPC_URL` | Alchemy URL lo | ✅ |
| `PRIVATE_KEY` | `0x...` wallet disposable | ✅ |
| `PUBLIC_KEY` | SSH public key lo (`~/.ssh/vast_gpu.pub`) | ✅ |
| `GPU` | `1` | ✅ |
| `GPU_BATCH` | `4194304` (tune sesuai VRAM) | ❌ |
| `PRIORITY_GWEI` | `5.0` | ❌ |
| `MAX_FEE_GWEI` | `80.0` | ❌ |

Klik **Create Template**.

### 2.2 Search Instance

Filter (di halaman Search):

```
☑ Show Secure Cloud Only
Availability: On-Demand
GPU Name: RTX 3060 (atau 3060 Ti, 3070)
GPU Count: 1
Host Reliability: >= 99%
CPU Cores: >= 4
CPU RAM: >= 8 GB
Disk: >= 20 GB
Max Duration: >= 7 days
CUDA Version: >= 11.0
Ubuntu: 22.04
Inet: >= 50 Mbps
Template: hash256-gpu-miner
Sort: $/Hour ascending
```

**Target harga:**
- RTX 3060: **$0.10-0.15/jam**
- RTX 3060 Ti: **$0.12-0.18/jam**
- RTX 3070: **$0.15-0.22/jam**

Pilih yang cocok + reliability tinggi. Klik **Rent**.

### 2.3 Tunggu Build

Status akan: Scheduling > Loading > Running.

**Tapi** on-start script butuh 10-15 menit tambahan untuk:
1. Install Rust toolchain (~1 menit)
2. Clone repo (~10 detik)
3. `cargo build --release` (~8-12 menit — alloy crate berat)
4. Start service

Selama ini, status Vast sudah `Running` tapi miner belum jalan. Sabar.

### 2.4 Cek Progress Build

SSH ke instance:
```bash
ssh -p PORT root@HOST -i ~/.ssh/vast_gpu
```

Pantau build:
```bash
tail -f /var/log/onstart.log
```

Kalau sudah selesai, check miner:
```bash
systemctl status hash-miner
tail -f /var/log/hash-miner.log
```

Atau kalau pakai tmux fallback:
```bash
tmux attach -t miner
# Ctrl+B lalu D untuk detach
```

Miner akan output:
```
🔐 HASH Token CPU Miner (Rust)
================================
📍 Miner Address: 0x...
🎮 GPU device: NVIDIA GeForce RTX 3060
✅ GPU self-test passed
📊 Round start:
⚡  287532184.32 H/s | round 12s | attempts ...
```

**287 MH/s = 287,532,184 hash/detik**. Ini yang lo bayar.

---

## STEP 3: Strategi B - Docker Image (ADVANCED, startup cepat)

### 3.1 Build image di laptop

Butuh Docker + NVIDIA Container Toolkit (untuk test lokal):

```bash
cd hash256-setup/vast-gpu/

# Build (multi-stage, ~5 menit pertama kali)
docker build -t YOUR_USERNAME/hash256-gpu-miner:latest .

# Test lokal (opsional, perlu nvidia-docker)
docker run --rm -it --gpus all \
  -e RPC_URL="https://eth.llamarpc.com" \
  -e PRIVATE_KEY="0x..." \
  -e GPU=1 \
  YOUR_USERNAME/hash256-gpu-miner:latest

# Push ke Docker Hub
docker login
docker push YOUR_USERNAME/hash256-gpu-miner:latest
```

### 3.2 Bikin Template di Vast

```
Template Name      : hash256-gpu-miner-docker
Image Path/Tag     : YOUR_USERNAME/hash256-gpu-miner:latest
Launch Mode        : SSH + Jupyter
Docker Options     : -p 22:22 --gpus all --restart unless-stopped
Disk Space         : 10 GB  (lebih kecil karena binary sudah dibuild)
```

**On-start Script**: kosongin aja. Entrypoint di image sudah handle semuanya.

**Env vars**: sama seperti Strategi A.

### 3.3 Rent Instance

Sama seperti Strategi A, tapi startup cuma **1-2 menit** (pull image + start).

### 3.4 Verify

```bash
ssh -p PORT root@HOST -i ~/.ssh/vast_gpu
tail -f /var/log/hash-miner.log
```

---

## STEP 4: Tuning & Monitoring

### 4.1 Cek Hashrate Real-time

```bash
tail -f /var/log/hash-miner.log | grep "H/s"
```

Output:
```
⚡ 312,456,789.12 H/s | round 45s | attempts 14,060,556,004
```

### 4.2 Tune GPU_BATCH

Kalau hashrate kelihatan lebih rendah dari expected, edit `.env`:

```bash
nano /opt/hash256-cli-with-gpu/.env
# ganti GPU_BATCH=8388608  (8M, kalau VRAM 8GB+)
# atau GPU_BATCH=2097152   (2M, kalau epoch sering berubah)
systemctl restart hash-miner
```

### 4.3 Tune Gas

Kalau lo liat banyak tx revert:
```bash
nano .env
# naikkan PRIORITY_GWEI=10  (priority lebih agresif)
# cek MAX_FEE_GWEI=120 (ceiling lebih tinggi kalau gas spike)
systemctl restart hash-miner
```

Kalau tx sukses tapi gas kemahalan:
```bash
# turunkan PRIORITY_GWEI=2
systemctl restart hash-miner
```

### 4.4 Monitor Wallet

Buka di browser:
```
https://etherscan.io/address/0xALAMAT_LO
https://etherscan.io/token/0xAC7b5d06fa1e77D08aea40d46cB7C5923A87A0cc?a=0xALAMAT_LO
```

### 4.5 Monitor Biaya Vast

```
https://cloud.vast.ai/billing/
```

**Setup low balance alert** minimal $5 di Billing.

---

## STEP 5: Evaluasi Profit (WAJIB setelah 24 jam)

Setelah 24 jam, hitung:

```
tx_berhasil = hitung dari Etherscan (status Success)
tx_gagal    = hitung dari Etherscan (status Fail)
gas_keluar  = hitung total fee dari Etherscan

hash_didapat = balance HASH sekarang - 0
hash_value   = hash_didapat × harga_HASH_USD (cek di DEX)

biaya_instance_24h = harga_per_jam × 24
biaya_gas_24h      = gas_keluar × harga_ETH
total_biaya_24h    = biaya_instance_24h + biaya_gas_24h

profit_24h = hash_value - total_biaya_24h
```

**Kalau profit_24h negatif** → pertimbangkan:
1. Pindah GPU lebih murah / hashrate lebih tinggi
2. Turunin `PRIORITY_GWEI` (kurangi biaya gas)
3. Skip mining, pakai duit buat buy HASH token langsung di DEX
4. Hentikan mining permanen

**Kalau profit_24h positif** → gas terus, tapi tetap monitor daily.

---

## STEP 6: Shutdown Instance

### Sementara (storage saved)
- Vast console > Instances > Stop
- Storage tetap dibayar (~$0.10-0.20/hari)

### Permanen

1. **SEBELUM destroy, transfer sisa saldo:**
   ```bash
   # Option 1: pakai Metamask import private key temporary, transfer keluar, hapus
   # Option 2: tulis script kecil pakai alloy/ethers untuk transfer
   ```

2. Vast console > Instances > **Destroy**

3. Hapus template kalau gak dipakai lagi

---

## Troubleshooting

### Problem: `GPU self-test FAILED`
Penyebab:
- OpenCL ICD tidak tersedia (driver issue)
- GPU terlalu tua
- VRAM terlalu kecil

Solusi:
```bash
# Cek OpenCL
clinfo -l

# Kalau kosong → instance ga punya OpenCL
# Destroy, pilih instance dengan CUDA 11+ dan NVIDIA driver 525+
```

### Problem: Build gagal `linker error` atau `out of memory`
Build Rust butuh >= 4GB RAM. Kalau RAM 2GB:
```bash
# Edit Cargo.toml sementara:
# codegen-units = 4  (bukan 1)
# lto = "thin"       (bukan "fat")
# panic = "unwind"   (bukan "abort")

# Re-build
cd /opt/hash256-cli-with-gpu
cargo build --release --features gpu
```

### Problem: `InsufficientWork` revert
Kompetitor lebih cepat. Normal. Miner akan ulang.

### Problem: `insufficient funds for gas`
Wallet kosong. Kirim ETH.

### Problem: Hashrate rendah
1. Cek nvidia-smi saat mining:
   ```bash
   watch -n 1 nvidia-smi
   # GPU utilization harus 95-100%
   # Memory bandwidth aktif
   ```
2. Kalau GPU util rendah → `GPU=1` tidak ke-set atau fallback ke CPU
3. Cek log untuk "GPU device:" line

### Problem: Instance mati tengah jalan
- Vast marketplace: host bisa matiin mesin
- Solusi: pilih reliability 99%+, host datacenter (bukan home user)
- Setup systemd memastikan auto-restart saat instance reboot

---

## Checklist Pasca-Deploy

- [ ] Status instance `Running`
- [ ] SSH connect ✓
- [ ] `systemctl status hash-miner` menunjukkan `active (running)` (atau tmux session alive)
- [ ] Log menunjukkan `GPU self-test passed`
- [ ] Log menunjukkan hashrate > 50 MH/s (tergantung GPU)
- [ ] Etherscan menunjukkan tx `mine()` dari wallet
- [ ] `nvidia-smi` menunjukkan GPU util 95-100%
- [ ] Wallet ETH cukup untuk 24 jam gas
- [ ] Saldo Vast cukup untuk 24 jam
- [ ] Low balance alert di-setup
- [ ] Evaluasi profit terjadwal di kalender (24 jam dari sekarang)

Kalau semua centang, miner GPU lo jalan di Vast.ai.
