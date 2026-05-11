# HASH256 Miner - Spesifikasi Infrastruktur

> Dokumen ini berisi rekomendasi spek, estimasi biaya, dan kriteria keputusan
> sebelum lo deploy miner `hash256-cli` (Ethereum mainnet).

---

## 1. Ringkasan Miner

| Item | Detail |
|---|---|
| Repo | https://github.com/mrfunntastiic/hash256-cli |
| Kontrak | `0xAC7b5d06fa1e77D08aea40d46cB7C5923A87A0cc` (Ethereum mainnet) |
| Runtime | Node.js 18+ |
| Dependencies | `ethers@6`, `dotenv` |
| Karakter workload | CPU-bound (keccak256 loop), 24/7, single-thread JS |
| Network | Butuh RPC Ethereum mainnet yang stabil |

---

## 2. Rekomendasi Opsi Deploy

Gue rekomendasi **VPS dedicated CPU** sebagai pilihan utama. Codespace hanya untuk testing.

### Tier 1: MURAH & RECOMMENDED (Production Mining)

| Provider | Plan | Spek | Harga | Kenapa |
|---|---|---|---|---|
| **Hetzner** | CX22 | 2 vCPU (AMD), 4GB RAM, 40GB NVMe | ~EUR 4.5/bln (~Rp 80rb) | CPU kenceng, network bagus, value terbaik |
| **Contabo** | VPS 10 SSD | 3 vCPU, 8GB RAM, 75GB NVMe | ~USD 5/bln (~Rp 80rb) | RAM gede, tapi CPU biasa aja |
| **RackNerd** | 2GB KVM | 2 vCPU, 2GB RAM | ~USD 25/tahun | Paling murah, lokasi US |

**Pilihan gue: Hetzner CX22** - balance terbaik antara harga dan performa CPU.

### Tier 2: Managed & Mudah Setup

| Provider | Plan | Harga | Catatan |
|---|---|---|---|
| DigitalOcean | Basic 2vCPU/2GB | USD 18/bln | UI rapi, docs bagus, mahal |
| Vultr | Regular 2vCPU/4GB | USD 12/bln | Mirip DO |
| Linode | Nanode 2GB | USD 12/bln | Stabil |

### Tier 3: TIDAK DISARANKAN untuk 24/7

| Platform | Alasan |
|---|---|
| GitHub Codespaces | Auto-shutdown 30 menit idle, quota 120 jam/bln, USD 0.18/jam kalau overage |
| AWS EC2 t2.micro | Burstable CPU, bisa throttle saat mining non-stop |
| Laptop pribadi | Nggak 24/7, panas, boros listrik |

---

## 3. Spek Minimum & Rekomendasi

### Minimum (buat sekadar jalan)
- **CPU**: 1 vCPU
- **RAM**: 1 GB
- **Disk**: 10 GB
- **OS**: Ubuntu 22.04 LTS atau 24.04 LTS
- **Network**: 100 Mbps, IPv4 publik

### Rekomendasi (optimal cost/perf)
- **CPU**: 2 vCPU dedicated (bukan burstable)
- **RAM**: 2-4 GB
- **Disk**: 20-40 GB NVMe SSD
- **OS**: Ubuntu 24.04 LTS
- **Lokasi**: Dekat RPC endpoint (EU Frankfurt / US East kalau pakai public RPC)

---

## 4. RPC Endpoint

Miner spam call `getChallenge` dan `miningState`. Pilih RPC yang tahan beban.

### Opsi Gratis (cukup untuk 1 miner)
- `https://ethereum-rpc.publicnode.com` (default di `.env.example`)
- `https://eth.llamarpc.com`
- `https://rpc.ankr.com/eth` (ada rate limit)

### Opsi Berbayar / API Key (lebih stabil)
- **Alchemy** - free tier 300M compute units/bln
- **Infura** - free tier 100k req/hari
- **QuickNode** - trial gratis, berbayar setelahnya

**Rekomendasi**: Pakai Alchemy free tier. Daftar di alchemy.com, bikin app Ethereum Mainnet, copy HTTPS URL ke `.env`.

---

## 5. Wallet & Keamanan

### Wajib:
- **Buat wallet BARU khusus mining**. Jangan pakai wallet utama.
- Isi ETH secukupnya untuk gas (mulai dari 0.01-0.02 ETH).
- Private key wallet baru disimpan di `.env` di VPS, **tidak pernah** di commit ke git.
- Set permission `.env` ke 600 (read-write owner only).

### Rekomendasi lanjutan:
- Enable firewall VPS (UFW), hanya buka port SSH (22).
- Pakai SSH key, disable password login.
- Install `fail2ban` untuk block brute force SSH.
- Setup auto-update keamanan: `unattended-upgrades`.

---

## 6. Estimasi Biaya Bulanan

Asumsi: 1 instance miner, Ethereum mainnet, gas moderate (~15 gwei).

| Komponen | Biaya |
|---|---|
| VPS Hetzner CX22 | ~Rp 80.000 |
| RPC (Alchemy free) | Rp 0 |
| ETH untuk gas awal | ~Rp 300.000 (0.01 ETH, tergantung harga ETH) |
| Domain/misc | Rp 0 |
| **Total bulan pertama** | **~Rp 380.000** |
| **Total bulan berikutnya** | **~Rp 80.000 + gas** |

### Variabel gas
Tiap tx `mine(nonce)` ~60-100k gas. Contoh:
- Gas price 15 gwei, gas used 80k → 0.0012 ETH per tx
- Kalau 10 tx/hari → 0.012 ETH/hari
- Sebulan ~0.36 ETH (puluhan juta rupiah)

**PERINGATAN**: Ini bisa jauh lebih mahal dari reward HASH yang didapat. Lihat bagian 7.

---

## 7. Kriteria Keputusan (READ THIS!)

Sebelum deploy, jawab ini jujur:

### Check 1: Apakah mining ini profitable?
```
profit = reward_HASH_didapat × harga_HASH - (biaya_gas + biaya_VPS)
```

Kalau lo nggak yakin harga HASH atau reward rate, **jangan mining 24/7 dulu**.
Lakukan test run 2-4 jam, hitung:
- Berapa tx sukses?
- Berapa HASH didapat?
- Berapa ETH kebakar buat gas?

### Check 2: Apakah lo siap rugi?
Mining di Ethereum mainnet itu kompetisi. Lo ngelawan bot multi-thread dengan
hardware jauh lebih kenceng. **Worst case: gas habis, zero reward**.

Aturan gue: **jangan taruh uang lebih dari yang lo siap hilang total.**

### Check 3: Apakah private key aman?
Kalau lo belum paham cara bikin wallet baru, transfer ETH, dan manage private key,
**berhenti di sini**. Belajar dulu. Satu kesalahan = dana hilang permanen.

---

## 8. Monitoring & Maintenance

### Wajib setup:
- **PM2** untuk auto-restart kalau miner crash
- **PM2 logs** untuk debug
- **Logrotate** supaya disk nggak penuh

### Opsional:
- Telegram bot notification saat FOUND nonce
- Dashboard hashrate
- Alert saldo ETH low

---

## 9. Rencana Exit

Kalau mining ternyata nggak profit atau lo mau stop:

```bash
pm2 stop hash-miner
pm2 delete hash-miner

# Transfer sisa ETH ke wallet utama
# (pakai Metamask / wallet tool, bukan CLI ini)

# Hapus VPS dari control panel provider
```

---

## 10. Checklist Pre-Deploy

- [ ] VPS Ubuntu 22.04/24.04 sudah ready dengan IP publik
- [ ] SSH access sudah work (via key, bukan password)
- [ ] Wallet baru sudah dibuat, private key disimpan aman
- [ ] Wallet sudah diisi ETH untuk gas (min 0.01 ETH)
- [ ] RPC URL sudah disiapkan (Alchemy/Infura atau public)
- [ ] Sudah baca section 7 (kriteria keputusan) dan siap rugi
- [ ] Sudah paham cara cek saldo HASH di Etherscan

Kalau semua checked, lanjut ke `GUIDE.md`.
