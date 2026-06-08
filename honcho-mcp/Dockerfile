# cloudbsd/honcho-mcp - Streamable HTTP bridge to self-hosted Honcho
# Base: node:20-slim (NOT oven/bun - wrangler 4.x refuses to run under Bun)
# Install with --ignore-scripts to bypass the preinstall hook that blocks npm
# NO SECRETS - HONCHO_API_URL is set via compose env, not baked in.
#
# Hardening (Option A): sed-patch config.ts to fail-loud if HONCHO_API_URL
# is unset, instead of silently falling back to https://api.honcho.dev.
# This prevents accidental data exfiltration to Plastic Labs' hosted API.
FROM node:20-slim

WORKDIR /app

# Copy upstream source (mcp-src/ in the build repo is the upstream code,
# excluding .dev.vars / node_modules / .wrangler)
COPY mcp-src/ ./

# Apply the MCP hardening patch (Option A: fail-loud)
# Replaces:  baseUrl: env.HONCHO_API_URL?.trim() || "https://api.honcho.dev",
# With:      baseUrl: env.HONCHO_API_URL?.trim() || (() => { throw new Error(...) })(),
RUN sed -i 's|baseUrl: env\.HONCHO_API_URL?\.trim() || "https://api\.honcho\.dev",|baseUrl: env.HONCHO_API_URL?.trim() || (() => { throw new Error("HONCHO_API_URL must be set - refusing to fall back to https://api.honcho.dev to prevent silent data exfiltration"); })(),|' src/config.ts && \
    grep -q "refusing to fall back" src/config.ts && \
    echo "MCP hardening applied: fail-loud active"

# Install deps with --ignore-scripts (per hard rule #11 in install doc)
RUN npm install --ignore-scripts

# wrangler dev listens on 8787
EXPOSE 8787

# npx wrangler runs under node (not bun) so wrangler runtime check passes
CMD ["npx", "wrangler", "dev"]
