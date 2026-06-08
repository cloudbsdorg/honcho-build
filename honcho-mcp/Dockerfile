FROM node:20-slim

WORKDIR /app

COPY mcp-src/ ./

COPY patches/config.ts src/config.ts

RUN grep -q "refusing to fall back" src/config.ts && \
    ! grep -qE '(^|[^\\])\|\| *"https://api\.honcho\.dev"' src/config.ts && \
    echo "MCP hardening applied: fail-loud active"

RUN npm install --ignore-scripts

EXPOSE 8787

COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

CMD ["/entrypoint.sh"]
