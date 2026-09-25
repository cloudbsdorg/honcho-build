#!/bin/bash
# Build all 3 images, run secret scan + MCP hardening test, tag with both
# :latest and semver+date, push to Docker Hub under cloudbsd/* namespace.
#
# Usage: bash scripts/build-and-push.sh
# Prereq: docker is logged in to Docker Hub as the namespace owner (cloudbsd).
set -e
cd "$(dirname "$0")/.."
DATE_TAG=$(date -u +%Y%m%d)
SEMVER_HONCHO="2.1.2-patched.${DATE_TAG}"
SEMVER_MCP="3.0.0-patched.${DATE_TAG}"
SEMVER_LITELLM="patched.${DATE_TAG}"

echo "=== Build phase ==="
docker build -t cloudbsd/honcho:test honcho/
docker build -t cloudbsd/honcho-mcp:test honcho-mcp/
docker build -t cloudbsd/litellm:test litellm/

echo ""
echo "=== Secret scan (abort if any image contains a known secret) ==="
bash scripts/scan-secrets.sh "${LITELLM_ENV:?set LITELLM_ENV to the .env path}"

echo ""
echo "=== MCP hardening test (abort if fail-loud patch is missing) ==="
bash scripts/test-mcp-hardening.sh

echo ""
echo "=== Tag + push phase ==="
for pair in "honcho:${SEMVER_HONCHO}" "honcho-mcp:${SEMVER_MCP}" "litellm:${SEMVER_LITELLM}"; do
  NAME="${pair%%:*}"
  TAG="${pair##*:}"
  docker tag "cloudbsd/${NAME}:test" "cloudbsd/${NAME}:${TAG}"
  docker tag "cloudbsd/${NAME}:test" "cloudbsd/${NAME}:latest"
  echo ""
  echo "Pushing cloudbsd/${NAME}:${TAG}"
  docker push "cloudbsd/${NAME}:${TAG}"
  echo "Pushing cloudbsd/${NAME}:latest"
  docker push "cloudbsd/${NAME}:latest"
done

echo ""
echo "=== Done ==="
echo "Tags pushed:"
echo "  cloudbsd/honcho:${SEMVER_HONCHO} + :latest"
echo "  cloudbsd/honcho-mcp:${SEMVER_MCP} + :latest"
echo "  cloudbsd/litellm:${SEMVER_LITELLM} + :latest"
