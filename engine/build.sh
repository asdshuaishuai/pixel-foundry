#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

# One mechanical owner for both release artifacts. The lock lives in the
# excluded build directory and covers build plus atomic replacement.
mkdir -p _build
exec 9>_build/pixel-foundry-build.lock
flock 9

moon build --target wasm --release
pkg_temporary="pkg/.pixel_foundry.wasm.tmp.$$"
raw_temporary="wasm-pkg/.pixel_foundry.wasm.tmp.$$"
pkg_sha_temporary="pkg/.pixel_foundry.wasm.sha256.tmp.$$"
raw_sha_temporary="wasm-pkg/.pixel_foundry.wasm.sha256.tmp.$$"
trap 'rm -f "$pkg_temporary" "$raw_temporary" "$pkg_sha_temporary" "$raw_sha_temporary"' EXIT
cp _build/wasm/release/build/pixel-foundry.wasm "$pkg_temporary"
cp _build/wasm/release/build/pixel-foundry.wasm "$raw_temporary"
mv "$pkg_temporary" pkg/pixel_foundry.wasm
mv "$raw_temporary" wasm-pkg/pixel_foundry.wasm
read -r wasm_sha _ < <(sha256sum pkg/pixel_foundry.wasm)
printf '%s  %s\n' "$wasm_sha" 'pkg/pixel_foundry.wasm' > "$pkg_sha_temporary"
printf '%s  %s\n' "$wasm_sha" 'pixel_foundry.wasm' > "$raw_sha_temporary"
mv "$pkg_sha_temporary" pkg/pixel_foundry.wasm.sha256
mv "$raw_sha_temporary" wasm-pkg/pixel_foundry.wasm.sha256
node scripts/check-raw-abi.mjs --write
trap - EXIT
printf 'built pkg/pixel_foundry.wasm and wasm-pkg/pixel_foundry.wasm sha256=%s\n' "$wasm_sha"
