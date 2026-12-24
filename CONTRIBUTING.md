# Contributing to Pixel Foundry

[English](#) · [中文](CONTRIBUTING.zh-CN.md)

Thanks for contributing. Pixel Foundry is a deterministic CPU software renderer;
keep changes aligned with the pixel-engine baseline.

## Development setup

1. Install MoonBit and Node.js 22+.
2. Run `npm run verify` from the repository root.
3. Run `npm run demo` and open <http://127.0.0.1:8898/demo/index.html>.

## Repository layout

- `engine/`: MoonBit engine, public/internal WASM packages, tests, and validation scripts.
- `demo/`: dependency-free browser demo with one 73-card gallery generated from
  the flat `demo/pxs-manifest.js` manifest and driven by the generic
  `demo/pxs-app.js` controller. Lazy loading keeps at most 24 scenes active and
  destroys offscreen or filtered cards.
- `docs/`: canonical DSL standard, public usage guide, internal ABI, and research documentation.
- `screenshots/`: generated visual evidence.

## Guidelines

- Keep every MoonBit `.mbt` file at or below 500 lines.
- Preserve deterministic output and palette/index contracts.
- Do not add GPU/WebGPU/WebGL, runtime neural inference, external assets, or
  runtime dependencies to the engine.
- The public package exposes only `loadPixelFoundry`, `pf.version`, and `pf.dsl`.
  Do not add removed facades or raw `pf.raw` / `pf.memory` access to it.
- `.pxs` is the only public creation/rendering DSL. Keep `docs/DSL.md` canonical,
  align `docs/DSL.en.md`, and do not move parsing or scene drawing into JS.
- Keep generator operation/field contracts and typed asset-stage sets closed.
  Public Art is a typed `art` asset plus an ordinary 2D entity, not a
  `generator indexed_art` path. Update the canonical DSL, public usage examples,
  and both language versions together.
- Keep raw ABI guidance in `docs/INTERNAL-ABI.md` and generated raw types in
  `engine/wasm-pkg/raw.d.ts`. `engine/build.sh` regenerates those types after
  copying the WASM; do not hand-edit the generated marker block.
- Update the relevant regression golden only through the reviewed
  candidate/diff/manifest/promote lifecycle.
- Run `npm run api:check`, `npm run docs:check`, `npm run demo:contract`,
  `npm run demo:check`, `npm run accept:pxs`, `npm run art:accept`, and
  `npm run verify` before opening a pull request. `accept:pxs` covers 73 unique
  cards and 235 frozen golden comparisons. `demo:contract`, `demo:check`,
  `accept:pxs`, and `art:accept` are also part of `verify` / `verify:ci`;
  `demo:check` follows `demo:contract`, and `art:accept` runs after `accept:pxs`
  as the compositional Art regression gate.
- Keep documentation and examples synchronized with `engine/pkg/index.d.ts`.

## License

Contributions are licensed under Apache License 2.0. See [`LICENSE`](LICENSE).
