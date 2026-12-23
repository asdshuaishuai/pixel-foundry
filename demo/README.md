# Pixel Foundry Demo

[English](#) · [中文](README.zh-CN.md) · [Live Demo](https://asdshuaishuai.github.io/pixel-foundry/demo/index.html)

Static browser demo for the Pixel Foundry engine. The demo has no build step and
no runtime dependencies; it loads the self-contained WASM package from
`../engine/pkg/`.

## Run

From the repository root:

```bash
npm run demo
```

Open <http://127.0.0.1:8898/demo/index.html>.

The local server serves the repository root so both `demo/` and `engine/pkg/`
are available. Set `PORT` or `HOST` to override the defaults.

## Panels

- Engine Labs
- `.pxs` DSL gallery
- Native 3D showcase
- Indexed Art
- Creature Foundry
- VFX Foundry

See [`docs/USAGE.md`](../docs/USAGE.md) for controls, clarity modes, seed/search,
scratch lifetime and troubleshooting.
