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

## WINDSONG: one continuous desert platformer loop

`scenes/windsong.pxs` is a self-contained 480x270 single 2D scene (63,877 bytes, below the 65,536-byte limit): Journey-inspired golden dunes, a robed traveler, a long scarf, cloth rays, and a stone-arch gate carry Mario-style auto-platforming. The traveler clears two pits, stomps three monsters taken from Creature Foundry, bumps four rune blocks, springs off a wind bloom, collects 23 light orbs, and passes the waypoint gate; the 1600px world scrolls at 100px/s and wraps after 16 seconds with no cuts, edits, or black frames.

- Sample monsters: Creature Foundry's BEETLE, MIREHOPPER, and FOX serve as the three enemies while VEILWING and BIRD fly in the sky. Frames are cut from the engine's original Creature output and embedded in the `.pxs` source, keeping the scene self-contained.
- Sample effects: the Creature Foundry effect lab's HIT SPARK (every stomp), LIGHTNING STRIKE (high rune block), and FIRE PILLAR (gate pass) are layered as cropped frame sequences; wind dust, foot trails, scarf sparks, and spring/gate bursts remain `.pxs` particle primitives.
- Liveliness: 8fps two-frame clips, running bob, landing rebound, fast scarf whip, continuous mirehopper hops, fox/beetle motion jitter, faster orb bobbing, spring pre-pulse, and the gate-pass arm-raise pose work together; the LIGHT HUD's eight pips fill with progress and fade back at lap end.
- Entry: `loopMs: 16000`, `layout: wide`, `transport: none` (autoplay, no interaction controls); every pixel is rendered live from `windsong.pxs` through public `pf.dsl`, with no image, font, video, audio, or prerecorded MP4.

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
Searching for `Windsong` shows one wide card: in one scene the traveler runs, clears
pits, bumps rune blocks, stomps beetle/mirehopper/fox samples, springs off a wind bloom,
collects light, and passes the gate while HIT SPARK / LIGHTNING STRIKE / FIRE PILLAR sample
effects fire; the 1600px world wraps seamlessly after 16 seconds; headless Chromium
and Firefox sampled seven distinct gameplay phases, held about 60fps, hid interaction
controls, and reported no errors.

![Windsong's single continuous card in Firefox 162.0.1](../screenshots/windsong-gallery.png)

![Firefox 162.0.1 gallery verification](../screenshots/gallery-firefox.png)

See [`docs/USAGE.en.md`](../docs/USAGE.en.md) for the public API, parameter types,
output lifetime, and troubleshooting.
