# HASH256 Miner di Vast.ai

Paket khusus untuk deploy miner di [Vast.ai](https://cloud.vast.ai).

## ⚠️ Baca Dulu

Vast.ai **bukan pilihan ideal** untuk miner CPU-only ini. Sebelum lanjut:

1. Baca [`VAST-SPEC.md`](./VAST-SPEC.md) — berisi analisis security & pricing
2. Pastikan lo udah setuju dengan trade-off-nya
3. Siapkan wallet DISPOSABLE dengan saldo MINIMAL (< 0.02 ETH)

## Isi Folder

| File | Fungsi |
|---|---|
| `VAST-SPEC.md` | Spek, security warnings, pricing analysis |
| `VAST-GUIDE.md` | Step-by-step deploy di Vast.ai (overview) |
| **`RUNNING.md`** | **Instruksi eksekusi lengkap dari A-Z** |
| **`QUICK-START.md`** | **Versi singkat copy-paste** |
| `bootstrap.sh` | Helper manual (recovery kalau on-start gagal) |
| `onstart.sh` | Vast.ai on-start script (Opsi A - no build) |
| `Dockerfile` | Custom image (Opsi B - optional) |
| `entrypoint.sh` | Container entrypoint (untuk Dockerfile) |

## Quick Start

### Opsi A: Tanpa Build (Recommended buat pemula)

1. Baca `VAST-SPEC.md`, setuju dengan risk-nya
2. Buat wallet disposable + isi 0.01 ETH
3. Daftar Vast.ai + aktifkan 2FA + daftarin SSH key
4. Bikin Template di Vast.ai:
   - Docker Repository: `node:22-slim`
   - Launch Mode: SSH
   - On-start Script: paste isi `onstart.sh`
   - Env vars: `RPC_URL`, `PRIVATE_KEY`
5. Search instance dengan filter **Secure Cloud ON**
6. Rent + attach template
7. Verify via SSH → `pm2 status`

Detail step-by-step → `VAST-GUIDE.md`.

### Opsi B: Dengan Custom Docker Image

Kalau mau startup lebih cepat:

```bash
cd vast/
docker build -t USERNAME/hash256-miner:latest .
docker push USERNAME/hash256-miner:latest
```

Lalu di template Vast.ai:
- Docker Repository: `USERNAME/hash256-miner:latest`
- Env vars sama

## Filter Search Vast.ai

```
☑ Secure Cloud Only
☑ On-Demand
CPU Cores ≥ 4
RAM ≥ 4 GB
Disk ≥ 10 GB
Reliability ≥ 98%
Sort: $/hour ascending
```

Target budget: **$0.04-0.10/jam** ($28-75/bulan).

## Security Reminder

- **JANGAN** pakai wallet utama
- **SELALU** filter "Secure Cloud Only"
- **JANGAN** deposit lebih dari 0.02 ETH di wallet mining
- **MONITOR** wallet tiap hari di Etherscan
- **BACKUP** private key di password manager lo (bukan di Vast)

## Kalau Mau Pilihan yang Lebih Murah & Aman

Pakai VPS biasa — lihat folder parent (`../GUIDE.md`, `../install.sh`).
Hetzner CX22 = $5/bulan, 6-15x lebih murah, no marketplace risk.
