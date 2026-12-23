# Contributing to Pixel Foundry

[English](#) · [中文](CONTRIBUTING.zh-CN.md)

Thanks for contributing. Pixel Foundry is a deterministic CPU software renderer;
keep changes aligned with the pixel-engine baseline.

## Development setup

1. Install MoonBit and Node.js 22+.
2. Run `npm run verify` from the repository root.
3. Run `npm run demo` and open <http://127.0.0.1:8898/demo/index.html>.

## Repository layout

- `engine/`: MoonBit engine, WASM package, tests and validation scripts.
- `demo/`: dependency-free browser demo.
- `docs/`: DSL, usage and research documentation.
- `screenshots/`: generated visual evidence.

## Guidelines

- Keep every MoonBit `.mbt` file at or below 500 lines.
- Preserve deterministic output and palette/index contracts.
- Do not add GPU/WebGPU/WebGL, runtime neural inference, external assets or
  runtime dependencies to the engine.
- Update the relevant regression golden only through the reviewed
  candidate/diff/manifest/promote lifecycle.
- Run `npm run verify` before opening a pull request.
- Keep documentation and examples synchronized with `engine/pkg/index.d.ts`.

## License

Contributions are licensed under Apache License 2.0. See [`LICENSE`](LICENSE).
