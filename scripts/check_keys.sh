#!/usr/bin/env bash
# Checks each key in .env against its provider. Prints only status, never the keys.
set -u
cd "$(dirname "$0")/.." && [ -f .env ] || { echo "No .env: run cp .env.example .env and fill it in"; exit 1; }
set -a; . ./.env; set +a

code() { curl -s -o /dev/null -w '%{http_code}' "$@"; }
check() { [ "$2" = 200 ] && echo "ok    $1" || echo "FAIL  $1 (HTTP $2)"; }
skip() { echo "skip  $1 (not set)"; }

if [ -n "${HF_TOKEN:-}" ]; then
  check "HF_TOKEN" "$(code -H "Authorization: Bearer $HF_TOKEN" https://huggingface.co/api/whoami-v2)"
  check "HF_TOKEN can read google/gemma-4-26B-A4B-it" "$(code -H "Authorization: Bearer $HF_TOKEN" https://huggingface.co/api/models/google/gemma-4-26B-A4B-it)"
  echo "      token role: $(curl -s -H "Authorization: Bearer $HF_TOKEN" https://huggingface.co/api/whoami-v2 | python3 -c 'import json,sys; print(json.load(sys.stdin).get("auth",{}).get("accessToken",{}).get("role","?"))')  (needs write, or fine-grained with repo.write + job.write)"
else skip HF_TOKEN; fi

if [ -n "${OPENROUTER_API_KEY:-}" ]; then
  check "OPENROUTER_API_KEY" "$(code -H "Authorization: Bearer $OPENROUTER_API_KEY" https://openrouter.ai/api/v1/key)"
else skip OPENROUTER_API_KEY; fi

if [ -n "${WANDB_API_KEY:-}" ]; then
  check "WANDB_API_KEY" "$(code -u "api:$WANDB_API_KEY" -H 'Content-Type: application/json' -d '{"query":"{viewer{username}}"}' https://api.wandb.ai/graphql)"
else skip WANDB_API_KEY; fi

# shortcut: White Circle has no documented whoami endpoint, so only presence is checked here; Halo's launch probe validates it for real.
[ -n "${WHITECIRCLE_API_KEY:-}" ] && echo "set   WHITECIRCLE_API_KEY (validated at Halo launch)" || skip WHITECIRCLE_API_KEY
