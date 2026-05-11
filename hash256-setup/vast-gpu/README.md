# HASH256 GPU Miner - Vast.ai Deployment

> Paket deployment untuk [hash256-cli-with-gpu](https://github.com/mrfunntastiic/hash256-cli-with-gpu) (Rust + OpenCL) di Vast.ai.

## Kenapa Ini Beda dari Folder `vast/`?

| Folder | Miner | Backend | Cocok buat |
|---|---|---|---|
| `../vast/` | hash256-cli (JS) | CPU single-thread | VPS / instance CPU-only |
| **`vast-gpu/` (ini)** | **hash256-cli-with-gpu (Rust)** | **OpenCL GPU** | **Vast.ai GPU instances** |

Versi GPU **jauh lebih cocok untuk Vast.ai** karena GPU yang lo bayar benar-benar dipakai.
Hashrate 100-1000x lebih tinggi dari versi JS.

## Isi Folder

| File | Fungsi |
|---|---|
| `SPEC.md` | Spek GPU, pricing, tuning |
| `GUIDE.md` | Step-by-step deploy (3 strategi) |
| `onstart.sh` | Strategi A: build di instance (default, mudah) |
| `Dockerfile` | Strategi B: pre-built image (production) |
| `entrypoint.sh` | Container entrypoint untuk Dockerfile |
| `bootstrap.sh` | Recovery script (manual kalau on-start gagal) |

## Quick Start (Strategi A: On-start Build)

```
1. Daftar Vast.ai, enable 2FA, top-up $20, daftarin SSH key
2. Buat wallet disposable, isi 0.01-0.02 ETH
3. Daftar Alchemy (free tier), ambil RPC URL

4. Di Vast > Templates > New Template:
   - Image: nvidia/cuda:12.4.0-devel-ubuntu22.04
   - Docker Options: -p 22:22 --gpus all --restart unless-stopped
   - Disk: 20 GB
   - On-start Script: (paste isi onstart.sh)
   - Env Vars: RPC_URL, PRIVATE_KEY, PUBLIC_KEY, GPU=1

5. Search dengan filter:
   - Secure Cloud ONLY
   - GPU: RTX 3060 / 3060 Ti
   - Reliability >= 99%
   - On-Demand
   - Max duration >= 7 days
   - Price sort ascending

6. Rent instance yang harga $0.10-0.15/jam untuk RTX 3060

7. Tunggu 10-15 menit (build Rust di instance)

8. SSH ke instance, verify:
   tail -f /var/log/hash-miner.log
   nvidia-smi

9. Evaluate profit setelah 24 jam
```

Detail lengkap → `GUIDE.md`.

## Quick Start (Strategi B: Docker Image)

```bash
# Di laptop lo dengan Docker installed
cd hash256-setup/vast-gpu/
docker build -t YOUR_USERNAME/hash256-gpu-miner:latest .
docker push YOUR_USERNAME/hash256-gpu-miner:latest

# Di Vast, pakai image YOUR_USERNAME/hash256-gpu-miner:latest
# On-start: kosong (entrypoint handle)
# Env vars: sama seperti Strategi A
```

Startup cuma ~1-2 menit.

## Key Env Vars

| Env | Default | Note |
|---|---|---|
| `PRIVATE_KEY` | required | Wallet disposable |
| `RPC_URL` | llamarpc (free) | Pakai Alchemy untuk stabilitas |
| `GPU` | `1` | **1 = enable GPU**, 0 = CPU only |
| `GPU_BATCH` | `4194304` (4M) | Tune sesuai VRAM |
| `PRIORITY_GWEI` | `5.0` | EIP-1559 priority fee |
| `MAX_FEE_GWEI` | `100.0` | EIP-1559 ceiling |

## Expected Hashrate per GPU

| GPU | Est H/s | Price range |
|---|---|---|
| GTX 1660 | 80-120 MH/s | $0.04-0.08/hr |
| RTX 2060 | 200-300 MH/s | $0.08-0.15/hr |
| **RTX 3060** | **300-500 MH/s** | **$0.10-0.15/hr** ⭐ |
| RTX 3060 Ti | 400-600 MH/s | $0.12-0.18/hr |
| RTX 3070 | 500-700 MH/s | $0.15-0.22/hr |
| RTX 3080 | 700-900 MH/s | $0.25-0.35/hr |
| RTX 4090 | 1.4-1.8 GH/s | $0.60-0.80/hr |

## Security

Sama seperti folder `../vast/`:
- **Secure Cloud filter**: WAJIB
- **Wallet disposable**: WAJIB (max 0.02 ETH)
- **Monitor Etherscan**: wajib daily
- **Tidak commit `.env`** ke git

## Profit Reality Check

Run 24 jam, lalu hitung:
```
biaya = jam_uptime × harga_instance + gas_terpakai × harga_ETH
reward = hash_balance × harga_HASH
profit = reward - biaya
```

Kalau `profit < 0` selama 2-3 hari berturut → STOP. Transfer sisa keluar, destroy instance.
