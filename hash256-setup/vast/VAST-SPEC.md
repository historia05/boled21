# HASH256 Miner di Vast.ai - Spesifikasi & Keputusan

> **TL;DR**: Vast.ai bisa dipakai, tapi **lebih mahal dan lebih beresiko** dari
> VPS biasa untuk miner CPU-only ini. Baca dulu semuanya sebelum deploy.

---

## 1. Kenapa Vast.ai Bukan Pilihan Ideal

### Masalah #1: Risiko Security Private Key

Vast.ai = marketplace peer-to-peer. Instance lo jalan di mesin **orang lain**.

| Fakta | Implikasi |
|---|---|
| Host punya root access ke hardware fisik | Host bisa inspect memory container |
| Instance berjalan di Docker container | Isolation, tapi bukan perlindungan absolut dari host |
| Host bisa siapa aja, termasuk home user | Trust level = tidak setara datacenter |
| Instance bisa di-snapshot oleh host | Filesystem container bisa di-dump |

**Karena miner butuh `PRIVATE_KEY` wallet**, ini risiko yang TIDAK ADA di VPS biasa
(Hetzner, DO, Contabo) yang lo sewa langsung dari datacenter operator.

### Mitigasi WAJIB

1. **Filter hanya "Secure Cloud"** — host datacenter terverifikasi oleh Vast
2. **Pakai wallet disposable** — max saldo 0.02 ETH, jangan lebih
3. **Jangan pernah** pakai wallet utama atau wallet dengan saldo besar
4. **Monitor wallet** di Etherscan secara rutin
5. **Transfer reward HASH keluar** secara berkala, jangan biarkan menumpuk

### Masalah #2: Pricing Model Nggak Cocok

Vast.ai dirancang untuk **GPU workload** (training, inference AI). Miner hash256-cli adalah:
- CPU-bound (keccak256 loop di JavaScript)
- Single-thread (gak scale ke multi-core dengan baik)
- **Gak butuh GPU sama sekali**

Tapi Vast.ai umumnya mensyaratkan ≥1 GPU per instance. Lo akhirnya **bayar GPU
yang idle** sepanjang waktu. Inefisien.

### Masalah #3: Harga vs VPS Tradisional

| Platform | Spek serupa | Harga/bulan | Catatan |
|---|---|---|---|
| Hetzner CX22 | 2 vCPU dedicated, 4GB | **~$5** | Datacenter owned |
| Contabo VPS 10 | 3 vCPU, 8GB | **~$5** | Datacenter owned |
| Vast.ai (Secure Cloud, CPU only path) | 4 vCPU, 4GB + GPU idle | **$30-75** | 6-15x lebih mahal |
| Vast.ai Interruptible (cheap) | 4 vCPU, 4GB | $15-30 | **Bisa di-preempt** → waste gas |

---

## 2. Spek Optimal (Kalau Tetap Mau Lanjut)

### Filter Search di Vast.ai Console

| Filter | Value | Kenapa |
|---|---|---|
| **Secure Cloud Only** | ✅ ON (WAJIB) | Security untuk private key |
| **Rental Type** | On-Demand | Interruptible = preempt = waste gas tx |
| **GPU Count** | 1 (termurah, nggak dipakai) | Vast biasanya butuh min 1 GPU |
| **CPU Cores** | min 4 | Headroom OS + PM2 + miner |
| **CPU RAM** | min 4 GB | Node.js runtime + buffer |
| **Disk** | min 10 GB | Minimal banget |
| **Host Reliability** | min 98% | Skip host flaky |
| **Max Duration** | ≥ 7 hari | Biar gak kena auto-stop |
| **Internet** | ≥ 50 Mbps up/down | RPC calls stabil |
| **CUDA Version** | tidak perlu diset | Nggak pakai GPU anyway |
| **Sort** | `dph_total` ascending | Cari termurah |

### Target Budget

- **$0.04 - $0.10/jam** = $28-72/bulan
- Hindari instance < $0.02/jam (biasanya home user, skip Secure Cloud)
- Hindari instance > $0.15/jam untuk spek segini (overpriced)

### Pilih GPU Apa?

Ironisnya, cari yang **GPU termurah / paling tua**:
- GTX 1050 / 1060 / 1650 (kalau ada)
- Atau RTX 2060 yang host-nya oversupply

GPU gak dipakai, tapi lo tetap bayar. Jadi pilih yang paling cheap.

---

## 3. Rental Type: On-Demand vs Interruptible

| Rental Type | Harga | Untuk Miner Ini |
|---|---|---|
| **On-Demand** | Normal | ✅ **RECOMMENDED** |
| **Interruptible** | 50-70% lebih murah | ❌ Hindari |
| **Reserved** | Diskon jangka panjang | Opsional, kalau yakin lanjut |

**Kenapa Interruptible JELEK untuk miner ini:**

Scenario: Miner lo udah submit tx `mine(nonce)`. Gas: 0.0012 ETH. Sedetik kemudian instance di-preempt.
- Tx udah masuk mempool → gas **tetap kepotong**
- Nggak sempat lihat apakah sukses atau revert
- Reward (kalau ada) mungkin ga sempat lo klaim / verifikasi
- Saat lo reschedule instance, state kontrak udah beda

Lose-lose. Pakai On-Demand.

---

## 4. Setup Model: Docker Template

Vast.ai jalan pakai Docker container. Lo nggak punya akses root fisik, cuma container.

Kita butuh:
1. **Docker image** berisi Node.js 22 + miner code
2. **On-start script** yang set env var + spawn miner
3. **SSH key** lo di-register di Vast account
4. **Template** di Vast yang nyimpen semua config

File yang disiapkan di folder ini:
- `Dockerfile` - build image miner
- `onstart.sh` - script yang jalan saat instance start
- `VAST-GUIDE.md` - step-by-step deploy

---

## 5. Kriteria Keputusan Final

Jawab ini jujur sebelum lanjut:

### [ ] Apakah lo siap bayar 6-15x lebih mahal dari VPS?
Kalau jawabannya NO → balik pakai `GUIDE.md` utama (VPS).

### [ ] Apakah lo bisa pakai wallet disposable dengan saldo < 0.02 ETH?
Kalau jawabannya NO → jangan pakai Vast.ai.

### [ ] Apakah lo siap monitor wallet tiap hari untuk deteksi anomali?
Kalau jawabannya NO → risiko security tinggi.

### [ ] Apakah lo paham instance Vast.ai bisa mati mendadak (host matiin PC)?
Kalau jawabannya NO → baca dulu [docs.vast.ai](https://docs.vast.ai) soal reliability.

Kalau semua ✅ → lanjut ke `VAST-GUIDE.md`.

---

## 6. Rekomendasi Jujur

Gue sebagai asisten lo kasih rekomendasi urutan pilihan:

1. **Hetzner CX22 / Contabo VPS** ($5/bln) — tetap pilihan terbaik untuk miner ini.
2. **Dedicated server / PC rumah** — kalau lo punya hardware nganggur.
3. **Vast.ai Secure Cloud On-Demand** — kalau lo udah coba 1 & 2 dan ada reason khusus.
4. **Vast.ai Interruptible / non-Secure** — **jangan**. Terlalu berisiko untuk workload dengan private key.

Vast.ai is built for AI/ML researchers training models. Miner ini bukan use case yang cocok.
