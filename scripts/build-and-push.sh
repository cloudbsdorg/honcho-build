#!/bin/bash
set -e
cd "$(dirname "$0")/.."

DATE_TAG=$(date -u +%Y%m%d)
SEMVER_HONCHO="2.1.2-patched.${DATE_TAG}"
SEMVER_MCP="3.0.0-patched.${DATE_TAG}"
SEMVER_LITELLM="patched.${DATE_TAG}"
MA_TAG="multiarch-${DATE_TAG}"
MA_LATEST="multiarch-latest"
LATEST="latest"

ARCHS=(
  "linux/amd64|amd64"
  "linux/arm64|arm64"
  "linux/arm/v7|armv7"
)

build_one() {
  local name=$1
  local dir=$2
  local semver=$3

  echo ""
  echo "================================================================"
  echo "=== cloudbsd/${name} (per-arch + multi-arch manifest)"
  echo "================================================================"

  for entry in "${ARCHS[@]}"; do
    local platform="${entry%%|*}"
    local arch_label="${entry##*|}"
    echo ""
    echo "--- $name for $arch_label ($platform) ---"
    date
    docker buildx build \
      --platform "$platform" \
      --push \
      -t "cloudbsd/${name}-${arch_label}:${MA_TAG}" \
      -t "cloudbsd/${name}-${arch_label}:${MA_LATEST}" \
      -t "cloudbsd/${name}-${arch_label}:${LATEST}" \
      "$dir" 2>&1 | tail -5
    date
  done

  echo ""
  echo "--- $name multi-arch manifest ---"
  date
  local refs=()
  for entry in "${ARCHS[@]}"; do
    local arch_label="${entry##*|}"
    refs+=("cloudbsd/${name}-${arch_label}:${MA_TAG}")
  done
  docker buildx imagetools create \
    -t "cloudbsd/${name}:${MA_TAG}" \
    -t "cloudbsd/${name}:${MA_LATEST}" \
    -t "cloudbsd/${name}:${LATEST}" \
    "${refs[@]}"

  local latest_refs=()
  for entry in "${ARCHS[@]}"; do
    local arch_label="${entry##*|}"
    latest_refs+=("cloudbsd/${name}-${arch_label}:${MA_LATEST}")
  done
  docker buildx imagetools create \
    -t "cloudbsd/${name}:${MA_LATEST}" \
    "${latest_refs[@]}"
  date
  echo ""
}

echo "=== Switch to multiarch buildx builder ==="
docker buildx use multiarch 2>&1 || docker buildx create --use --name multiarch --driver docker-container --platform linux/amd64,linux/arm64,linux/arm/v7 2>&1

build_one "honcho" "honcho/" "$SEMVER_HONCHO"
build_one "honcho-mcp" "honcho-mcp/" "$SEMVER_MCP"
build_one "litellm" "litellm/" "$SEMVER_LITELLM"

echo ""
echo "=== Done ==="
echo "Tags pushed (DO NOT replace existing arm64-only tags):"
for entry in "${ARCHS[@]}"; do
  local arch_label="${entry##*|}"
  echo "  cloudbsd/{honcho,honcho-mcp,litellm}-${arch_label}:${MA_TAG} + :${MA_LATEST}"
done
echo "  cloudbsd/{honcho,honcho-mcp,litellm}:${MA_TAG} + :${MA_LATEST} (multi-arch manifest)"
