# Pixel Foundry — Pixel Modeling / Scene / Animation Engine + `.pxs` DSL

[![CI](https://github.com/asdshuaishuai/pixel-foundry/actions/workflows/ci.yml/badge.svg)](https://github.com/asdshuaishuai/pixel-foundry/actions/workflows/ci.yml)
[![Demo](https://img.shields.io/badge/demo-live-brightgreen)](https://asdshuaishuai.github.io/pixel-foundry/demo/index.html)

[English](README.en.md) · [中文](README.md) · [Online Demo](https://asdshuaishuai.github.io/pixel-foundry/demo/index.html)

**A full-stack engine for pixel art**: written in [MoonBit](https://www.moonbitlang.com) and compiled into a **single self-contained WebAssembly artifact**. It covers pixel modeling, pixel scene construction, and pixel animation for classic **2D / 2.5D / 3D** scenes, and provides a dedicated **`.pxs` text DSL** to lower the barrier to creation. All normal rendering is performed pixel by pixel in a software framebuffer, with no GPU pipeline, no third-party libraries, and no JS frame drawing or DSL parsing (when loading fails, JS only draws an error placeholder).

![.pxs DSL showcase](screenshots/dsl.png)

## Repository Structure

Pixel Foundry uses a monorepo layout, with the engine and browser demo as two independent subprojects:

```text
pixel-foundry/
├── engine/          # MoonBit engine, WASM package, tests, acceptance, and examples
├── demo/            # Build-free browser demo subproject
├── docs/            # DSL, usage guide, and research documentation
├── screenshots/     # Visual acceptance screenshots
├── package.json     # Root project orchestration commands
├── build.sh         # Compatibility build entry point; delegates to engine/build.sh
├── LICENSE          # Apache License 2.0
└── .github/         # GitHub Actions CI
```

Common commands:

```bash
npm run build      # Build engine/pkg/pixel_foundry.wasm
npm test           # MoonBit WASM white-box tests
npm run demo       # Serve http://127.0.0.1:8898/demo/index.html
npm run verify     # Full build, tests, ABI, smoke, preflight, and VFX gates
```

## Quick Navigation

| I want to… | Entry point |
|---|---|
| Open the browser gallery | [Browser startup in five steps](#browser-startup-in-five-steps) |
| Install the npm package / inspect the API | [npm / package entry](#npm--package-entry), [package README](engine/pkg/README.en.md), [TypeScript declarations](engine/pkg/index.d.ts) |
| Write `.pxs` DSL | [`.pxs` DSL quick start](#pxs-dsl-quick-start), [full syntax](docs/DSL.en.md) |
| Use the Creature / VFX APIs | [Creature quick start](#creature-foundry-quick-start), [VFX quick start](#vfx-foundry-quick-start) |
| Run source verification | [Source repository verification](#source-repository-verification), [final metrics](#validation) |
| Diagnose startup / regression errors | [Common errors](#common-errors) |
| Find complete task-oriented instructions | [docs/USAGE.en.md](docs/USAGE.en.md) (primary task-oriented entry point) |

## Core Capabilities

- **Pixel modeling**: sprite-stacking skills (four-view visual hull → horizontal slices → layered rendering), layer sprite slicing, built-in slice shapes (sphere/torus/cylinder/box/cone), ASCII sprites, normals/emissive maps, `StackMaterial` (specular / rim / toon bands), and whole-stack outlines.
- **Pixel scene construction**: `space=2d` parallax/tiles/patterns/text; `space=2.5d` oblique camera + y-sorting + billboard sprites + sliced buildings; `space=3d` OrbitCamera turntable + world coordinates + projected soft shadows.
- **Pixel animation and time**: variable-length frame clips (loop/once/pingpong), sliced clips, `Timeline` tracks/frame-event callbacks/blending, deterministic `t/tick` expressions, fixed-step `PhysicsWorld`, closed-form particle emitter `particle`, and screen-space post-processing `effect` (vignette/scanlines/tint).
- **Mathematical graphics layer**: parametric/analytic curves (lines, parabolas, cardioids, rose curves), Bézier / clamped B-splines, Fourier contour reconstruction, Koch snowflakes / Mandelbrot, L-system fractal plants, value noise / fBm clouds, and quantized terrain.
- **Pixel quality and noise**: deterministic 4×4 coverage lines, 8-subscanline polygon AA, device-space-adaptive Béziers, and Perlin/Simplex/fBm/ridged noise.
- **Pixel HQ**: deterministic HQ2x/HQ3x/HQ4x pixel-art upscaling; integer YUV similarity + diagonal-edge subpixel corner cutting keeps 1px lines, horizontal/vertical edges, and isolated pixels sharp while smoothing diagonals and curves; `pf.hq.scale(surfaceHandle, 2|3|4)` can upscale any engine Surface.
- **FieldKit procedural assets**: D2M1N3 polynomial height fields, analytic gradients/terrain normals, ridged terrain, and marble/wood/stone pixel textures.
- **WarpGraph**: static domain-warp graphs, forward-mode AD, analytic Jacobians/normals, and marble/cloud/stone/swirl/terrain presets.
- **CurveCore**: double-precision polylines, L∞ point-segment distance, discrete/sampled Fréchet distance, arc-length resampling, miter offset, dashes, and deterministic simplification.
- **SDF Atlas**: closed-contour baking, fixed-point signed distance fields, bilinear sampling, shelf packing, and icon/font/outline/glow primitives.
- **SlicePBR**: slice-normal-driven metallic-roughness BRDF (GGX / Smith / Schlick Fresnel) with a dielectric coat lobe; the legacy quantized material path remains compatible.
- **Slice Transmittance**: light-side depth atlas, Beer-Lambert transmittance, front-to-back premultiplied alpha, and deterministic 4/8-direction visibility-sampled soft shadows (not a physical disk-BRDF integral).
- **Fourier Contour**: fixed radix-2 FFT, periodic arc-length resampling, low-pass filtering, contour morphing, and epicycles; the legacy DFT path remains for reference.
- **GrammarTurtle 3D**: Vec3 orientation frames, yaw/pitch/roll, branch stacks, branch-width falloff, tropism, leaves, and derivation-step growth.
- **Grid Laplacian**: right-triangle cotangent/grid weights, fixed Jacobi smoothing, curvature-aware outlines, and isolated/hole cleanup.
- **Projective Geometry**: homogeneous points, Plücker lines, plane join/meet, slice planes, and six-plane light/view frustums.
- **Fractal Flames**: fixed seed/sample counts, affine and nonlinear variations, log-density tone mapping, and low-resolution pixel previews.
- **IBL / SDF soft shadows**: deterministic environment glints and a low-resolution contact-shadow atlas, disabled by default to preserve existing golden images.
- **`.pxs` DSL**: palette / sprite / material / model / rig / clip / scene / backdrop / layer / entity / track / physics / particle / effect; supports **sharing assets across multiple scene source files**, **cross-file and nested asset libraries** (load-order flattening), named material reuse, and aggregated multi-error diagnostics.
- **Indexed Art Core**: OKLab perceptual quantization, 4/8bpp `IndexedSurface`, named ramps, Bayer/Floyd–Steinberg dithering, and off-palette linting; the DSL supports `legacy/indexed/indexed_dither/rgb565` profiles and includes 16/32/64-color purely encoded dune-ruin keyframes plus 12fps walking/scarf/sand-dust/bird animations.
- **Creature Foundry**: each creature is a sagittal-plane skeleton tree (tapered capsules / rounded boxes); harmonic keyframes drive FK, and orthographic yaw projection resolves each bone into an exact end-cap ellipse (`splayed(z)` spreads fins/feet along the bone toward the viewer; flattened bodies thin after turning and collapse into their own cross-section when facing the viewer), followed by a depth-buffered 2D SDF scan (Quilez round cone, polynomial smooth-min joints, view-dependent slit openings), 2.5D lighting, and bone-space material patterns, and finally pixel-art post-processing (5-step OKLab color bands, selective outlines, broken rim-light lines, and AA rings). Output includes RGBA and palette indices (`material * 5 + stop`), and `tones` is a strict per-material color-count limit. Built-in creatures include Traveler / Fox / Bird / Koi / Beetle / Sapling / Stream Serpent / Marsh Leaper / Veilmoth / Horn Guard, each with idle and action loops and a 360° turn around the outline center; animals retain near/far eyes, while plants use bone-space leaf veins and eyeless structures. The Traveler has a distinct head/face and muzzle, a hood opening, a two-shoulder cloak, a belt buckle, robe-hem trim, three-segment arms, and boots; the Fox has chest/waist/hips, a wedge-shaped head, muzzle, cheek fur, and jointed limbs; the Bird has a distinct head/neck, upper/lower beak, coverts/flight feathers, and a fan tail; the Koi has a broad head, tapered torso, gill cover, lips/barbels, dorsal-fin rays, and a caudal peduncle; the Beetle has a distinct pronotum/head, elytra with a central seam, three-segment legs, and clubbed antennae; the Sapling has a tapered trunk, alternating branches, veined leaves, three tendrils, and curling shoots; the Stream Serpent has an 11-segment traveling-wave spine, dorsal-fin rays, belly bands, and a forked tongue; the Marsh Leaper has a throat-sac gain, folded hind limbs, webbed toes, and a low dorsal crest; the Veilmoth has layered fore/hind wings, wing veins/eyespots, clubbed antennae, and a burst–glide rhythm; the Horn Guard has heavy armor on chest/back, horns/tusks, three-segment arms, a wide stance, and an armored tail. Each of the ten creatures also has a fixed-tick close-up action independent of its looping clip (Strike / Pounce / Dive / Dash / Charge / Seed Shot / Serpent Strike / Croak / Wing Slash / Ground Slam), including anticipation, contact, hit freeze, recovery, and shake; the straw target uses a separate field pool for spring motion, flashes, flutter, and flying straw. Dust, sparks, debris, and splashes use body anchors and a separate emission light buffer; burning/frozen/poisoned/electrified states attach to current body pixels. Six independent 30fps pure-function effects (HIT SPARK / SWORD SLASH / SHIELD BLOCK / FROST NOVA / LIGHTNING STRIKE / FIRE PILLAR) are organized around named events for charging, contact, heavy impact, and dissipation, with color indices separated from the emission light buffer; arbitrary seeks depend only on `(effect, tick, seed)`. Eyes are 2×2 dark beads conformed to the head surface plus a single-pixel highlight, and blinking preserves a line of eyelid; all creatures retain at least a 1px frame margin during 16-direction turns.
- **VFX Foundry**: the dedicated section compiles 244 reference-project effect entries, 21 categories, and 732 normative events. Generic indexed frames, six 5-step palette-local ramps, independent emission, 160×120 / 30fps pure-time rendering, loop seams, and the one-shot end-frame contract are all implemented; the second fidelity pass removed generic category placeholders in favor of 53 dedicated source recipe files. The third clarity pass added a `display` composition buffer, 4×4 ordered Bayer, an unbiased VFX ramp, and an additive-light main view, and fixed the animation clocks for bats/birds/butterflies/eyeballs. The fourth silhouette audit fixed frog/ghost outline cascades that turned into black blocks, restored the bird's orange chest/belly, enlarged the frog body, tightened eyeballs, rearranged the fish school, enlarged jellyfish/ghost glows, and shrank/centered the Stream Serpent; emission was separated by category, with critters at 25–75% per object and non-creature effects at 120%. The fifth mesh pass added a separate `coverage` display buffer: indexed QA retains ordered Bayer while the main view uses continuous coverage; the sky now uses continuous interpolation on the display side, eliminating regular grid patterns after 2× scaling. Twelve critters use independent palettes, scene backgrounds/ground, original anatomy, and secondary motion, and the gallery shows critters by default. The 960×540 gallery displays 5×3 cards with native 1× frame scaling, and clarity can switch between 1× and 2×; inspector colour/emission remains 1×. Jellyfish, Slime, Stream Serpent, and Wisp return to native-coordinate drawing to avoid irregular grids from geometric pre-scaling. The seventh pass completed per-recipe palettes (nature, spirit fire, sci-fi, UI, transitions, melee, impact, projectiles, status, spawn, holy) and added true 320×240 2× HD rerender paths for weather/water/ice/lightning/arcane/holy/shadow; display translucent layers now use Porter-Duff source-over. The eighth pass restored pure black-and-white Impact frames, independent transition ink, and author palettes for all 12 critters, and extended 2× HD true-target rerendering to 230/244 effects: status/nature/spawn use reference-canvas negative space and source-pixel block filling; action/melee/hit/projectile and fire/explosion resample in source coordinates; sci-fi/UI/pickup/transition scale the canvas and fill at target resolution; only 12 critters, Impact frame, and Cartoon Pow retain native 1× fallback. The ninth pass added `pf.vfx.frameAt` (1×/2×), which reads native frames directly, and a `coverage` channel, and versioned the coverage policy to lock 244 effects / 2054 frames, including recipes such as Holy. The tenth pass added raw `fieldDisplay`, monotonic `generation`, palette/materials hashes, and a two-stage candidate/diff/manifest/promote workflow. Native capability showcase styles are unaffected by VFX clarity switching. The eleventh pass added `pf_vfx_render_lab_cached` and gallery field-signature reuse: the gallery decides whether to redraw from clarity / selected / seed / ids / cycle-tick / ended, and the selected cell is drawn last; the WASM single-entry field cache invalidates on generation / effect / seed / cycle tick / ended, while inspector cards always redraw at exact `timeMs` rather than skipping on tick alone.
- **Single WASM artifact**: `./build.sh` produces only one compiled artifact, `engine/pkg/pixel_foundry.wasm` (zero imports, exporting memory + rendering/DSL functions), plus its `engine/pkg/pixel_foundry.wasm.sha256` record; it does not produce separate JS scripts or asset bundles.

## Deliverables

| Path | Contents |
|---|---|
| `engine/*.mbt` | **MoonBit engine library + `.pxs` compiler/runtime + native capability examples**: pixel core, slicing/four-view/shape modeling, Stage/cameras/materials, timeline/physics, DSL AST/lexer/parser/compiler/runtime, and WASM exports; `*_wbtest.mbt` contains white-box unit tests |
| `engine/pkg/pixel_foundry.wasm` | **The only final compiled artifact** (self-contained, zero imports); `engine/pkg/index.js` + `engine/pkg/index.d.ts` are optional, extremely thin JS wrappers (no DSL parsing/drawing) |
| `docs/DSL.en.md` | Complete `.pxs` DSL specification: syntax, background operations, three spaces, expressions, error limits, and WASM exports |
| `docs/USAGE.en.md` | Complete usage guide: browser, npm, DSL / Creature / VFX entry points, verification workflow, and common errors |
| `docs/RESEARCH-DIRECTIONS.md` | Mappings to arXiv graphics/mathematics papers, theoretical synthesis, project directions, and implementation priorities |
| `demo/index.html` + `demo/unified-app.js` + `demo/demo.css` | Unified gallery: six tabs for Labs / `.pxs` DSL / native 3D / Indexed Art / Creature Foundry / VFX Foundry, sharing one WASM instance and one render loop; 64 canvases in total, with hidden tabs pausing rendering |
| `demo/scenes/**/*.pxs` | 16 scene source files + 2 asset libraries, totaling 21 scenes; includes cross-file/nested libraries, native scene migrations, and indexed profile examples |
| `demo/dsl.html` | `.pxs` DSL compatibility entry point; redirects to `index.html#dsl` (15 scene source files + 2 asset libraries, totaling 17 scene canvases) |
| `demo/showcase.html` | Native 3D compatibility entry point; redirects to `index.html#showcase` (8 autoplay scenes compiled into WASM) |
| `docs/`, `DESIGN.en.md` | Engine design and DSL specification |
| `engine/scripts/smoke.mjs`, `engine/scripts/preflight.mjs`, `engine/scripts/bench.mjs`, `engine/scripts/art-acceptance.mjs`, `engine/scripts/creature-acceptance.mjs`, `engine/scripts/creature-action-acceptance.mjs`, `engine/scripts/creature-effect-acceptance.mjs`, `engine/scripts/vfx-acceptance.mjs`, `build.sh` | Node smoke/pixel golden hashes, recursive `.pxs` preflight, rendering benchmarks, Indexed Art and Creature Foundry acceptance (the latter can export gallery cards with `--png=directory`), and MoonBit WASM release build |
| `engine/scripts/vfx-regression.mjs`, `engine/scripts/vfx-raw-invariant.mjs`, `engine/scripts/vfx-contract.mjs`, `engine/scripts/vfx-coverage-policy.json`, `engine/scripts/vfx-golden.json`, `engine/scripts/vfx-raw-golden.json` | Frozen goldens for 244 VFX effects across 2054 frames at 1×/2×; validates index/RGBA/light/display/raw fieldDisplay/coverage/palette/materials/generation, coverage statistics, debug data, metadata, and the versioned coverage policy. Both regression entry points share the candidate/diff/manifest/promote/check CLI; authorization and sampling are separate, with per-frame diffs reviewed by `(effect, scale, canonicalTick, seed, channels)` |
| `engine/scripts/vfx-holy-bench.mjs`, `engine/scripts/vfx-gallery-bench.mjs` | Holy pillar native-frame/card/gallery benchmarks, plus same-process interleaved AB/BA runs, 5 rounds, nearest-rank median/p95, memory high-water marks, and gallery/card/lab/selected-seed pixel-sequence gates |
| `engine/scripts/vfx-file-guard.mjs` | Saves/verifies source-file SHA snapshots; excludes `_build/.git/node_modules`, WASM/SHA sidecars, `.mbti`, and all golden/manifest files from the three orchestrators |
| `engine/scripts/vfx-ui-contract.mjs`, `engine/scripts/vfx-respawn-contract.mjs`, `engine/scripts/vfx-js-gate.sh` | UI exact-time reuse gate, independent Respawn target-space/raw-composite/tail contract, and JS-only Holy loader test gate |
| `engine/scripts/check-raw-abi.mjs` | Read-only validation of source exports, `.mbti`, documentation/JS names, and WASM exports; `--write` is only for intentionally generating the raw-abi marker section of `engine/pkg/index.d.ts` after an intentional ABI change |

## Running

The following commands assume the repository root by default. The repository already includes `engine/pkg/pixel_foundry.wasm`, so browser and Node acceptance do not require a prior build; rebuild only after changing MoonBit source or the ABI. The primary task-oriented guide is [`docs/USAGE.en.md`](docs/USAGE.en.md); this README keeps a capability overview and a summary of common commands.

### Browser Startup in Five Steps

1. Start a static HTTP server from the repository root:

   ```bash
   npm run demo
   ```

2. Open the unified gallery: <http://127.0.0.1:8898/demo/index.html>. Do not double-click the HTML to use it via `file://`; WASM and scene files must be loaded over HTTP.
3. Wait for WASM and the current tab to finish initializing, then select a tab. These entry points are available directly:

   | Tab | What to see |
   |---|---|
   | `#labs` | Native surfaces, mathematical graphics, and Labs such as FieldKit / Warp / Curve / SDF / PBR / HQ |
   | `#dsl` | 15 scene source files / 17 canvases; `indexed_profile.pxs` is covered by preflight and smoke |
   | `#showcase` | 8 native 3D autoplay scenes compiled into WASM |
   | `#art` | Indexed Art 16 / 32 / 64-color keyframes and animations |
   | `#creatures` | 10 creatures, actions, body states, and 6 pure-function effects |
   | `#vfx` | 244-effect VFX gallery and inspector |

   The compatibility entry points `demo/dsl.html` and `demo/showcase.html` redirect to `#dsl` and `#showcase`, respectively. The single page shares one WASM instance and one render loop, and hidden tabs pause rendering.

4. Follow the quick path for your task: in DSL, select a scene source file and view its canvas; in Creature, select a creature / clip and adjust yaw, action, or state; in VFX, click a gallery card to synchronize the inspector. JS / npm examples for each path appear under [Usage Entry Points](#usage-entry-points).
5. VFX control semantics:
   - Clicking a gallery card selects the effect and resets its time to 0; the inspector shows the name, category, duration, fps, loop / one-shot status, and event timings.
   - Search matches both **name and category**; if the selected item remains in the filtered results, pagination moves to its page, and only when it is filtered out does pagination return to page 1 and select the first result.
   - Reference 1× uses 5×3 cards, 15 per page; enlarged 2× uses 3×3 cards, 9 per page. Switching clarity recalculates pagination for the new page capacity; `setClarity` affects only the gallery, while direct frame reads remain controlled by `frameAt({ scale })`.
   - Seed takes effect on the input's `change` event (commit / blur) and is clamped to `0..9999`; it does not redraw on every keystroke.
   - Pause freezes time; clicking “Restart” while paused only resets time to zero and **does not resume playback**; click “Play” again.
   - One-shot effects replay after remaining on the empty end frame for 450ms; looping effects wrap exactly at `duration`.

   Here, **lazy display** means a panel is initialized only when its tab is first activated, not viewport-level image lazy loading. The gallery additionally skips unchanged gallery redraws based on the clarity / selected / seed / ids / cycle-tick / ended signature; the inspector still redraws at exact `timeMs`. If an old page remains visible after rebuilding WASM, hard-refresh with Cmd/Ctrl+Shift+R.

### npm / Package Entry

```bash
npm install pixel-foundry-wasm
```

```js
import { loadPixelFoundry } from 'pixel-foundry-wasm';

const pf = await loadPixelFoundry();
```

- Package entry and API documentation: [`engine/pkg/README.en.md`](engine/pkg/README.en.md); TypeScript types: [`engine/pkg/index.d.ts`](engine/pkg/index.d.ts); complete usage guide: [`docs/USAGE.en.md`](docs/USAGE.en.md).
- `package.json` publishes `index.js`, `pixel_foundry.wasm`, `README.md`, `README.en.md`, `index.d.ts`, and `LICENSE` (plus `package.json`, which npm includes automatically), and exports both the package root and `./pixel_foundry.wasm`. It **does not include** `demo/`, `docs/`, `engine/scripts/`, or `build.sh`; therefore `./build.sh` and `node engine/scripts/...` examples in `engine/pkg/README.en.md` apply only to the source repository and cannot be run directly from your installed package directory.
- In browsers, WASM is loaded by default from the same directory as `engine/pkg/index.js`; for custom deployments, pass an explicit URL string or `URL`, for example `loadPixelFoundry(new URL('./pixel_foundry.wasm', import.meta.url))`. Node also supports local paths, `file:` URLs, `ArrayBuffer`, and `ArrayBufferView`; browsers still require HTTP and cannot use `file://`. See [`docs/USAGE.en.md §4.1`](docs/USAGE.en.md#41-import-modes-and-default-wasm-path) for full details on import modes, default paths, and byte inputs.
- For `.pxs` examples, use the source repository's [`demo/scenes/`](demo/scenes/) and [`docs/DSL.en.md`](docs/DSL.en.md); npm consumers must provide their own `.pxs` text or scene files.

### Source Repository Verification

#### Current Snapshot: Acceptance Without Promoting Goldens

These commands do not write goldens or manifests and are suitable for first confirming that the bundled artifacts match the frozen snapshot; see [`docs/USAGE.en.md §7`](docs/USAGE.en.md#7-validation-and-vfx-golden-lifecycle) for their purpose, PNG export, and full gate boundaries:

```bash
node engine/scripts/check-raw-abi.mjs
node engine/scripts/smoke.mjs
node engine/scripts/preflight.mjs --all --times=3
node engine/scripts/art-acceptance.mjs --tick=0
node engine/scripts/creature-acceptance.mjs
node engine/scripts/creature-action-acceptance.mjs
node engine/scripts/creature-effect-acceptance.mjs
node engine/scripts/vfx-acceptance.mjs
node engine/scripts/vfx-regression.mjs --check engine/scripts/vfx-golden.json --manifest engine/scripts/vfx-change-manifest.json
node engine/scripts/vfx-raw-invariant.mjs --check engine/scripts/vfx-raw-golden.json --manifest engine/scripts/vfx-raw-manifest.json
node engine/scripts/vfx-ui-contract.mjs
# The Respawn static guard currently passes; the runtime fixture fails. See docs/USAGE.en.md §8.
node engine/scripts/vfx-respawn-contract.mjs --static
# node engine/scripts/vfx-respawn-contract.mjs
```

#### Other Benchmarks and Source Protection

```bash
# General rendering benchmark (reports ms/frame and fps)
node engine/scripts/bench.mjs --frames=500
node engine/scripts/bench.mjs --suite=art --frames=300 --rounds=5 --json
node engine/scripts/bench.mjs --suite=creature --frames=300 --rounds=5 --json

# Save a source snapshot before changes and verify it afterward; --allow adjusts for actually authorized files
node engine/scripts/vfx-file-guard.mjs --snapshot /tmp/pf-source-snapshot.json
node engine/scripts/vfx-file-guard.mjs --check /tmp/pf-source-snapshot.json --allow engine/scripts/vfx-regression.mjs,engine/scripts/vfx-contract.mjs
```

#### Rebuild and Full Integration Gate

`engine/pkg/pixel_foundry.wasm` and `_build` are written serially by a single build owner; `build.sh` uses a `flock` mutex at `_build/pixel-foundry-build.lock` and atomically updates the SHA sidecar. Do not build in parallel or overwrite the same artifact. If the WASM SHA changes after a rebuild, first complete candidate review and golden promotion as described below, then run the read-only `--check`.

```bash
moon -C engine check --target wasm
moon -C engine test --target wasm
./build.sh
# Generate the raw-abi marker section only for intentional ABI changes; do not run --write during routine verification
# node engine/scripts/check-raw-abi.mjs --write
node engine/scripts/check-raw-abi.mjs

# Then run every command from “Current Snapshot: Acceptance Without Promoting Goldens,” plus the JS-only Holy loader and performance gate
engine/scripts/vfx-js-gate.sh
node engine/scripts/vfx-gallery-bench.mjs --baseline /tmp/pf-pre-ws3.wasm --candidate engine/pkg/pixel_foundry.wasm --golden engine/scripts/vfx-golden.json --rounds 5 --frames 20 --warmup 3 --budget-ratio 1.10 --p95-budget-ratio 1.25 --max-memory-growth 0 --out /tmp/pf-gallery-bench.json

# Auxiliary report comparison; does not replace the approved gate above. The baseline must be a previously saved measurement file
node engine/scripts/vfx-holy-bench.mjs --frames=30 --warmup=5 --golden=engine/scripts/vfx-golden.json --baseline=/tmp/pf-holy-before.json --compare=1.10 --max-memory-growth=0 --out=/tmp/pf-holy-after.json
```

The gallery bench directly calls the non-cached `pf.vfx.renderGallery` / `pf.vfx.renderLab`, **without passing through** the gallery-signature early return in `demo/vfx-app.js` or the raw `pf_vfx_render_lab_cached` branch; it therefore proves pixel and performance gates for the WASM gallery/card/lab/selected-seed workloads, but cannot by itself prove that the browser lazy-display / cached-inspector path has no performance regression. Browser smoke verifies behavior and pixel consistency for those paths, while `vfx-ui-contract.mjs` performs only a source-level exact-time check; neither is a performance gate for that browser path.

#### VFX Golden Lifecycle (Intentional Changes Only)

For the complete, reproducible command sequence, see [`docs/USAGE.en.md §7.3`](docs/USAGE.en.md#73-first-raw-baseline) (first raw baseline) and [`docs/USAGE.en.md §7.4`](docs/USAGE.en.md#74-changes-with-an-existing-raw--regression-baseline) (changes with existing goldens). This README keeps only the invariant contract to avoid maintaining two sets of commands.

| Operation | Purpose |
|---|---|
| `--write-candidate <path> [--baseline <path>]` | Captures the current WASM's 244 effects / 2054 frames and writes only a temporary candidate. |
| `--diff <baseline> <candidate> --out <manifest>` | Compares two captures and writes a change manifest containing its own SHA-256. |
| `--init <candidate> --out <manifest>` | Generates a controlled initialization manifest for a **non-existent** target; requires the candidate to include pre-change provenance. |
| `--promote <candidate> <baseline> --manifest <manifest>` | Revalidates candidate, baseline, policy, manifest, companion, current WASM SHA, and the complete per-frame diff, then promotes atomically. Initialization uses no-replace. |
| `--check <baseline> --manifest <manifest>` | Read-only recapture and comparison; requires the baseline to be the promoted candidate recorded in the manifest, with no unapproved changes. |

- Main regression uses `pixel-foundry.vfx-regression.v2`, and raw uses `pixel-foundry.vfx-raw-invariant.v2`. **The first raw baseline's `--write-candidate` must omit `--baseline`**, allowing raw mode to fall back to the companion main golden for provenance; passing `engine/scripts/vfx-golden.json` to a raw candidate fails because the schemas do not match.
- Once a raw golden exists, raw candidates must pass `--baseline engine/scripts/vfx-raw-golden.json` and must not pass the main regression golden.
- The first raw init creates only the raw golden and does not refresh the main regression manifest. Follow the full first-time sequence: “raw init → bind the new raw companion in the main manifest → refresh the raw manifest → check both.”
- For changes with both goldens present, follow “main candidate / promotion → raw candidate / promotion → refresh main manifest / no-op promotion → check both” to ensure the companion SHAs ultimately match.
- A manifest must record the SHAs of the main golden, companion raw / main golden baseline, and coverage policy; a missing companion fails immediately. After either side is promoted, regenerate and promote the other side's manifest with the same candidate / baseline to keep cross-SHAs fresh; do not edit SHA fields manually.
- The currently protected output paths are the two canonical goldens (`engine/scripts/vfx-golden.json`, `engine/scripts/vfx-raw-golden.json`) and the main canonical manifest (`engine/scripts/vfx-change-manifest.json`). **`engine/scripts/vfx-raw-manifest.json` is not in the protected list**; raw `--promote` updates it automatically. Temporary diffs should still go under `/tmp/...`; do not overwrite it as a temporary output.
- Main-mode `--promote` **does not** automatically update `engine/scripts/vfx-change-manifest.json`. After promotion using `/tmp/...`, the final main regression check must use that same temporary manifest; the in-repository canonical manifest can be used for read-only checks only when it matches the promoted baseline.
- v1 goldens can serve as migration baselines, but new fieldDisplay / palette / materials / generation data counts only as coverage metadata and must not be presented as pixel changes; any v2→v2 fieldDisplay / palette or other render-channel change counts as pixels. `timeMs` is only an alias; render-channel hashes for the same canonical tick must match, raw debug ticks across loop wraps are recorded separately as aliases, and authorization keys use `(effect, scale, canonicalTick, seed, channels)`. The policy's `extraFractionEffectIds` describes dense sampling only and grants no change permission.
- `generation` is not an independent `--generation` switch; it is captured by the raw API and regression CLI contracts. Any subsequent ABI change must be rebuilt by the same owner, first running `node engine/scripts/check-raw-abi.mjs --write` to generate the raw-abi marker section, then running the parameterless check; the marker section must not be maintained manually.

### Common Errors

| Symptom | Cause and resolution |
|---|---|
| Blank page, WASM fetch failure, or `file://` warning | Do not open the HTML directly; run `npm run demo` from the repository root and visit the HTTP URL. |
| WASM / scene 404 | The static server root must be the repository root; the `demo/` and `engine/pkg/` paths in URLs must correspond to real files. npm deployments must also provide `pixel_foundry.wasm`. |
| Old UI after rebuild | Hard-refresh with Cmd/Ctrl+Shift+R; scripts already use cache-busting, but old HTML may still be cached. |
| `unknown profile 'indexed16'` / `'indexed32'` | `indexed16` / `indexed32` are scene names, not profile tokens. Valid tokens are `legacy`, `indexed`, `indexed_dither`, and `rgb565`; the 16-color example uses `profile=indexed_dither`, and the 32-color example uses `profile=indexed`. |
| First raw candidate reports `capture schema/hash/policy contract differs from pixel-foundry.vfx-raw-invariant.v2` | Omit `--baseline` from the first raw init's `--write-candidate` so raw mode falls back to the companion main golden; do not pass `engine/scripts/vfx-golden.json`. Only pass `--baseline engine/scripts/vfx-raw-golden.json` after a raw golden exists. |
| `--init` / promote says the target already exists | Init is no-replace creation and is only for a previously non-existent baseline; existing goldens use `--write-candidate --baseline` → `--diff` → `--promote`. |
| Canonical main regression check reports `checked baseline is not the promoted candidate` after successful promotion | Main promotion does not write `engine/scripts/vfx-change-manifest.json`. Check with the actual `/tmp/vfx-change-manifest.json` used for promotion, or have a maintainer intentionally update and review the canonical manifest. |
| `current engine/pkg/pixel_foundry.wasm SHA differs from the reviewed candidate` / frozen baseline | The candidate must correspond to the current WASM; after rebuilding, recapture / diff / promote instead of reusing an old candidate or manifest. |
| Companion baseline / SHA mismatch | After either side is promoted, refresh and promote the other side's manifest with the same candidate / baseline; do not edit SHA fields manually. |
| Installed package has no `engine/scripts/` or `build.sh` | These are source-repository tools and are not included in the npm publication; package consumers should use `loadPixelFoundry` and the `pf.*` API as described in `engine/pkg/README.en.md`. |
| VFX still does not move after restart, or 2× items per page changed | Restart while paused does not resume playback; 2× pages hold 9 items and 1× pages hold 15, both as expected. |
| Gallery / Holy bench has no baseline or cannot compare | Save the pre-change WASM / measurement file first; a Holy report without a baseline is only an auxiliary measurement, not an approval gate. |

## Usage Entry Points

The fastest path is to open the corresponding tab in a browser; when embedding the engine in a program, use the npm package or the repository's `engine/pkg/index.js`. This section provides minimal paths for DSL, Creature, and VFX; see [`docs/USAGE.en.md`](docs/USAGE.en.md), [`docs/DSL.en.md`](docs/DSL.en.md), and [`engine/pkg/README.en.md`](engine/pkg/README.en.md) for full parameters and limitations.

### `.pxs` DSL Quick Start

Open `#dsl` in a browser to view scenes directly; after modifying `demo/scenes/*.pxs`, hard-refresh. A minimal scene looks like this:

```text
palette p {
  k #1a1c2c  y #ffcd75  w #f4f4f4  n #29346f  o #ef7d57
}

sprite orb palette=p {
  ".kkkk."
  "kyyyyk"
  "kywywk"
  "kyyyyk"
  ".kkkk."
}

clip bob {
  frames orb
  durations 1.0
  loop loop
}

scene demo 160x90 space=2d {
  backdrop gradient from=n to=o
  backdrop stars count=32 seed=3 y_max=36 color=w
  entity orb clip=bob at=(x="60+10*sin(t*2)", y="30+4*sin(t*4)") scale=2 outline=true
}
```

See [`docs/DSL.en.md`](docs/DSL.en.md) for the full syntax. `demo/scenes/` contains 18 `.pxs` files in total: 16 scene source files (21 scenes) and 2 asset libraries; the DSL gallery shows 15 scene source files / 17 canvases, while the 4 scenes in `indexed_profile.pxs` are covered by preflight and smoke:
- `2d_garden.pxs` — 2D parallax meadow: layer parallax, stars/glow/ellipse/polygon, pattern tiles, ASCII clip, track frame events (`event_text`), the `clouds` background operation, and `particle` fireflies;
- `2.5d_harbor.pxs` — 2.5D oblique harbor: `slices` sprite-sliced houses (`emissive y` glowing windows), `cone` roofs, `carve` four-view crates, billboard character clips, a lighthouse, and y-sorting/shadows; `rain`/`water` background operations;
- `3d_studio.pxs` — 3D sliced studio: `sphere/torus/cylinder/box` shapes + `StackMaterial` sweeps + an OrbitCamera turntable + projected soft shadows;
- `3d_bouncer.pxs` — 3D `physics` blocks: eight sliced balls with different materials fall, collide, and bounce in a 60Hz fixed-step `PhysicsWorld`;
- `3d_rig.pxs` — 3D `rig` hierarchy: a multipart sliced robot + `particle` sparks + `effect` vignette/scanlines;
- `3d_orrery.pxs` — 3D orrery: model frame animation `clip sun_pulse` (track frame events PULSE/FLARE) + expression-driven 3D elliptical planet orbits + `torus` rings + particle light dust + `effect` vignette;
- `reuse_duo.pxs` — asset reuse: one `.pxs` shares palette/model/rig and declares two independent 3D scenes, warm and cool, with different cameras/lights/gradients/particles/post-processing;
- `3d_gallery.pxs` — 3D pixel light corridor: colonnades, platforms, floating spheres/rings/crystals, emission, an orbit camera, soft shadows, light dust, and vignette/scanlines;
- `assets/common.pxs` + `3d_library.pxs` — cross-file asset library: `library common` declares a shared palette/model, and `import common` drives two independent 3D scenes, warm and cool;
- `assets/leaf.pxs` + `3d_nested_library.pxs` — nested asset library: `leaf` imports `common`, and the scene imports only `leaf`;
- `3d_material_matrix.pxs` — migration of native `showcase_studio`: metal/dielectric roughness sweeps, entity-level material overrides, clear-coat rings, and projected shadows;
- `3d_solar.pxs` — migration of native `showcase_solar`: inclined orbits for eight planets, sun/moon/Saturn rings, and particle dust;
- `3d_atmosphere.pxs` — migration of native `showcase_atmosphere`: sea-of-clouds floating islands, trees, sunset glows, and waterfall particles;
- `3d_city.pxs` — migration of native `showcase_city`: a dusk harbor, sliced houses in a terraced mountain city, lighthouse beams, tour boats, floating islands, and waterfall/firefly/lantern particles;
- `3d_rotunda.pxs` — migration of native `showcase_gallery`: a dark colonnaded rotunda, glowing window mullions, perspective floor gaps, polished plinths, floating glass spheres, and three orbiting emissive lantern spheres;
- `indexed_profile.pxs` — four valid output profiles for the same composition: `legacy`, `indexed_dither` (16 colors), `indexed` (32 colors), and `rgb565`, used for palette membership, index budgets, and indexed DSL regression. `indexed16_profile` / `indexed32_profile` are scene names, not profile tokens.

### Using WASM from JS

The high-level `pf.dsl` API is recommended; it accepts string/byte inputs and automatically manages WASM buffers and pixel views. Repository examples import from `./engine/pkg/index.js`; npm consumers instead use `import { loadPixelFoundry } from 'pixel-foundry-wasm'`. See [`docs/USAGE.en.md`](docs/USAGE.en.md) for more copyable examples. A minimal example follows:

```js
import { loadPixelFoundry } from './engine/pkg/index.js';

const pf = await loadPixelFoundry();
const library = pf.dsl.loadLibrary(await (await fetch('./assets/common.pxs')).text());
const handle = pf.dsl.load(await (await fetch('./scene.pxs')).text(), {
  library,
  sceneIndex: 0,
});
if (!handle) throw new Error(pf.dsl.error());

pf.dsl.render(handle, performance.now());
const { width, height } = pf.dsl.size(handle);
ctx.putImageData(pf.dsl.imageData(handle), 0, 0);
pf.dsl.destroy(handle);
pf.dsl.destroyLibrary(library);
```

When you need complete control over the ABI, you can still use the WASM exports directly:

```js
import { loadPixelFoundry } from './engine/pkg/index.js';

const pf = await loadPixelFoundry(); // Loads pixel_foundry.wasm next to engine/pkg/index.js by default
const raw = pf.raw;
const src = new TextEncoder().encode(await (await fetch('./demo/scenes/2d_garden.pxs')).text());
if (src.length > raw.pf_dsl_buffer_cap()) throw new Error('scene.pxs exceeds the 64 KiB DSL buffer');
new Uint8Array(pf.memory.buffer, raw.pf_dsl_buffer(), src.length).set(src);

const handle = raw.pf_dsl_load(src.length, 0, 0);
if (!handle) {
  const ep = raw.pf_dsl_error_ptr(), el = raw.pf_dsl_error_len();
  throw new Error(new TextDecoder().decode(new Uint8Array(pf.memory.buffer, ep, el)));
}
try {
  raw.pf_dsl_render(handle, performance.now());
  const w = raw.pf_dsl_size(handle), h = raw.pf_dsl_height(handle);
  const rgba = new Uint8ClampedArray(pf.memory.buffer, raw.pf_dsl_pixels(handle), w * h * 4);
  ctx.putImageData(new ImageData(rgba, w, h), 0, 0); // rgba is a borrowed view; use rgba.slice() to preserve it across frames
} finally {
  raw.pf_dsl_destroy(handle);
}
```

#### Creature Foundry Quick Start

Open `#creatures` in a browser to view creatures, actions, and effects; for programmatic embedding, call `pf.creature` directly. It renders procedural creatures frame by frame; `yaw` is an angle, `phase` is the loop phase, and `scale` from 1..6 is the rerender multiplier:

```js
const { width, height } = pf.creature.frame({ creature: 3, clip: 1, phase: 0.25, yaw: 90, scale: 3, style: 7, tones: 5 });
const indices = pf.creature.indices();   // Uint8Array: material * 5 + stop, 255 = empty
const palette = pf.creature.palette();   // Uint32Array: 0xAABBGGRR; opaque pixels always equal palette[indices[i]]
ctx.putImageData(new ImageData(pf.creature.pixels(), width, height), 0, 0);

pf.creature.renderSheets({ creature: 0, clip: 1, style: 5, tones: 5 });                    // Action sheet + palette card
pf.creature.renderLab({ creature: 0, clip: 1, style: 5, tones: 5, yaw: 45, timeMs: 350 });  // Stage + pipeline card
ctx.putImageData(pf.imageData('creatureStage'), 0, 0);

// Independent 30fps pure-function effects: named events, indexed colors separated from emission
pf.creature.effectFrame({ effect: 4, timeMs: 2100, seed: 17 });          // LIGHTNING STRIKE / stroke
const effectPalette = pf.creature.effectPalette();                      // Six 5-step ramps
const effectLight = pf.creature.effectLight();                          // Independent 0..255 light buffer
pf.creature.renderEffectLab({ effect: 4, timeMs: 2100, seed: 17 });       // Color + emission + event timeline
ctx.putImageData(pf.imageData('creatureEffect'), 0, 0);
```

#### VFX Foundry Quick Start

Open `#vfx` in a browser and click a gallery card to synchronize the inspector; see [Browser Startup in Five Steps](#browser-startup-in-five-steps) for control and pagination semantics. For programmatic embedding, use `pf.vfx`:

```js
// Standalone VFX Foundry: 244 compiled-in effects; the gallery is drawn by WASM after category/name filtering
const fire = [];
for (let id = 0; id < pf.vfx.count(); id++) {
  if (pf.vfx.category(id) === 'fire') fire.push(id);
}
pf.vfx.renderGallery({ ids: fire.slice(0, 12), selected: fire[0], timeMs: 0, seed: 17 });
ctx.putImageData(pf.imageData('vfxGallery'), 0, 0);
pf.vfx.renderLab({ effect: fire[0], timeMs: 1500, seed: 17 });
ctx.putImageData(pf.imageData('vfxStage'), 0, 0);

// Read native frames directly, bypassing gallery/inspector cards; 2× rerenders only target-aware effects to 320×240
const frameSize = pf.vfx.frameAt({ effect: fire[0], timeMs: 1500, seed: 17, scale: 2 });
const coverage = pf.vfx.coverage(); // Uint8Array: per-pixel 0..255 display coverage
const rawFieldDisplay = pf.vfx.fieldDisplay(); // Uint32Array: raw field.display before composition
const generation = pf.vfx.generation(); // Monotonic generation after successful scratch stores
ctx.putImageData(new ImageData(pf.vfx.displayPixels(), frameSize.width, frameSize.height), 0, 0);
```

`pf.vfx.frame` always renders the canonical 1× frame; `pf.vfx.frameAt({ effect, timeMs, seed, scale })` accepts `scale` 1 or 2 and returns the actual dimensions. Of the effects with native target-field support, 230/244 return 320×240 at 2×, while 12 critters, Impact frame, and Cartoon Pow remain 160×120. `indices / pixels / palette / light / displayPixels / coverage / debug` are all shared scratch views that may be overwritten, updated in place, or have their backing storage replaced by the next relevant render; WASM memory growth also invalidates old views. `fieldDisplay()` is a `Uint32Array` view of the raw `CreatureField.display` before composition; it updates in place when a same-sized scratch store succeeds, and `generation()` increments only after a successful store, not after failed renders. Call `.slice()` before retaining data across frames, and do not cache old `memory.buffer` views long-term. Regression scripts hash every channel immediately before any subsequent render to prevent field-pool reuse from contaminating samples. See [`docs/USAGE.en.md §5`](docs/USAGE.en.md#5-scratch-views-copying-and-generation) for the complete lifecycle.

The browser uses raw `pf_vfx_render_lab_cached(effect, timeMs, seed)`: it reuses only the canonical effect field, with a cache key containing scratch generation, effect, seed, cycle tick, and one-shot ended state; on a hit, it still redraws the inspector card at the exact requested `timeMs` rather than using a tick-only early exit. The gallery redraws only when the clarity / selected / seed / ids / cycle-tick / ended signature changes and draws the selected cell last so the inspector can reuse the same field. The high-level `pf.vfx.renderLab` always performs a non-cached render.

`generation` is both a raw API and regression CLI contract, not an independent `--generation` switch: `engine/scripts/vfx-contract.mjs` probes `pf_vfx_field_display` / `pf_vfx_generation` and records capabilities in the candidate/manifest `captureCapabilities`. With generation capture enabled, all 2054 successful frames from a fresh WASM instance must produce consecutive values `1..2054`, with `2055` as the validation endpoint; failed renders do not advance the generation, and a broken sequence fails candidate/check. `fieldDisplay`, `coverage`, `palette`, `materials`, and `generation` are all included in `frameChannels` for `vfx-raw-frame-v2@2` and are frozen and validated by `--write-candidate`, `--diff`, `--promote`, and `--check`.

Native capability example/handle SDKs remain available: `pf.render(timeMs)`, `pf.renderShowcase(timeMs)`, `pf.pixels(name)`, and `pf.surface / sprite / anim / stack / clip` (see `engine/pkg/README.en.md` and `engine/pkg/index.d.ts`).

## Engine Modules (Core)

| File | Purpose |
|---|---|
| `allocation_guard.mbt` / `color.mbt` / `surface.mbt` / `surface_blend.mbt` / `raster*.mbt` | Checked Int64 allocation budgets, software RGBA framebuffers, integer raster primitives, visible-rectangle/very-long-line clipping, scanline polygons, dynamic-stack flood fill, Bayer dithering, and clipped direct-write blend modes |
| `font.mbt` / `sprite.mbt` / `palette.mbt` / `pattern.mbt` / `snapshot.mbt` | Bitmap fonts, 2D sprites/frame animation, palette permutation, pattern brushes, and RLE snapshots |
| `stack.mbt` / `stack_render.mbt` / `stack_lighting.mbt` / `stack_shading.mbt` / `stack_outline.mbt` / `stack_pbr.mbt` | SliceStack, watertight inverse-mapped rendering, per-slice tilt, normal LUTs, emission, legacy materials, whole-stack outlines, and opt-in SlicePBR |
| `slice_shapes.mbt` / `carve.mbt` / `rig.mbt` | Slice shapes, four-view visual hulls (the output stack also serves as an occupancy buffer), and hierarchical rigs |
| `camera.mbt` / `stage_entity.mbt` / `stage.mbt` | Orbit-camera basis vectors, Stage entities, depth sorting, and projected soft shadows |
| `timeline.mbt` / `physics.mbt` | Timeline tracks/frame events/animation blending and fixed-step physics |
| `curve_math.mbt` / `analytic_curves.mbt` / `fourier.mbt` | Parametric curves, Béziers, clamped B-splines, analytic/polar curves, and Fourier contour reconstruction |
| `coverage.mbt` / `noise_core.mbt` | Coverage AA, adaptive Bézier flattening, and Perlin/Simplex/fBm/ridged noise |
| `field_kit.mbt` | Polynomial height fields, analytic normals, terrain, and marble/wood/stone textures |
| `dual2.mbt` / `warp_graph.mbt` / `warp_presets.mbt` | Forward AD, static warp graphs, Jacobians/normals, and procedural presets |
| `curve_flatten.mbt` / `arc_length.mbt` / `polyline_simplify.mbt` | Double-precision polylines, L∞ Fréchet distance, arc length/resampling/offset/dashes/simplification |
| `sdf_bake.mbt` / `sdf_sample.mbt` / `sdf_atlas.mbt` / `sdk_sdf.mbt` | SDF baking/sampling/atlas and handle SDK |
| `slice_pbr.mbt` / `stack_pbr.mbt` / `sdk_pbr.mbt` | GGX/Smith/Fresnel/coated lobes, sliced PBR rendering, and SDK |
| `slice_transmittance.mbt` / `stack_transmittance.mbt` / `sdk_transmittance.mbt` | Light-side atlas, Beer-Lambert transmission, area-light soft shadows, premultiplied compositing, and SDK |
| `fft.mbt` / `fourier_contour.mbt` / `ffi_fourier.mbt` | Radix-2 FFT, periodic contour analysis/filtering/morphing/epicycles, and SDK |
| `vec3.mbt` / `grammar_turtle.mbt` / `plant_modules.mbt` / `turtle3d_render.mbt` / `sdk_grammar.mbt` | 3D vectors, deterministic grammar turtle, plant presets, pixel rendering, and SDK |
| `laplacian.mbt` / `sdk_grid.mbt` | Cotangent/grid Laplacian, fixed smoothing, curvature outlines, geometry cleanup, and SDK |
| `geometric_algebra.mbt` / `projective_*.mbt` / `ffi_geometry.mbt` | Homogeneous points, Plücker lines, finiteness/relative-degeneracy checks, plane join/meet, slice planes/frustums, and SDK |
| `fractal_flames.mbt` / `sdk_flame.mbt` | Fixed-sample flame inference, log-density mapping, and preview SDK |
| `pixel_hq.mbt` / `sdk_hq.mbt` | Integer YUV similarity and diagonal-edge subpixel corner cutting, HQ2x/HQ3x/HQ4x pixel-art upscaling, and SDK |
| `indexed_palette.mbt` / `indexed_surface.mbt` / `indexed_output.mbt` | OKLab quantization, named ramps, 4/8bpp indexed frames, Bayer/Floyd–Steinberg dithering, and off-palette linting |
| `indexed_art*.mbt` / `demo_indexed_art.mbt` / `ffi_art.mbt` | 16/32/64-color purely encoded dune-ruin keyframes, static caching, and Art ABI |
| `creature_core.mbt` / `creature_pose.mbt` / `creature_project.mbt` | Creature Foundry: skeleton specifications (tapered capsules / rounded boxes / bone-space patterns / slit openings), harmonic clips and FK, yaw orthographic projection, and end-cap ellipse solving |
| `creature_field.mbt` / `creature_shade.mbt` / `creature_pixel.mbt` / `creature_render.mbt` / `creature_view.mbt` | Depth-buffered SDF scanning with per-row bone bucketing, 2.5D lighting and material patterns, color bands / selective outlines / AA post-processing, RGBA + indexed output, and 10 observable stage views |
| `creature_library.mbt` / `creature_traveler.mbt` / `creature_fox.mbt` / `creature_bird.mbt` / `creature_koi.mbt` / `creature_beetle.mbt` / `creature_sapling.mbt` / `creature_serpent.mbt` / `creature_amphibian.mbt` / `creature_moth.mbt` / `creature_brute.mbt` / `demo_creature*.mbt` / `ffi_creature.mbt` | Built-in creature base library (Traveler / Fox / Bird / Koi / Beetle / Sapling / Stream Serpent / Marsh Leaper / Veilmoth / Horn Guard), Creature Foundry looping gallery cards, and ABI |
| `creature_action_*.mbt` / `creature_anchor.mbt` / `creature_target.mbt` / `creature_vfx.mbt` / `creature_status.mbt` / `ffi_creature_action.mbt` / `demo_creature_action.mbt` | 10 fixed-tick close-up actions, hit freeze / shake, straw-target spring reactions, body anchors, dust / sparks / debris / splashes, independent emission light buffers, four body states, and action gallery |
| `creature_effect_*.mbt` / `ffi_creature_effect.mbt` / `demo_creature_effect.mbt` | Six 30fps pure-function effects, 24 named events, analytic particles, indexed-color / emission separation, event-alignment acceptance, and effect gallery |
| `vfx_types.mbt` / `vfx_registry.mbt` / `vfx_palettes.mbt` / `vfx_draw.mbt` / `vfx_render.mbt` / `vfx_resolution.mbt` | VFX Foundry: 244-entry / 21-category registry, normative events, palette-local indexed frames, shared drawing utilities, pure-time scheduling, and 1×/2× target-field resolution |
| `vfx_recipes_*.mbt` / `ffi_vfx.mbt` / `demo_vfx.mbt` | Procedural recreations for all categories, gallery / inspector / native-frame ABI, in-WASM thumbnails and event timelines, and a single-entry field cache at exact `timeMs` |
| `vfx_contract_wbtest.mbt` / `vfx_regression_wbtest.mbt` | VFX A→B→A, same-size reuse, 1×/2× interleaving, gallery/card state, failed renders, and live-view contracts; the JS backend Holy loader reads versioned policy goldens |
| `sdf_soft_shadow.mbt` | Low-resolution contact-shadow atlas and deterministic box blur |
| `fractal.mbt` / `l_system.mbt` / `noise.mbt` | Koch/Mandelbrot, L-system plants, and value noise/fBm/clouds/terrain |
| `dsl_ast*.mbt` / `dsl_lexer.mbt` / `dsl_parser*.mbt` / `dsl_expr.mbt` | `.pxs` AST, lexer, grammar, and expressions |
| `dsl_color.mbt` / `dsl_compile*.mbt` / `dsl_library.mbt` / `dsl_validate.mbt` / `dsl_runtime*.mbt` / `sdk_dsl*.mbt` | Color helpers, validation/compilation, cross-file asset libraries, declaration/entity diagnostics, 2D/2.5D/3D runtime, WASM handles/error buffers, resident budgets, and bounded parse caches |
| `sdk_pool.mbt` / `sdk_surface.mbt` / `sdk_sprite.mbt` / `sdk_stack.mbt` | Generic HandlePool and Surface/Sprite/Animation/Stack/Clip SDK |
| `ffi*.mbt` / `demo_*.mbt` / `showcase_*.mbt` / `render_common.mbt` | ABI exports, automatic demo workbench, native capability examples, and shared drawing helpers |

## Validation

Final integration snapshot (2026-12-23, final orchestrator gate record):

| Item | Final result |
|---|---|
| MoonBit WASM check | **exit 0**; `moon: no work to do` |
| MoonBit WASM white-box suite | **270 / 270 passed, 0 failed** |
| Single WASM artifact | **2,229,202 bytes**; SHA-256 `ea8e7f80384fe387390f63e44fed8934d18124a33e6052f30d5afb490fdea957` |
| Raw ABI | **429 functions / 1 memory export / 351 `.mbti` signatures / 420 documented-JS names**; zero imports |
| `.pxs` preflight | **18 files, 21 scenes, 2 asset libraries** all passed |
| Main VFX regression | 244 effects / 21 categories / 2054 frames; policy `vfx-raw-frame-v2@2`; baseline `e4620f937dc1bd90d439b6d1fa70a0a473347758bacddb3a7352d37bb4c3ad7b`; manifest `2c44d3f41924ecb89a3b25ac813e6ec3b039e23bd78eff3a6cba225e2ee50968` |
| Raw VFX invariant | Same 244 / 21 / 2054; baseline `6c640962ff7c96c3cdb378410cd6ad0776c6a593c76664fd7bf2cee61301624c`; manifest `42865b8c01eceb3d5b1a3f06cb389829fa5a6b0cb013add27e932c00136bb99a` |
| VFX acceptance | 244 effects / 21 categories / 732 events; loop seams, empty end frames, palettes, and deterministic seeks passed; **5789.1ms** |
| Gallery A/B | Same-process interleaved AB/BA **5 rounds**; gallery/card/lab/selected-seed **4 / 4 pixelsEqual=true**; memory growth **0 bytes** |
| Holy A/B (auxiliary) | effect 145; passed at 1× / 2×; 30 frames + 5 warmup per workload; `failures=[]`; memory growth **0 bytes** |
| All-category comparison (auxiliary) | Report summary **total=42, improve=41, regress=0**; `before2=82.682345ms → after2=63.755557ms`, ratio **0.771090** (about 22.89% lower) |
| Browser VFX smoke | Visible GUI, 1×/2× dimensions, category/pagination/search, Snake selection, seed 23→24, lazy display, and browser–Node pixel consistency for three consecutive 1× frames and same-parameter 2× samples in gallery/lab all passed; the visible error flag was normal, **`approved=true`**. Console/log/exception readback was unavailable, so console errors were not collected |

The final values above come from the supplied orchestrator gate, gallery/Holy A/B, all-category comparison, and browser records. This summary does not list separate execution results for the JS-only Holy loader or the UI/Respawn contracts, so they are not counted as passed here; the historical benchmark records for `bench.mjs` and the existing full browser regression are retained below.

- `moon -C engine check --target wasm`: the final integration gate requires 0 warnings / 0 errors; WASM has zero imports, and `check-raw-abi.mjs` verifies raw exports and the single `memory` export against the actual artifact.
- `moon -C engine test --target wasm`: complete WASM suite covering Pixel HQ, DSL, HandlePool, mathematical graphics, coverage AA, Indexed Art, Creature Foundry, and VFX lifecycle contracts; final result **270 / 270 passed, 0 failed**. The JS-only Holy loader is not part of this target and must be run separately with `engine/scripts/vfx-js-gate.sh`.
- `engine/scripts/vfx-js-gate.sh`: explicitly runs `moon -C engine test --target js`, covering the Holy golden loader under `#cfg(target="js")`; do not count the JS loader as passed until this has run.
- `node engine/scripts/check-raw-abi.mjs`: read-only checks of source exports, `.mbti`, documentation/JS names, actual WASM exports, and `engine/pkg/pixel_foundry.wasm.sha256`. The final artifact has **429 functions, 1 memory export, 351 `.mbti` signatures, and 420 documented/JS names**. After ABI additions such as `pf_vfx_field_display` / `pf_vfx_generation` / `pf_vfx_render_lab_cached`, the single build owner should first run `./build.sh`, then `node engine/scripts/check-raw-abi.mjs --write` to generate the raw-abi marker section of `engine/pkg/index.d.ts`, and finally rerun the parameterless check; the marker section must not be maintained manually.
- `node engine/scripts/vfx-regression.mjs --check engine/scripts/vfx-golden.json --manifest engine/scripts/vfx-change-manifest.json`: read-only capture of **244 effects, 21 categories, 2054 frames** (1×/2×, seed 17), hashing index/RGBA/light/display/raw fieldDisplay/coverage/palette/materials/generation and validating coverage statistics, 11 debug fields, metadata, and `engine/scripts/vfx-coverage-policy.json`. Authorization keys are `(effect, scale, canonicalTick, seed, channels)`, and `timeMs` is only an alias; the manifest stores per-frame before/after data and baseline/candidate/policy/manifest SHAs. Check is read-only, and promote must recompute and match the complete diff. Final baseline `e4620f93…c3ad7b`, manifest `2c44d3f4…e50968`; the raw companion's read-only check uses `node engine/scripts/vfx-raw-invariant.mjs --check engine/scripts/vfx-raw-golden.json --manifest engine/scripts/vfx-raw-manifest.json`.
- `node engine/scripts/vfx-holy-bench.mjs --frames=30 --warmup=5 --golden=engine/scripts/vfx-golden.json --baseline=/tmp/pf-holy-before.json --compare=1.10 --max-memory-growth=0 --out=/tmp/pf-holy-after.json`: an **auxiliary** report comparator fixed on effect 145, Holy pillar; it validates median/p95, memory high-water marks, and gallery pixel hashes, but is not the 5-round same-process AB/BA gate. Without `--baseline`, it only reports `AUXILIARY MEASURED` and does not print OK. Final 1× / 2× runs passed, with details in the table below; the final all-category comparison summary is `before2=82.682345ms → after2=63.755557ms`, ratio **0.771090** (about 22.89% lower).
- `node engine/scripts/vfx-gallery-bench.mjs --baseline=/tmp/pf-pre-ws3.wasm --candidate=engine/pkg/pixel_foundry.wasm --golden=engine/scripts/vfx-golden.json --rounds=5 --frames=20 --warmup=3 --budget-ratio=1.10 --p95-budget-ratio=1.25 --max-memory-growth=0 --out=/tmp/pf-gallery-bench.json`: the only approved performance gate, using 5 rounds of same-process interleaved AB/BA and nearest-rank median/p95, covering gallery/card/lab/selected-seed pixel sequences, WASM memory high-water marks, and failure exits. Final result: **4 / 4 workloads pixel-equal, 0 bytes memory growth**:

  | workload | baseline median | candidate median | baseline p95 | candidate p95 |
  |---|---:|---:|---:|---:|
  | gallery | 3106.853ms | 2794.399ms | 3192.825ms | 2850.630ms |
  | card | 410.588ms | 338.694ms | 428.916ms | 344.506ms |
  | lab | 3609.946ms | 3256.605ms | 3811.245ms | 3355.893ms |
  | selected-seed | 6233.399ms | 5068.160ms | 6346.027ms | 5203.094ms |

  Holy A/B auxiliary result (effect 145, 30 frames + 5 warmup per workload, `failures=[]`, 0 bytes memory growth):

  | scale | inspector native median/p95 | inspector card median/p95 | gallery median/p95 | gallery pixel hash |
  |---|---:|---:|---:|---|
  | 1× | 4.529 / 4.862ms | 4.958 / 5.136ms | 3.376 / 3.452ms | `3aa73238c1c0ed5ec19259a18c401f492f16b1ab5aef4bda77b1befb54d6b85d` |
  | 2× | 16.572 / 17.022ms | 4.932 / 5.061ms | 12.851 / 13.487ms | `81726916d9688c47dc3acd377b7f8afddf4bc07cbd1de787b9e7541b61d0f3f8` |
- `node engine/scripts/vfx-ui-contract.mjs`: source-level regression that rejects the tick-only `lastTick` skip in `demo/vfx-app.js` and requires exact `timeMs` to reach lab redraws; the supplied final gate summary does not list a separate execution result for this command.
- `node engine/scripts/vfx-respawn-contract.mjs`: independent target-space oracle asserting the 1100ms reviewed column `[81,74,82,73,80,84]`, a single raw display/coverage composite, six columns at 1200ms, and tail budgets at ticks 48/49/50; `--static` runs only the source guard check. During the 2026-12-23 documentation review, `--static` printed `RESPAWN CONTRACT OK: static guard`, but the runtime fixture without `--static` failed: none of the six 1100ms columns met the single raw display/coverage composite, and the 1200ms column count was 0 (at least 6 expected). The runtime contract is therefore not currently counted as passed; see [`docs/USAGE.en.md §8`](docs/USAGE.en.md#8-known-limitations).
- `node engine/scripts/creature-action-acceptance.mjs`: contact / freeze / recovery boundaries for 10 actions, straw-target reactions and flying straw, 4 body states, exact palettes, color / light-buffer independence, arbitrary-seek determinism, and action / state card exports.
- `node engine/scripts/creature-effect-acceptance.mjs`: 30fps alignment for 6 pure-function recipes and 24 named events, exact palettes, independent light buffers, empty end frames, seed variation, and arbitrary-seek determinism; `--png=screenshots` exports each effect's event contact sheet and the full roster.
- `node engine/scripts/vfx-acceptance.mjs`: verifies all 244 effects, 21 categories, 732 normative events, 160×120 frames, 30fps alignment, exact palettes, loop seams, empty one-shot end frames, and out-of-order seeks individually; contact sheets use the final `display` composite frame, and `--png=screenshots` exports 21 category contact sheets and the full roster.
- `node engine/scripts/smoke.mjs`: 30 native surfaces + mathematical canvas APIs + Warp/Curve/SDF/PBR/Fourier/Grammar/Grid/Geometry/Flame/HQ SDK + handle SDK + 12 single-scene `.pxs` files + a two-scene reuse `.pxs` file (fixed FNV golden hashes for warm/cool at 0/1000/2000ms) + cross-file/nested asset libraries + multi-error diagnostics and handle lifecycle; it also validates fixed pixel golden hashes, 16/32-color indexed palette membership, 16/32/64 Art hero-frame goldens, 10 creatures × native / 3× HD goldens, exact palette indices, 4 looping gallery cards, 10 action / target goldens and 4 body-state goldens, 6 pure-function effect goldens, and the VFX Foundry 244-entry registry, 21 categories, and 12 critter goldens.
- Existing `bench.mjs` benchmark records (not part of this final gate summary): one 500-frame measurement was approximately **9.0–37.4 ms/frame (26.8–110.8 FPS)**, varying with machine load; `--suite=performance --rounds=5` additionally covers median/p95 for long-contour Fourier, offscreen transmission, scale=4 stacks, and outlined/plain static/dynamic rigs. For `--suite=art --frames=300 --rounds=5`, 256×224 static cold generation had median **8.96ms / p95 18.50ms**, animated cold generation median **8.42ms / p95 12.78ms**, and warm cache approximately **0.0002ms**. `--suite=creature` measured looping native-frame median **0.66ms / p95 0.68ms**, 3× HD frames **3.47ms**, stage + pipeline cards **9.41ms**, and action sheet + palette cards **15.80ms**; fixed-tick action frames (including target) median **1.36ms**, and action + effect cards **1.94ms** (values vary with machine load). Related optimizations include three-row HQ YUV caching, stack voxel shading caches, transmission offscreen early exits and direction reuse, rig pose/order reuse, regional outlines, single-pass thick lines, and handle-pool prechecks.
- Indexed Art fixed-tick artifacts: `screenshots/keyframe_t0000_p16.png`, `keyframe_t0000_p32.png`, `keyframe_t0000_p64.png`, `animation_t0000_p16/p32/p64.png`, `animation_t0012_p16/p32/p64.png`, and `art_lab_t0000.png`; Creature Foundry provides `screenshots/creatures_roster.png` (stage cards for ten creatures) and `screenshots/creature_<n>_<name>.png` (five cards per creature: stage / pipeline / action sheet / palette / action effects, composited from WASM framebuffers); additional files include `screenshots/creature_action_<n>_<name>.png`, `creature_actions_roster.png`, `creature_status_<1..4>_traveler.png`, and `creature_statuses_roster.png`; pure-function effects additionally provide `creature_effect_<n>_<name>_events.png` event contact sheets and `creature_effects_roster.png`; VFX Foundry additionally provides 21 `vfx_<category>_contact.png` category contact sheets and `vfx_roster.png`. Correctness goldens use decoded index/RGBA/light hashes and do not depend on the PNG encoder.
- Existing full browser regression record: the unified `/demo/index.html` contains 64 canvases (Labs 22 / DSL 17 / native 8 / Indexed Art 9 / Creature Foundry 6 / VFX Foundry 2), all six tabs switch correctly and render only the active tab; Creature Foundry turn sliders at 0/90/180/270/360°, four Koi idle + AA + three-step color-band looping cards, and cards at contact frames for 10 actions plus the Traveler's four body-state cards all match Node results at the same parameters one by one; new action cards for Sapling / Stream Serpent / Marsh Leaper / Veilmoth / Horn Guard also match goldens one by one, and pause / seek / loop wrap on playback works; cards for 6 pure-function effects at their hero event frames match Node goldens one by one, with the page reporting `6 / 6` canvases ready and no errors; VFX Foundry reports `2 / 2` ready and shows 12 critters by default. Search for `signal flare`, category switching, full-catalog pagination, and gallery click selection were verified, with the inspector linking to Signal flare / Egg hatch and returning to Bat after reset. The old `/demo/dsl.html` and `/demo/showcase.html` redirect correctly to their tabs. Indexed Art autoplay, pause freeze, restart at tick0, and the hash when seeking to 1 second match WASM goldens, and time advances after resuming. Normal loading, WASM/script 404s, request-hang timeouts, late success, and the `file://` warning all passed; when a single DSL scene returned 404, the other 16 canvases continued rendering with no unhandled rejection or duplicate fatal error. Screenshots are in `screenshots/dsl.png`, `screenshots/demo.png`, `screenshots/art.png`, and the Creature Foundry action / effect cards. The final dedicated VFX browser smoke verified 1×/2× dimensions, category / pagination / search, Snake selection, seed 23→24, lazy display, and browser–Node pixel consistency for three consecutive 1× frames and same-parameter 2× samples in gallery/lab; the visible error flag was normal and the result was `approved=true`. The current browser environment still does not provide console/log/exception readback, so console errors were not collected, and a normal visible error flag is not described as “no console errors.” See `docs/THIRD-PARTY-NOTICES.md` for third-party references and MIT attribution.

## License

Pixel Foundry is open source under the [Apache License 2.0](LICENSE). Third-party references and attribution are retained in
[`docs/THIRD-PARTY-NOTICES.md`](docs/THIRD-PARTY-NOTICES.md).
