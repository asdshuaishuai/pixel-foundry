# Pixel Foundry Engine

[English](#) · [中文](README.zh-CN.md)

MoonBit engine, `.pxs` DSL runtime, Creature Foundry, VFX Foundry and the single
self-contained WebAssembly artifact.

## Build

From the repository root:

```bash
npm run build
```

Or directly:

```bash
moon -C engine build --target wasm --release
bash engine/build.sh
```

The release artifact is `engine/pkg/pixel_foundry.wasm`; the JS/TypeScript wrapper
is `engine/pkg/index.js` / `engine/pkg/index.d.ts`.

## Verify

```bash
npm run check
npm test
npm run abi
npm run smoke
npm run preflight
npm run test:vfx
npm run test:js
```

`npm run verify` runs the complete sequence against a fresh local release build.
CI uses `npm run verify:ci`: it compiles the release source, then validates the
committed WASM for hash-frozen contracts so MoonBit compiler-version drift cannot
invalidate reviewed goldens. MoonBit source files stay under 500 lines; rendering
is deterministic CPU software rasterization with no GPU, runtime neural inference,
external assets or runtime dependencies.

## Layout

- `*.mbt`: engine, DSL, demo surfaces and white-box tests.
- `pkg/`: publishable `pixel-foundry-wasm` package.
- `scripts/`: smoke, acceptance, ABI, regression and benchmark tools.
- `examples/`: minimal JS SDK examples.

See the repository-root [`README.md`](../README.md) and
[`docs/USAGE.md`](../docs/USAGE.md) for full usage.
