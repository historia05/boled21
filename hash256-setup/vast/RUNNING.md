# HASH256 Miner di Vast.ai - RUNNING Instructions

> Dokumen ini = **eksekusi real** dari awal sampai miner jalan.
> Total waktu: ~20-30 menit (termasuk tunggu tx konfirmasi).

---

## CHECKLIST PRA-EKSEKUSI

Jangan lanjut kalau salah satu belum siap:

- [ ] Sudah baca `VAST-SPEC.md` bagian security
- [ ] Sudah buat **wallet BARU disposable** (jangan wallet utama!)
- [ ] Wallet baru sudah diisi **0.01 ETH** (jangan lebih)
- [ ] Sudah punya akun Vast.ai + saldo min **$10**
- [ ] Sudah enable **2FA** di Vast.ai
- [ ] Sudah punya SSH key pair di laptop

Kalau ada yang belum, bikin dulu. Kalau sudah semua, gas.

---

## BAGIAN 1: Persiapan Lokal (di Laptop Lo)

### 1.1 Generate SSH key khusus Vast (5 menit)

```bash
ssh-keygen -t ed25519 -C "vast-hash256-miner" -f ~/.ssh/vast_hash256
# Tekan Enter 2x (skip passphrase) atau isi passphrase kalau mau aman banget
```

Tampilkan public key:
```bash
cat ~/.ssh/vast_hash256.pub
```

Copy output-nya. Contoh: `ssh-ed25519 AAAA... vast-hash256-miner`

### 1.2 Daftarkan SSH key ke Vast.ai

1. Login di https://cloud.vast.ai
2. Klik avatar lo (pojok kanan atas) -> **Account**
3. Tab **Keys** -> scroll ke **SSH Keys**
4. Klik **New** -> paste public key -> **Add SSH Key**

### 1.3 Siapkan RPC URL

Pilih salah satu:

**A. Public RPC (gratis, cepat mulai):**
```
https://ethereum-rpc.publicnode.com
```

**B. Alchemy (stabil, recommended):**
1. Daftar di https://alchemy.com (gratis)
2. **Create App** -> Chain: Ethereum, Network: Mainnet
3. Klik app -> **API Key** -> copy HTTPS URL
4. Format: `https://eth-mainnet.g.alchemy.com/v2/XXXXX`

Simpan URL-nya, nanti dipakai.

### 1.4 Siapkan Private Key Wallet

Dari Metamask (wallet disposable yang baru lo buat):
1. Klik menu tiga titik wallet -> **Account details**
2. Klik **Show private key** -> input password MM
3. Copy private key (format: 0x + 64 hex chars)

**HATI-HATI**: Private key ini bakal lo paste ke Vast.ai template. Pastiin:
- Wallet ini saldonya max 0.01 ETH
- Bukan wallet utama lo
- Lo siap "loss" kalau sampai bocor

---

## BAGIAN 2: Setup di Vast.ai Console

### 2.1 Buat Template (10 menit)

1. Buka https://cloud.vast.ai
2. Sidebar kiri -> **Templates** -> **+ New Template**

3. Isi form:

```
Template Name     : hash256-miner
Image Path/Tag    : node:22-slim
Launch Mode       : SSH

Docker Options    : -p 22:22 --restart unless-stopped

Disk Space        : 10 GB
```

4. Klik **Edit Template Settings** -> scroll ke **Extra Filters** -> set:
   - Docker Repository: `node:22-slim`

5. Scroll ke bagian **On-start Script**. Paste CONTENT file `onstart.sh` ke sini.

Cara ambil isi `onstart.sh`:
```bash
# Di laptop lo (kalau udah clone repo boled21)
cat hash256-setup/vast/onstart.sh
```

Atau copy dari branch GitHub `hash256-setup` di repo `historia05/boled21`.

6. Scroll ke **Environment Variables**. Klik **+ Add**:

```
Name  : RPC_URL
Value : https://eth-mainnet.g.alchemy.com/v2/XXXXX
```

```
Name  : PRIVATE_KEY
Value : 0xabc123def456...  (64 hex chars)
```

```
Name  : PUBLIC_KEY
Value : ssh-ed25519 AAAA... vast-hash256-miner  (paste SSH public key)
```

7. Klik **Create Template** di bawah.

### 2.2 Search Instance dengan Filter Tepat (5 menit)

1. Sidebar kiri -> **Search** (icon kaca pembesar)

2. Di panel filter kiri, set PERSIS seperti ini:

```
[x] Show Secure Cloud Only      <-- WAJIB CENTANG

Availability: On-Demand          <-- pilih tab "On-Demand", bukan "Interruptible"

GPU Count           : 1 - 1      (slider)
Host Reliability    : >= 98%
Max Instance Duration: 7 days    (minimal)

CPU Cores           : >= 4
CPU RAM             : >= 4 GB
Disk Space          : >= 10 GB
Inet Up             : >= 50 Mbps
Inet Down           : >= 50 Mbps

Driver/CUDA         : biarkan default (gak dipakai)
```

3. Di dropdown **Template** (atas kanan biasanya), pilih template `hash256-miner` yang tadi dibuat.

4. Sort by: **$/Hour** ascending.

5. Lihat list hasil. Cari yang:
   - Harga $0.04 - $0.10/jam
   - Ada badge "Secure Cloud" / datacenter
   - Reliability tinggi (99%+)
   - Max Duration panjang (30+ hari bonus)
   - GPU tipe lama (GTX 1050/1060/1650, RTX 2060) = biasanya termurah

6. **SKIP** yang:
   - Ada badge "Unverified" / tanpa Secure Cloud
   - Reliability <95%
   - Max Duration <3 hari
   - Harga <$0.02/jam (suspicious, biasanya home user)

### 2.3 Rent Instance (2 menit)

1. Pilih offer yang cocok -> klik tombol **Rent** (harga).

2. Popup konfirmasi muncul:
   - Pastikan Template: `hash256-miner`
   - Pastikan Disk: 10 GB
   - Pastikan rental type: On-Demand (Guaranteed)

3. Klik **Rent**.

4. Sidebar -> **Instances** -> lihat instance baru lo.

Status progress:
- `Scheduling` -> host approve (0-30 detik)
- `Loading` -> docker pull + on-start script running (1-3 menit)
- `Running` -> siap dipakai

Kalau lama stuck di `Scheduling`, destroy dan pilih host lain.

---

## BAGIAN 3: Verifikasi Miner Jalan

### 3.1 Connect SSH

Di halaman instance (Instances -> klik instance lo), ada tombol **Connect** atau icon SSH. Copy command-nya. Contoh:

```bash
ssh -p 12345 root@ssh5.vast.ai -L 8080:localhost:8080 -i ~/.ssh/vast_hash256
```

Paste di terminal laptop lo. Kalau prompt "Are you sure... fingerprint", ketik `yes`.

Kalau gagal dengan `Permission denied (publickey)`:
- Cek SSH key di Account -> Keys sudah bener
- Cek command pakai `-i ~/.ssh/vast_hash256` (private key lo)
- Coba connect via **Direct SSH** (bukan Proxy)

### 3.2 Cek Status Miner

Setelah masuk shell instance:

```bash
pm2 status
```

Harus keluar tabel dengan `hash-miner` status **online** (hijau).

```bash
pm2 logs hash-miner --lines 50
```

Harus ada output seperti:
```
Wallet: 0xXXXX...
Era: 1, Reward: 50, Difficulty: 123456789...
Epoch: N, Blocks left: NN
.................
```

Titik-titik = lagi hashing. Berarti miner jalan.

### 3.3 Cek di Etherscan

Buka browser:

```
https://etherscan.io/address/0xALAMAT_WALLET_LO
```

- Harus keliatan tx `mine(nonce)` dari wallet lo ke kontrak `0xAC7b5d06fa...`
- Status: Success = dapat reward, Failed = nonce kalah race (normal)

```
https://etherscan.io/token/0xAC7b5d06fa1e77D08aea40d46cB7C5923A87A0cc?a=0xALAMAT_WALLET_LO
```

- Saldo HASH token lo (kalau ada reward)

---

## BAGIAN 4: Monitor Rutin

### Harian (wajib):

1. **Cek saldo Vast.ai**: https://cloud.vast.ai/billing/ - jangan sampai $0, instance bakal mati.
2. **Cek wallet Etherscan**: ada tx anomali ga? saldo ETH abis ga?
3. **Cek miner logs**: `pm2 logs hash-miner --lines 100` lewat SSH.

### Mingguan:

1. **Transfer reward HASH** keluar ke wallet aman (kalau udah accumulate).
2. **Refill saldo Vast.ai** kalau udah tinggal 20%.
3. **Top up ETH gas** kalau wallet miner udah tipis (tapi jangan banyak-banyak).

### Setup Alert (opsional tapi recommended):

Di Vast.ai: Billing -> **Low Balance Alert** -> set threshold $5 dan email lo.

---

## BAGIAN 5: Command Sehari-hari

Semua command ini di SSH session ke instance Vast:

```bash
# Status miner
pm2 status

# Log real-time (CTRL+C buat keluar, miner tetap jalan)
pm2 logs hash-miner

# Log 200 baris terakhir
pm2 logs hash-miner --lines 200

# Restart miner (misal ganti .env)
pm2 restart hash-miner

# Stop sementara
pm2 stop hash-miner

# Start lagi
pm2 start hash-miner

# Monitor CPU/RAM live
pm2 monit

# Cek env var yang ke-load
cat /opt/hash256-cli/.env

# Cek state kontrak
cd /opt/hash256-cli && npm run check
```

---

## BAGIAN 6: Stop / Cleanup

### Skenario A: Pause Sementara (mahal untuk disimpan lama)

Di web console Vast: Instances -> klik **Stop** icon (pause).
- Miner berhenti, tapi storage tetap dibayar (~$0.10-0.20/hari per 10GB).
- Bisa di-resume nanti.

### Skenario B: Stop Permanen

**SEBELUM destroy, transfer sisa ETH keluar!**

1. SSH ke instance:
   ```bash
   pm2 stop hash-miner
   ```

2. Dari laptop lo, import private key wallet miner ke Metamask (temporary).

3. Transfer semua sisa ETH + HASH token ke wallet AMAN lo.

4. Hapus wallet dari Metamask (jangan simpan private key disposable).

5. Di web console Vast: Instances -> klik **Destroy** (icon trash). Konfirmasi.

6. Storage + resources dibebaskan. Biaya berhenti mengalir.

7. (Opsional) Hapus template di Templates tab kalau ga mau pakai lagi.

---

## TROUBLESHOOTING

### Problem: Instance stuck `Scheduling` >5 menit
**Solusi**: Destroy -> pilih host lain. Kadang host tolak job.

### Problem: Instance `Loading` -> `Error`
**Solusi**: 
1. Klik icon **Logs** di kartu instance -> lihat error.
2. Biasanya on-start script gagal (network issue saat npm install).
3. Destroy -> coba lagi dengan host lain.

### Problem: `pm2 status` empty
**Solusi**: On-start script gagal. Cek log:
```bash
cat /var/log/onstart.log
# atau
journalctl -n 200
```

Kalau `npm install` gagal:
```bash
cd /opt/hash256-cli
npm install
pm2 start ecosystem.config.js
pm2 save
```

### Problem: Miner log `insufficient funds for gas`
**Solusi**: Wallet kosong. Kirim ETH dikit ke wallet miner.

### Problem: Miner log banyak `InsufficientWork` / tx revert
**Solusi**: Normal. Kompetitor lebih cepat. Miner auto-ulang loop.

### Problem: SSH disconnect setelah beberapa menit
**Solusi**: Normal, koneksi idle timeout. Miner tetap jalan (karena PM2). Reconnect aja.

### Problem: Saldo Vast.ai habis, instance mati
**Solusi**: Top up saldo di Billing -> instance auto-resume (kalau belum di-destroy).

### Problem: Host matiin mesin mendadak (instance offline)
**Solusi**: Ciri-ciri Vast.ai marketplace. Destroy + pilih host datacenter (bukan home user).

### Problem: Suspicious activity di wallet (tx yang bukan dari lo)
**Solusi**: **DARURAT**. Langsung:
1. Transfer semua ETH/HASH keluar pakai tx gas tinggi (race condition).
2. Destroy instance.
3. Anggap private key compromised. Jangan pakai wallet itu lagi selamanya.

---

## ESTIMASI BIAYA REAL

Misal lo dapat instance $0.06/jam:

```
Harian   : $0.06 * 24   = $1.44
Mingguan : $1.44 * 7    = $10.08
Bulanan  : $1.44 * 30   = $43.20

Plus:
- Gas ETH (variable) : bisa $5-50+/bulan tergantung tx rate & gas price
- Vast top-up cadangan: $10 buffer

Total realistis bulan pertama: $60-100
```

Bandingin sama reward HASH yang lo dapat. Kalau kurang dari ini, **rugi**.
Destroy instance dan evaluate ulang.

---

## CHECKLIST POST-DEPLOY

- [ ] Instance status **Running** (hijau) di console Vast
- [ ] SSH berhasil connect
- [ ] `pm2 status` menunjukkan `hash-miner` online
- [ ] `pm2 logs` menunjukkan hashing aktif (titik-titik keluar)
- [ ] Etherscan menunjukkan tx `mine()` dari wallet lo
- [ ] Saldo Vast.ai cukup minimal 1 minggu
- [ ] 2FA Vast.ai aktif
- [ ] Low balance alert di-setup
- [ ] Private key wallet UTAMA **tidak pernah** diketik ke Vast

Kalau semua centang, selamat. Miner lo jalan di Vast.ai.

Jangan lupa: **evaluate profitabilitas setelah 48 jam**. Kalau gak untung, 
pindah ke VPS tradisional (`../GUIDE.md`) atau stop mining.
