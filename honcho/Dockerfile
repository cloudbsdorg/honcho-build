# cloudbsd/honcho - api + deriver (consolidated, self-hosted)
# Build from upstream plastic-labs/honcho at a pinned git tag, then apply
# 2 cloudbsd patches (deriver output-format hint + JSON repair) on top.
# NO SECRETS - all credentials via compose environment: or .env at runtime.
#
# Patches applied:
#   prompts.py     - "OUTPUT FORMAT" hint at top of deriver prompt
#   json_parser.py - unwrap_markdown_codeblock() to strip ``` fences
#
# To pin a different version: pass --build-arg HONCHO_TAG=vX.Y.Z to docker build.

FROM python:3.13-slim-bookworm AS base

# Override at build time with --build-arg HONCHO_TAG=vX.Y.Z
# Must be declared AFTER FROM to be in scope for the RUN below
ARG HONCHO_TAG=v3.0.9

# Install git (for cloning upstream) - the slim-bookworm base doesn't include it
RUN apt-get update && \
    apt-get install -y --no-install-recommends git ca-certificates && \
    rm -rf /var/lib/apt/lists/*

# Install uv (fast Python package manager)
COPY --from=ghcr.io/astral-sh/uv:0.9.24 /uv /bin/uv

WORKDIR /app

# Python env optimizations
ENV UV_COMPILE_BYTECODE=1 \
    UV_LINK_MODE=copy \
    PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PATH="/app/.venv/bin:$PATH" \
    HOME=/app

# Fetch the upstream source at the pinned tag (depth 1 keeps the clone small)
RUN git clone --depth 1 --branch ${HONCHO_TAG} \
        https://github.com/plastic-labs/honcho.git /tmp/honcho-src && \
    cp -a /tmp/honcho-src/. /app/ && \
    rm -rf /tmp/honcho-src /app/.git /app/.github

# Apply cloudbsd patches (overwrite the cloned files with patched versions)
COPY patches/prompts.py /app/src/deriver/prompts.py
COPY patches/json_parser.py /app/src/utils/json_parser.py

# Verify patches landed (fail loud if not)
RUN grep -q "OUTPUT FORMAT" /app/src/deriver/prompts.py && \
    grep -q "unwrap_markdown_codeblock" /app/src/utils/json_parser.py && \
    echo "honcho patches applied: deriver prompt + JSON repair"

# Install deps + project (uv.lock and pyproject.toml come from the clone)
RUN uv sync --frozen --no-install-project --no-group dev && \
    uv sync --frozen --no-group dev

# Create non-root user
RUN addgroup --system app && adduser --system --group app && \
    mkdir -p /tmp/uv-cache && chown -R app:app /app /tmp/uv-cache

# Copy config example (real config.toml comes from compose at runtime)
COPY --chown=app:app config.toml* /app/

USER app
EXPOSE 8000

CMD ["fastapi", "run", "--host", "0.0.0.0", "src/main.py"]
