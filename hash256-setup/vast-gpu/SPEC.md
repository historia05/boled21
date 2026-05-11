# HASH256 GPU Miner di Vast.ai - Spesifikasi

> Miner: [mrfunntastiic/hash256-cli-with-gpu](https://github.com/mrfunntastiic/hash256-cli-with-gpu)
> Versi Rust native dengan OpenCL GPU acceleration.

---

## 1. Kenapa Versi GPU Ini Cocok untuk Vast.ai

Beda total sama versi JS (`hash256-cli` biasa):

| Hal | hash256-cli (JS) | hash256-cli-with-gpu (Rust) |
|---|---|---|
| Bahasa | Node.js single-thread | Rust multi-thread |
| GPU | Tidak ada | OpenCL (NVIDIA/AMD/Intel) |
| Hashrate laptop 8-core | ~1-5k H/s | ratusan ribu - jutaan H/s |
| Hashrate dengan GPU | N/A | **100 MH/s - 1.8 GH/s** |
| Cocok di Vast.ai? | ❌ GPU idle, waste | ✅ GPU 100% used |
| Gas control | Default | EIP-1559 explicit |

**Kesimpulan**: Vast.ai sekarang MASUK AKAL karena GPU yang lo bayar dipakai penuh.

---

## 2. Spek GPU Rekomendasi

Miner ini keccak256-bound (mirip 0xBitcoin, bukan ethash). Ranking value/performance:

### 🏆 Best Value: RTX 3060 / 3060 Ti
- Estimated: 300-500 MH/s
- Vast price: $0.10-0.20/jam (Secure Cloud)
- VRAM 8-12 GB (overkill, tapi whatever)
- Sweet spot karena oversupply post-Ethereum Merge
- **Pilih ini kalau bingung.**

### Bagus Juga: RTX 2060/2070, RTX 3070
- 2060/2070: 200-300 MH/s, $0.08-0.15/jam
- 3070: ~500-700 MH/s, $0.15-0.25/jam

### Flagship (diminishing returns)
- RTX 3080/3090: 600-900 MH/s, $0.20-0.40/jam
- RTX 4070/4080: 800 MH/s - 1.2 GH/s, $0.30-0.50/jam
- RTX 4090: 1.4-1.8 GH/s, $0.50-0.80/jam
- Performance tinggi tapi harga juga naik proporsional

### Budget Entry
- GTX 1660 / 1660 Ti: 80-120 MH/s, $0.04-0.08/jam
- GTX 1060: 60-100 MH/s, $0.03-0.06/jam
- Tolerable, tapi reward/jam kecil

### Yang HARUS Di-Skip

- ❌ **AMD GPU (RX 580/6700 dll)** — ROCm OpenCL driver di Vast.ai sering broken
- ❌ **GTX 900-series ke bawah** — OpenCL 2.0 support lemah
- ❌ **Tesla/Quadro tua** — overpriced vs consumer
- ❌ **GPU dengan driver <535** — OpenCL ICD kadang gak mount

---

## 3. Filter Search Vast.ai

```
☑ Show Secure Cloud Only           ← WAJIB (security + consistency)
☐ Show Interruptible               ← MATIKAN
GPU Count            : 1 (single GPU cukup untuk single miner)
GPU Name             : RTX 3060 (atau 3060 Ti / 3070)
Host Reliability     : >= 99%
Max Duration         : >= 7 days
CPU Cores            : >= 4 (buat host runtime)
CPU RAM              : >= 8 GB
Disk                 : >= 20 GB (Rust build bisa 5-10 GB)
Inet Up/Down         : >= 50 Mbps
CUDA Version         : >= 11.0 (driver OK buat OpenCL modern)
Ubuntu               : 22.04 atau 24.04
Sort by              : $/Hour ascending
```

### Harga Target per GPU

| GPU | Max $/jam yang WAJAR |
|---|---|
| GTX 1660 | $0.06 |
| RTX 2060 | $0.10 |
| RTX 3060 | $0.15 |
| RTX 3060 Ti | $0.18 |
| RTX 3070 | $0.20 |
| RTX 3080 | $0.30 |
| RTX 3090 | $0.40 |
| RTX 4070 | $0.40 |
| RTX 4090 | $0.70 |

Kalau harga di atas ini → host overpriced, skip.

---

## 4. Setup Strategy

Karena miner pakai **Rust + OpenCL**, dua pilihan:

### Opsi A: Build di Vast.ai (TIDAK RECOMMENDED)
- Download Rust toolchain (~500 MB)
- `cargo build --release` (5-15 menit tergantung CPU)
- Butuh disk 10-15 GB buat build artifacts
- Startup lama → lo tetap bayar jam pertama

### Opsi B: Pre-build di GitHub Actions / Docker Hub (RECOMMENDED)
- Build binary `hash-miner-rs` sekali di runner CI
- Push image ke Docker Hub
- Vast.ai tinggal pull → langsung jalan dalam ~1 menit

**Kita pakai Opsi B.** Sekalian gue bikinin Dockerfile + workflow.

### Opsi C: Pre-built binary + image CUDA base (HYBRID, SIMPLEST)
- Image Vast.ai: `nvidia/cuda:12.4.0-runtime-ubuntu22.04` (OpenCL ICD tersedia)
- On-start script: download pre-built Linux binary dari GitHub release
- Binary dibuild oleh lo di GitHub Actions, publish sebagai release asset
- No Docker Hub needed

**Ini paling simple.** Tapi lo butuh GitHub Actions / local build Linux.

**Default paket kita**: **Opsi B** (Docker image) dengan **fallback Opsi A** (build on-start) kalau lo males setup CI.

---

## 5. Environment Variables (Penting!)

Miner ini punya banyak knob:

| Env Var | Default | Rekomendasi Vast.ai |
|---|---|---|
| `PRIVATE_KEY` | (required) | wallet disposable |
| `RPC_URL` | `https://eth.llamarpc.com` | Alchemy URL (stabil) |
| `MINER_THREADS` | num_cpus | Biarkan default |
| `GPU` | `0` | **`1` untuk enable GPU** |
| `GPU_BATCH` | `4194304` (4M) | Tune sesuai GPU VRAM |
| `PRIORITY_GWEI` | `5.0` | **3-5** (balance speed & cost) |
| `MAX_FEE_GWEI` | `100.0` | **50-80** (ceiling wajar) |
| `GAS_LIMIT_OVERRIDE` | auto-estimate | Biarkan kosong |

### Tuning `GPU_BATCH`:
- 2-4 GB VRAM: `1048576` (1M)
- 6-8 GB VRAM: `2097152` - `4194304` (2-4M)
- 12+ GB VRAM: `8388608` (8M) atau biarkan default

Batch lebih besar = throughput naik, tapi **latency per dispatch juga naik**. Kalau epoch berubah, waste compute lebih besar. Default 4M biasanya optimal.

---

## 6. Biaya Realistis per GPU

Asumsi: Secure Cloud, RTX 3060 @ $0.12/jam

```
Instance:    $0.12 × 24 = $2.88/hari
Instance:    $2.88 × 30 = $86.40/bulan

Gas ETH (moderate mining, 10 tx/hari @ 15 gwei):
             ~0.0012 ETH × 10 × 30 = 0.36 ETH/bulan
             Di harga $3000/ETH = $1080/bulan ← PERHATIAN

Total per bulan: ~$1,166

Reward HASH yang didapat: tergantung kompetisi + harga token
```

**Reality check**: Ini cuma profit kalau:
1. Hashrate lo > kompetitor (network share signifikan)
2. Gas price low (<15 gwei avg)
3. Harga HASH token naik / stable
4. Banyak tx berhasil (bukan revert)

Kalau ga yakin → **jangan mulai 24/7**. Run 6-12 jam dulu, hitung profit real, baru keputusan.

---

## 7. Security Considerations

Sama seperti versi CPU, tapi ada tambahan:

1. **Binary precompiled** — pastikan build dari source yang TRUSTED (`mrfunntastiic/hash256-cli-with-gpu` official atau fork lo sendiri).
2. **Docker image** — push ke Docker Hub PRIVATE, atau build from source di Vast.
3. **OpenCL kernel** — sudah di-self-test sebelum mining. Kalau self-test fail → miner abort. Safe.
4. **Wallet disposable** — tetap wajib. Max 0.02 ETH.
5. **Monitoring wajib** — GPU miner submit tx lebih sering = attack window lebih lebar.

---

## 8. Kriteria Keputusan (Baca Ulang)

Setelah tau ada versi GPU, revisi keputusan:

### [ ] Apakah gue punya CI/GitHub Actions buat build Rust binary?
- YES → pakai Opsi B (Docker image) atau Opsi C (release binary)
- NO → pakai Opsi A (build on-start), tapi loss 10-15 menit per instance

### [ ] Apakah harga GPU + gas ETH masih masuk akal?
- Hitung dulu sebelum commit 24/7.
- Sweet spot: RTX 3060 Secure Cloud <= $0.15/jam.

### [ ] Apakah gue siap benchmark 6 jam untuk ukur real hashrate & reward?
- Kalau NO, skip Vast.ai.

### [ ] Apakah gue paham Rust build bisa gagal di instance tertentu?
- Kalau OpenCL ICD nggak ada → miner fallback ke CPU (masih ada).
- Worst case: waste 1 jam instance time, pindah host lain.

Kalau semua ✅ → lanjut ke `GUIDE.md`.
