# HASH256 Miner - Paket Setup Lengkap

Paket ini berisi semua yang lo butuhkan untuk deploy miner
[mrfunntastiic/hash256-cli](https://github.com/mrfunntastiic/hash256-cli) di
VPS Ubuntu dengan rapi dan aman.

## Isi Paket

| File | Fungsi | Kapan dipakai |
|---|---|---|
| `SPEC.md` | Spek infra, budget, kriteria keputusan, keamanan | **Baca DULU** sebelum beli VPS |
| `GUIDE.md` | Panduan deploy step-by-step (manual + otomatis) | Saat deploy ke VPS |
| `install.sh` | Script installer otomatis one-shot | Dijalanin di VPS baru |
| `ecosystem.config.js` | Config PM2 (auto-restart, logging, memory guard) | Disalin ke folder miner |

## Quick Start (3 Langkah)

### 1. Baca SPEC.md
Pahamin budget, risiko, dan kriteria keputusan. **Jangan skip ini.**

### 2. Beli VPS
Rekomendasi: **Hetzner CX22** (~EUR 4.5/bulan) atau VPS setara dengan:
- Ubuntu 22.04/24.04 LTS
- Minimum 2 vCPU, 2GB RAM
- Dedicated CPU (bukan burstable)

### 3. Deploy
SSH ke VPS baru lo, upload `install.sh`, lalu:

```bash
chmod +x install.sh
sudo ./install.sh
```

Script bakal tanya `RPC_URL` dan `PRIVATE_KEY`, terus jalanin semua otomatis.

## Alur Lengkap

```
[Baca SPEC.md]
      |
      v
[Beli VPS + buat wallet baru + isi ETH gas]
      |
      v
[SSH ke VPS]
      |
      v
[Upload install.sh atau ikutin GUIDE.md manual]
      |
      v
[Input RPC_URL + PRIVATE_KEY]
      |
      v
[Miner jalan 24/7 via PM2]
      |
      v
[Monitor: pm2 logs hash-miner]
      |
      v
[Cek saldo di Etherscan secara berkala]
```

## Cara Upload File ke VPS

### Opsi 1: `scp` dari laptop
```bash
scp install.sh root@IP_VPS:/root/
```

### Opsi 2: Paste langsung di VPS pakai nano
```bash
nano install.sh
# Paste isi file, CTRL+X, Y, Enter
chmod +x install.sh
```

### Opsi 3: Host di Gist/GitHub, pakai wget
```bash
# Upload install.sh lo ke Gist dulu, dapet raw URL-nya
wget https://gist.githubusercontent.com/.../install.sh
chmod +x install.sh
sudo ./install.sh
```

## Setelah Deploy

Lihat bagian "Command Sehari-hari" di `GUIDE.md`.

Ringkas:
```bash
pm2 status              # cek status
pm2 logs hash-miner     # lihat log
pm2 restart hash-miner  # restart
pm2 monit               # monitor CPU/RAM
```

## Support Matrix

| Item | Versi |
|---|---|
| OS | Ubuntu 22.04, Ubuntu 24.04 |
| Node.js | 22 LTS (via NodeSource) |
| PM2 | latest |
| hash256-cli | main branch |

## Catatan Penting

1. **JANGAN commit `.env`** ke git manapun.
2. **JANGAN pakai wallet utama.** Wallet mining = wallet baru, ETH seperlunya.
3. **JANGAN deploy 24/7 sebelum test 2-4 jam** dulu untuk ukur profitabilitas.
4. **Selalu verifikasi alamat kontrak** di Etherscan:
   `0xAC7b5d06fa1e77D08aea40d46cB7C5923A87A0cc`

## Kalau Ada Masalah

1. Cek bagian **Troubleshooting** di `GUIDE.md`
2. Cek log: `pm2 logs hash-miner --lines 200`
3. Cek tx wallet di Etherscan: `https://etherscan.io/address/0xALAMAT_LO`
