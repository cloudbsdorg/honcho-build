# cloudbsd/honcho-mcp - Streamable HTTP bridge to self-hosted Honcho
# Base: node:20-slim (NOT oven/bun - wrangler 4.x refuses to run under Bun)
# Install with --ignore-scripts to bypass the preinstall hook that blocks npm
# NO SECRETS - HONCHO_API_URL is set via compose env, not baked in.
#
# Hardening (cloudbsd patch): the pre-patched config.ts fails loud if
# HONCHO_API_URL is unset, instead of silently falling back to
# https://api.honcho.dev. This prevents accidental data exfiltration to
# Plastic Labs' hosted API. The patch is applied at build time via
# COPY patches/config.ts which overwrites the upstream copy.
FROM node:20-slim

WORKDIR /app

# Copy upstream source (mcp-src/ in the build repo is the upstream code,
# excluding .dev.vars / node_modules / .wrangler)
COPY mcp-src/ ./

# Apply the MCP hardening patch: overwrite src/config.ts with the patched
# version that throws if HONCHO_API_URL is unset.
COPY patches/config.ts src/config.ts

# Verify the hardening landed. Two checks:
#  1) the patched error message is present ("refusing to fall back")
#  2) the silent-fallback pattern (|| "https://api.honcho.dev") is gone.
# The second check is anchored to the exact OR-fallback pattern, NOT a bare
# mention of api.honcho.dev (which appears in the new error message text).
RUN grep -q "refusing to fall back" src/config.ts && \
    ! grep -qE '(^|[^\\])\|\| *"https://api\.honcho\.dev"' src/config.ts && \
    echo "MCP hardening applied: fail-loud active"

# Install deps with --ignore-scripts (per hard rule #11 in install doc)
RUN npm install --ignore-scripts

# wrangler dev listens on 8787
EXPOSE 8787

# npx wrangler runs under node (not bun) so wrangler runtime check passes
CMD ["npx", "wrangler", "dev"]
