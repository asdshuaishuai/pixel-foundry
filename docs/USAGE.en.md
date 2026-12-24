# Pixel Foundry Usage Guide (Public `.pxs` API)

[English](#) · [中文](USAGE.md) · [Online Demo](https://asdshuaishuai.github.io/pixel-foundry/demo/index.html)

Pixel Foundry applications use the public npm package `pixel-foundry` and the
`.pxs` DSL. The package exposes only `loadPixelFoundry`, `pf.version`, and
`pf.dsl`. Parsing, validation, compilation, expression evaluation, and normal
rendering happen inside the self-contained MoonBit/WASM artifact; JavaScript
passes source, manages handles and UI state, and reads framebuffers.

> Unless otherwise noted, commands run from the **source repository root**. The
> npm package publishes runtime files only; it does not include `demo/`, `docs/`,
> `engine/scripts/`, goldens, or `build.sh`.

## 1. Install and Choose the Public Entry Point

```bash
npm install pixel-foundry
```

```js
import { loadPixelFoundry } from 'pixel-foundry';
// Default import is equivalent:
// import loadPixelFoundry from 'pixel-foundry';

const pf = await loadPixelFoundry();
console.log(pf.version); // package/engine version string
```

| Need | Entry point |
|---|---|
| Author and render a scene | `.pxs` source plus `pf.dsl` |
| Inspect scene parameters | `pf.dsl.describe(handle)` |
| Update parameters | `pf.dsl.setParams(handle, values)` |
| Read output | `pf.dsl.pixels/indices/palette/paletteCount/uniqueColors/size/imageData` |
| Reuse assets or multiple scenes | `pf.dsl.loadLibrary/load/sceneCount` |
| Release resources | `pf.dsl.destroy` / `pf.dsl.destroyLibrary` |
| Inspect a load failure | `pf.dsl.error()` |

There are no public `pf.creature`, `pf.vfx`, `pf.art`, `pf.raw`, `pf.memory`, or
handle facades for individual engine surfaces. In the current demo, Indexed Art
uses typed `art` assets and ordinary 2D entities, while Creature, VFX, and Labs
use `.pxs` generators. Raw WASM access is a separate internal concern documented
in [INTERNAL-ABI.md](INTERNAL-ABI.md).

### 1.1 WASM loader input

`loadPixelFoundry(source?)` controls where the **WASM artifact** comes from. It
is distinct from the `.pxs` source accepted by `pf.dsl.load`.

| Source form | Example |
|---|---|
| Package default | `loadPixelFoundry()` loads `pixel_foundry.wasm` next to the loader |
| Browser URL | `loadPixelFoundry('/assets/pixel_foundry.wasm')` |
| Node path or `file:` URL | `loadPixelFoundry('./pixel_foundry.wasm')` |
| Already-read bytes | `loadPixelFoundry(arrayBuffer)` or an `ArrayBufferView` |

Browsers require HTTP; `file://` pages cannot fetch WASM. Each loader call
creates an independent WASM instance, memory, and handle state.

## 2. Run the Browser Demo

```bash
npm run demo
```

Open <http://127.0.0.1:8898/demo/index.html>. The local server serves the
repository root so both `demo/` and `engine/pkg/` are available; `PORT` and `HOST`
override the defaults.

The demo is one minimal, demo-only gallery, not part of the public API. Its 73
unique cards are generated from the flat
[`demo/pxs-manifest.js`](../demo/pxs-manifest.js) manifest and are all driven by
`.pxs` through the generic [`demo/pxs-app.js`](../demo/pxs-app.js) controller:

| Content category | Cards |
|---|---:|
| Characters, Creatures & Machines | 7 |
| Worlds, Architecture & Space | 24 |
| Objects & Material Studies | 7 |
| Animation & Physics | 4 |
| Effects & Actions | 5 |
| Pixel Art & Stylization | 15 |
| Tools & Techniques | 11 |
| **Total** | **73** |

The gallery includes four `indexed_profile.pxs` cards and excludes the duplicate
standalone `3d_blackhole.pxs` card. The old six tabs / panels and marketing-style
panel introductions have been removed.

The page shares one WASM instance and one render loop. Lazy loading keeps at most
24 scenes active; offscreen or filtered cards destroy their scene/library handles
and reload when they return to view or to the filtered results. The controller
reads `describe(handle)` to build number, enum, and boolean controls, then calls
`setParams` and `render`. It does not parse `.pxs` or draw scene pixels in
JavaScript.

Gallery controls and link behavior:

- Category and search filters select cards; current state is written to
  `?category=<id>&q=<text>` with `replaceState`.
- Every card title is a `#<card-id>` deep link that reveals, scrolls to, and loads
  its target. Filtering clears a stale card hash.
- Card controls come from `.pxs` `describe` metadata and support play / pause,
  restart, seek, and scene-parameter changes.
- VFX gallery and inspector selection remain linked. VFX `clarity` changes only
  the VFX gallery layout and VFX display mode, not the style of other gallery
  cards.

## 3. Load, Describe, Parameterize, Render, and Destroy

The following browser module is self-contained when the public package is
installed through your bundler. It uses `imageData(handle)` for direct canvas
display.

```html
<script type="module">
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
  const description = pf.dsl.describe(handle);
  canvas.width = description.size.width;
  canvas.height = description.size.height;
  ctx.imageSmoothingEnabled = false;

  pf.dsl.setParams(handle, { x: 220, mode: 'storm', outlined: false });
  if (!pf.dsl.render(handle, 1000)) throw new Error('dsl render failed');
  ctx.putImageData(pf.dsl.imageData(handle), 0, 0);
} finally {
  pf.dsl.destroy(handle);
}
</script>

<canvas id="output"></canvas>
```

`load` returns `0` on source/validation failure; read `pf.dsl.error()`
immediately. JavaScript type errors and oversized source buffers throw. Always
destroy a successfully loaded handle in `finally`.

## 4. Minimal Node Example

Node usually has no DOM `ImageData`; read `pixels(handle)` instead.

```js
import { loadPixelFoundry } from 'pixel-foundry';

const pf = await loadPixelFoundry();
const source = `scene hello 160x120 space=2d {
  params {
    number seed = 17 min=0 max=9999 step=1
  }
  generator turntable {
    seed = seed
    speed = 1
  }
}`;

const handle = pf.dsl.load(source);
if (!handle) throw new Error(pf.dsl.error());

try {
  if (!pf.dsl.render(handle, 0)) throw new Error('dsl render failed');
  const { width, height } = pf.dsl.size(handle);
  const rgba = pf.dsl.pixels(handle);
  console.log({ width, height, bytes: rgba.length });
} finally {
  pf.dsl.destroy(handle);
}
```

## 5. Scene Parameters and UI

### 5.1 Declared schema

`.pxs` supports `number`, `enum`, and `bool` scene parameters:

```text
params {
  number mass = 1.0 min=0.4 max=1.8 step=0.05
  enum mode = calm values=(calm,storm)
  bool enabled = true
}
```

`describe(handle)` returns the compiled scene name, size, and typed parameter
descriptors in declaration order:

```js
const description = pf.dsl.describe(handle);
// {
//   name: 'demo',
//   size: { width, height },
//   params: [
//     { name: 'mass', type: 'number', defaultValue: 1,
//       min: 0.4, max: 1.8, step: 0.05 },
//     { name: 'mode', type: 'enum', defaultValue: 'calm',
//       values: ['calm', 'storm'] },
//     { name: 'enabled', type: 'boolean', defaultValue: true }
//   ]
// }
```

Use the descriptor to construct controls. Number `step` is a UI hint, not an
automatic rounding rule.

### 5.2 Atomic updates and JavaScript types

```js
pf.dsl.setParams(handle, {
  mass: 1.25,
  mode: 'storm',     // enum member string, not its numeric index
  enabled: false,    // boolean, not 0/1 or a string
});
```

`setParams` validates the whole batch before committing it. Unknown names,
wrong JavaScript types, non-finite or out-of-range numbers, and invalid enum
members throw without changing committed parameters. Numeric defaults may refer
to previously declared parameters; scene expressions may refer to any declared
parameter plus `t`, `tick`, and `pi`.

### 5.3 Generator and Art demo paths

A `generator` is a closed typed operation that fills the scene framebuffer. The
current contract includes 22 Labs operations, seven native Showcase operations
`showcase_studio/gallery/orrery/physics/atmosphere/solar/city`, `blackhole`,
`creature_lab`, `vfx_gallery`, and `vfx_inspector`; see the canonical
[DSL specification](DSL.en.md#714-closed-generators-generator) for every field
and enum value.

Indexed Art is no longer a generator. It composes a closed typed `art` asset with
an ordinary 2D entity; all seven stage fields
`field/material/palette/ramp/animation/dither/output` are required, and unknown or
duplicate fields are rejected:

```text
art sand_ruins {
  field = sand_ruins
  material = sand_ruins
  palette = sand_ruins
  ramp = sand_ruins
  animation = traveler
  dither = light_bayer4
  output = indexed
}

scene art_hero_16 256x224 space=2d profile=indexed color_budget=16 quantization=palette {
  params {
    number variant = 14 min=0 max=15 step=1
    number seed = 1337 min=0 max=9999 step=1
  }
  entity hero art=sand_ruins at=(0,0) size=(256,224) profile=16 variant=variant seed=seed
}

generator showcase_studio { speed=1 phase=0 }
generator blackhole { mass=mass spin=spin seed=seed }
generator creature_lab {
  view = action
  creature = traveler
  action = strike
  yaw = 0
  style = 7
  tones = 5
  status = 1
  status_intensity = 1
}
generator vfx_gallery {
  category = critters
  page = 0
  selected = 233
  seed = 17
  clarity = 0
}
```

Art entities are 2D-only and cannot also reference `model/sprite/clip/rig`.
`output=indexed` returns an exact indexed frame through ordinary `pf.dsl` getters.
A scene containing Art must not set `palette=` explicitly because Art supplies the
active palette. Multiple Art entities in one scene must share the same profile
tier and palette-B bit. Raw `pf_art_*` is only an internal regression / benchmark
oracle; the public API has no `pf.art` facade.

Native Showcase `showcase_*` operations accept `speed` / `phase` to preserve
frozen native pixels and native timing semantics; the blackhole scene reuses
`blackhole { mass spin seed }`. Migrated `3d_*.pxs` files remain DSL gallery
examples, not pixel-exact native replacements.

VFX `clarity` accepts `0` (reference 1×) or `1` (enlarged 2×). It affects only
VFX gallery layout and VFX display mode, not the style of other gallery cards.

Typed `art` assets and Stage entity dispatch are complete; typed `creature/vfx`
asset declarations remain planned.

## 6. Output, Libraries, and Handle Lifetime

### 6.1 Output getters and borrowed views

| Getter | Result |
|---|---|
| `pixels(handle)` | RGBA `Uint8ClampedArray` |
| `indices(handle)` | Packed 4/8bpp `Uint8Array` for indexed output |
| `palette(handle)` | Active indexed palette as `Uint32Array` (`0xAABBGGRR`) |
| `paletteCount(handle)` | Active indexed palette size |
| `uniqueColors(handle)` | Final unique RGBA count |
| `size(handle)` | `{ width, height }` |
| `imageData(handle)` | Browser `ImageData`; use `pixels` in Node |

All views are borrowed from WASM memory. The next render may overwrite or replace
them, and memory growth detaches old views. Call `.slice()` before retaining data
across frames; do not cache `memory.buffer` indirectly through a getter.

For `legacy` output, `paletteCount` and `uniqueColors` return 0 and `palette` is
empty; `indices` is not legacy framebuffer data. Indexed profiles return 4bpp
indices for up to 16 colors and 8bpp for larger palettes.

### 6.2 Libraries and multiple scenes

```js
const common = pf.dsl.loadLibrary(commonSource);
if (!common) throw new Error(pf.dsl.error());

let leaf = 0;
let scene = 0;
try {
  leaf = pf.dsl.loadLibrary(leafSource, { libraries: [common] });
  if (!leaf) throw new Error(pf.dsl.error());

  const count = pf.dsl.sceneCount(sceneSource);
  scene = pf.dsl.load(sceneSource, { libraries: [leaf], sceneIndex: 0 });
  if (!scene) throw new Error(pf.dsl.error());

  const description = pf.dsl.describe(scene);
  console.log({ count, size: description.size });
  pf.dsl.render(scene, 1000);
} finally {
  if (scene) pf.dsl.destroy(scene);
  if (leaf) pf.dsl.destroyLibrary(leaf);
  pf.dsl.destroyLibrary(common);
}
```

`sceneIndex` is 0-based. `load` also accepts `{ library, width, height }` for a
single injected library and dimension overrides. Import names must exactly match
`library <name>`; dependencies load before dependents. Scene and library handle
pools are separate and each supports at most 32 live handles. `art` assets may be
declared in library files and imported with the library snapshot; imported and
local assets share a namespace, so duplicate names are an error.

### 6.3 Time and seed determinism

`render(handle, timeMs)` uses absolute milliseconds. Expressions see
`t = timeMs / 1000` and `tick = floor(t * 60)`; there is no hidden wall clock.
Determinism is family-specific: the same scene, parameters, seed, and sequence of
render calls produces the same result. Particle, weather, and VFX/Creature
pure-function frames are random-access by time. DSL `physics` replays fixed
1/60s steps from the initial state on rewind. Labs `timeline` retains sequential
state semantics with forward delta clamped to 0.05s and rewind reset. Native
Showcase and Labs timing follow their respective native paths.

## 7. Source Verification and VFX Golden Lifecycle

These commands require the source repository and are maintainer workflows, not
part of the installed public package.

### 7.1 Read-only acceptance

```bash
npm run api:check
npm run docs:check
npm run demo:contract
npm run demo:check
npm run accept:pxs
npm run art:accept
node engine/scripts/check-raw-abi.mjs
node engine/scripts/preflight.mjs --all --times=3
node engine/scripts/smoke.mjs
node engine/scripts/art-acceptance.mjs --tick=0
node engine/scripts/creature-acceptance.mjs
node engine/scripts/creature-action-acceptance.mjs
node engine/scripts/creature-effect-acceptance.mjs
node engine/scripts/vfx-acceptance.mjs
node engine/scripts/vfx-ui-contract.mjs
node engine/scripts/vfx-respawn-contract.mjs --static
# node engine/scripts/vfx-respawn-contract.mjs
node engine/scripts/vfx-regression.mjs --check engine/scripts/vfx-golden.json --manifest engine/scripts/vfx-change-manifest.json
node engine/scripts/vfx-raw-invariant.mjs --check engine/scripts/vfx-raw-golden.json --manifest engine/scripts/vfx-raw-manifest.json
```

`demo:check` follows `demo:contract` and validates the single-gallery 73-card
manifest, taxonomy, and source structure. `accept:pxs` covers 73 unique gallery
cards and 235 frozen golden comparisons. `art:accept` runs immediately afterward
as the compositional Art regression gate, validating typed `art` assets, ordinary
2D entities, 16/32/64-color indexed output, palette/ramp/dither A/B, and
deterministic seeking. All three gates are included in `verify` / `verify:ci`.

The Respawn static guard passed during the 2026-12-23 review, but its runtime
fixture failed; do not count the runtime contract as passed until fixed. To
export VFX PNGs, use an output directory under `/tmp`, for example
`node engine/scripts/vfx-acceptance.mjs --png=/tmp/pf-vfx-contact --zoom=2`.

### 7.2 Golden operations

| Operation | Purpose |
|---|---|
| `--write-candidate <path> [--baseline <path>]` | Capture current WASM output to a temporary candidate |
| `--diff <baseline> <candidate> --out <manifest>` | Compare captures and write a change manifest |
| `--init <candidate> --out <manifest>` | Create a controlled manifest for a non-existent target |
| `--promote <candidate> <baseline> --manifest <manifest>` | Revalidate provenance and the complete diff, then promote atomically |
| `--check <baseline> --manifest <manifest>` | Read-only recapture and comparison |

Main regression uses `pixel-foundry.vfx-regression.v2`; raw uses
`pixel-foundry.vfx-raw-invariant.v2`. Never pass the main golden as a raw
candidate baseline. The first raw candidate omits `--baseline` so the companion
main golden supplies provenance; after a raw golden exists, pass
`--baseline engine/scripts/vfx-raw-golden.json`.

Promote the main golden first, then raw, then refresh the main manifest so
companion SHAs agree. Initialization is no-replace. Do not edit SHA fields
manually. Main promotion does not update the canonical main manifest; use the
actual reviewed temporary manifest for the final check. The raw canonical
manifest is not a temporary output path.

### 7.3 Build and performance boundaries

`engine/pkg/pixel_foundry.wasm` and `_build` have a single serialized build owner;
`build.sh` uses a `flock` mutex, copies the WASM into `engine/wasm-pkg/`, regenerates
`engine/wasm-pkg/raw.d.ts` via `check-raw-abi.mjs --write`, and atomically updates
the SHA sidecar. Do not build in parallel. If WASM changes, recapture candidates and repeat golden
review before `--check`.

```bash
moon -C engine check --target wasm
moon -C engine test --target wasm
./build.sh
node engine/scripts/check-raw-abi.mjs
engine/scripts/vfx-js-gate.sh
node engine/scripts/vfx-gallery-bench.mjs --baseline /tmp/pf-pre.wasm --candidate engine/pkg/pixel_foundry.wasm --golden engine/scripts/vfx-golden.json --rounds 5 --frames 20 --warmup 3 --budget-ratio 1.10 --p95-budget-ratio 1.25 --max-memory-growth 0 --out /tmp/pf-gallery-bench.json
```

The gallery benchmark invokes internal raw gallery/card/lab contracts directly.
It does not pass through the generic `demo/pxs-app.js` redraw path, so it does
not by itself prove browser-controller performance. Browser smoke and
`vfx-ui-contract.mjs` validate behavior and exact-time redraw, not performance.

## 8. Known Limitations

| Topic | Boundary |
|---|---|
| npm publication | Runtime files only; no `demo/`, `docs/`, `engine/scripts/`, goldens, or `build.sh` |
| Public API | `loadPixelFoundry`, `pf.version`, and `pf.dsl` only |
| Browser loading | HTTP required; `file://` and resource-blocking previews are unsupported |
| DSL source | 65,536 UTF-8 bytes; 32 live scene handles and 32 live library handles |
| DSL language | Declarative statements only; no user functions, conditionals, or loops |
| Expressions | Depth 128; resolution 1..2048; variables come from parameters plus `t/tick/pi` |
| Profiles | Only `legacy`, `indexed`, `indexed_dither`, and `rgb565`; `indexed16`/`indexed32` are not profile tokens |
| Views | Borrowed WASM views; copy before the next render |
| VFX 2× | 230/244 effects have native 320×240 targets; 12 critters, Impact frame, and Cartoon Pow use 160×120 fallback |
| Respawn runtime contract | Static guard passed; runtime fixture failed during the 2026-12-23 review |
| Raw manifests | Use the reviewed temporary manifest for final checks; do not edit SHAs manually |

## 9. Troubleshooting

### Blank page or endless loading

1. Serve the repository root over HTTP and open `/demo/index.html`.
2. Confirm `engine/pkg/index.js`, `engine/pkg/pixel_foundry.wasm`,
   `demo/pxs-app.js`, `demo/pxs-manifest.js`, and the referenced `.pxs` files exist.
3. Check the page status area and `window.__pf_demo_error`.
4. Hard-refresh with Cmd/Ctrl+Shift+R after rebuilding.
5. Scroll to the target card; the gallery lazy-loads by viewport and releases
   handles for offscreen cards.

### DSL load failure

- `load` / `loadLibrary` return `0`; read `pf.dsl.error()` immediately.
- Diagnostics use 1-based `line:col: message`.
- Check newline separation, profile tokens, import names, parameter metadata,
  generator operation/field names, and source size.
- For multi-scene files, use a 0-based `sceneIndex`; if `sceneCount` returns 0,
  call `load` once and read the diagnostic.

### Shared views change or become empty

Reacquire getters after rendering and call `.slice()` before retaining a frame.
Do not keep old `ImageData` or typed-array views across renders.

### Installed package has no scripts or demo

That is expected. Return to the source repository for verification tools and
sample `.pxs` files.

## 10. Further Reading

- [Canonical `.pxs` DSL specification](DSL.en.md)
- [Internal raw ABI](INTERNAL-ABI.md)
- [Public package README](../engine/pkg/README.en.md)
- [Project README](../README.en.md)
- [Engine design](../DESIGN.en.md)
