FROM node:22-bookworm-slim

RUN apt-get update && apt-get install -y --no-install-recommends \
      bash \
      ca-certificates \
      curl \
      git \
      jq \
      openssl \
      && rm -rf /var/lib/apt/lists/*

# Ensure git works cleanly in mounted repos without safe.directory complaints.
RUN git config --system --add safe.directory '*'

CMD ["sleep", "infinity"]
