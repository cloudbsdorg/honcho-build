#!/bin/sh
# Materialize .dev.vars from HONCHO_API_URL if it's set.
# wrangler dev reads .dev.vars (not process env) into the worker env.
# If HONCHO_API_URL is unset, .dev.vars is NOT created and the patched
# config.ts will throw on first request (fail-loud, not silent exfil).
set -e
if [ -n "$HONCHO_API_URL" ] && [ ! -f .dev.vars ]; then
  echo "HONCHO_API_URL=$HONCHO_API_URL" > .dev.vars
  echo "[entrypoint] Materialized .dev.vars from HONCHO_API_URL env"
elif [ ! -f .dev.vars ]; then
  echo "[entrypoint] WARN: HONCHO_API_URL is unset; .dev.vars not created. Patched config.ts will fail loud on first request."
fi
exec npx wrangler dev --port 8787 --ip 0.0.0.0 --local
