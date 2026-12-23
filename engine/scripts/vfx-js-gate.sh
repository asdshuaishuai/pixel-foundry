#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
# The Holy golden loader is #cfg(target="js") and is intentionally absent from
# the WASM test binary. Run the JS backend suite as an explicit final gate.
moon test --target js
