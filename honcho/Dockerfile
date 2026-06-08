# cloudbsd/honcho - api + deriver (consolidated)
# Base: upstream Honcho v2.1.2. Patches applied at build time.
# NO SECRETS - all credentials via compose environment: or .env.
ARG HONCHO_VERSION=2.1.2
FROM plasticlabs/honcho:${HONCHO_VERSION} AS base

# Apply patches (output-format hint for deriver prompt + JSON repair)
COPY patches/prompts.py /app/src/deriver/prompts.py
COPY patches/json_parser.py /app/src/utils/json_parser.py

# Verify patches are present (build fails loudly if not)
RUN grep -q "OUTPUT FORMAT" /app/src/deriver/prompts.py && \
    grep -q "unwrap_markdown_codeblock" /app/src/utils/json_parser.py
