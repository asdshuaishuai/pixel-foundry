#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
moon build --target wasm --release
cp _build/wasm/release/build/pixel-foundry.wasm pkg/pixel_foundry.wasm
echo "built pkg/pixel_foundry.wasm"
