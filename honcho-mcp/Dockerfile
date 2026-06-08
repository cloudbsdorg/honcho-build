FROM node:20-slim AS base

RUN apt-get update && \
    apt-get install -y --no-install-recommends ca-certificates && \
    rm -rf /var/lib/apt/lists/*

WORKDIR /app

COPY mcp-src/package.json mcp-src/package-lock.json ./
COPY mcp-src/wrangler.toml mcp-src/tsconfig.json ./

COPY mcp-src/src ./src
COPY patches/config.ts ./src/config.ts

RUN npm ci --ignore-scripts --omit=dev

COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

EXPOSE 8787

HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
  CMD node -e "fetch('http://localhost:8787/').then(r => process.exit(r.status === 401 ? 0 : 1)).catch(() => process.exit(1))" || exit 1

CMD ["/entrypoint.sh"]
