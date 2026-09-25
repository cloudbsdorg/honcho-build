# Honcho self-hosted image build repo

Build artifacts for the self-hosted Honcho Docker images. Builds 3
reproducible images and pushes them to `cloudbsd/*` on Docker Hub.

## Images

| Image | Purpose | Base |
|-------|---------|------|
| `cloudbsd/honcho` | Honcho API + deriver (consolidated) | `plasticlabs/honcho:2.1.2` + 2 source patches baked in |
| `cloudbsd/honcho-mcp` | Streamable HTTP bridge to self-hosted Honcho | `node:20-slim` + MCP worker code + **fail-loud hardening** (Option A) |
| `cloudbsd/litellm` | Proxy with custom model config | `ghcr.io/berriai/litellm:main-latest` + config baked in |

## Hard guarantee: NO SECRETS

**Zero** credentials are baked into any image. The `scripts/scan-secrets.sh`
pre-push guard reads actual secret values from the .env file whose path is
passed as its first argument (`build-and-push.sh` passes `$LITELLM_ENV`)
on dgx at runtime and blocks the push if any of them appear in any image
layer. The script itself contains only env var names, never values.

## MCP hardening (Option A)

`cloudbsd/honcho-mcp` patches `src/config.ts:50` at build time to fail-loud
if `HONCHO_API_URL` is unset, instead of silently falling back to
`https://api.honcho.dev` (Plastic Labs' hosted Honcho). The compose file
**must** set `HONCHO_API_URL=http://honcho-api:8000` for the honcho-mcp
service. See `honcho-mcp/Dockerfile` for the exact sed pattern.

## Build & push

```bash
# From this repo on dgx, with docker logged in as 'cloudbsd':
bash scripts/build-and-push.sh
```

This will:
1. Build all 3 images with `:test` tag
2. Run the pre-push secret scan (blocks on any match)
3. Run the MCP hardening test (blocks on missing patch)
4. Tag each image with both `<semver>-patched.<date>` and `:latest`
5. Push both tags to Docker Hub

## Local dev / single-image workflow

```bash
# Just build honcho:
docker build -t cloudbsd/honcho:test honcho/

# Run secret scan on existing images:
bash scripts/scan-secrets.sh /path/to/.env cloudbsd/honcho:test

# Test MCP hardening on existing image:
bash scripts/test-mcp-hardening.sh cloudbsd/honcho-mcp:test
```

## Updating a patch

1. Edit the patched source on dgx at `/opt/honcho/src/deriver/prompts.py`
   (or whatever file)
2. Test locally with the bind mount (existing dev workflow)
3. Once verified, copy the file to `honcho/patches/` (or wherever) in this repo
4. Re-run `bash scripts/build-and-push.sh`
5. The new image will have the patch baked in

## Layout

```
.
├── honcho/                  # cloudbsd/honcho image
│   ├── Dockerfile
│   └── patches/             # source patches baked into the image
│       ├── prompts.py
│       └── json_parser.py
├── honcho-mcp/              # cloudbsd/honcho-mcp image
│   ├── Dockerfile           # includes the fail-loud sed patch
│   └── mcp-src/             # upstream MCP worker code (no .dev.vars / node_modules)
├── litellm/                 # cloudbsd/litellm image
│   ├── Dockerfile
│   └── config.yaml          # custom model config (no secrets)
├── scripts/
│   ├── build-and-push.sh    # the main build+scan+test+push pipeline
│   ├── scan-secrets.sh      # pre-push guard, reads from dgx .env
│   └── test-mcp-hardening.sh  # runtime check for the Option A patch
├── LICENSE                  # MIT
└── README.md                # this file
```

## Honcho session for this build

Planning discussion was tracked in the Honcho session
`plan-honcho-image-consolidation-20260607`. Lessons learned were
captured in `lessons-2026`.
