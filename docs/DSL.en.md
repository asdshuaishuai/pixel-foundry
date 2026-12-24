# Pixel Foundry `.pxs` DSL

[简体中文](DSL.md) · [English](DSL.en.md)

`.pxs` is Pixel Foundry's dedicated text DSL. Use it to declare palettes, pixel sprites, compositional Indexed Art assets, slice models, materials, animation clips, and **2D / 2.5D / 3D scenes**. Parsing, validation, compilation, evaluation, and normal rendering all take place inside a single `engine/pkg/pixel_foundry.wasm` written in MoonBit. JS only passes `.pxs` source, reads `describe` metadata, calls `setParams`, and reads framebuffers; it performs no DSL parsing or normal frame drawing (it only draws a visible error placeholder when loading fails).

> This document is the single canonical `.pxs` syntax and semantics standard. For task-oriented installation, loading, parameterization, and rendering, see the [Usage Guide](USAGE.en.md); for raw WASM pointers and ABI details, see [Internal ABI](INTERNAL-ABI.md). The public npm package `pixel-foundry` exposes only `loadPixelFoundry`, `pf.version`, and `pf.dsl`; `.pxs` is the only public authoring and rendering DSL.

Examples:
- [`demo/scenes/2d_garden.pxs`](../demo/scenes/2d_garden.pxs) — 2D classic: parallax layers, pattern ground, sprite clips, frame events;
- [`demo/scenes/2.5d_harbor.pxs`](../demo/scenes/2.5d_harbor.pxs) — 2.5D classic: oblique camera, y-sort, layer-sprite cottages, four-view carving, billboard characters;
- [`demo/scenes/3d_studio.pxs`](../demo/scenes/3d_studio.pxs) — 3D classic: sliced spheres/rings/cylinders/plinths, `StackMaterial` sweeps, OrbitCamera turntable;
- [`demo/scenes/3d_bouncer.pxs`](../demo/scenes/3d_bouncer.pxs) — 3D `physics` block: eight sliced balls falling, colliding, and bouncing with a fixed timestep;
- [`demo/scenes/reuse_duo.pxs`](../demo/scenes/reuse_duo.pxs) — Asset reuse: one source file shares palettes/models/rigs and declares two independent `scene` blocks;
- [`demo/scenes/3d_orrery.pxs`](../demo/scenes/3d_orrery.pxs) — 3D armillary sphere: model-frame animation `clip` + elliptical expression orbits + `torus` rings + `track` events + particles/vignette.
- [`demo/scenes/3d_rig.pxs`](../demo/scenes/3d_rig.pxs) — 3D `rig` hierarchy binding + `particle` sparks + `effect` vignette/scanlines: a multipart sliced robot animated by a part yaw expression.
- [`demo/scenes/3d_gallery.pxs`](../demo/scenes/3d_gallery.pxs) — 3D pixel light corridor: colonnades, floating sliced artifacts, emissive lighting, an orbital camera, and light dust.
- [`demo/scenes/assets/common.pxs`](../demo/scenes/assets/common.pxs) + [`demo/scenes/3d_library.pxs`](../demo/scenes/3d_library.pxs) — Cross-file asset library: `library common` declares shared assets, and `import common` drives two independent scenes.
- [`demo/scenes/assets/leaf.pxs`](../demo/scenes/assets/leaf.pxs) + [`demo/scenes/3d_nested_library.pxs`](../demo/scenes/3d_nested_library.pxs) — Nested asset library: `leaf` imports `common`, and the scene imports only `leaf`.
- [`demo/scenes/3d_material_matrix.pxs`](../demo/scenes/3d_material_matrix.pxs) — DSL gallery example migrated from native `showcase_studio`: metal/dielectric roughness sweeps, entity-level material overrides, clearcoat rings, and projected shadows; not a pixel-exact native replacement.
- [`demo/scenes/3d_solar.pxs`](../demo/scenes/3d_solar.pxs) — DSL gallery example migrated from native `showcase_solar`: inclined orbits of eight planets, the Sun, the Moon, Saturn's rings, and particle dust; not a pixel-exact native replacement.
- [`demo/scenes/3d_atmosphere.pxs`](../demo/scenes/3d_atmosphere.pxs) — DSL gallery example migrated from native `showcase_atmosphere`: a sea of clouds with floating islands, trees, sunset halos, and waterfall particles; not a pixel-exact native replacement.
- [`demo/scenes/3d_city.pxs`](../demo/scenes/3d_city.pxs) — DSL gallery example migrated from native `showcase_city`: a twilight harbor, a terraced mountain town, a lighthouse, tour boats, floating islands, and waterfall/firefly/lantern particles; not a pixel-exact native replacement.
- [`demo/scenes/3d_rotunda.pxs`](../demo/scenes/3d_rotunda.pxs) — DSL gallery example migrated from native `showcase_gallery`: a dark colonnaded rotunda, glowing window tracery, perspective floor cracks, polished plinths, floating glass spheres, and three orbiting emissive lantern spheres; not a pixel-exact native replacement.
- [`demo/scenes/showcase_native.pxs`](../demo/scenes/showcase_native.pxs) — native Showcase card family: the closed `showcase_studio/gallery/orrery/physics/atmosphere/solar/city` operations preserve frozen native pixels, and the blackhole scene reuses the existing `blackhole` operation.
- [`demo/scenes/indexed_profile.pxs`](../demo/scenes/indexed_profile.pxs) — Indexed output example: the same composition uses the `legacy`, `indexed_dither` (16 colors), `indexed` (32 colors), and `rgb565` profiles to demonstrate named ramps, palette scope, and the final color budget. `indexed16_profile` / `indexed32_profile` are scene names, not profile tokens.
- [`demo/scenes/labs.pxs`](../demo/scenes/labs.pxs) — 22 Labs scenes, all driven by closed-set `generator` operations;
- [`demo/scenes/3d_blackhole.pxs`](../demo/scenes/3d_blackhole.pxs) — a full-screen gravitational-lensing sample using `generator blackhole`;
- [`demo/scenes/art_sand_ruins.pxs`](../demo/scenes/art_sand_ruins.pxs) — 16/32/64-color keyframes, animation, and static previews composed from a closed typed `art` asset and ordinary 2D `entity art=...` declarations;
- [`demo/scenes/creature_foundry.pxs`](../demo/scenes/creature_foundry.pxs) — stage, pipeline, action, and pure-function effect views from `generator creature_lab`;
- [`demo/scenes/vfx_foundry.pxs`](../demo/scenes/vfx_foundry.pxs) — gallery and inspector views from `generator vfx_gallery` / `generator vfx_inspector`.

## 1. Lexical Basics

- Source files are UTF-8 text; comments run from `//` to the end of the line.
- Identifiers: `[A-Za-z_][A-Za-z0-9_]*`.
- Numbers: `123`, `0.22`, `-4.5` (a minus sign may precede a numeric value).
- Strings: double-quoted `"..."`, with support for `\"`, `\\`, and `\n` escapes; each row of a sprite's character art is a string, and expressions are also written as strings.
- Color literals: `#rrggbb` or `#rrggbbaa`.
- Dimension tokens: `320x180` (width x height, integers).
- Spatial tags: `2d`, `2.5d`, `3d` (lexed as identifiers).
- Blocks use `{ }`; parentheses `( )`; commas `,`; assignment `=`.
- **Newlines are significant**: each statement/field inside a block ends with a newline or `}`; list items on the same line may be separated by spaces.

## 2. Palettes `palette`

```text
palette sweetie16 {
  ink #1a1c2c  red #b13e53  orange #ef7d57  yellow #ffcd75
  white #f4f4f4
}
```

- Each entry is `color-key color-literal`; multiple pairs may appear on one line.
- Sprite character art uses palette keys (usually single-character keys such as `k`, `w`, and `r`); color references such as `color=` for scenes/materials/backgrounds are resolved globally by default using the declaration order of **all palettes**, with the first match taking effect.
- A sprite may also specify `palette=<name>`, in which case lookup first searches the specified palette and then falls back to the global table.
- When a scene explicitly sets `palette=<name>`, direct scene colors used by backdrops, particles, effect tints, entities, and default outlines are resolved only from the selected palette; a missing key is an error. Sprites/models are still compiled according to their own asset rules and are not automatically recolored by the scene palette. A scene containing an `art` entity is the exception: Art supplies the active indexed palette itself, so the scene header must not also set `palette=`.
- Palettes may define named ramps for gradients or subsequent material color bands:

```text
palette journey {
  ink #101426  night #1b1f3a  plum #3d3a63  sand #d98b6a  sun #ffd58a
  ramp sky = (ink, night, plum, sand, sun)
}
```

A `ramp` requires at least two stops and may reference only color keys from the same palette. The older `ramp #rrggbb` syntax is still parsed as an ordinary color key.

### 2.1 Compositional Indexed Art Assets `art`

`art` is a top-level typed asset that composes seven closed stages—`field` /
`material` / `palette` / `ramp` / `animation` / `dither` / `output`—into a reusable
resource. It is not a generator and does not call raw `pf_art_*`. All seven stage
fields are required exactly once; unknown fields, duplicate fields, and unknown
typed values produce `line:col` diagnostics at load time. Field values are not
arbitrary expressions.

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
```

The current `sand_ruins` composition uses these stage bindings:

| Stage field | Typed value | Purpose |
|---|---|---|
| `field` | `sand_ruins` | Procedural site geometry |
| `material` | `sand_ruins` | Material, lighting, and depth recipe |
| `palette` | `sand_ruins` | Active indexed palette identity |
| `ramp` | `sand_ruins` | Named color ramp |
| `animation` | `traveler` | Deterministic walking / scarf / sand-dust / bird animation |
| `dither` | `light_bayer4` | Deterministic Bayer4 dithering |
| `output` | `indexed` | Exact indexed frame output |

- The entity form is `entity <name> art=<asset> at=(x,y) size=(w,h) profile=16|32|64 variant=<0..15> seed=<int>`. Art entities are 2D-only and cannot also reference `model` / `sprite` / `clip` / `rig`; ordinary 2D `flip_x` is available, and both `size` dimensions are 1..2048.
- The entity `profile` is a 16/32/64-color palette tier, not a scene-header output profile token. `variant` selects the palette A/B, ramp 4/8, dither, and animation combination; `seed` is an explicit deterministic input.
- `output=indexed` requires scene `quantization=palette` or `quantization=palette_bayer4` and produces a final `IndexedSurface`: `pf.dsl.pixels(handle)` still returns compatible RGBA, `indices(handle)` returns packed 4/8bpp indices, `palette(handle)` / `paletteCount(handle)` return the active palette, and `uniqueColors(handle)` returns the final unique RGBA count. One to sixteen colors use 4bpp; 17..256 use 8bpp. Every opaque pixel must belong to the active palette and stay within the scene `color_budget`.
- An indexed scene containing an Art entity may omit the header's `palette=` because Art supplies the active palette. An explicit `palette=` combined with Art is rejected.
- Multiple Art entities in one scene must share the active palette identity: the same profile tier and palette-B bit. A static mismatch is a compile error; a dynamic mismatch caused by parameters is a render error. The `ramp` / `dither` / `animation` bits do not affect palette identity.
- `generator indexed_art` has been removed. Raw `pf_art_*` remains an internal regression / benchmark oracle, not a public authoring or demo implementation path; public `pf.dsl` is unchanged.

## 3. Sprites `sprite`

```text
sprite slime_a palette=art {
  ".........."
  "...gggg..."
  "..gllllg.."
  ".glkllklg."
  "..gggggg.."
}
```

- `sprite <name> palette=<palette> { "row0" "row1" ... }`
- Each string is one row of pixel characters; `.` and spaces are transparent pixels, and all other characters are palette keys.
- All rows must have equal width, and there must be at least one row; dimensions are determined by the row count and the width of the first row.
- Inconsistent row widths and undefined palette keys produce diagnostics with `line:col`.

## 4. Materials `material`

```text
material gold {
  specular=0.62  shine=15  rim=0.18  bands=0
}
```

- Fields: `specular` (highlight intensity), `shine` (highlight exponent, alias `shininess`), `rim` (side/edge fill light), `bands` (0=smooth lighting, >1=stepped diffuse shading).
- Materials may also be declared inline inside a `model` as `material specular=... shine=... rim=... bands=...`, or referenced by name as `material=<named>`.
- Inline `specular=/shine=/rim=/bands=` fields on an entity completely override that entity's material (unspecified fields default to 0/16/0/0).

## 5. Models `model`

There are three pixel-modeling entry points: **layer-sprite slicing**, **four-view carving**, and **built-in sliced shapes**.

### 5.1 Layer-Sprite Slicing (layer sprites)

```text
model cottage {
  slices house0 house1 house2 house3
  normals
  emissive y 230
  material specular=0.15 shine=6 rim=0.15 bands=3
}
```

- `slices <sprite>...`: each layer, from bottom to top, is a complete sprite; the layers are stacked into a `SliceStack` via `stack_from_slice_sprites`, and all layers must have the same dimensions.
- `normals`: generates a normal map from voxel occupancy (required for lighting/materials).
- `emissive all <0..255>`: all opaque voxels are emissive; `emissive <color> <0..255>`: marks voxels whose color equals the specified color as emissive (for example, glowing `y` windows).

### 5.2 Four-View Carving (sprite-stacking skill)

```text
model crate {
  carve top=crate_top side=crate_side front=crate_front back=crate_back
  normals
}
```

- The four sprite views follow the visual-hull convention:
  - `top`: width W × length L;
  - `side`: width L × height H;
  - `front` / `back`: width W × height H.
- The voxel retention condition is `top ∩ side ∩ (front ∪ back)`; colors are sampled from the view corresponding to each exposed face; incompatible dimensions are an error.

### 5.3 Built-In Sliced Shapes

```text
model gold_orb {
  sphere size=11 slices=11 colors=(orange,yellow,white,white) style=metal
  normals
  material specular=0.62 shine=15 rim=0.18
}

model roof {
  cone size=7 slices=3 colors=(red,orange,yellow,white)
  normals
}
```

- `sphere size= slices= colors=(c0,c1,c2,c3) style=...`
- `torus size= slices= major= minor= colors=(...)`
- `cylinder size= slices= colors=(...)`
- `box w= h= slices= colors=(...)`
- `cone size= slices= colors=(...)`
- Color roles follow `[shadow, base, highlight, bright]`; missing entries fall back to the last entry. Color references may be palette keys or `#rrggbb`.
- `style`: `smooth` (default), `metal`, `dielectric`, `giant`, `earth`, `rock`.
- Shape generators include their own normal maps; `normals` applies to slices/carve.

### 5.4 Hierarchical Rigs `rig`

```text
model torso { box w=5 h=5 slices=4 colors=(ink,steel,steel,white) normals }
model head  { sphere size=5 slices=5 colors=(orange,yellow,white,white) style=metal normals }

rig bot {
  part body model=torso offset=(0,0,0) pivot=(0,0) yaw=0
  part cap  model=head  parent=body offset=(0,0,4) pivot=(0,0) yaw="t*2"
}
```

- `rig <name> { part ... }`: assembles multiple previously defined `model` assets into a hierarchical rig (each part is a `SliceStack`).
- `part <name> model=<model> [parent=<part>] offset=(x,y,z) pivot=(px,py) yaw=<expr|number>`:
  - `parent` must be the name of a **previously declared** part (parents precede children); omitting it creates a root part.
  - `offset` is the attachment position of the part's pivot relative to the parent coordinate system (in world units); a root part's offset is relative to the rig origin.
  - `pivot` is the pivot's position in the part's own local coordinates (used for rotation around the vertical axis).
  - `yaw` is the part's own yaw expression (may use `t`/`tick`); the final orientation is `parent orientation + yaw`, rotated together with the `OrbitCamera`'s `camera yaw`.
- Place rigs in scenes with `entity <name> rig=<rig> at=(...) ...` (only with `space=2.5d/3d`; 2D does not support rig entities).
- An entity's `material` / `material_ref` / inline material fields completely override the materials of every rig part; `scale/spacing/shadow/outline/lit/sort_bias` behave the same as on ordinary sliced entities.
- Each entity owns an independent clone of the rig, so their `yaw` animation states do not interfere with one another.

## 6. Animation Clips `clip`

```text
clip slime_hop {
  frames slime_a slime_b slime_c
  durations 0.22 0.10 0.15
  loop loop
}
```

- `frames <ident>...`: every frame must be a sprite (→ 2D frame animation / billboard clip) or every frame must be a model (→ 3D sliced frame animation); the two may not be mixed.
- `durations`: must correspond one-to-one with the frames and be > 0.
- `loop`: `loop` / `once` / `pingpong`, corresponding to the engine's `LOOP_LOOP / LOOP_ONCE / LOOP_PINGPONG`.
- Sampling uses the deterministic `frame_at(time, durations, loop_mode)`.

## 7. Scenes `scene`

```text
scene harbor 320x180 space=2.5d {
  camera oblique origin=160,112 elevation=0.62 zoom=1 target=0,0
  light dir=(-0.42,-0.25,0.85) ambient=0.42

  backdrop gradient from=navy to=orange
  backdrop stars count=36 seed=5 y_max=48 color=ice
  layer far parallax=0.3 {
    backdrop glow cx="40+t*7" cy=50 rx=30 ry=9 color=plum alpha=95
  }

  entity cottage model=cottage at=(-96,-8,0) scale=3 spacing=0.85 shadow=8
  entity hero clip=hero_walk at=(14,14,0) scale=3 shadow=7 lit=false
  track hero events { 0 "WALK" 1 1 "STEP" 2 }
}
```

- Header: `scene <name> <W>x<H> space=2d|2.5d|3d { ... }` (dimensions may also be written as two integers).
- Optional art-output fields: `profile=legacy|indexed|indexed_dither|rgb565`, `palette=<name>`, `color_budget=1..256`, `quantization=none|palette|palette_bayer4|rgb(r,g,b)`. The default is `legacy + none`, preserving the previous RGBA behavior and golden hash unchanged.
- A single `.pxs` source file may contain **multiple `scene` blocks** (at least one); top-level `palette / art / sprite / model / rig / clip / material` assets are shared and reused across all scenes. `pf.dsl.load` loads scene 0 by default, `pf.dsl.load(source, { sceneIndex })` loads any scene by 0-based index, and `pf.dsl.sceneCount(source)` returns the number of scenes.
- Scene statements are separated by newlines; their order is the drawing order (`backdrop`/`layer` are drawn first, followed by entities according to the spatial mode).

### 7.1 Scene Parameters and UI Metadata `params`

```text
scene demo 320x180 space=2d {
  params {
    number mass = 1.0 min=0.4 max=1.8 step=0.05
    enum mode = calm values=(calm,storm)
    bool enabled = true
  }
}
```

- Each scene may contain at most one `params` block; each parameter declaration occupies its own line. Parameter names are unique within the scene and may not use the reserved names `t`, `tick`, or `pi`.
- `number <name> = <default> [min=<n>] [max=<n>] [step=<n>]`: the default may be a numeric literal, a quoted expression, or a **previously declared** parameter name/expression. `min`, `max`, and `step` must be finite, `min <= max`, and `step > 0`; the default must be in range. `step` is a UI increment hint; `setParams` does not snap or round values.
- `enum <name> = <member> values=(v0,v1,...)`: at least one member, no duplicate members, and the default member must be present.
- `bool <name> = true|false`: both the default and JavaScript updates use booleans.
- Parameters may be referenced by name in scene expressions. Numeric parameters participate directly in arithmetic; enum and boolean values map to option index and `1/0` in numeric expressions. Built-in `t`, `tick`, and `pi` keep their existing semantics.
- `pf.dsl.describe(handle)` returns the compiled scene name, scene size, and typed descriptors in declaration order: `number` includes `defaultValue/min/max/step`, `enum` includes `defaultValue/values`, and `bool` includes a boolean `defaultValue`. Hosts use this metadata to build sliders, selects, and checkboxes; they must not parse `.pxs` themselves.
- `pf.dsl.setParams(handle, values)` updates values by name and commits atomically after the whole batch passes unknown-name, type, enum-member, and numeric-range validation. JavaScript enum values are member strings, booleans are `true/false`, and numbers must be finite. A failed update throws and leaves committed parameters unchanged.

### 7.2 Cameras `camera`

```text
camera orbit origin=160,112 yaw="0.12+0.38*sin(t*0.34)" elevation="0.72+0.025*sin(t*0.47)" zoom=1 target=0,4
camera oblique origin=160,112 elevation=0.62 zoom=1 target=0,0
```

- Mode keyword (optional): `orbit` / `oblique` / `flat` / `iso` (all use the same orthographic `OrbitCamera` projection; the keyword provides semantic labeling/default values).
- Fields: `origin=x,y` (screen origin), `target=x,y` (world target), `yaw` (rotation around the vertical axis), `elevation` (vertical flattening of the ground plane; 0.6~0.8 is a typical 3/4 top-down view), `zoom` (ground-plane x/y world units→pixels; `z` and slice-layer elevation remain in pixel-height units and do not scale with `zoom`).
- `yaw` / `elevation` / `zoom` / `origin` / `target` all accept expressions (which may use `t` / `tick` to drive turntable or dolly motion).
- Projection: `x = origin_x + rx*zoom`, `y = origin_y + ry*elevation*zoom - wz` (`rx/ry` are the world x/y values after translation by `target` and rotation by `yaw`). The primary painter-depth key is `ry` (the world y component toward the viewer); ties are broken secondarily by world `z` (larger `z` is drawn later/on top).
- **`2d` scenes ignore the camera**: entity `x/y` coordinates are screen pixels. `2.5d` / `3d` scenes project the entire world through the camera.

### 7.3 Lighting `light`

```text
light dir=(-0.42,-0.25,0.85) ambient=0.42
```

- `dir=(x,y,z)` (a direction pointing toward the light source, normalized internally) or `x=/y=/z=`; `ambient` is the minimum brightness of unlit surfaces.
- `Stage` normalizes the light direction during construction (a zero vector falls back to `(0,0,1)`); lighting, transmission, and shadow offsets depend only on the normalized direction, so uniformly scaling `dir` does not change pixel output.
- Applied to sliced entities with `lit=true`: normals are Lambert-lit after being rotated by yaw, combined with `StackMaterial` specular / rim / bands and emissive lighting.

### 7.4 Background Operations `backdrop`

Each `backdrop <op> key=...` is drawn to the framebuffer in source order; all coordinate/dimension/phase parameters may be numeric values or quoted expressions (using `t` / `tick`).

| op | Fields | Description |
|---|---|---|
| `gradient` | `[ramp=<name>] [from= to=] [colors=(c1,c2,...)] [x= y= w= h=] [alpha=]` | Vertical gradient; `ramp` uses a named ramp from the selected palette, or use two colors via `from/to` or multiple colors via `colors=(...)`; `ramp` and `colors/from/to` are mutually exclusive; defaults to covering the entire scene |
| `stars` | `[count=48] [seed=0] [y_max=40%H] [speed=0] [color=white]` | Deterministic pseudo-random stars that wrap horizontally according to `lt*speed` and twinkle |
| `glow` | `cx= cy= rx= ry= color= [alpha=255]` | Six layers of concentric elliptical pixel halo |
| `ellipse` | `cx= cy= rx= ry= color= [alpha=255]` | Filled ellipse |
| `rect` | `x= y= w= h= color= [alpha=255]` | Filled rectangle |
| `line` | `x= y= x2= y2= color= [alpha=255] [thick=1]` | Bresenham line |
| `polygon` | `points=(x, y, x, y, ...) color= [alpha=255]` | Even-odd scanline-filled polygon |
| `text` | `x= y= text="..." color= [alpha=255] [scale=1]` | 5×7 bitmap font |
| `event_text` | `x= y= color= [alpha=255] [scale=1]` | Draws the current frame's track event name (`--` when there is no event) |
| `pattern` | `kind=checker\|stripes\|brick x= y= w= h= color= color2= [alpha=255] [scale=8] [speed=0]` | Procedural tiled fill (`scale`=tile size in pixels, `speed`=offset in pixels/second) |
| `clouds` | `[x= y= w= h=] color= [color2=] [count=5] [seed=0] [speed=0] [amp=8] [scale=14] [alpha=255]` | Procedural scrolling cloud band: an outline composed from sine waves + deterministic jitter; `speed` scrolls horizontally, `amp/scale` control undulation and thickness, and `color2` is the shadow color at the cloud base |
| `water` | `[x= y= w= h=] color= [color2=] [speed=0] [amp=2] [step=6] [seed=0] [alpha=255]` | Procedural pixel water: a vertical-gradient base + sine-ripple highlight rows + a few sparkles; `color2` is the highlight color, and `step` is the ripple row spacing |
| `rain` | `[x= y= w= h=] color= [count=90] [speed=90] [amp=18] [step=3] [seed=0] [alpha=180]` | Deterministic raindrops distributed by seed/hash; `speed` is the fall speed, `amp` is wind drift, and `step` is the streak length |
| `snow` | `[x= y= w= h=] color= [count=70] [speed=18] [amp=0] [step=1] [seed=0] [alpha=220]` | Deterministic snowfall: falls with a sine sway; `speed` is the fall speed, `amp` is horizontal drift, and `step>1` draws small dots |

Colors may reference palette keys or `#rrggbb`. `alpha` is 0..255.

### 7.5 Parallax Layers `layer`

```text
layer far parallax=0.3 {
  backdrop glow cx="40+t*7" cy=50 rx=30 ry=9 color=plum alpha=95
}
```

- `layer <name> parallax=<number> { backdrop ... }`: the time variable for all `backdrop` operations inside the layer is scaled to `t * parallax`, so expressions/scrolling/twinkling change with the parallax speed; static operations are unaffected.
- Layers are drawn at their position in the source; `backdrop` and `layer` share the same ordered drawing queue.

### 7.6 Entities `entity`

```text
entity plinth model=plinth at=(0,4,0) scale=2 spacing=1 sort_bias=-10000 shadow=0 outline=false
entity gold0 model=gold_orb at=(-48,-22,4.5) scale=2 spacing=0.82 shadow=10 specular=0.55 shine=12 rim=0.18 bands=0
entity hero clip=hero_walk at=(14,14,0) scale=3 shadow=7 lit=false
```

Fields:

- References: `model=<name>` (sliced model), `sprite=<name>` (single-frame billboard), `clip=<name>` (sprite clip → billboard animation, or model clip → sliced frame animation), `rig=<name>` (hierarchical sliced body, 2.5D/3D), `art=<name>` (compositional Indexed Art, 2D-only and mutually exclusive with the other references).
- Art rectangle: `size=(w,h)` sets the 2D output dimensions; `profile=16|32|64` selects the palette tier, while `variant` and `seed` are deterministic inputs. See [§2.1](#21-compositional-indexed-art-assets-art) for the full contract.
- Coordinates: `at=(x,y[,z])`, `at=(x=..., y=..., z=...)`, or separate `x= y= z=`; all accept expressions/numbers.
- Transforms: `yaw= pitch= roll= sway_x= sway_phase=` (expressions); `pitch/roll` apply only to sliced models (tilting each slice), while billboards sway horizontally using `sway_x*sin(sway_phase)*scale`.
- Scaling: `scale=` (an expression, rounded to an integer ≥1), `spacing=` (slice-by-slice layer elevation; ignored in 2D).
- Shadows: `shadow=<radius>` (in world-pixel units, projected with `zoom`), `shadow_alpha=0..255`; in 2.5D/3D, a two-layer projected shadow ellipse is drawn at the entity's base height before the entity. The offset follows the ground projection of the normalized light direction, `(-n.x/n.z, -n.y/n.z)`, so it depends only on the light direction, not the vector's length.
- Ordering: `sort_bias=<number>` is added to the primary painter-depth key (`ry`); ground/plinths use large negative values (such as `-10000`) to ensure they are drawn first. Ties on the primary key are broken secondarily by world `z`, with larger `z` drawn later/on top; ties on both the primary key and `z` preserve declaration order (stable sorting).
- Lighting/outlines: `lit=true|false`, `outline=true|false` (`outlined` is synonymous), `outline_color=<color>`. Entity-level `outline_color` works in 2D/2.5D/3D; in 3D, omitting it falls back to the scene's default ink color.
- 2D only: `flip_x=true|false`; 2D `x,y` are the sprite's top-left screen coordinates; `lit/shadow/pitch` are not used.

Spatial modes:
- **`space=2d`**: entities must be `art`, `sprite`, or sprite `clip` assets; they are drawn in declaration order in screen space; `outline` uses a 1px outer outline with compositing.
- **`space=2.5d`**: an oblique/top-down/iso `Stage`: sliced models and billboard sprites share world coordinates, painter-depth sorting, and projected shadows; a billboard's bottom center sits at its projected ground point, with its pixels facing the screen.
- **`space=3d`**: the same `Stage`, typically combined with a `camera orbit` turntable + `StackMaterial` lighting.

### 7.7 Timeline Events `track`

```text
track hero events { 0 "WALK" 1 1 "STEP" 2 }
```

- `track <entity> events { <frame> "<name>" <value> ... }`: binds events to the current clip frames of an entity; `frame` is the clip frame index, and `value` is an integer payload.
- Events are evaluated **statelessly**: at any time `time`, `frame_at(time, durations, loop_mode)` first determines the entity's current frame, then the events on that frame are activated; the `event_text` background operation draws the current active event name (when there are multiple tracks, the last one takes effect).
- Engine-level stateful event queues/callbacks are still provided by `Timeline` / `AnimTrack` in `timeline.mbt`; the `.pxs` v0 `track` is a declarative frame-event view that supports random access by time.

### 7.8 Expressions

Parameters that need dynamic values in entities/cameras/backgrounds may be written as quoted expression strings or directly as numeric values:

- Literals/constants: numbers, `pi`;
- Variables: `t` (seconds, Double), `tick` (60Hz integer tick, `floor(t*60)`);
- Operators: `+ - * /` and parentheses (precedence: `* /` > `+ -`, with unary `+ -` supported);
- Functions: `sin cos tan abs floor sqrt min max clamp(x,lo,hi) pow(x,y)`;
- Division by zero evaluates to 0; unknown variables/functions produce a positioned error during parsing.

Examples: `"0.12 + 0.38 * sin(t * 0.34)"`, `"146 + 42 * sin(t * 0.8)"`, `"107 - abs(sin(t * 3.0)) * 11"`.

### 7.9 Physics `physics` Blocks

```text
physics {
  gravity=120
  bounds=(-56,56,-38,38,0,92)
  ball entity=b0 radius=8 restitution=0.82 velocity=(18,12,6)
  ball entity=b1 radius=8 restitution=0.82 velocity=(-16,10,12)
}
```

- Available only in `space=2.5d` / `space=3d` scenes; each scene may contain at most one `physics` block.
- `gravity=<number>` (default 120, must be ≥ 0); `bounds=(xmin,xmax,ymin,ymax,zmin,zmax)` (default `(-60,60,-40,40,0,90)`, with min < max on every axis).
- `ball entity=<entity> radius=<r> restitution=<e> velocity=(vx,vy,vz)`:
  - The target entity must exist and be a 2.5D/3D entity; the same entity may be declared only once.
  - The initial sphere center is the value of that entity's `at=(x,y,z)` expression at `t=0`; the initial velocity is evaluated at compile time.
  - `radius` is the collision radius in world units (must be > 0), and `restitution` is the bounce coefficient in 0..1 (values outside this range are clamped).
  - Equal-mass 3D spheres: gravity, elastic collisions with all six boundary faces, sphere-sphere separation, and normal impulses (`PhysicsWorld`).
- Fixed timestep `dt = 1/60s`; physical state is independent for each loaded scene handle. Physics replays fixed steps from the initial state at the requested absolute time; rewind resets and replays rather than retaining old state, so the same absolute time and parameters produce a deterministic result.
- A physics entity's position in the `Stage` is written every frame as `(ball.x, ball.y, ball.z - radius*0.85)`; the entity's `yaw/pitch/roll/scale/spacing/sway/shadow/lit/material` are still evaluated normally from expressions; the entity's `x/y/z` expressions are used only to determine the initial sphere center.

### 7.10 Particle `particle` Blocks

```text
particle fireflies {
  count=24
  seed=5
  life=2.4
  origin=(160,124)
  spawn=(72,18,0)
  velocity=(0,-3,0)
  spread=(8,7,0)
  gravity=(0,0,0)
  size=1
  halo=4
  color=yellow
  color2=lime
  alpha=210
  layer=front
}
```

- Scene-level particle emitters (available in `space=2d / 2.5d / 3d`). Particles use a **stateless closed-form loop**: each particle `i` uses a deterministic hash to select its phase (`age = (t + phase*life) mod life`), spawn jitter, and velocity jitter; each time `t` is evaluated independently, and repeated renders at the same time are identical.
- Fields:
  - `count=1..4096`, `seed=<int>`, `life=<seconds, >0>`, `size=1..64` (>1 draws squares centered on the projected point), `halo=<pixels, 0..>` (>0 adds a radial pixel halo);
  - `origin=(x,y[,z])`: emitter center (an expression, which may use `t/tick`); in 2D these are screen-pixel coordinates, while in 2.5D/3D they are world coordinates projected through the current `OrbitCamera`;
  - `spawn=(rx,ry,rz)` / `radius=(...)`: deterministic jitter of the spawn position within ±spawn;
  - `velocity=(vx,vy,vz)`, `spread=(sx,sy,sz)`: base velocity and deterministic jitter ranges;
  - `gravity=(ax,ay,az)`: constant acceleration (projectile motion/buoyancy/wind);
  - `color=` / `color2=`: gradient from the initial color to the final color over lifecycle `u`; `alpha=<0..255 expression>` (then multiplied by `sin(pi*u)` for fading in and out);
  - `layer=front|back` (default `front`): the `back` layer is drawn before entities (and can be occluded by them), while the `front` layer is drawn after entities.
- Position formula: `pos = origin + spawn_jitter + (velocity + spread_jitter)*age + 0.5*gravity*age²`.

### 7.11 Screen Post-Processing `effect` Blocks

```text
effect {
  vignette=42
  scanlines=8
  tint=orange
  tint_alpha=30
}
```

- Each scene may contain at most one `effect` block, applied pixel by pixel after all scene content (including front particles) has been drawn.
- All fields are expressions (which may use `t` for breathing/flickering):
  - `vignette=<0..255>`: radial vignette based on the ellipse-normalized radius `r²=nx²+ny²`; darkening increases outward starting at `r²>0.35`, with a maximum darkening of 85%;
  - `scanlines=<0..255>`: scanlines that darken odd rows proportionally (up to 55%);
  - `tint=<color>` + `tint_alpha=<0..255>`: blends the full screen toward the specified color;
- The original pixel alpha is preserved; pixels with `alpha=0` are skipped.

### 7.12 Indexed Output Profiles

```text
scene keyframe 256x224 space=2.5d
  profile=indexed_dither palette=journey color_budget=32 quantization=palette_bayer4 {
  backdrop gradient ramp=sky
  ...
}
```

- `legacy`: the default; performs no final quantization and preserves the previous RGBA behavior.
- `indexed`: maps the finished render to the selected palette; `indexed_dither` uses deterministic Bayer4 dithering.
- `rgb565`: quantizes each channel to 5/6/5 bits, suitable as a retro true-color output path.
- `color_budget` is the maximum number of unique RGB values among final non-transparent pixels; an `indexed` palette's unique color count may not exceed this value.
- Quantization occurs strictly after `effect`, so tint, vignette, and scanline effects are also subject to the final color budget.
- After quantization, `pf.dsl.pixels(handle)` still returns a compatible RGBA view; `pf.dsl.indices(handle)` returns packed 4/8bpp indices, `pf.dsl.palette(handle)` / `pf.dsl.paletteCount(handle)` return the active palette, and `pf.dsl.uniqueColors(handle)` returns the final unique RGBA count. `indices` uses 4bpp for 1..16 active colors and 8bpp for 17..256.
- `legacy` has no indexed output: `paletteCount` / `uniqueColors` return 0 and `palette` is empty; do not treat `indices` as legacy framebuffer data. Every getter returns a borrowed view, so reacquire it after the next render or WASM memory growth.

### 7.13 Cross-File Asset Libraries `library` / `import`

A library file begins with `library <name>` and contains only top-level `palette / art / sprite / material / model / rig / clip` declarations, with no `scene`:

```text
// assets/common.pxs
library common
palette theme { ink #1a1c2c cyan #41a6f6 white #f4f4f4 }
model orb {
  sphere size=7 slices=7 colors=(cyan,cyan,white,white)
  normals
}
```

A scene file declares `import <name>`, after which it may reference assets from the library:

```text
// scene.pxs
import common
scene demo 160x120 space=3d {
  camera orbit origin=80,86 yaw="t*0.4" elevation=0.7 zoom=1 target=0,0
  light dir=(-0.4,-0.3,0.86) ambient=0.45
  backdrop gradient from=ink to=ink
  entity orb model=orb at=(0,0,8) scale=2 spacing=0.8 outline=true
}
```

- The host first compiles a library with `pf.dsl.loadLibrary(source)`, yielding a handle in 1..32; it then compiles the scene with `pf.dsl.load(source, { library })` or `pf.dsl.load(source, { libraries, sceneIndex })`. Dependencies must be loaded first; `pf.dsl.loadLibrary(source, { libraries })` injects already-loaded nested dependencies.
- The `import` name must exactly match the library handle's `library <name>`; a missing library or name mismatch produces a `line:col` diagnostic.
- Library assets are copied by reference into the current Compiler during scene compilation; the scene may continue to declare local assets. Imported and local assets share a namespace, and duplicate names are an error. `art` assets participate in library snapshots and imports with document-wide name/origin validation and diamond-dependency deduplication by asset identity.
- Nested imports are supported: dependency libraries must already be loaded, and compiling a new library flattens its dependencies into its own snapshot. Cycles and forward references are excluded by load order; self-import is an error.

```text
// assets/leaf.pxs
library leaf
import common
model bloom {
  sphere size=8 slices=8 colors=(cyan,cyan,white,white)
  normals
}
```

Public API calls (using a `pf` already initialized via `loadPixelFoundry()`):

```js
const common = pf.dsl.loadLibrary(commonSource);
const leaf = pf.dsl.loadLibrary(leafSource, { libraries: [common] });
const scene = pf.dsl.load(sceneSource, { libraries: [leaf] });
```

### 7.14 Closed Generators `generator`

`generator` is the scene-level full-screen generation entry point. Operation names, field names, and field types form a closed set; unknown operations, unknown fields, missing required fields, and type mismatches produce `line:col` diagnostics at load time. Field values are typed literals or scene-parameter references, not arbitrary expressions.

```text
scene blackhole 320x180 space=2d {
  params {
    number mass = 1.0 min=0.4 max=1.8 step=0.05
    number spin = 0.6 min=-1 max=1 step=0.05
    number seed = 17 min=0 max=9999 step=1
  }
  generator blackhole {
    mass = mass
    spin = spin
    seed = seed
  }
}
```

Operations and fields in the current contract:

| File / family | Operation | Fields |
|---|---|---|
| `demo/scenes/labs.pxs` | `turntable`, `slice_lab`, `sprite_tokens`, `four_view_forge`, `rig_lab`, `palette_blend`, `pattern_lab`, `snapshot_lab`, `timeline_lab`, `math_graphics`, `field_kit`, `warp_graph`, `curve_core`, `sdf_atlas`, `slice_pbr`, `transmittance`, `fourier_contour`, `grammar_turtle`, `grid_laplacian`, `projective_geometry`, `fractal_flames`, `pixel_hq` | All take `seed: number` and `speed: number` |
| `demo/scenes/showcase_native.pxs` | `showcase_studio`, `showcase_gallery`, `showcase_orrery`, `showcase_physics`, `showcase_atmosphere`, `showcase_solar`, `showcase_city` | All take `speed: number` and `phase: number` |
| `demo/scenes/3d_blackhole.pxs`; reused by the Showcase blackhole scene | `blackhole` | `mass: number`, `spin: number`, `seed: number` |
| `demo/scenes/creature_foundry.pxs` | `creature_lab` | `view`, `creature`, `clip`, `action`, `effect`, `yaw`, `style`, `tones`, `status`, `status_intensity`, `seed`, with fields selected by `view` |
| `demo/scenes/vfx_foundry.pxs` | `vfx_gallery` | `category`, `page`, `selected`, `seed`, `clarity` |
| `demo/scenes/vfx_foundry.pxs` | `vfx_inspector` | `effect`, `seed` |

The `showcase_*` operations are the closed path used by the native Showcase card family to preserve frozen native pixels; `speed` scales time and `phase` adds a time offset. `3d_material_matrix/3d_solar/3d_atmosphere/3d_city/3d_rotunda.pxs` remain DSL gallery examples, not pixel-exact native replacements. The Showcase blackhole scene reuses `blackhole`; there is no `showcase_blackhole` operation.

`art_sand_ruins.pxs` no longer uses a generator; Indexed Art is composed from the typed `art` asset and ordinary 2D entities in [§2.1](#21-compositional-indexed-art-assets-art). `generator indexed_art` has been removed.

`creature_lab` field contract:

- `view = stage|pipeline|motion|palette|action|effect`.
- `creature = traveler|fox|bird|koi|beetle|sapling|serpent|mirehopper|veilwing|gatekeeper`.
- `clip = idle|walk`; `action = strike|pounce|dive|dash|charge|seed_shot|serpent_strike|croak|wing_slash|ground_slam`; `effect = hit_spark|sword_slash|shield_block|frost_nova|lightning|fire_pillar`.
- `yaw` is an angle; `style` is 0..7; `tones` is 2..5; `status` is 0..4; `status_intensity` is 0..1; `seed` is an integer.
- `stage` / `pipeline` use `creature/clip/yaw/style/tones`; `motion` uses `creature/style/tones`; `palette` uses `creature`; `action` uses `creature/action/yaw/style/tones/status/status_intensity`; `effect` uses `effect/seed`. Fields that do not apply must be omitted.

`vfx_gallery.category` accepts `critters/fire/water/weather/ice/lightning/arcane/holy/shadow/nature/scifi/ui/transitions/moves/melee/impacts/projectiles/status/spawn/pickups/all`; `page` is a 0-based page number, `selected` and `vfx_inspector.effect` are effect ids in 0..243, `seed` is an integer, and `clarity` is `0` (reference 1×) or `1` (enlarged 2×). Clarity changes only the VFX gallery layout and VFX display mode, not the style of other native capability samples.

These generators are the full-screen integration path for Labs, native Showcase, Creature, and VFX. Indexed Art now uses typed `art` assets and Stage entity dispatch; typed `creature/vfx` asset declarations remain planned.

### 7.15 Time, Seed, and Determinism

- `pf.dsl.render(handle, timeMs)` accepts absolute milliseconds; expressions use `t = timeMs / 1000` and `tick = floor(t * 60)`. The renderer does not read the wall clock.
- Determinism is family-specific; do not assume every generator is a pure absolute-time function. For the same scene, parameters, and seed, the same sequence of render calls produces the same result. Parameter changes take effect only through `setParams`; seed is an explicit input, not hidden random state.
- `particle`, background weather, expression animation, and VFX/Creature pure-function frames are random-access by absolute time; the same seed and time reproduce the same result. The host advances `timeMs` when animation is desired.
- DSL `physics` replays absolute time from the initial state in fixed 1/60s steps. Rewind replays those fixed steps rather than retaining old physical state, so determinism follows from absolute time and parameters.
- Labs `timeline` intentionally preserves native sequential-state semantics: forward delta is clamped to 0.05s, and rewind resets state. Native Showcase and Labs timing semantics follow their respective native paths.
- Labs and the seven `showcase_*` operations use `speed` to scale generator time; those operations use `phase` to add a time offset. The demo controller may configure per-scene `fps` / `quantize`, but quantization controls when a redraw occurs, not the absolute `timeMs` received by WASM.

## 8. Error Diagnostics and Limits

- Syntax/validation errors include `line:col: message` (1-based); when loading fails, the wasm error buffer contains the diagnostic text.
- The compiler aggregates independent duplicate-declaration, import-name, and duplicate-entity errors, with one diagnostic per line; lexing/parsing remains fail-first.
- Parameter validation: duplicate `params` blocks and parameter names, reserved names, non-finite numbers, `min > max`, non-positive `step`, empty/duplicate enums, enum defaults outside the list, and unknown parameter references are errors. `setParams` validates a complete batch before committing it.
- Generator validation: operations and fields must belong to the closed sets above; field types, enum members, numeric ranges, and `view` combinations must be valid. Do not parse generator fields in JavaScript with string concatenation or regular expressions.
- `.pxs` parsing, validation, compilation, expression evaluation, and normal rendering all happen inside MoonBit/wasm; JavaScript only passes source, reads `describe` metadata, calls `setParams`, and reads framebuffers.
- Optional CLI preflight: `node engine/scripts/preflight.mjs --all` recursively loads library dependencies, then compiles, renders, and destroys handles for each scene in every `demo/scenes/**/*.pxs` file (including `library`/`import` declarations with indentation or trailing comments). It reports file, scene, and library counts; file paths may also be supplied.
- Limits: 65536 bytes in the buffer for a single source file; at most 32 loaded scene handles and 32 asset-library handles at once; expressions have a full-AST depth limit of 128 levels (including unary/left-associative binary chains); slices/carve and built-in shapes share a 256×256×64 allocation budget; rain `step` visits only visible rows; weather `count=0` disables the effect; a source file may contain multiple `scene` blocks (each with independent dimensions/space/camera/entities/physical state, sharing top-level assets); resolution is 1..2048; only the declarative statements described above are supported (no user functions/conditionals/loops; cross-file assets are explicitly loaded via `library/import`).
- Allocation safety: the compiler tracks a cumulative accounting cap of 256 MiB, with a 128 MiB peak cap for generating a single asset/scene; resident accounting for loaded scenes and asset libraries is capped at 256 MiB in total and is returned when handles are destroyed. The parse cache holds at most 16 entries / 2 MiB and may cache successful or failed results, but only immutable ASTs are reused; scenes, Stages, cameras, physics worlds, and framebuffers are always recreated.
- Safety limits: sliced shapes are at most `256x256x64`; background stars/rain/snow/clouds counts are `0..4096`; pattern scale/thickness is `1..64`; particle count is `1..4096`, size is `1..64`, and halo is `0..64`; a physics sphere's diameter must be smaller than the smallest bounds span.
- Expression functions strictly check argument counts, with a nesting-depth limit of 128; oversized dimension literals produce an error rather than wrapping around as integers.
- Top-level asset names and scene entity names must be unique; duplicate declarations produce a `line:col` diagnostic.
- Expressions depend only on `t` / `tick`, with no hidden clock; repeated renders at the same time produce identical results.

## 9. Public API and Internal ABI Boundary

The public npm package `pixel-foundry` exports only `loadPixelFoundry` (also available as a default import). The loaded object contains only `pf.version` and `pf.dsl`:

- `pf.dsl.loadLibrary(source, options?)` / `destroyLibrary(handle)`;
- `pf.dsl.load(source, options?)` / `sceneCount(source)`;
- `pf.dsl.describe(handle)` / `setParams(handle, values)`;
- `pf.dsl.render(handle, timeMs)`;
- `pf.dsl.pixels(handle)` / `indices(handle)` / `palette(handle)` / `paletteCount(handle)` / `uniqueColors(handle)`;
- `pf.dsl.size(handle)` / `imageData(handle)`;
- `pf.dsl.destroy(handle)` / `error()`.

`load` and `loadLibrary` return `0` on source-loading failure; call `error()` afterward for diagnostics. Handle semantics for `describe`, `setParams`, getters, and `destroy` are covered in the [Usage Guide](USAGE.en.md). The public package does not provide `pf.raw`, `pf.memory`, `pf.creature`, `pf.vfx`, or other facades.

The separate internal package `pixel-foundry-wasm` provides raw WASM: `loadRawPixelFoundry()` returns `{ raw, memory }`. Raw export tables, pointer/memory ownership, and calling order belong to [Internal ABI](INTERNAL-ABI.md), not the public application API.
