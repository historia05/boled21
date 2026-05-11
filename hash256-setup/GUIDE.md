# HASH256 Miner - Deploy Guide (VPS Ubuntu)

> Step-by-step dari VPS kosong sampai miner jalan 24/7.
> Total waktu: ~15-20 menit.

---

## Prasyarat

- VPS Ubuntu 22.04 atau 24.04 (sudah login sebagai `root` atau user dengan sudo)
- Wallet Ethereum baru + private key
- Saldo ETH untuk gas (min 0.01 ETH)
- RPC URL (default pakai public RPC, atau Alchemy/Infura)

---

## STEP 1: Login ke VPS

Dari laptop/PC lo:

```bash
ssh root@IP_VPS_LO
```

Kalau pakai SSH key:

```bash
ssh -i ~/.ssh/id_rsa root@IP_VPS_LO
```

---

## STEP 2: Opsi A - Pakai Script Otomatis (RECOMMENDED)

Paling cepat, tinggal jalanin 1 command.

```bash
curl -fsSL https://raw.githubusercontent.com/mrfunntastiic/hash256-cli/main/README.md -o /dev/null  # test koneksi

# Download install script (edit URL kalau lo host sendiri)
wget https://YOUR_URL/install.sh
chmod +x install.sh
sudo ./install.sh
```

Script akan:
1. Update sistem
2. Install Node.js 22 LTS
3. Install PM2
4. Clone repo
5. Minta input RPC_URL dan PRIVATE_KEY (input private key hidden)
6. Start miner dengan PM2
7. Setup auto-start saat VPS reboot

Kalau lo pilih opsi ini, **skip ke STEP 6** untuk verifikasi.

---

## STEP 2: Opsi B - Manual Step-by-Step

Kalau lo mau paham tiap step, ikutin manual.

### 2B.1 Update sistem

```bash
apt update && apt upgrade -y
```

### 2B.2 Install dependencies dasar

```bash
apt install -y curl git nano ca-certificates gnupg ufw fail2ban
```

### 2B.3 Install Node.js 22 LTS

```bash
curl -fsSL https://deb.nodesource.com/setup_22.x | bash -
apt install -y nodejs

# Verifikasi
node -v    # harus v22.x.x
npm -v     # harus 10.x.x atau lebih
```

### 2B.4 Install PM2 (process manager)

```bash
npm install -g pm2
pm2 -v
```

---

## STEP 3: Clone Repo & Install

```bash
cd /opt
git clone https://github.com/mrfunntastiic/hash256-cli.git
cd hash256-cli
npm install
```

---

## STEP 4: Setup `.env`

```bash
cp .env.example .env
nano .env
```

Edit jadi:

```env
RPC_URL=https://eth-mainnet.g.alchemy.com/v2/YOUR_ALCHEMY_KEY
PRIVATE_KEY=0xabcd1234...PRIVATE_KEY_WALLET_BARU_LO
```

Simpan: `CTRL+X`, `Y`, `Enter`.

**Kunci permission biar aman:**

```bash
chmod 600 .env
```

---

## STEP 5: Test Jalanin Manual Dulu

Sebelum pakai PM2, test apakah miner bisa jalan:

```bash
# Cek state kontrak dulu
npm run check
```

Harus output state kontrak tanpa error.

```bash
# Test miner 30 detik
timeout 30 npm start
```

Kalau lo liat output `Wallet: 0x...`, `Era: ...`, `Difficulty: ...` dan titik-titik
(`.......`) artinya miner lagi hashing. CTRL+C untuk stop.

---

## STEP 6: Jalankan Miner dengan PM2

```bash
cd /opt/hash256-cli

# Start
pm2 start miner.js --name hash-miner --time

# Cek status
pm2 status

# Lihat log real-time
pm2 logs hash-miner
```

Keluar dari logs: `CTRL+C` (miner tetap jalan di background).

---

## STEP 7: Setup Auto-Start saat Reboot

Biar kalau VPS restart, miner otomatis jalan lagi:

```bash
pm2 save
pm2 startup

# Copy-paste command yang muncul (biasanya command dimulai dengan `sudo env...`)
# Lalu:
pm2 save
```

---

## STEP 8: Setup Firewall (OPSIONAL tapi recommended)

```bash
ufw allow 22/tcp
ufw --force enable
ufw status
```

---

## STEP 9: Verifikasi Miner Jalan

### Cek proses
```bash
pm2 status
# hash-miner harus status "online"
```

### Cek log
```bash
pm2 logs hash-miner --lines 50
```

Harus ada output mining aktif.

### Cek saldo HASH (dari luar VPS)
Buka di browser:
```
https://etherscan.io/token/0xAC7b5d06fa1e77D08aea40d46cB7C5923A87A0cc?a=0xALAMAT_WALLET_LO
```

Kalau dapat reward, saldo bakal muncul di sini.

### Cek tx history
```
https://etherscan.io/address/0xALAMAT_WALLET_LO
```

Lihat tx `mine(nonce)` yang sukses / gagal.

---

## Command Sehari-hari

```bash
# Lihat status
pm2 status

# Lihat log (terakhir 100 baris)
pm2 logs hash-miner --lines 100

# Lihat log real-time
pm2 logs hash-miner

# Restart miner (misal abis edit .env)
pm2 restart hash-miner

# Stop miner
pm2 stop hash-miner

# Start lagi
pm2 start hash-miner

# Delete dari PM2
pm2 delete hash-miner

# Monitor CPU/RAM
pm2 monit
```

---

## Troubleshooting

### Problem: `npm install` error / gagal
```bash
cd /opt/hash256-cli
rm -rf node_modules package-lock.json
npm install
```

### Problem: `Isi RPC_URL dan PRIVATE_KEY`
File `.env` belum bener. Cek:
```bash
cat /opt/hash256-cli/.env
```
Harus ada 2 baris `RPC_URL=...` dan `PRIVATE_KEY=0x...`.

### Problem: `insufficient funds for gas`
Wallet kosong. Kirim ETH (min 0.01) ke alamat wallet lo.

### Problem: TX selalu `InsufficientWork`
Kompetitor lebih cepat submit. Normal. Miner akan ulang loop.

### Problem: TX selalu `GenesisNotComplete`
Mining belum dibuka oleh kontrak. Tunggu atau cek di Etherscan.

### Problem: RPC error / timeout
Pakai RPC lain. Ganti `RPC_URL` di `.env`, lalu `pm2 restart hash-miner`.

### Problem: VPS CPU 100% terus
Itu normal - miner memang pakai CPU penuh. Kalau lo butuh throttle,
stop miner pas jam tertentu pakai cron:
```bash
crontab -e
# Tambah:
# 0 0 * * * pm2 stop hash-miner
# 0 6 * * * pm2 start hash-miner
```

### Problem: Disk penuh gara-gara log PM2
```bash
pm2 install pm2-logrotate
pm2 set pm2-logrotate:max_size 10M
pm2 set pm2-logrotate:retain 7
```

---

## Update Miner

Kalau repo hash256-cli ada update:

```bash
cd /opt/hash256-cli
git pull
npm install
pm2 restart hash-miner
```

---

## Uninstall / Stop Permanen

```bash
# Stop dan hapus dari PM2
pm2 stop hash-miner
pm2 delete hash-miner
pm2 save

# Hapus folder
rm -rf /opt/hash256-cli

# Kalau mau uninstall Node.js juga
apt remove -y nodejs
apt autoremove -y
```

Jangan lupa **transfer sisa ETH** di wallet mining ke wallet aman sebelum stop
permanen. Pakai Metamask/tool wallet lain, bukan CLI ini.

---

## Checklist Pasca-Deploy

- [ ] `pm2 status` menunjukkan `hash-miner` online
- [ ] `pm2 logs hash-miner` menunjukkan aktivitas hashing
- [ ] Etherscan menampilkan tx dari wallet mining
- [ ] Auto-start setelah reboot (test dengan `reboot` lalu SSH ulang)
- [ ] Firewall aktif (`ufw status` = active)
- [ ] `.env` permission 600

Done. Miner lo sekarang jalan 24/7.
