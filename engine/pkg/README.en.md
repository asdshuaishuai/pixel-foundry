[中文](README.md)

# pixel-foundry-wasm

The npm package for Pixel Foundry: a self-contained `pixel_foundry.wasm` (zero imports, exports `memory`), plus an optional ESM facade in `index.js` and TypeScript declarations in `index.d.ts`. Parsing and compiling `.pxs` files, as well as normal rendering, all happen in WASM; the JS facade only handles loading, byte-level buffer operations, handles, and typed-array views.

The package contains `index.js`, `pixel_foundry.wasm`, `index.d.ts`, `README.md`, `README.en.md`, `LICENSE`, and `package.json`. `docs/`, `demo/`, `engine/scripts/`, `build.sh`, regression goldens, and benchmark scripts are **not included in the npm package**.

> The task-oriented main entry point in the source repository is [docs/USAGE.en.md](../../docs/USAGE.en.md), and the project overview is in [README.en.md](../../README.en.md). These relative links are only available in a source checkout; installed packages do not include them.

## Installation and imports

```bash
npm install pixel-foundry-wasm
```

The package is ESM; named and default imports are equivalent:

```js
import { loadPixelFoundry } from 'pixel-foundry-wasm';
// import loadPixelFoundry from 'pixel-foundry-wasm';

const pf = await loadPixelFoundry();
console.log(pf.version, pf.size('scene'));
```

`loadPixelFoundry(source?)` accepts `string | URL | ArrayBuffer | ArrayBufferView`. When called without arguments, it loads `new URL('./pixel_foundry.wasm', import.meta.url)` **from the package directory**, not `./pixel_foundry.wasm` relative to the current page.

### Custom URL, local path, or bytes

In browsers, you can pass a URL string or a `URL`:

```js
const pf = await loadPixelFoundry('/assets/pixel_foundry.wasm');
// Or: await loadPixelFoundry(new URL('/assets/pixel_foundry.wasm', location.href))
```

Node can load from a local path or a `file:` URL. You can also pass bytes directly, which is useful for self-hosted WASM, environments without `fetch`, or cases where you need to control how the file is read:

```js
import { readFile } from 'node:fs/promises';
import { loadPixelFoundry } from 'pixel-foundry-wasm';

const bytes = await readFile('./pixel_foundry.wasm'); // The WASM file you stored
const pf = await loadPixelFoundry(bytes);             // Buffer is an ArrayBufferView
```

An `ArrayBufferView` is read according to its own `byteOffset` / `byteLength`; the entire underlying `ArrayBuffer` is not treated as WASM. Byte input also works in browsers:

```js
const response = await fetch('/assets/pixel_foundry.wasm');
if (!response.ok) throw new Error(`WASM HTTP ${response.status}`);
const pf = await loadPixelFoundry(await response.arrayBuffer());
```

Browsers cannot load WASM from `file://` pages; serve the page over local HTTP instead. Node supports local paths and `file:` URLs. Each load creates an independent instance, memory, and SDK state; call `loadPixelFoundry` separately when you need engines that do not interfere with one another.

## `.pxs` DSL: high-level entry points

`pf.dsl` accepts a string, `ArrayBuffer`, or `ArrayBufferView`, and handles UTF-8, the 64 KiB input buffer, and pointers automatically. Here is a minimal scene that runs directly in Node:

```js
import { loadPixelFoundry } from 'pixel-foundry-wasm';

const pf = await loadPixelFoundry();
const source = `palette basic {
  ink #101426
  sky #41a6f6
}
scene hello 160x120 space=2d {
  backdrop gradient colors=(sky,ink)
}`;

const handle = pf.dsl.load(source);
if (handle === 0) throw new Error(pf.dsl.error());

try {
  if (pf.dsl.render(handle, 0) === 0) throw new Error('DSL render failed');
  const { width, height } = pf.dsl.size(handle);
  const rgba = pf.dsl.pixels(handle); // A view into WASM memory, not a copy
  console.log({ width, height, bytes: rgba.length });

  // Browser only: ctx.putImageData(pf.dsl.imageData(handle), 0, 0);
} finally {
  pf.dsl.destroy(handle);
}
```

Common entry points:

- `sceneCount(source)`: the number of scenes in a multi-scene source file.
- `load(source, { sceneIndex, width, height, library, libraries })`: `sceneIndex` is 0-based; positive `width` / `height` values override the scene dimensions. `library` takes a single library handle, while `libraries` takes multiple library handles.
- `loadLibrary(source, { libraries })`: compiles an asset library; `libraries` supplies already-loaded nested dependencies.
- `render(handle, timeMs)`: renders at an absolute time in milliseconds and returns a status value.
- `pixels(handle)` / `imageData(handle)` / `size(handle)`: read the scene frame; `imageData` is browser-only.
- `destroy(handle)` / `destroyLibrary(handle)`: release handles.
- `error()`: reads the WASM diagnostic buffer; on load failure, this is usually `line:col: message`, but it may contain multiple lines of diagnostics.

`load` and `loadLibrary` report compilation failure by returning `0`; they do not throw syntax errors for you. Check the handle first, then call `pf.dsl.error()`. If the source exceeds the buffer capacity, the high-level entry points throw an `Error`.

Scenes must be destroyed before the asset libraries they depend on. Library handles provide an asset snapshot at scene compilation time, but do not destroy them while any scene still uses them.

## `.pxs` DSL: raw entry points

Use `pf.raw` and `pf.memory` when you need direct control over the ABI. The following snippet is self-contained: it loads the module, sets up raw/memory access, reads errors, and destroys the handle.

```js
import { loadPixelFoundry } from 'pixel-foundry-wasm';

const pf = await loadPixelFoundry();
const raw = pf.raw;
const source = new TextEncoder().encode(`palette basic {
  ink #101426
  sky #41a6f6
}
scene hello 160x120 space=2d {
  backdrop gradient colors=(sky,ink)
}`);

if (source.length > raw.pf_dsl_buffer_cap()) {
  throw new Error(`.pxs source too large: ${source.length} > ${raw.pf_dsl_buffer_cap()}`);
}
new Uint8Array(pf.memory.buffer, raw.pf_dsl_buffer(), source.length).set(source);

const handle = raw.pf_dsl_load(source.length, 0, 0); // width/height of 0 preserve the scene dimensions
if (handle === 0) {
  const ptr = raw.pf_dsl_error_ptr();
  const len = raw.pf_dsl_error_len();
  throw new Error(new TextDecoder().decode(new Uint8Array(pf.memory.buffer, ptr, len)));
}

try {
  if (raw.pf_dsl_render(handle, 0) === 0) throw new Error('DSL render failed');
  const width = raw.pf_dsl_size(handle);
  const height = raw.pf_dsl_height(handle);
  const rgba = new Uint8ClampedArray(
    pf.memory.buffer,
    raw.pf_dsl_pixels(handle),
    width * height * 4,
  );
  console.log({ width, height, bytes: rgba.length });
} finally {
  raw.pf_dsl_destroy(handle);
}
```

The raw DSL API also includes `pf_dsl_scene_count`, `pf_dsl_load_at`, `pf_dsl_library_load`, `pf_dsl_library_load_with_libraries`, `pf_dsl_load_with_library`, `pf_dsl_load_at_with_library`, `pf_dsl_load_with_libraries`, `pf_dsl_library_destroy`, and, for indexed scenes, `pf_dsl_indices` / `pf_dsl_palette` / `pf_dsl_palette_count` / `pf_dsl_unique_colors`. See `PixelFoundryRaw` in `index.d.ts` for complete signatures.

## Shared scratch and copying rules

Creature loop frames, action frames, effect frames, DSL scene frames, and VFX getters all return typed-array views into WASM linear memory. The facade does not copy pixels, indices, palettes, emission, or coverage on every read.

- The next related render will overwrite, update in place, or replace the shared scratch. To preserve data across frames, copy it immediately with `.slice()`, for example `const saved = pf.vfx.displayPixels().slice()`.
- A successful same-size VFX store updates `fieldDisplay` **in place**; keeping an old `Uint32Array` view therefore does not freeze the previous frame. Use `.slice()` to copy `fieldDisplay` as well.
- `ImageData` construction also creates a view and does not copy the underlying bytes. Node usually has no global `ImageData`, so use `pixels()` / `displayPixels()` instead.
- Reacquire views after rendering rather than caching old `memory.buffer` views long-term; WASM memory growth invalidates old views.
- Scratch buffers are not handles that require explicit destruction, and there is no `pf.destroy()`. The entire instance is released only when you stop referencing it and allow garbage collection, or terminate the Worker hosting it.

## Creature Foundry minimal example

```js
import { loadPixelFoundry } from 'pixel-foundry-wasm';

const pf = await loadPixelFoundry();
const size = pf.creature.frame({
  creature: 0,
  clip: 1,
  phase: 0.25,
  yaw: 90,
  scale: 1,
  style: 7,
  tones: 5,
});

const frame = {
  pixels: pf.creature.pixels().slice(),
  indices: pf.creature.indices().slice(),
  palette: pf.creature.palette().slice(),
};
console.log(pf.creature.name(0), size, frame.indices.length);

// Browser only: ctx.putImageData(new ImageData(pf.creature.pixels(), size.width, size.height), 0, 0);
```

Semantics and queries:

- `count()`, `name(id)`, `clipCount(id)`, `clipName(id, clip)`, `clipMs(id, clip)` query the built-in roster and looping clips.
- `frame({ creature, clip, phase, yaw, scale, style, tones })` renders into shared scratch. `phase` is a looping phase in `0..1`; `yaw` is an angle in degrees (0 faces right, 90 faces the viewer, 180 faces left); `scale` is a re-render multiplier from `1..6`, not post-render enlargement. The raw ABI uses `yaw_milli`, and the facade handles conversion.
- `style` bits: `1` for selective outlines, `2` for antialiased rims, and `4` for isolated color-step cleanup; the frame entry point defaults to `7`. `tones` is the per-material color-count budget (`2..5`), defaulting to `5`.
- `indices()[i]` is `material * 5 + stop`, with `255` meaning empty; every opaque pixel satisfies `pixel == palette[indices[i]]`. `palette` is a `Uint32Array` in `0xAABBGGRR` format.
- `actionCount / actionCreature / actionMs / actionName` query standalone close-up actions; `actionFrame(...)` uses a fixed 12 fps clock. `status` is `0` for none, `1` for burning, `2` for frozen, `3` for poisoned, and `4` for shocked; `statusIntensity` is `0..1`. `actionPixels / actionIndices / actionPalette / actionLight / actionDebug / actionSize` read the attacker, while `actionTarget*` reads the separate training dummy.
- `effectCount / effectName / effectDurationMs / effectFps / effectEvent*` query standalone pure-function effects and named events; `effectFrame({ effect, timeMs, seed })` uses a fixed 30 fps clock. `effectPixels / effectIndices / effectPalette / effectLight / effectDebug / effectSize` read color, indices, emission, and metrics; the same `(effect, tick, seed)` can be reproduced even when requested out of order.
- `renderLab(...)`, `renderSheets(...)`, `renderActionLab(...)`, `renderEffectLab(...)` redraw cards, which can then be read with `pf.size('creatureStage')`, `pf.imageData('creatureStage')`, and so on; other surface names are `creaturePipeline`, `creatureMotion`, `creaturePalette`, `creatureAction`, and `creatureEffect`.

## VFX Foundry minimal example

```js
import { loadPixelFoundry } from 'pixel-foundry-wasm';

const pf = await loadPixelFoundry();
const effect = 12;
const timeMs = pf.vfx.eventTimeMs(effect, 1); // Sample point during the named event
const size = pf.vfx.frame({ effect, timeMs, seed: 17 });
const generation = pf.vfx.generation();

// Copy immediately if you need to preserve data across frames; directly read views will become invalid or update in place on subsequent renders.
const channels = {
  pixels: pf.vfx.pixels().slice(),
  displayPixels: pf.vfx.displayPixels().slice(),
  indices: pf.vfx.indices().slice(),
  palette: pf.vfx.palette().slice(),
  light: pf.vfx.light().slice(),
  coverage: pf.vfx.coverage().slice(),
  fieldDisplay: pf.vfx.fieldDisplay().slice(),
};
console.log(pf.vfx.name(effect), size, generation, channels.coverage.length);

// Browser only: ctx.putImageData(new ImageData(pf.vfx.displayPixels(), size.width, size.height), 0, 0);
```

VFX channels and clocks:

- `count / name / category / kind / variant / durationMs / fps / loop / sourceWidth / sourceHeight` query registry metadata.
- `eventCount / eventName / eventTimeMs` query canonical event sample points; `active` / `mid` are sample markers and are not guaranteed to be measured visual peaks.
- `frame(...)` always renders the canonical 1× frame; `frameAt({ effect, timeMs, seed, scale })` accepts `scale: 1 | 2` and returns the **actual** dimensions. Target-aware effects render at 320×240 at 2×, while some sprite families fall back to 160×120, so use the returned dimensions.
- `pixels()` is the RGBA QA channel; `displayPixels()` is the final color, alpha, and additive light composited source-over onto the VFX stage background. `indices()` is `material * 5 + stop` (`255` means empty), `palette()` contains six 5-step ramps, and `light()` is independent `0..255` emission.
- `coverage()` is the per-pixel `0..255` **display coverage** for the current scratch frame, not an alias for an index or RGBA alpha.
- `fieldDisplay()` is a `Uint32Array` view of the raw `CreatureField.display` before compositing, valid until the next successful scratch-frame store. A same-size store updates it in place; copy it to preserve it across frames.
- `generation()` is a monotonic generation counter for successful scratch-frame stores, incremented only after a successful write; failed renders do not advance it. It is not a separate time parameter and does not replace `timeMs`.

### Clarity, gallery, and inspector

**Clarity** is both a gallery layout mode and a gallery render-target mode; **`scale`** is the per-frame render parameter for `frameAt`. The two are independent. `setClarity(mode)` switches the gallery clarity and returns the gallery height:

- `0`: native 1× reference, 5×3, up to 15 effects per page.
- `1`: enlarged 2×, 3×3, up to 9 effects per page.

```js
pf.vfx.setClarity(1);
pf.vfx.renderGallery({ ids: [0, 1, 2], selected: 1, timeMs: 0, seed: 17 });
const { width, height } = pf.size('vfxGallery');
// Browser only: ctx.putImageData(pf.imageData('vfxGallery'), 0, 0);
```

`renderGallery` ignores IDs beyond the current page capacity. `setClarity()` does not change the sizing rules for `frame()` / `frameAt()`; when reading frames directly, `frameAt({ scale: 1 | 2 })` still determines the size. `renderLab(...)` redraws the `vfxStage` inspector; the high-level `pf.vfx.renderLab` is **never cached**. In a browser, if you want to use the raw cached entry point, call `pf.raw.pf_vfx_render_lab_cached(effect, timeMs, seed)`: it reuses only the canonical effect field and still redraws the inspector card for the exact `timeMs` on a cache hit.

## Errors and destruction lifecycle

| Situation | Behavior |
|---|---|
| WASM fetch or read failure | `loadPixelFoundry` rejects the Promise. Most fetch/read errors are wrapped in an `Error` with `cause` preserved (for HTTP errors, `cause` includes `status` / `statusText`); in Node, the local-path fallback used when `fetch` is available may pass filesystem errors through directly |
| Browser `file://` WASM | Throws an explicit `Error` instructing you to use an HTTP server |
| WASM instantiation failure or missing required `memory` / ABI exports | `loadPixelFoundry` rejects; custom WASM must match the package ABI |
| DSL compilation failure | High-level `load` / `loadLibrary` return `0`, with diagnostics available from `pf.dsl.error()`; raw callers read them from `pf_dsl_error_ptr()` / `pf_dsl_error_len()` |
| DSL source exceeds 64 KiB | High-level entry points throw an `Error`; raw callers must check `pf_dsl_buffer_cap()` first |
| Invalid Creature / VFX frame parameters | Facade frame entry points throw `RangeError`, for example for an invalid creature, effect, clip, or a `frameAt` scale other than `1 | 2` |
| Older WASM lacks `pf_vfx_field_display` / `pf_vfx_generation` | The corresponding high-level getters throw an `Error` explaining that the WASM predates these exports |
| Invalid or destroyed handles | `0` is not a valid handle; reading dimensions or pixels for an invalid surface / sprite / stack / DSL scene throws an `Error`. Do not destroy handles twice or continue using destroyed handles |

Recommended lifecycle:

1. Load one `pf`, check every `create` / `load` result, and handle failures immediately.
2. In `finally`, destroy scenes first, then asset libraries; scenes must be released before their libraries.
3. `pf.surface / sprite / anim / stack / clip` use their respective `destroy(handle)`. `pf.sdf` fields and atlases, `pf.grammar`, and `pf.grid` also have their own `destroy` / `destroyAtlas` methods.
4. `pf.flame.render(...)` returns a reusable Surface handle; `pf.hq.scale(...)` returns a new Surface handle. The caller is responsible for eventually calling `pf.surface.destroy(handle)` for both.
5. Creature / VFX scratch buffers do not need to be destroyed per frame; stop referencing them and release the `pf` instance. Do not continue reading memory views after destroying their handles.

## TypeScript

Types are loaded automatically via `"types": "./index.d.ts"` in `package.json`; no additional `@types` package is required. The main types include `PixelFoundry`, `PixelFoundryRaw`, `DslSdk`, `CreatureApi`, `VfxApi`, `VfxFrameOptions`, and `SurfaceName`.

```ts
import {
  loadPixelFoundry,
  type PixelFoundry,
  type VfxFrameOptions,
} from 'pixel-foundry-wasm';

const pf: PixelFoundry = await loadPixelFoundry();
const options: VfxFrameOptions = { effect: 0, timeMs: 0, seed: 17, scale: 2 };
const size = pf.vfx.frameAt(options);
const generation: number = pf.raw.pf_vfx_generation();
console.log(size, generation, pf.creature.count());
```

The complete WASM function signatures for `pf.raw` are in `PixelFoundryRaw` in `index.d.ts` (the section marked `raw-abi`). The return type of `imageData()` uses the DOM `ImageData`; Node-only projects can use `pixels()` / `displayPixels()` to avoid depending on DOM types.

## Other facades

- `pf.render(timeMs)` / `pf.renderShowcase(timeMs)` render the built-in demo surfaces; read them with `pf.pixels(name)` / `pf.imageData(name)` / `pf.size(name)`. See `SurfaceName` for all surface names.
- `pf.art.render(profile, variant, timeMs)` generates a 256×224 indexed keyframe. Profiles `0/1/2` use 16/32/64 colors; variant bit0 = palette A/B, bit1 = ramp4/8, bit2 = dither off/on, **bit3 = animated**. Animated variants use quantized 12 fps ticks and support deterministic seeking; static variants ignore time.
- `pf.canvas` provides a fixed 256×256 drawing facade; `pf.surface / sprite / anim / stack / clip` form the handle-based SDK.
- `pf.warp / curve / sdf / pbr / fourier / grammar / grid / geometry / flame / hq` provide procedural asset, geometry, rendering, and upscaling tools; see `index.d.ts` for complete options and return values.

## Source-repository-only content

The `./build.sh`, `node engine/scripts/...`, preflight, acceptance, regression promotion, and performance benchmark commands in the root README apply only to the Pixel Foundry source repository. They depend on scripts, scenes, goldens, and build tools that are not published with the npm package, and cannot be run directly from an installed package. The task-oriented main entry point in the source repository is [docs/USAGE.en.md](../../docs/USAGE.en.md); third-party notices are in `docs/THIRD-PARTY-NOTICES.md` in the source repository, and the npm package does not include `docs/`.
