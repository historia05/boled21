# HASH256 Miner di Vast.ai - Deployment Guide

> Asumsi: lo sudah baca dan setuju sama `VAST-SPEC.md`, terutama bagian
> security warning. Kalau belum, baca dulu.

---

## STEP 1: Persiapan Akun Vast.ai

### 1.1 Buat akun
1. Daftar di https://cloud.vast.ai
2. Enable **2FA** (Settings → Two-Factor Authentication) — **WAJIB**
3. Top up saldo minimum $10 (nanti dipotong per detik sesuai pemakaian)

### 1.2 Generate SSH key (kalau belum punya)

Di laptop lo:
```bash
ssh-keygen -t ed25519 -C "vast-hash256" -f ~/.ssh/vast_hash256
```

Tekan Enter 2x (tanpa passphrase, atau pakai passphrase kalau mau lebih aman).

### 1.3 Daftarkan public key ke Vast.ai

```bash
cat ~/.ssh/vast_hash256.pub
```

Copy outputnya, lalu di Vast.ai:
- Account → **Keys** → **SSH Keys** → **Add SSH Key**
- Paste public key

### 1.4 Siapkan API key (opsional, untuk CLI)

- Account → **Keys** → **API Keys** → **Create Key**
- Simpan di tempat aman.

---

## STEP 2: Persiapan Wallet

### 2.1 Buat wallet baru (disposable)

Pakai Metamask atau tool wallet lain. **JANGAN pakai wallet yang ada**. Catat:
- Alamat wallet (public, misal: `0xabc123...`)
- Private key (rahasia, jangan share)

### 2.2 Kirim ETH gas minimal

Kirim **0.01 ETH** (atau kurang) ke wallet baru. Jangan lebih. Alasan: kalau
instance Vast.ai kompromais, loss lo dibatasi.

### 2.3 Siapkan RPC URL

Rekomendasi: daftar di **Alchemy.com** atau **Infura.io** untuk RPC stabil. Copy URL HTTPS.
Alternatif gratis:
```
https://ethereum-rpc.publicnode.com
```

---

## STEP 3: Build Docker Image

Vast.ai butuh Docker image. Ada 2 pilihan:

### Opsi A: Pakai image base Node + on-start script (TERMUDAH)
Nggak perlu build image sendiri. Template Vast.ai akan pull image public
`node:22-slim` dan eksekusi on-start script untuk setup miner.

**→ Skip ke STEP 4.**

### Opsi B: Build custom image di Docker Hub (OPTIMAL)
Kalau lo mau startup lebih cepat dan predictable, build image sendiri:

```bash
# Di laptop lo (butuh Docker terinstall)
cd /path/to/hash256-setup/vast

# Login Docker Hub
docker login

# Build
docker build -t USERNAME/hash256-miner:latest .

# Push
docker push USERNAME/hash256-miner:latest
```

Simpan tag image: `USERNAME/hash256-miner:latest`. Pakai di STEP 4.

---

## STEP 4: Bikin Template di Vast.ai

1. Buka https://cloud.vast.ai → **Templates** → **Create Template**

2. Isi form:

| Field | Value (Opsi A - no build) | Value (Opsi B - custom) |
|---|---|---|
| Template Name | `hash256-miner` | `hash256-miner` |
| Docker Repository | `node:22-slim` | `USERNAME/hash256-miner:latest` |
| Docker Options | `-p 22:22` | `-p 22:22` |
| Launch Mode | **SSH** | **SSH** |
| **On-start Script** | (paste isi `onstart.sh`) | `/opt/hash256-cli && pm2 start miner.js --name hash-miner && pm2 logs hash-miner` |
| Disk Space | `10 GB` | `10 GB` |
| Environment Variables | `RPC_URL=...`, `PRIVATE_KEY=0x...` | Sama |

3. **On-start Script** (kritikal) — untuk Opsi A, paste konten file `onstart.sh` ke sini.

4. **Environment Variables** — klik + Add Env Var:
   - `RPC_URL` = URL Ethereum RPC lo
   - `PRIVATE_KEY` = private key wallet baru (0x + 64 hex chars)

5. Save template.

---

## STEP 5: Cari & Rent Instance

1. **Instances** → **Search** (atau halaman utama).

2. Set filter persis seperti di `VAST-SPEC.md`:
   - ✅ **Show Secure Cloud Only** (WAJIB)
   - GPU Count: 1+
   - CPU Cores: 4+
   - CPU RAM: 4 GB+
   - Disk: 10 GB+
   - Host Reliability: 98%+
   - Max Duration: 7 days+
   - Rental Type: **On-Demand**
   - Sort: Price ascending

3. Pilih offer termurah yang lolos filter.

4. Klik **Rent** → pilih template `hash256-miner` yang tadi lo bikin → **Rent**.

5. Instance akan status `Creating` → `Loading` → `Running` (biasanya 1-3 menit).

---

## STEP 6: Verifikasi Miner Jalan

### 6.1 Connect via SSH

Dari halaman instance, copy SSH command. Contoh:
```bash
ssh -p 12345 -i ~/.ssh/vast_hash256 root@ssh5.vast.ai
```

### 6.2 Cek status miner
```bash
pm2 status
pm2 logs hash-miner --lines 50
```

Harus ada output `Wallet: 0x...`, `Era: ...`, dan titik-titik hashing.

### 6.3 Cek wallet di Etherscan
```
https://etherscan.io/address/0xALAMAT_WALLET_LO
https://etherscan.io/token/0xAC7b5d06fa1e77D08aea40d46cB7C5923A87A0cc?a=0xALAMAT_WALLET_LO
```

---

## STEP 7: Monitoring

### Di web console Vast.ai
- **Instances** → klik instance → lihat tab `Logs`, `Stats`
- Monitor saldo Vast.ai di **Billing**. Kalau saldo habis → instance mati.

### Via SSH
```bash
pm2 status
pm2 logs hash-miner
pm2 monit
```

### Di Etherscan
- Cek tx history wallet
- Cek saldo HASH token

---

## STEP 8: Stop & Cleanup

### 8.1 Stop instance
- Di web console → Instances → klik tombol **Stop** (pause, storage tetap dibayar)
- Atau **Destroy** (hapus permanen)

### 8.2 Pindahin sisa ETH keluar

**SEBELUM destroy**, SSH ke instance dan transfer sisa ETH ke wallet aman.

Atau (lebih aman): dari laptop lo, import private key ke Metamask sementara, transfer keluar, lalu hapus dari Metamask.

### 8.3 Destroy instance
- Web console → **Destroy** instance.
- Hapus template kalau nggak mau pakai lagi.

---

## Troubleshooting

### Instance status `Scheduling` terus
Host lagi busy. Tunggu 5-10 menit atau pilih host lain.

### Instance error setelah `Loading`
On-start script gagal. Cek logs di web console. Biasanya:
- `npm install` gagal → network issue, stop + start ulang
- `.env` gak kebaca → pastikan env var di template sudah diset

### SSH `Permission denied (publickey)`
- Public key lo belum terdaftar atau salah salin
- Cek di Account → Keys → SSH Keys

### Instance ke-terminate tiba-tiba
Host mungkin matiin mesin. Normal di Vast.ai. Solusi:
- Pilih host dengan Reliability 99%+
- Atau pilih host "Datacenter" bukan home operator (Secure Cloud)

### Biaya membengkak
- Cek `Billing` → `Usage`. Kalau $/hari terlalu tinggi, destroy instance lalu pilih yang lebih murah.
- Jangan lupa matiin instance saat lagi gak dipakai (kalau testing).

---

## Biaya Monitoring

Contoh kalkulasi:
```
Harga instance: $0.05/jam
Jalan 24 jam × 30 hari = 720 jam
Total: $36/bulan

Plus:
- Storage (kalau di-stop, bukan destroy): ~$0.10/GB/bulan
- Bandwidth: biasanya nihil untuk workload kecil ini
```

**Set alert saldo Vast.ai di $5** biar gak tiba-tiba habis → instance mati → miner stop.

---

## Checklist Pasca-Deploy

- [ ] Instance status `Running` hijau
- [ ] SSH berhasil connect
- [ ] `pm2 status` menunjukkan `hash-miner` online
- [ ] Logs menunjukkan aktivitas hashing
- [ ] Wallet Etherscan menunjukkan tx mining
- [ ] Saldo Vast.ai cukup untuk 1 minggu ke depan
- [ ] 2FA Vast.ai aktif
- [ ] Private key wallet utama TIDAK ada di instance
- [ ] Alert billing di-setup

Done. Miner lo di Vast.ai sekarang jalan.
