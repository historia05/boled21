# Vast.ai HASH256 Miner - QUICK START (Copy-Paste Edition)

Versi singkat dari `RUNNING.md`. Cocok kalau lo udah paham alurnya, 
tinggal eksekusi. Kalau newbie, baca `RUNNING.md` dulu.

---

## 1. Prep (di laptop)

```bash
# Generate SSH key
ssh-keygen -t ed25519 -C "vast-hash256" -f ~/.ssh/vast_hash256

# Show public key (buat paste ke Vast)
cat ~/.ssh/vast_hash256.pub

# Show on-start script (buat paste ke Vast template)
cat hash256-setup/vast/onstart.sh
```

## 2. Vast.ai Console

### 2a. Daftarin SSH key
Account > Keys > SSH Keys > New > paste public key

### 2b. Bikin Template
Templates > New Template:

| Field | Value |
|---|---|
| Name | `hash256-miner` |
| Image | `node:22-slim` |
| Launch Mode | SSH |
| Docker Options | `-p 22:22 --restart unless-stopped` |
| Disk | 10 GB |
| On-start Script | (paste isi `onstart.sh`) |

Env Variables:
| Name | Value |
|---|---|
| `RPC_URL` | URL Ethereum RPC lo |
| `PRIVATE_KEY` | `0x` + 64 hex chars wallet disposable |
| `PUBLIC_KEY` | Isi `vast_hash256.pub` lo |

### 2c. Search & Rent
Search filters:
```
[x] Show Secure Cloud Only
Availability: On-Demand
GPU Count: 1
Reliability: >= 98%
CPU Cores: >= 4
CPU RAM: >= 4 GB
Disk: >= 10 GB
Max Duration: >= 7 days
Sort by: $/Hour ascending
```

Target harga: **$0.04 - $0.10/jam**.

Select template `hash256-miner` > Rent.

Wait sampai status Running (2-3 menit).

## 3. Verify

```bash
# SSH dari laptop (copy command dari halaman instance Vast)
ssh -p PORT root@HOST -i ~/.ssh/vast_hash256

# Di dalam instance
pm2 status
pm2 logs hash-miner --lines 50
```

Harus liat hashing aktif (titik-titik `....`).

## 4. Monitor

```bash
# Cek wallet di Etherscan
https://etherscan.io/address/0xALAMAT_LO

# Cek HASH balance
https://etherscan.io/token/0xAC7b5d06fa1e77D08aea40d46cB7C5923A87A0cc?a=0xALAMAT_LO

# Cek billing Vast.ai
https://cloud.vast.ai/billing/
```

## 5. Stop (kalau udah)

```bash
# SSH ke instance, stop miner
pm2 stop hash-miner

# Di laptop, transfer sisa ETH + HASH keluar via Metamask

# Di Vast web: Instances > Destroy
```

## Full Command Reference

```bash
pm2 status                              # cek status
pm2 logs hash-miner                     # logs real-time
pm2 logs hash-miner --lines 200         # logs 200 baris
pm2 restart hash-miner                  # restart
pm2 stop hash-miner                     # stop
pm2 start hash-miner                    # start
pm2 monit                               # monitor CPU/RAM
cd /opt/hash256-cli && npm run check    # cek state kontrak
cat /opt/hash256-cli/.env               # cek config
```

Done. Detail & troubleshooting di `RUNNING.md`.
