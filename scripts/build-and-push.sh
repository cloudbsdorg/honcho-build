#!/bin/bash
set -e
cd "$(dirname "$0")/.."

DATE_TAG=$(date -u +%Y%m%d)
MA_TAG="multiarch-${DATE_TAG}"
MA_LATEST="multiarch-latest"
LATEST="latest"

ARCHS=(
  "linux/amd64|amd64"
  "linux/arm64|arm64"
  "linux/arm/v7|armv7"
)

SKIP_AMDX86=()
SKIP_ARMV7=()

usage() {
  cat <<EOF
Usage: $0 [options]

Builds cloudbsd/honcho, cloudbsd/honcho-mcp, cloudbsd/litellm as multi-arch
manifest lists (linux/amd64, linux/arm64, linux/arm/v7) and pushes to
Docker Hub.

Options:
  --skip-amdx86   Skip linux/amd64 (e.g., when building on an ARM host where
                  QEMU 8.2.2 has a known bug emulating x86_64 binaries; or
                  for honcho/honcho-mcp which exec x86_64 binaries during
                  the build and will SIGSEGV on dgx ARMv9.2).
  --skip-armv7    Skip linux/arm/v7 (e.g., for honcho which depends on
                  lancedb that has no armv7 wheels on PyPI; or for litellm
                  whose upstream base image has no arm/v7 manifest).

Default (no flags): tries all 3 archs. Failures are logged and skipped, not
fatal. The multi-arch manifest is built from whichever archs succeeded.

Notes:
  - Buildx builder 'multiarch' must exist. This script will create it
    with --platform linux/amd64,linux/arm64,linux/arm/v7 if not.
  - The :latest tag is applied to the multi-arch manifest and the
    per-arch tags. To avoid clobbering an existing :latest, run with
    MA_TAG override (see env below) or by setting the env.
  - QEMU must be installed (qemu-user-static) and qemu-arm must be
    manually registered in binfmt_misc on ARM hosts.

Env overrides:
  MA_TAG=multiarch-20260608  Use a specific tag instead of today's date.
  MA_LATEST=multiarch-latest Override the rolling latest tag.
  LATEST=latest              Override the :latest tag.

Realistic deploy matrix (on dgx ARMv9.2, with QEMU 8.2.2):
  honcho:       arm64 only  (amd64 QEMU SIGSEGV, arm/v7 no lancedb wheel)
  honcho-mcp:   arm64+armv7 (amd64 QEMU SIGSEGV at npm ci step)
  litellm:      amd64+arm64 (arm/v7 no upstream base image)
EOF
}

while [[ $# -gt 0 ]]; do
  case $1 in
    --skip-amdx86) SKIP_AMDX86+=("linux/amd64|amd64"); shift ;;
    --skip-armv7)  SKIP_ARMV7+=("linux/arm/v7|armv7"); shift ;;
    -h|--help)     usage; exit 0 ;;
    *)             echo "Unknown option: $1"; usage; exit 1 ;;
  esac
done

filter_archs() {
  local result=()
  for entry in "${ARCHS[@]}"; do
    local skip=0
    for s in "${SKIP_AMDX86[@]}" "${SKIP_ARMV7[@]}"; do
      [[ "$entry" == "$s" ]] && skip=1
    done
    [[ $skip -eq 0 ]] && result+=("$entry")
  done
  ACTIVE_ARCHS=("${result[@]}")
}

build_one() {
  local name=$1
  local dir=$2
  local successful=()
  local failed=()

  echo ""
  echo "================================================================"
  echo "=== cloudbsd/${name} (per-arch + multi-arch manifest)"
  echo "================================================================"

  for entry in "${ACTIVE_ARCHS[@]}"; do
    local platform="${entry%%|*}"
    local arch_label="${entry##*|}"
    echo ""
    echo "--- $name for $arch_label ($platform) ---"
    if date && docker buildx build \
        --platform "$platform" \
        --push \
        -t "cloudbsd/${name}-${arch_label}:${MA_TAG}" \
        -t "cloudbsd/${name}-${arch_label}:${MA_LATEST}" \
        -t "cloudbsd/${name}-${arch_label}:${LATEST}" \
        "$dir" 2>&1 | tail -5; then
      successful+=("$arch_label")
    else
      echo "!!! $name build for $arch_label FAILED — skipping" >&2
      failed+=("$arch_label")
    fi
    date
  done

  if [[ ${#successful[@]} -eq 0 ]]; then
    echo "!!! No successful archs for $name — skipping manifest creation" >&2
    return
  fi

  echo ""
  echo "--- $name multi-arch manifest (from: ${successful[*]}) ---"
  local refs=()
  for arch in "${successful[@]}"; do
    refs+=("cloudbsd/${name}-${arch}:${MA_TAG}")
  done
  docker buildx imagetools create \
    -t "cloudbsd/${name}:${MA_TAG}" \
    -t "cloudbsd/${name}:${MA_LATEST}" \
    -t "cloudbsd/${name}:${LATEST}" \
    "${refs[@]}"

  echo ""
  echo "--- $name :${LATEST} manifest (from :${MA_LATEST} per-arch) ---"
  local latest_refs=()
  for arch in "${successful[@]}"; do
    latest_refs+=("cloudbsd/${name}-${arch}:${MA_LATEST}")
  done
  docker buildx imagetools create \
    -t "cloudbsd/${name}:${MA_LATEST}" \
    "${latest_refs[@]}" || true

  if [[ ${#failed[@]} -gt 0 ]]; then
    echo ""
    echo "!!! Note: $name skipped archs: ${failed[*]}" >&2
  fi
}

echo "=== Switch to multiarch buildx builder ==="
if ! docker buildx inspect multiarch >/dev/null 2>&1; then
  docker buildx create --name multiarch --driver docker-container \
    --platform linux/amd64,linux/arm64,linux/arm/v7
fi
docker buildx use multiarch

filter_archs
echo "=== Active archs: ${ACTIVE_ARCHS[*]} ==="

build_one "honcho" "honcho/"
build_one "honcho-mcp" "honcho-mcp/"
build_one "litellm" "litellm/"

echo ""
echo "=== Done ==="
echo "Tags pushed (per-arch tags + multi-arch manifest):"
for entry in "${ACTIVE_ARCHS[@]}"; do
  arch="${entry##*|}"
  echo "  cloudbsd/{honcho,honcho-mcp,litellm}-${arch}:${MA_TAG} + :${MA_LATEST} + :${LATEST}"
done
echo "  cloudbsd/{honcho,honcho-mcp,litellm}:${MA_TAG} + :${MA_LATEST} + :${LATEST}"
