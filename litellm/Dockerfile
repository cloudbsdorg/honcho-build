# cloudbsd/litellm - proxy with custom model config baked in
# Base: litellm upstream. Config baked in; secrets via env at runtime.
# NO SECRETS - api_key values are os.environ/... references, not literals.
ARG LITELLM_VERSION=main-latest
FROM ghcr.io/berriai/litellm:${LITELLM_VERSION}

# Bake the custom config (model definitions + ollama routes + embedding models).
# The config references os.environ/MINIMAX_API_KEY and os.environ/LITELLM_MASTER_KEY
# - those are passed at runtime via compose env, not baked in.
COPY config.yaml /app/config.yaml

# Verify config has the expected embedding routes + no literal secrets
RUN grep -q "ollama-bge-m3" /app/config.yaml && \
    ! grep -qE "sk-[A-Za-z0-9_-]{20,}" /app/config.yaml

# litellm listens on 4000 by default
EXPOSE 4000
CMD ["--config", "/app/config.yaml", "--port", "4000"]
