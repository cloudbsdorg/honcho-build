#!/bin/bash
# Pre-push secret scan. Reads actual secret values from dgx .env at runtime.
# Script itself contains NO secrets - only env var names.
#
# Usage: bash scripts/scan-secrets.sh [path-to-env-file] [image1 image2 ...]
# Default env: /home/mlapointe/litellm/.env
# Default images: cloudbsd/honcho:test cloudbsd/honcho-mcp:test cloudbsd/litellm:test
set -e
ENV_FILE="${1:-/home/mlapointe/litellm/.env}"
shift || true
if [ ! -f "$ENV_FILE" ]; then
  echo "ERROR: env file not found: $ENV_FILE"
  exit 1
fi

# Extract actual secret values from .env (handles double-quoted values)
SECRETS=""
while IFS='=' read -r key val; do
  case "$key" in
    LITELLM_MASTER_KEY|MINIMAX_API_KEY|HONCHO_DB_PASSWORD|AUTH_JWT_SECRET|LITELLM_SALT_KEY|HONCHO_API_KEY)
      # Strip surrounding quotes if present
      val="${val#\"}"
      val="${val%\"}"
      val="${val#\'}"
      val="${val%\'}"
      if [ -n "$val" ] && [ "${#val}" -ge 8 ]; then
        SECRETS="$SECRETS
$val"
      fi
      ;;
  esac
done < "$ENV_FILE"
if [ -z "$SECRETS" ]; then
  echo "ERROR: no secrets found in $ENV_FILE"
  exit 1
fi

IMAGES="$*"
if [ -z "$IMAGES" ]; then
  IMAGES="cloudbsd/honcho:test cloudbsd/honcho-mcp:test cloudbsd/litellm:test"
fi

FAILED=0
for img in $IMAGES; do
  for secret in $SECRETS; do
    [ -z "$secret" ] && continue
    if docker save "$img" 2>/dev/null | tar -xO 2>/dev/null | grep -qF "$secret" 2>/dev/null; then
      echo "BLOCKED: $img contains secret (${#secret} chars match)"
      FAILED=1
    fi
  done
done

if [ $FAILED -eq 1 ]; then
  echo "FAIL: secret scan blocked push"
  exit 1
fi
echo "OK: no secrets found in $(echo $IMAGES | wc -w) image(s)"
