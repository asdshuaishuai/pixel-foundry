# Pixel Foundry Demo

[English](#) · [中文](README.zh-CN.md) · [Live Demo](https://asdshuaishuai.github.io/pixel-foundry/demo/index.html)

Static browser demo for the Pixel Foundry engine. The demo has no build step and
no runtime dependencies; it loads the self-contained public WASM package from
`../engine/pkg/`.

## Run

From the repository root:

```bash
npm run demo
```

Open <http://127.0.0.1:8898/demo/index.html>.

The local server serves the repository root so both `demo/` and `engine/pkg/`
are available. Set `PORT` or `HOST` to override the defaults. Use HTTP, not
`file://`.

## Single 69-card gallery

The demo is one minimal, demo-only gallery. Its 69 unique cards come from the
flat [`pxs-manifest.js`](pxs-manifest.js) manifest and are grouped by content:

| Category | Cards |
|---|---:|
| Characters, Creatures & Machines | 7 |
| Worlds, Architecture & Space | 20 |
| Objects & Material Studies | 7 |
| Animation & Physics | 4 |
| Effects & Actions | 5 |
| Pixel Art & Stylization | 15 |
| Tools & Techniques | 11 |

The gallery includes four `indexed_profile.pxs` cards and excludes the duplicate
standalone `3d_blackhole.pxs` card. The former six tabs/panels and marketing
panel introductions are gone.

[`pxs-app.js`](pxs-app.js) is the generic controller. It reads `pf.dsl.describe`,
builds parameter and playback controls, calls `setParams` / `render`, and blits
`imageData`; it does not parse `.pxs` or draw scene pixels. One WASM instance and
one render loop serve the gallery. Lazy loading keeps at most 24 scenes active;
offscreen or filtered cards are destroyed and reloaded when needed. VFX gallery
and inspector selection remain linked.

Category and search state is stored in `?category=<id>&q=<text>` via
`replaceState`. Card titles use `#<card-id>` deep links that reveal, scroll to,
and load the target; filtering clears a stale card hash. VFX `clarity` changes
only VFX gallery layout and VFX display mode, not other cards.

Library handles are shared across cards through `PFPxsApp.createLibraryCache`,
so concurrent `common` / nested-library scenes cannot load the same library
name twice. Visibility refresh and first-frame painting do not depend solely on
`requestAnimationFrame`; hash reveals, filters, scrolls, and scene loads also
refresh synchronously or through a timer fallback.

## WINDSONG: one continuous dune-pilgrimage film

`scenes/windsong.pxs` is a self-contained 480x270 `.pxs` source that turns the original
Journey-inspired desert atmosphere into one live wide card, `Windsong · 金色风中的朝圣`. The manifest
`sequence` makes the generic controller play five internal 2D scenes on one canvas: `title` (3.0s),
`dune_run` (5.0s), `ruins` (5.2s), `gale` (5.2s), and `summit` (8.6s), 27 seconds total, then loop.
Each scene gets its own handle and local clock, so boundaries switch seamlessly. The complete film
needs no interaction, no split cards, and no prerecorded MP4. The golden desert, robed traveler, long
scarf, cloth rays, stone arches and glyphs, light gate, wind, and dust are drawn entirely from the
engine's sprite, clip, layer, backdrop, particle, and effect primitives. No image, font, video, or
audio asset is used.

The single card sits under "Worlds, Architecture & Space" and uses `layout: wide`, `transport: none`
(autoplaying without interaction controls), and `loopMs: 27000`; every pixel comes from the public
`pf.dsl` rendering of `windsong.pxs`. The source is about 63.2 KiB, below the 65,536-byte limit, and
uses the legacy RGBA palette rather than expensive index quantization; headless Chromium and Firefox
both play the complete sequence live at about 60fps.

## Spatial geometry verification

Rig Lab wheels now stand in the wheel y/z plane, with slice z representing
wheel height and x representing axle thickness. The axle runs left-to-right
along x. Front-wheel steering is independent from axle spin, and painter
ordering keeps near wheels in front of the body while rear wheels remain
occluded at the appropriate yaw. Creature Stage was checked at 0°, 45°, and 90°
yaw for silhouette, limb overlap, and depth-buffer ordering.

![Corrected upright Rig Lab wheels, side view](../screenshots/rig-wheels.png)

![Corrected Rig Lab wheels, front view](../screenshots/rig-wheels-front.png)

## Browser verification

The gallery was exercised in the in-app Chromium browser and portable Firefox
162.0.1. Both loaded all 69 cards with no scene, console, page, or request
errors. Firefox canvas SHA-256 checks for Indexed Art, Creature Stage, the VFX
gallery, and the corrected Rig Lab wheels matched the expected goldens exactly.
Searching for `Windsong` shows one wide card whose five internal scenes play
continuously for 27 seconds and loop; headless Chromium and Firefox both sampled all six
stage phases, held about 60fps, hid interaction controls, and reported no errors.

![Windsong's single continuous card in Firefox 162.0.1](../screenshots/windsong-gallery.png)

![Firefox 162.0.1 gallery verification](../screenshots/gallery-firefox.png)

See [`docs/USAGE.en.md`](../docs/USAGE.en.md) for the public API, parameter types,
output lifetime, and troubleshooting.
