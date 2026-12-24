# Pixel Foundry Engine

[English](#) · [中文](README.zh-CN.md)

MoonBit engine, `.pxs` compiler/runtime, native capability samples, and the
single self-contained WebAssembly artifact.

## Public and internal packages

- `pkg/`: public npm package `pixel-foundry`; exports only `loadPixelFoundry`,
  with `pf.version` and `pf.dsl` on the loaded object.
- `wasm-pkg/`: internal npm package `pixel-foundry-wasm`; exports
  `loadRawPixelFoundry`, returning `{ raw, memory }` for ABI tests, benchmarks,
  and advanced hosts.

`.pxs` is the only public authoring/rendering DSL. Normal applications use
`pf.dsl`; raw pointers and memory are not part of the public API.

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

The release artifact is `engine/pkg/pixel_foundry.wasm`; the public JS/TypeScript
wrapper is `engine/pkg/index.js` / `engine/pkg/index.d.ts`. `engine/build.sh`
copies the same WASM bytes to `engine/wasm-pkg/` and regenerates
`engine/wasm-pkg/raw.d.ts` via `check-raw-abi.mjs --write`, so a successful build
keeps the public and internal packages internally consistent.

## Verify

```bash
npm run check
npm test
npm run abi
npm run api:check
npm run docs:check
npm run demo:contract
npm run demo:check
npm run accept:pxs
npm run art:accept
npm run smoke
npm run preflight
npm run test:vfx
npm run test:js
```

`npm run verify` runs the complete sequence against a fresh local release build,
including `demo:contract`, `demo:check` immediately after it, `accept:pxs`, and
the compositional Art gate `art:accept` immediately after `accept:pxs`. CI uses
`npm run verify:ci`: it compiles the release source, then validates the
committed WASM for hash-frozen contracts so MoonBit compiler-version drift cannot
invalidate reviewed goldens. MoonBit source files stay under 500 lines; rendering
is deterministic CPU software rasterization with no GPU, runtime neural inference,
external assets, or runtime dependencies.

## Layout

- `*.mbt`: engine, DSL, demo generators, native samples, and white-box tests.
- `pkg/`: public `pixel-foundry` package.
- `wasm-pkg/`: internal `pixel-foundry-wasm` package and generated raw ABI types.
- `scripts/`: smoke, acceptance, ABI/API/docs checks, regression, and benchmarks.
- `examples/`: minimal JS SDK examples.

See the repository-root [`README.en.md`](../README.en.md), the canonical
[`.pxs` DSL specification](../docs/DSL.en.md), and the
[usage guide](../docs/USAGE.en.md). Raw ABI details are isolated in
[`docs/INTERNAL-ABI.md`](../docs/INTERNAL-ABI.md).
