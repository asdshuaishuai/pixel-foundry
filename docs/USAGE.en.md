# Pixel Foundry Usage Guide (Task-Oriented Entry Point)

[English](USAGE.en.md) · [中文](USAGE.md) · [Online Demo](https://asdshuaishuai.github.io/pixel-foundry/demo/index.html)

This guide is organized by task: first choose the browser, npm, or raw ABI entry point, then complete rendering, framebuffer reads, verification, and VFX golden promotion. This file is authoritative for entry points, paths, and lifecycle semantics across the three guides; the [project README](../README.en.md) focuses on capabilities and repository structure, the [npm package README](../engine/pkg/README.en.md) focuses on the published package API, and the [`.pxs` DSL specification](DSL.en.md) focuses on syntax.

> Unless otherwise noted, all commands below are run from the **source repository root**. The npm package publishes runtime files only and does not include `demo/`, `docs/`, `engine/scripts/`, or `build.sh`; verification, build, and golden-promotion commands require the source repository.

## 1. Choose an Entry Point

| Need | Recommended entry point | What you get |
|---|---|---|
| Inspect engine capabilities, DSL scenes, Creature, and 244 VFX effects directly | Browser gallery | Search, pagination, clarity, seed, playback, and inspector without writing code |
| Integrate the engine into your own web page or Node program | `pixel-foundry-wasm` npm package | High-level APIs such as `loadPixelFoundry()`, `pf.dsl`, `pf.creature`, and `pf.vfx` |
| Manipulate WASM pointers or linear memory directly, or add ABI functionality | Raw ABI | `pf.raw` exported functions and `pf.memory`; suitable for custom hosts and contract validation |

Most users should start with the browser gallery or the high-level npm API. Use the raw ABI only when you need to bypass the facade, read raw channels, or write ABI contracts.

## 2. Start the Browser Gallery

```bash
cd /path/to/pixel-foundry
npm run demo
```

Then open:

- Unified gallery: <http://127.0.0.1:8898/demo/index.html>
- VFX Foundry: <http://127.0.0.1:8898/demo/index.html#vfx>
- `.pxs` DSL: <http://127.0.0.1:8898/demo/index.html#dsl>
- Creature Foundry: <http://127.0.0.1:8898/demo/index.html#creatures>

Do not open the page via `file://` or in a preview container that blocks resource requests. The browser launcher accepts only `http:` / `https:`; it adds timestamp query parameters to `engine/pkg/index.js` and `engine/pkg/pixel_foundry.wasm`. If old HTML still appears, hard-refresh with Cmd/Ctrl+Shift+R.

The six panels share one WASM instance and one render loop. A panel is initialized only when its tab is first selected, and hidden tabs do not advance rendering; **lazy display** here means panel lazy initialization, not viewport-level image lazy loading.

## 3. Operate VFX Foundry

After opening `#vfx`, the gallery and inspector are drawn by WASM; JS only handles filtering, pagination, and controls.

| Control | Behavior |
|---|---|
| Category | Defaults to `critters`; select `all` to view all 21 categories. Changing the category refilters the results; if the current selection remains, pagination moves to its page, otherwise it returns to page 1 and selects the first result. |
| Search | Performs case-insensitive substring matching on **both name and category**, ignoring leading and trailing whitespace. Every input refilters the results; if the selected item remains, pagination moves to its page. |
| Previous / Next | Reference 1× shows 15 items per page, and enlarged 2× shows 9; buttons are disabled at the first/last page. The status area shows the current range and filtered total. |
| Select an effect | Click a gallery card. The selected card has a gold border, and the details area shows name, category, duration, fps, loop/one-shot status, source dimensions, and event timings; selection resets the effect time to `0ms`. |
| Seed | Range `0..9999`; commit by blurring the input or pressing Enter. Out-of-range values are clamped to the range, and the gallery and inspector redraw immediately. |
| Play / Pause | Toggles time advancement. While paused, the inspector stays at the current time; switching to another tab or hiding the browser page also pauses drawing. |
| Restart | Resets time to `0ms` and redraws. **Restarting while paused does not automatically resume playback**; restarting during playback continues from `0ms`. |
| Clarity | `Reference 1×` uses a 5×3 gallery; `Enlarged 2×` uses a 3×3 gallery. Switching recalculates pagination but does not change the style of other native capability examples. |

Looping effects wrap at `durationMs`; one-shot effects display an empty end frame at `durationMs` and replay after remaining on that end frame for `450ms`.

### Lazy Display and Redraw Reuse

- **Panel lazy initialization**: the controller loads the registry, creates two canvases, and completes the first frame only when the VFX tab is first activated; it stops drawing after you navigate away.
- **Gallery signature reuse**: the gallery redraws only when the `clarity / selected / seed / ids / cycle-tick / ended` signature changes.
- **Exact inspector time**: even when the gallery reuses a field, the inspector still redraws at the exact requested `timeMs` rather than skipping card updates with a tick-only early exit.
- **Selected-last**: the gallery draws the selected card last so the inspector can reuse the same canonical field.

## 4. Load WASM and Render

### 4.1 Import Modes and Default WASM Path

Use named imports consistently; the default import is an equivalent form:

```js
// npm package
import { loadPixelFoundry } from 'pixel-foundry-wasm';
// import loadPixelFoundry from 'pixel-foundry-wasm';
```

When serving pages from the source repository root, use:

```js
import { loadPixelFoundry } from './engine/pkg/index.js';
```

By default, `loadPixelFoundry(source?)` loads `new URL('./pixel_foundry.wasm', import.meta.url)` from the **same directory** as `engine/pkg/index.js`, not `./pixel_foundry.wasm` relative to the current page. The browser gallery launcher instead explicitly passes `../engine/pkg/pixel_foundry.wasm` relative to the page and appends a cache-busting query parameter.

| Environment / target | How to pass it |
|---|---|
| Default artifact from the npm package or source repository | Omit the argument: `loadPixelFoundry()` |
| Browser self-hosted URL | `loadPixelFoundry('/assets/pixel_foundry.wasm')` or `loadPixelFoundry(new URL('/assets/pixel_foundry.wasm', location.href))` |
| Node local file | `loadPixelFoundry('./pixel_foundry.wasm')` or `loadPixelFoundry(new URL('./pixel_foundry.wasm', import.meta.url))` |
| Already-read bytes | `loadPixelFoundry(arrayBuffer)`; an `ArrayBufferView` is read using its own `byteOffset` / `byteLength` |

Browsers still require WASM to be served over HTTP and cannot read it from a `file://` page. Every load creates an independent instance, memory, and SDK state; call `loadPixelFoundry` separately when you need isolated engines.

### 4.2 Complete Browser Example: DSL, Creature, VFX

The following is a complete module that can be placed directly in a page served over HTTP. When using the npm package, change the import path to `'pixel-foundry-wasm'`; the remaining APIs are identical.

```html
<script type="module">
import { loadPixelFoundry } from './engine/pkg/index.js';

const pf = await loadPixelFoundry();
const canvas = document.querySelector('#output');
const ctx = canvas.getContext('2d', { alpha: false });

function blitPixels(pixels, size) {
  canvas.width = size.width;
  canvas.height = size.height;
  ctx.imageSmoothingEnabled = false;
  ctx.putImageData(new ImageData(pixels, size.width, size.height), 0, 0);
}

function blitSurface(name) {
  blitPixels(pf.pixels(name), pf.size(name));
}

// 1) .pxs: load, render, read the frame, then destroy the handle.
const sceneSource = await (await fetch('./demo/scenes/2d_garden.pxs')).text();
const scene = pf.dsl.load(sceneSource, { sceneIndex: 0 });
if (!scene) throw new Error(pf.dsl.error());
try {
  if (!pf.dsl.render(scene, 1000)) throw new Error('dsl render failed');
  blitPixels(pf.dsl.pixels(scene), pf.dsl.size(scene));
} finally {
  pf.dsl.destroy(scene);
}

// 2) Creature: phase is 0..1, yaw is an angle, and scale is the rerender multiplier.
const creatureSize = pf.creature.frame({
  creature: 0,
  clip: 1,
  phase: 0.25,
  yaw: 90,
  scale: 3,
  style: 7,
  tones: 5,
});
blitPixels(pf.creature.pixels(), creatureSize);

// 3) VFX: find a fire effect first, then read its native 2× frame.
const fire = [];
for (let id = 0; id < pf.vfx.count(); id++) {
  if (pf.vfx.category(id) === 'fire') fire.push(id);
}
const effect = fire[0];
const frameSize = pf.vfx.frameAt({ effect, timeMs: 1500, seed: 17, scale: 2 });
blitPixels(pf.vfx.displayPixels(), frameSize);

// 4) VFX gallery: reference 1× accepts up to 15 ids.
pf.vfx.setClarity(0);
pf.vfx.renderGallery({
  ids: fire.slice(0, 15),
  selected: effect,
  timeMs: 0,
  seed: 17,
});
blitSurface('vfxGallery');

// 5) VFX inspector: the high-level renderLab always performs a non-cached render.
pf.vfx.renderLab({ effect, timeMs: 1500, seed: 17 });
blitSurface('vfxStage');
</script>

<canvas id="output"></canvas>
```

Node environments usually lack the DOM `ImageData`. In Node, read `Uint8ClampedArray` data with `pf.dsl.pixels(handle)`, `pf.creature.pixels()`, or `pf.vfx.displayPixels()`; do not call `pf.imageData()`.

### 4.3 Minimal Node Example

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

const scene = pf.dsl.load(source);
if (!scene) throw new Error(pf.dsl.error());
try {
  if (!pf.dsl.render(scene, 0)) throw new Error('DSL render failed');
  const { width, height } = pf.dsl.size(scene);
  console.log({ width, height, bytes: pf.dsl.pixels(scene).length });
} finally {
  pf.dsl.destroy(scene);
}

const vfxSize = pf.vfx.frameAt({ effect: 12, timeMs: 1500, seed: 17, scale: 2 });
console.log(vfxSize, pf.vfx.displayPixels().length, pf.vfx.generation());
```

### 4.4 Cross-File Asset Libraries and Multiple Scenes

The high-level API injects loaded library handles through `libraries`; nested libraries must load their dependencies first. The following snippet continues with the `pf` defined above:

```js
const commonSource = await (await fetch('./demo/scenes/assets/common.pxs')).text();
const leafSource = await (await fetch('./demo/scenes/assets/leaf.pxs')).text();
const sceneSource = await (await fetch('./demo/scenes/3d_nested_library.pxs')).text();

const common = pf.dsl.loadLibrary(commonSource);
if (!common) throw new Error(pf.dsl.error());
let leaf = 0;
let scene = 0;
try {
  leaf = pf.dsl.loadLibrary(leafSource, { libraries: [common] });
  if (!leaf) throw new Error(pf.dsl.error());

  const sceneCount = pf.dsl.sceneCount(sceneSource);
  scene = pf.dsl.load(sceneSource, { libraries: [leaf], sceneIndex: 0 });
  if (!scene) throw new Error(pf.dsl.error());
  if (!pf.dsl.render(scene, 1000)) throw new Error('dsl render failed');
  console.log({ sceneCount, size: pf.dsl.size(scene) });
} finally {
  if (scene) pf.dsl.destroy(scene);
  if (leaf) pf.dsl.destroyLibrary(leaf);
  pf.dsl.destroyLibrary(common);
}
```

`sceneIndex` is 0-based. Library handles and scene handles are each limited to 32; when destroying libraries, first destroy the scenes and newer libraries that depend on them.

### 4.5 Using the Raw ABI Directly

Use this code only when you need to manage WASM memory manually. It includes the complete loading, raw/memory initialization, error-reading, and destruction steps:

```js
import { loadPixelFoundry } from './engine/pkg/index.js';

const pf = await loadPixelFoundry();
const raw = pf.raw;
const source = await (await fetch('./demo/scenes/2d_garden.pxs')).text();
const bytes = new TextEncoder().encode(source);

if (bytes.length > raw.pf_dsl_buffer_cap()) {
  throw new Error('scene source exceeds the 64 KiB DSL buffer');
}
new Uint8Array(pf.memory.buffer, raw.pf_dsl_buffer(), bytes.length).set(bytes);

const handle = raw.pf_dsl_load(bytes.length, 0, 0);
if (!handle) {
  const ptr = raw.pf_dsl_error_ptr();
  const len = raw.pf_dsl_error_len();
  throw new Error(new TextDecoder().decode(new Uint8Array(pf.memory.buffer, ptr, len)));
}

try {
  if (!raw.pf_dsl_render(handle, 1000)) throw new Error('dsl render failed');
  const width = raw.pf_dsl_size(handle);
  const height = raw.pf_dsl_height(handle);
  const rgba = new Uint8ClampedArray(
    pf.memory.buffer,
    raw.pf_dsl_pixels(handle),
    width * height * 4,
  );
  // rgba is a borrowed view; use rgba.slice() to preserve it across renders.
  console.log({ width, height, rgba });
} finally {
  raw.pf_dsl_destroy(handle);
}
```

The browser VFX controller prefers raw `pf_vfx_render_lab_cached(effect, timeMs, seed)`; it reuses only the canonical effect field and still redraws the inspector at exact `timeMs` on a cache hit. If an older WASM lacks that export, the controller falls back to the high-level `pf.vfx.renderLab()`.

## 5. Scratch Views, Copying, and Generation

### 5.1 Which Data Is a Borrowed View

All getters below return typed-array views into WASM linear memory; the facade does not copy data on every read. The next relevant render may overwrite the data, update it in place, or replace the backing storage, and WASM memory growth also invalidates old views. To preserve data across frames, call `.slice()` before the next render.

| API | Lifetime | When preserving across frames |
|---|---|---|
| `pf.dsl.pixels(handle)` | Framebuffer for the current scene handle; updated by the next render of that scene and unreadable after the handle is destroyed | `.slice()` |
| `pf.creature.pixels()/indices()/palette()` | Shared Creature loop-frame scratch; updated by the next Creature frame render | `.slice()` |
| `pf.creature.action*` / `pf.creature.effect*` | Shared action / effect scratch; updated by the next corresponding render | `.slice()` |
| `pf.vfx.pixels()/displayPixels()/indices()/palette()/light()/coverage()/debug()` | Shared VFX scratch; the next VFX render may update or replace it | `.slice()` |
| `pf.vfx.fieldDisplay()` | Raw `CreatureField.display` before composition; a successful same-sized store **updates the existing view in place** | Must `.slice()`; keeping only the reference is not sufficient |
| `pf.imageData(name)` / `pf.pixels(name)` | WASM framebuffer for a named card or gallery; updated by the next corresponding render | Call `putImageData` immediately, or copy the bytes |

The `ImageData` constructor also creates a view and does not copy the underlying bytes. Reacquire views after rendering, and do not cache old `memory.buffer` views long-term. For example:

```js
const effect = 12;
const size = pf.vfx.frameAt({ effect, timeMs: 1500, seed: 17, scale: 2 });
const savedPixels = pf.vfx.displayPixels().slice();
const savedFieldDisplay = pf.vfx.fieldDisplay().slice();
const savedCoverage = pf.vfx.coverage().slice();
console.log(size, savedPixels.length, savedFieldDisplay.length, savedCoverage.length);
```

Regression scripts hash every channel immediately before any subsequent render to prevent field-pool reuse from contaminating samples.

### 5.2 Using Generation to Detect Success

`pf.vfx.generation()` is a **monotonic generation of successful scratch stores**, not a count of render calls:

```js
const effect = 12;
const before = pf.vfx.generation();
try {
  pf.vfx.frameAt({ effect: -1, timeMs: 0, seed: 17, scale: 1 });
} catch (error) {
  console.log('expected failure:', error.message);
}
const afterFailure = pf.vfx.generation(); // Same as before

const size = pf.vfx.frameAt({ effect, timeMs: 1500, seed: 17, scale: 2 });
const afterSuccess = pf.vfx.generation(); // before + 1
```

Failed renders neither advance generation nor overwrite the current scratch. `frameAt` increments after a successful store; when a raw cached inspector hits and no new store is needed, generation may remain unchanged even though the card has still been redrawn at the exact time.

### 5.3 Handle and Instance Lifecycle

- Scratch is not a handle that requires explicit destruction. It is released only when the entire `pf` instance is released (drop references and wait for GC, or terminate the Worker); there is no `pf.destroy()`.
- DSL scenes must be destroyed before the asset libraries they depend on; library handles provide an asset snapshot at scene compilation time, but do not destroy them early while any scene still uses them.
- `pf.surface / sprite / anim / stack / clip` use their corresponding `destroy(handle)`; other handle-based SDKs use their respective `destroy` / `destroyAtlas`.
- Do not continue reading memory views after destroying their handles.

## 6. Clarity and 1× / 2× Frames

**Clarity** controls gallery layout and the gallery rendering-target mode; **`scale`** is the single-frame rendering parameter for `frameAt`. They are independent: `setClarity(1)` does not turn all direct frame reads into HD.

| Mode | Gallery canvas | Grid / items per page | Actual frame size for HD-capable effects |
|---|---|---|---|
| `setClarity(0)` reference 1× | 960×540 | 5×3 / 15 | 160×120 |
| `setClarity(1)` enlarged 2× | 960×840 | 3×3 / 9 | 320×240; fallback effects remain 160×120 |

- `setClarity()` returns the gallery height and switches only gallery layout and gallery rendering targets; use `pf.vfx.frameAt({ scale: 1 | 2 })` for direct frame reads.
- `pf.vfx.frame()` is always canonical 1×; `frameAt()` accepts only `scale` 1 or 2 and returns the **actual** dimensions.
- Of the current 244 effects, 230 support native 2× HD. The 14 fallback effects are `Cartoon POW`, `Impact frame`, and 12 critters (Bat, Bird, Butterfly, Eyeball, Fish school, Flying skull, Frog, Ghost, Jellyfish, Slime, Snake, and Wisp).
- The 2× gallery upscales fallback effects to card size, but `frameAt({ scale: 2 })` still returns 160×120 for them. Check the return value instead of assuming every 2× frame is 320×240.
- `renderGallery` ignores ids beyond the current page capacity: at most 15 at reference 1× and 9 at enlarged 2×.

## 7. Validation and VFX Golden Lifecycle

### 7.1 Current Snapshot: Acceptance Without Promoting Goldens

The following commands perform read-only validation of the bundled artifacts against the frozen snapshot and do not write goldens or manifests:

```bash
# DSL: recursively load library dependencies and render each scene at 0/1000/2000ms.
node engine/scripts/preflight.mjs --all --times=3

# Engine, handle SDK, Indexed Art, and basic goldens.
node engine/scripts/smoke.mjs
node engine/scripts/art-acceptance.mjs --tick=0

# Creature: loops, actions, contact freeze, states, and pure-function effects.
node engine/scripts/creature-acceptance.mjs
node engine/scripts/creature-action-acceptance.mjs
node engine/scripts/creature-effect-acceptance.mjs

# VFX: 244 effects, 21 categories, 732 events, loop seams, empty end frames, and deterministic seeks.
node engine/scripts/vfx-acceptance.mjs

# Raw ABI and browser inspector redraw contract.
node engine/scripts/check-raw-abi.mjs
node engine/scripts/vfx-ui-contract.mjs
# The Respawn static guard currently passes; the runtime fixture fails. See §8; it is not counted as passed.
node engine/scripts/vfx-respawn-contract.mjs --static
# node engine/scripts/vfx-respawn-contract.mjs

# Main regression and raw invariant: use the in-repository canonical manifests.
node engine/scripts/vfx-regression.mjs --check engine/scripts/vfx-golden.json --manifest engine/scripts/vfx-change-manifest.json
node engine/scripts/vfx-raw-invariant.mjs --check engine/scripts/vfx-raw-golden.json --manifest engine/scripts/vfx-raw-manifest.json
```

To export PNGs, place the output directory under `/tmp`, for example `node engine/scripts/vfx-acceptance.mjs --png=/tmp/pf-vfx-contact --zoom=2`. `--png` writes files; without it, the command only validates.

### 7.2 What the Five Operations Do

| Operation | Purpose |
|---|---|
| `--write-candidate <path> [--baseline <path>]` | Captures the current WASM's 244 effects / 2054 frames and writes only a temporary candidate. |
| `--diff <baseline> <candidate> --out <manifest>` | Compares two captures and writes a change manifest containing its own SHA-256. It also generates an initialization manifest when the baseline does not exist; this guide consistently uses `--init` to make first-time initialization explicit. |
| `--init <candidate> --out <manifest>` | Generates a controlled initialization manifest for a **non-existent** target; requires the candidate to include pre-change provenance. |
| `--promote <candidate> <baseline> --manifest <manifest>` | Revalidates candidate, baseline, policy, manifest, companion, current WASM SHA, and the complete per-frame diff, then promotes atomically. Initialization uses no-replace, and an existing target fails. |
| `--check <baseline> --manifest <manifest>` | Read-only recapture and comparison; requires the baseline to be the promoted candidate recorded in the manifest, with no unapproved changes. |

Main regression uses `pixel-foundry.vfx-regression.v2`, and raw uses `pixel-foundry.vfx-raw-invariant.v2`. **Do not use the main regression golden as a raw candidate's `--baseline`.**

The manifest records SHAs for baseline/candidate/policy/companion, the WASM SHA, per-frame before/after data, and `performanceBaselineSha256`. After either golden is promoted, the other manifest's companion SHA may be stale and must be refreshed.

### 7.3 First Raw Baseline

Prerequisites: `engine/scripts/vfx-golden.json` exists, `engine/scripts/vfx-raw-golden.json` does not yet exist, and the pre-change oracle/WASM has been preserved.

The first raw candidate **omits `--baseline`**: raw mode automatically reads the companion main golden for provenance, while the candidate itself remains in the raw schema. Explicitly passing `--baseline engine/scripts/vfx-golden.json` fails because the schemas do not match.

```bash
work=$(mktemp -d /tmp/pf-raw-init.XXXXXX)

# 1) First raw candidate: omit --baseline so the companion main golden provides provenance.
node engine/scripts/vfx-raw-invariant.mjs --write-candidate "$work/raw-candidate.json"
node engine/scripts/vfx-raw-invariant.mjs --init "$work/raw-candidate.json" --out "$work/raw-init-manifest.json"
# The init target must not exist; promote creates it atomically with no-replace.
node engine/scripts/vfx-raw-invariant.mjs --promote "$work/raw-candidate.json" engine/scripts/vfx-raw-golden.json --manifest "$work/raw-init-manifest.json"

# 2) The raw golden now exists; generate a manifest for the same-version main golden whose companion points to the new raw golden.
node engine/scripts/vfx-regression.mjs --write-candidate "$work/main-candidate.json" --baseline engine/scripts/vfx-golden.json
node engine/scripts/vfx-regression.mjs --diff engine/scripts/vfx-golden.json "$work/main-candidate.json" --out "$work/main-manifest.json"
# Review $work/main-manifest.json before running:
node engine/scripts/vfx-regression.mjs --promote "$work/main-candidate.json" engine/scripts/vfx-golden.json --manifest "$work/main-manifest.json"

# 3) Refresh the raw manifest's companion SHA and update the canonical raw manifest.
node engine/scripts/vfx-raw-invariant.mjs --diff engine/scripts/vfx-raw-golden.json engine/scripts/vfx-raw-golden.json --out "$work/raw-manifest.json"
node engine/scripts/vfx-raw-invariant.mjs --promote engine/scripts/vfx-raw-golden.json engine/scripts/vfx-raw-golden.json --manifest "$work/raw-manifest.json"

# 4) Perform the final read-only checks with the actual reviewed temporary manifests.
node engine/scripts/vfx-regression.mjs --check engine/scripts/vfx-golden.json --manifest "$work/main-manifest.json"
node engine/scripts/vfx-raw-invariant.mjs --check engine/scripts/vfx-raw-golden.json --manifest "$work/raw-manifest.json"
```

Both checks should print `VFX CONTRACT OK: 244 effects, 2054 frames, policy vfx-raw-frame-v2@2, ...`. The first raw init does not itself refresh the main regression manifest, so do not use the old main manifest for a check immediately after step 1.

If the main golden is also absent, a maintainer must first establish a controlled oracle; do not fabricate provenance manually or bypass the initialization contract.

### 7.4 Changes with an Existing Raw / Regression Baseline

The following sequence ensures the companion SHAs ultimately match: promote the main golden first, then the raw golden, and finally refresh the main manifest. Place all candidates and manifests in a new `/tmp` directory.

```bash
work=$(mktemp -d /tmp/pf-vfx-review.XXXXXX)

# 1) Capture candidates for each schema.
node engine/scripts/vfx-regression.mjs --write-candidate "$work/main-candidate.json" --baseline engine/scripts/vfx-golden.json
node engine/scripts/vfx-raw-invariant.mjs --write-candidate "$work/raw-candidate.json" --baseline engine/scripts/vfx-raw-golden.json

# 2) Promote the main golden after reviewing the per-frame main regression diff.
node engine/scripts/vfx-regression.mjs --diff engine/scripts/vfx-golden.json "$work/main-candidate.json" --out "$work/main-manifest.json"
# Review $work/main-manifest.json before running:
node engine/scripts/vfx-regression.mjs --promote "$work/main-candidate.json" engine/scripts/vfx-golden.json --manifest "$work/main-manifest.json"

# 3) The main golden is updated; generate the raw manifest so its companion points to the new main golden.
node engine/scripts/vfx-raw-invariant.mjs --diff engine/scripts/vfx-raw-golden.json "$work/raw-candidate.json" --out "$work/raw-manifest.json"
# Review $work/raw-manifest.json before running:
node engine/scripts/vfx-raw-invariant.mjs --promote "$work/raw-candidate.json" engine/scripts/vfx-raw-golden.json --manifest "$work/raw-manifest.json"

# 4) The raw golden is updated; refresh the main manifest's companion SHA.
#    This step has a zero pixel diff but reseals the companion/performance references.
node engine/scripts/vfx-regression.mjs --diff engine/scripts/vfx-golden.json "$work/main-candidate.json" --out "$work/main-final-manifest.json"
node engine/scripts/vfx-regression.mjs --promote "$work/main-candidate.json" engine/scripts/vfx-golden.json --manifest "$work/main-final-manifest.json"

# 5) Perform the final read-only checks with the actual reviewed temporary manifests.
node engine/scripts/vfx-regression.mjs --check engine/scripts/vfx-golden.json --manifest "$work/main-final-manifest.json"
node engine/scripts/vfx-raw-invariant.mjs --check engine/scripts/vfx-raw-golden.json --manifest "$work/raw-manifest.json"
```

Notes:

- Main-mode `--promote` **does not** update `engine/scripts/vfx-change-manifest.json`. Do not use that canonical path for the final check unless you have actually updated and reviewed it.
- Raw-mode `--promote` additionally refreshes `engine/scripts/vfx-raw-manifest.json`, but the final checks above still use the temporary reviewed manifests for clearer paths.
- Current path protection covers both goldens and the main canonical manifest; `engine/scripts/vfx-raw-manifest.json` is not yet in the protected set. Do not use it as an output path for candidate, diff, or init.
- If WASM is rebuilt after candidate generation, `--promote` rejects the old candidate. Rerun `--write-candidate` and `--diff`; do not edit SHAs manually.

### 7.5 Rebuild, Full Gate, and Performance Boundaries

`engine/pkg/pixel_foundry.wasm` and `_build` are written serially by a single build owner; `build.sh` uses a `flock` mutex at `_build/pixel-foundry-build.lock` and atomically updates the SHA sidecar. Do not build in parallel or overwrite the same artifact. If the WASM SHA changes after a rebuild, first complete candidate review and golden promotion according to 7.3 or 7.4, then run the read-only `--check`.

```bash
moon -C engine check --target wasm
moon -C engine test --target wasm
./build.sh
# Generate the raw-abi marker section only for intentional ABI changes; do not run --write during routine verification.
# node engine/scripts/check-raw-abi.mjs --write
node engine/scripts/check-raw-abi.mjs

# Then run all commands from 7.1, plus the JS-only Holy loader and approved performance gate.
engine/scripts/vfx-js-gate.sh
node engine/scripts/vfx-gallery-bench.mjs --baseline /tmp/pf-pre-ws3.wasm --candidate engine/pkg/pixel_foundry.wasm --golden engine/scripts/vfx-golden.json --rounds 5 --frames 20 --warmup 3 --budget-ratio 1.10 --p95-budget-ratio 1.25 --max-memory-growth 0 --out /tmp/pf-gallery-bench.json

# Auxiliary report comparison; does not replace the approved gate above. The baseline must be a previously saved measurement file.
node engine/scripts/vfx-holy-bench.mjs --frames=30 --warmup=5 --golden=engine/scripts/vfx-golden.json --baseline=/tmp/pf-holy-before.json --compare=1.10 --max-memory-growth=0 --out=/tmp/pf-holy-after.json
```

The gallery bench directly calls non-cached `pf.vfx.renderGallery` / `pf.vfx.renderLab` and **does not pass through** the gallery-signature early return in `demo/vfx-app.js` or the raw `pf_vfx_render_lab_cached` branch; it therefore proves pixel and performance gates for WASM gallery/card/lab/selected-seed workloads, but cannot by itself prove that the browser lazy-display / cached-inspector path has no performance regression. Browser smoke verifies behavior and pixel consistency for those paths, while `vfx-ui-contract.mjs` performs only a source-level exact-time check; neither is a performance gate for that browser path.

For general rendering benchmarks, use `node engine/scripts/bench.mjs --frames=500`; it reports ms/frame and fps and does not replace the VFX approval gate.

## 8. Known Limitations

| Topic | Limitation / boundary |
|---|---|
| npm publication | Includes only `index.js`, `pixel_foundry.wasm`, `index.d.ts`, `README.md`, `README.en.md`, `LICENSE`, and `package.json`; `demo/`, `docs/`, `engine/scripts/`, and `build.sh` are not included. Source-repository links in the package README are unavailable in an installed package. |
| Browser loading | HTTP is required; `file://` and preview containers that block resources are unsupported. |
| DSL | 65,536 bytes per source file; at most 32 scene handles and 32 library handles; expression depth 128; resolution 1..2048; declarative statements only, with no user functions, conditionals, or loops. |
| Profile token | Valid values are `legacy`, `indexed`, `indexed_dither`, and `rgb565`; `indexed16` / `indexed32` are scene names or color-budget descriptions, not profiles. |
| 2× frames | 14 effects retain a 160×120 fallback; always use the dimensions returned by `frameAt`. |
| Scratch | Getters return borrowed views; copy data to preserve it across frames. A same-sized `fieldDisplay` store updates in place. |
| Performance gate | The gallery bench does not cover browser gallery-signature reuse or the raw cached inspector; the UI contract is a source-level check, not a performance gate. |
| Respawn runtime contract | During the 2026-12-23 documentation review, `node engine/scripts/vfx-respawn-contract.mjs --static` passed, but the runtime fixture without `--static` failed: none of the six 1100ms reviewed columns met the single raw display/coverage composite, and the 1200ms column count was 0 (at least 6 expected). Do not count the Respawn runtime contract as passed until fixed. |
| Browser diagnostics | The recording environment did not provide console/log/exception readback; a normal visible error flag does not mean “no console errors.” |
| Raw manifest path | `engine/scripts/vfx-raw-manifest.json` is not covered by canonical path protection, and raw promote updates it automatically; do not use it as temporary output. |
| Main manifest path | Main promote does not automatically update `engine/scripts/vfx-change-manifest.json`; the final check must use the manifest actually used for promotion. |

## 9. Troubleshooting

### Blank Page or Endless Loading

1. Confirm that you used `python3 -m http.server` and that the URL is `/demo/index.html`, not `file://`.
2. Confirm that the repository root is correct and that `engine/pkg/index.js`, `engine/pkg/pixel_foundry.wasm`, and the corresponding `demo/*.js` files exist.
3. Check the page status area or canvas error placeholder; for debugging, read `window.__pf_demo_error`, `window.__pf_vfx_error`, and `window.__pf_vfx_ready`.
4. Hard-refresh. The launcher already adds timestamps to scripts and WASM, but old HTML may still be cached.
5. If only other tabs are blank, switch to each tab first: panels are lazily initialized, so an inactive panel does not necessarily indicate a loading failure.

### Stale Cache or ABI Mismatch

- Ensure `engine/pkg/index.js` and `engine/pkg/pixel_foundry.wasm` come from the same build.
- `incompatible wasm: missing function export ...` usually means an old WASM is paired with a new facade; reload both, and if necessary have the single build owner run `./build.sh`.
- The npm installation has no `engine/scripts/` or `demo/`; if you cannot find verification scripts, return to the source repository to run them.

### DSL Loading Failures

- High-level `pf.dsl.load()` / `loadLibrary()` return `0` on failure and do not automatically throw syntax errors; read `pf.dsl.error()` immediately.
- Diagnostics use the format `line:col: message`, with line numbers starting at 1.
- Valid profile tokens are `legacy`, `indexed`, `indexed_dither`, and `rgb565`. `indexed16` / `indexed32` are not profiles.
- Common limits: 65,536 bytes per source file, at most 32 scene handles and 32 library handles, expression depth 128, and newline-separated statements within a block.
- The `import` name must exactly match `library <name>`; nested libraries must load dependency libraries first.
- For multi-scene files, select a 0-based scene with `sceneIndex`; when `sceneCount()` is 0, call `load()` once to obtain the raw diagnostics.

### Shared Views Suddenly Change or Become Empty

- Do not retain borrowed references to `pf.vfx.*`, `pf.creature.*`, or `pf.imageData()` between renders.
- To preserve an old frame, call `.slice()` before the next render; a same-sized `fieldDisplay()` store updates in place, so keeping only the reference is especially unsafe.
- To confirm whether a VFX store succeeded, compare `pf.vfx.generation()` before and after rendering; generation remains unchanged on failure.

### Unexpected 2× Dimensions

- First confirm that you called `frameAt({ scale: 2 })`, not `frame()`; the latter is fixed at 1×.
- Check the returned `size`. The 14 fallback effects remain 160×120 at 2×.
- `setClarity(1)` changes gallery layout; it does not turn all direct frame reads into HD.

### Raw Candidate Reports a Schema Mismatch

Example error:

```text
VFX RAW INVARIANT FAILED: capture schema/hash/policy contract differs from pixel-foundry.vfx-raw-invariant.v2
```

The usual cause is that the raw candidate received the main regression baseline. Omit `--baseline` for the first raw initialization; after a raw golden exists, pass `--baseline engine/scripts/vfx-raw-golden.json`.

### Companion SHA Mismatch

The error text may include:

```text
companion golden baseline SHA/WASM provenance differs from the change manifest
```

The usual cause is promoting one golden and then using the other manifest generated before that promotion. Regenerate the diff/manifest in the order described in 7.3 or 7.4, and perform one same-candidate / same-baseline no-op promotion for the promoted side to refresh the companion. Do not edit manifest SHAs manually.

### Final Check Says the Baseline Is Not the Manifest's Candidate

This usually means the manifest path is wrong or the baseline has not been promoted by that manifest. Use the actual temporary manifest produced by 7.3 or 7.4; do not default to `engine/scripts/vfx-change-manifest.json`.

### Promote Reports a WASM SHA Mismatch or Existing Target

- `current engine/pkg/pixel_foundry.wasm SHA differs from the reviewed candidate`: WASM was rebuilt after candidate generation; recapture and diff.
- `initialization target already exists`: init promotion is no-replace; when the target exists, use the normal diff/promote lifecycle instead.

## 10. Further Reading

- [Project README](../README.en.md): complete capabilities, repository structure, build, and integration gates.
- [npm package README](../engine/pkg/README.en.md): published package API, TypeScript types, and in-package usage.
- [`.pxs` DSL specification](DSL.md): syntax, profiles, asset libraries, limitations, and raw exports.
