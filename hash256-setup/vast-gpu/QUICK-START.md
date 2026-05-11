# HASH256 GPU Miner Vast.ai - QUICK START

Versi paling ringkas. Untuk detail → `GUIDE.md`.

## 1. Prep (laptop) — 5 min

```bash
# SSH key
ssh-keygen -t ed25519 -C "vast-hash256-gpu" -f ~/.ssh/vast_gpu
cat ~/.ssh/vast_gpu.pub   # copy ini

# Cat onstart script (buat paste ke Vast template)
curl -s https://raw.githubusercontent.com/historia05/boled21/hash256-setup/hash256-setup/vast-gpu/onstart.sh
```

## 2. Wallet Setup — 3 min

- Metamask > new account > copy address
- Kirim 0.02 ETH ke address ini (JANGAN LEBIH)
- Export private key: `0x` + 64 hex

## 3. RPC — 3 min

- alchemy.com > Sign up > Create App > Ethereum Mainnet
- Copy HTTPS URL (format: `https://eth-mainnet.g.alchemy.com/v2/XXX`)

## 4. Vast.ai Template — 5 min

https://cloud.vast.ai > Templates > New:

| Field | Value |
|---|---|
| Name | `hash256-gpu` |
| Image | `nvidia/cuda:12.4.0-devel-ubuntu22.04` |
| Launch Mode | SSH |
| Docker Options | `-p 22:22 --gpus all --restart unless-stopped` |
| Disk | 20 GB |
| On-start Script | (paste isi onstart.sh dari step 1) |

Env Variables (+ Add):

| Name | Value |
|---|---|
| `RPC_URL` | Alchemy URL (step 3) |
| `PRIVATE_KEY` | `0x...` (step 2) |
| `PUBLIC_KEY` | isi `~/.ssh/vast_gpu.pub` (step 1) |
| `GPU` | `1` |
| `PRIORITY_GWEI` | `5.0` |
| `MAX_FEE_GWEI` | `80.0` |

## 5. Search & Rent — 5 min

Filter:
```
[x] Secure Cloud Only
Availability: On-Demand
GPU Name: RTX 3060  (atau 3060 Ti)
Reliability: >= 99%
CPU RAM: >= 8 GB
Disk: >= 20 GB
Max Duration: >= 7 days
CUDA: >= 11.0
Template: hash256-gpu
Sort: $/Hour asc
```

Target harga RTX 3060: **$0.10-0.15/jam**.

Rent.

## 6. Wait & Verify — 15 min

SSH setelah instance `Running`:
```bash
ssh -p PORT root@HOST -i ~/.ssh/vast_gpu

# Lihat progress build (5-15 min pertama)
tail -f /var/log/onstart.log

# Setelah build selesai
systemctl status hash-miner
tail -f /var/log/hash-miner.log

# Harus lihat:
# 🎮 GPU device: NVIDIA GeForce RTX 3060
# ✅ GPU self-test passed
# ⚡ 300,000,000+ H/s ...
```

## 7. Monitor (daily)

```bash
# Hashrate
tail -f /var/log/hash-miner.log | grep H/s

# GPU usage
watch -n 1 nvidia-smi

# Etherscan
# https://etherscan.io/address/0xLO
# https://etherscan.io/token/0xAC7b5d06fa1e77D08aea40d46cB7C5923A87A0cc?a=0xLO

# Vast billing
# https://cloud.vast.ai/billing/
```

## 8. Evaluate (24 hours in)

Hitung:
- Total gas ETH terpakai (Etherscan)
- Total HASH didapat (Etherscan token balance)
- Biaya instance 24h (Vast billing)
- Profit = (HASH × harga) - gas - instance cost

Kalau negatif selama 2-3 hari, **stop**.

## 9. Stop & Destroy

```bash
# SSH ke instance
systemctl stop hash-miner

# Di laptop: Metamask import PK > transfer ETH+HASH keluar > hapus PK

# Vast web: Instances > Destroy
```

## Common Commands

```bash
# Cek status
systemctl status hash-miner

# Restart
systemctl restart hash-miner

# Log live
tail -f /var/log/hash-miner.log

# Log from start
cat /var/log/hash-miner.log | less

# Edit config
nano /opt/hash256-cli-with-gpu/.env
systemctl restart hash-miner

# GPU monitoring
nvidia-smi
watch -n 1 nvidia-smi

# Manual recovery (kalau service mati)
curl -fsSL https://raw.githubusercontent.com/historia05/boled21/hash256-setup/hash256-setup/vast-gpu/bootstrap.sh \
  | RPC_URL="https://..." PRIVATE_KEY="0x..." bash
```
