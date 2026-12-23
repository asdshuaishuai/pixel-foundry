#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

# One mechanical owner for the shared release artifact. The lock lives in the
# excluded build directory and covers build, atomic replacement and SHA record.
mkdir -p _build
exec 9>_build/pixel-foundry-build.lock
flock 9

moon build --target wasm --release
temporary="pkg/.pixel_foundry.wasm.tmp.$$"
sha_temporary="pkg/.pixel_foundry.wasm.sha256.tmp.$$"
trap 'rm -f "$temporary" "$sha_temporary"' EXIT
cp _build/wasm/release/build/pixel-foundry.wasm "$temporary"
mv "$temporary" pkg/pixel_foundry.wasm
read -r wasm_sha _ < <(sha256sum pkg/pixel_foundry.wasm)
printf '%s  %s\n' "$wasm_sha" 'pkg/pixel_foundry.wasm' > "$sha_temporary"
mv "$sha_temporary" pkg/pixel_foundry.wasm.sha256
trap - EXIT
printf 'built pkg/pixel_foundry.wasm sha256=%s\n' "$wasm_sha"
