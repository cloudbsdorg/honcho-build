FROM python:3.13-slim-bookworm AS base

ARG HONCHO_TAG=v3.0.9

RUN apt-get update && \
    apt-get install -y --no-install-recommends git ca-certificates python3-pip && \
    rm -rf /var/lib/apt/lists/* && \
    pip install --no-cache-dir --break-system-packages uv

WORKDIR /app

ENV UV_COMPILE_BYTECODE=1 \
    UV_LINK_MODE=copy \
    PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PATH="/app/.venv/bin:$PATH" \
    HOME=/app

RUN git clone --depth 1 --branch ${HONCHO_TAG} \
        https://github.com/plastic-labs/honcho.git /tmp/honcho-src && \
    cp -a /tmp/honcho-src/. /app/ && \
    rm -rf /tmp/honcho-src /app/.git /app/.github

COPY patches/prompts.py /app/src/deriver/prompts.py
COPY patches/json_parser.py /app/src/utils/json_parser.py

RUN uv sync --frozen --no-install-project --no-group dev && \
    uv sync --frozen --no-group dev

RUN addgroup --system app && adduser --system --group app && \
    mkdir -p /tmp/uv-cache && chown -R app:app /app /tmp/uv-cache

COPY --chown=app:app config.toml* /app/

USER app
EXPOSE 8000

CMD ["fastapi", "run", "--host", "0.0.0.0", "src/main.py"]
