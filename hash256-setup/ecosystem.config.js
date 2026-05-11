// PM2 ecosystem config untuk hash256-cli miner
//
// Cara pakai:
//   1. Copy file ini ke dalam folder hash256-cli
//   2. pm2 start ecosystem.config.js
//   3. pm2 save
//   4. pm2 startup  (jalankan command yang muncul)
//
// Tweakable:
//   - instances: 1 (default). Naikin kalau lo mau multi-process.
//     WARNING: multi-process != multi-thread. Tiap proc pakai private_key
//     yang sama = nonce race antar proc. Kurang optimal. Better mod miner.js
//     pakai worker_threads.
//   - max_memory_restart: auto-restart kalau memory leak
//   - cron_restart: auto-restart tiap jam tertentu (opsional)

module.exports = {
  apps: [
    {
      name: "hash-miner",
      script: "miner.js",
      cwd: __dirname,

      // Single instance, fork mode (bukan cluster)
      instances: 1,
      exec_mode: "fork",

      // Auto-restart config
      autorestart: true,
      max_restarts: 50,
      restart_delay: 5000, // tunggu 5s sebelum restart

      // Memory guard - restart kalau RAM > 500MB (biasanya JS leak)
      max_memory_restart: "500M",

      // Disable file watching (miner CPU-heavy, watch bikin overhead)
      watch: false,

      // Log timestamp
      time: true,

      // Environment
      env: {
        NODE_ENV: "production"
      },

      // Log paths
      out_file: "./logs/out.log",
      error_file: "./logs/err.log",
      merge_logs: true,

      // Opsional: daily restart jam 4 pagi (uncomment kalau mau)
      // cron_restart: "0 4 * * *"
    }
  ]
};
