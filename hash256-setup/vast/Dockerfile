# HASH256 Miner - Docker image for Vast.ai
#
# Build:
#   docker build -t USERNAME/hash256-miner:latest .
#
# Push:
#   docker push USERNAME/hash256-miner:latest
#
# Run locally (test):
#   docker run --rm -it \
#     -e RPC_URL="https://ethereum-rpc.publicnode.com" \
#     -e PRIVATE_KEY="0x..." \
#     USERNAME/hash256-miner:latest

FROM node:22-slim

# Install minimal deps (git for clone, openssh for SSH access in Vast.ai)
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        git \
        openssh-server \
        ca-certificates \
        curl \
    && rm -rf /var/lib/apt/lists/*

# Install PM2 globally
RUN npm install -g pm2 pm2-logrotate --silent

# Setup SSH (for Vast.ai connectivity)
RUN mkdir -p /var/run/sshd /root/.ssh && \
    chmod 700 /root/.ssh && \
    sed -i 's/#PermitRootLogin.*/PermitRootLogin prohibit-password/' /etc/ssh/sshd_config && \
    sed -i 's/#PasswordAuthentication.*/PasswordAuthentication no/' /etc/ssh/sshd_config

# Clone hash256-cli repo
WORKDIR /opt
RUN git clone --depth 1 https://github.com/mrfunntastiic/hash256-cli.git && \
    cd hash256-cli && \
    npm install --omit=dev --no-audit --no-fund && \
    mkdir -p logs

WORKDIR /opt/hash256-cli

# PM2 ecosystem config
RUN printf '%s\n' \
  'module.exports = {' \
  '  apps: [{' \
  '    name: "hash-miner",' \
  '    script: "miner.js",' \
  '    cwd: "/opt/hash256-cli",' \
  '    instances: 1,' \
  '    exec_mode: "fork",' \
  '    autorestart: true,' \
  '    max_restarts: 50,' \
  '    restart_delay: 5000,' \
  '    max_memory_restart: "500M",' \
  '    watch: false,' \
  '    time: true,' \
  '    out_file: "/opt/hash256-cli/logs/out.log",' \
  '    error_file: "/opt/hash256-cli/logs/err.log",' \
  '    merge_logs: true' \
  '  }]' \
  '};' > /opt/hash256-cli/ecosystem.config.js

# Entrypoint script
COPY entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod +x /usr/local/bin/entrypoint.sh

EXPOSE 22

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
