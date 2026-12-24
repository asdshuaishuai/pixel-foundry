# pixel-foundry

The public JavaScript package for Pixel Foundry. `.pxs` is the only public
authoring and rendering DSL. The package exports only `loadPixelFoundry` and
exposes only `pf.version` and `pf.dsl`; it has no `pf.raw`, `pf.memory`,
`pf.creature`, `pf.vfx`, `pf.art`, or per-surface facades.

[中文](README.md) · [English](#) · [Live Demo](https://asdshuaishuai.github.io/pixel-foundry/demo/index.html)

## Install

```bash
npm install pixel-foundry
```

## Load and render

```js
import { loadPixelFoundry } from 'pixel-foundry';

const pf = await loadPixelFoundry();
const canvas = document.querySelector('#output');
const ctx = canvas.getContext('2d', { alpha: false });

const source = `
palette p {
  ink #1a1c2c  sun #ffcd75  white #f4f4f4
}
sprite orb palette=p {
  "..kkk.."
  ".kyyuk."
  ".kywuk."
  ".kyyuk."
  "..kkk.."
}
scene demo 320x180 space=2d {
  params {
    number x = 160 min=0 max=320 step=1
    enum mode = calm values=(calm,storm)
    bool outlined = true
  }
  backdrop gradient from=ink to=sun
  entity orb sprite=orb at=(x,90) scale=2 outline=outlined
}
`;

const handle = pf.dsl.load(source);
if (!handle) throw new Error(pf.dsl.error());

try {
  const { size } = pf.dsl.describe(handle);
  canvas.width = size.width;
  canvas.height = size.height;
  ctx.imageSmoothingEnabled = false;

  // Enum values are strings; bools are booleans. Updates validate atomically.
  pf.dsl.setParams(handle, { x: 220, mode: 'storm', outlined: false });
  if (!pf.dsl.render(handle, 1000)) throw new Error('dsl render failed');
  ctx.putImageData(pf.dsl.imageData(handle), 0, 0);
} finally {
  pf.dsl.destroy(handle);
}
```

`loadPixelFoundry(source?)` accepts a WASM URL/path, `URL`, `ArrayBuffer`, or
`ArrayBufferView`; by default it loads the adjacent `pixel_foundry.wasm`.
Browsers require HTTP. In Node, use `pf.dsl.pixels(handle)` instead of
`imageData(handle)` when DOM `ImageData` is unavailable.

## Public `pf.dsl` surface

- Loading: `loadLibrary`, `destroyLibrary`, `load`, `sceneCount`
- Metadata and parameters: `describe`, `setParams`
- Rendering: `render`
- Output: `pixels`, `indices`, `palette`, `paletteCount`, `uniqueColors`, `size`, `imageData`
- Lifecycle and diagnostics: `destroy`, `error`

`describe(handle)` returns the compiled scene name, size, and typed parameter
descriptors. The demo
uses them to generate sliders, enum selects, and boolean controls; applications
should not parse `.pxs` in JavaScript.

## Output channels

- `pixels(handle)`: RGBA `Uint8ClampedArray`.
- `indices(handle)`: packed 4/8bpp indices for indexed output.
- `palette(handle)`, `paletteCount(handle)`, `uniqueColors(handle)`: indexed metadata.
- `size(handle)`, `imageData(handle)`: dimensions and browser `ImageData`.
- All views are borrowed WASM scratch; copy with `.slice()` before retaining them
  across renders. `legacy` output has no active indexed palette.

## Indexed Art composition

Indexed Art is authored in `.pxs` as a closed typed `art` asset plus an ordinary
2D entity, not through `generator indexed_art` or a `pf.art` facade. All seven
stage fields `field/material/palette/ramp/animation/dither/output` are required;
`output=indexed` returns an exact indexed frame through the existing
`pixels/indices/palette/paletteCount/uniqueColors` getters. Art supplies the active
palette for its scene, so the header must not also set `palette=`. See the source
repository's [canonical `.pxs` DSL specification](../../docs/DSL.en.md#21-compositional-indexed-art-assets-art)
for complete syntax.

## Libraries and multi-scene sources

```js
const common = pf.dsl.loadLibrary(commonSource);
if (!common) throw new Error(pf.dsl.error());

let handle = 0;
try {
  handle = pf.dsl.load(sceneSource, { library: common, sceneIndex: 1 });
  if (!handle) throw new Error(pf.dsl.error());
  pf.dsl.render(handle, 1000);
} finally {
  if (handle) pf.dsl.destroy(handle);
  pf.dsl.destroyLibrary(common);
}
```

Use `{ libraries: [common, leaf] }` for multiple or nested dependencies. Load
dependencies first and destroy scenes before their libraries.

The source repository contains the canonical
[`.pxs` DSL specification](../../docs/DSL.en.md) and
[usage guide](../../docs/USAGE.en.md). These links are not included in the npm
package.

## Raw WASM is internal

```bash
npm install pixel-foundry-wasm
```

```js
import { loadRawPixelFoundry } from 'pixel-foundry-wasm';
const { raw, memory } = await loadRawPixelFoundry();
```

The raw package is for internal tests, benchmarks, ABI contracts, and advanced
hosts; it is not the recommended application entry point. See the source
repository's [Internal ABI guide](../../docs/INTERNAL-ABI.md) for pointer and
lifetime rules.
