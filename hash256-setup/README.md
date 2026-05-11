# HASH256 Miner - Paket Setup Lengkap

Paket ini berisi semua yang lo butuhkan untuk deploy miner HASH256 di berbagai
infrastruktur: VPS biasa, Vast.ai CPU, atau Vast.ai GPU (recommended).

## 3 Varian Miner

Miner HASH256 punya 2 versi:
1. [hash256-cli](https://github.com/mrfunntastiic/hash256-cli) — Node.js, CPU only
2. [hash256-cli-with-gpu](https://github.com/mrfunntastiic/hash256-cli-with-gpu) — **Rust + OpenCL GPU** (100-1000x lebih cepat)

## Struktur Paket

```
hash256-setup/
├── README.md              ← (file ini) — indeks + quick start
│
├── SPEC.md                ← Spek VPS tradisional, budget, security
├── GUIDE.md               ← Deploy manual/otomatis ke VPS
├── install.sh             ← One-shot installer untuk Ubuntu VPS
├── ecosystem.config.js    ← PM2 config
│
├── vast/                  ← Vast.ai deployment (CPU miner JS)
│   ├── VAST-SPEC.md
│   ├── VAST-GUIDE.md
│   ├── RUNNING.md
│   ├── QUICK-START.md
│   ├── onstart.sh
│   ├── bootstrap.sh
│   ├── Dockerfile
│   └── entrypoint.sh
│
└── vast-gpu/              ← Vast.ai deployment (GPU miner Rust) ⭐ RECOMMENDED
    ├── SPEC.md
    ├── GUIDE.md
    ├── QUICK-START.md
    ├── README.md
    ├── onstart.sh
    ├── bootstrap.sh
    ├── Dockerfile
    └── entrypoint.sh
```

## Panduan Memilih

### Scenario 1: Lo Punya VPS Cheap (Hetzner/Contabo)
→ Pakai **top-level**: `SPEC.md`, `GUIDE.md`, `install.sh`
→ CPU miner Node.js, single-thread, ~1-5k H/s
→ Biaya: $5-10/bulan
→ Cocok untuk eksperimen/belajar

### Scenario 2: Lo Mau Coba Vast.ai GPU (MAXIMUM HASHRATE)
→ Pakai **`vast-gpu/`** ⭐
→ GPU miner Rust, 100 MH/s - 1.8 GH/s tergantung GPU
→ Biaya: $0.10-0.80/jam tergantung GPU
→ Cocok untuk serius cari reward

### Scenario 3: Lo Keukeuh Vast.ai CPU
→ Pakai **`vast/`**
→ CPU miner Node.js
→ Biaya: $0.04-0.10/jam (tapi hashrate rendah)
→ **Kurang recommended** — lebih baik VPS biasa atau Vast GPU

## Quick Start per Scenario

### VPS Biasa (Hetzner/Contabo)
```bash
# Beli VPS Ubuntu 22.04/24.04, SSH, lalu:
wget https://raw.githubusercontent.com/historia05/boled21/hash256-setup/hash256-setup/install.sh
chmod +x install.sh
sudo ./install.sh
# Script interaktif, ikutin aja
```

### Vast.ai GPU (recommended)
1. Baca `vast-gpu/QUICK-START.md`
2. Setup template dengan `vast-gpu/onstart.sh` → env vars
3. Rent RTX 3060 instance $0.10-0.15/jam, Secure Cloud ON
4. Tunggu 10-15 menit (build Rust)
5. Monitor via SSH

### Vast.ai CPU
1. Baca `vast/QUICK-START.md`
2. Setup template dengan `vast/onstart.sh` → env vars
3. Rent any Secure Cloud instance
4. Jalan dalam ~2 menit

## Catatan Penting (SEMUA SKENARIO)

1. **JANGAN commit `.env`** ke git manapun
2. **JANGAN pakai wallet utama** — buat wallet BARU disposable
3. **JANGAN deposit lebih dari 0.02 ETH** di wallet mining
4. **JANGAN deploy 24/7 sebelum evaluate profit** 24-48 jam
5. **Selalu verifikasi alamat kontrak** di Etherscan:
   `0xAC7b5d06fa1e77D08aea40d46cB7C5923A87A0cc`
6. **Monitor wallet setiap hari** di Etherscan

## Command Umum (VPS Biasa)

```bash
pm2 status              # cek status
pm2 logs hash-miner     # lihat log
pm2 restart hash-miner  # restart
pm2 monit               # monitor CPU/RAM
```

## Command Umum (Vast.ai GPU)

```bash
systemctl status hash-miner             # cek status
systemctl restart hash-miner            # restart
tail -f /var/log/hash-miner.log         # lihat log
watch -n 1 nvidia-smi                   # monitor GPU
```

## Support Matrix

| Item | Versi |
|---|---|
| OS | Ubuntu 22.04, Ubuntu 24.04 |
| Node.js (CPU variant) | 22 LTS (NodeSource) |
| Rust (GPU variant) | stable (rustup) |
| CUDA (GPU variant) | 11+ |
| PM2 (VPS) | latest |
| systemd (Vast GPU) | bundled |

## Kalau Ada Masalah

1. Cek bagian **Troubleshooting** di GUIDE yang relevan
2. VPS: `pm2 logs hash-miner --lines 200`
3. Vast.ai GPU: `journalctl -u hash-miner -n 200` atau `tail -f /var/log/hash-miner.log`
4. Cek wallet di Etherscan: `https://etherscan.io/address/0xALAMAT_LO`
