# Third-party notices

[English](#) · [中文](THIRD-PARTY-NOTICES.zh-CN.md)

Pixel Foundry itself is licensed under Apache License 2.0; see
[`../LICENSE`](../LICENSE). Third-party references below retain their own
licenses and attribution.

Pixel Foundry's creature acting and effects research references the following
MIT-licensed work. Implementations in Pixel Foundry are original MoonBit
adaptations of the documented techniques, not imported JavaScript modules.

## Pixelfx

- Project: https://github.com/patch-gg/pixelfx
- Copyright (c) 2026 Patch
- Copyright (c) 2026 Hugo Duprez

Pixel Foundry's original MoonBit effect library adapts the documented ideas of
pure time-based effects, named event timelines, a separate 30 fps effect clock,
additive light, analytic particles, and event-aligned visual QA. The independent
VFX Foundry registry reimplements the full public effect catalog as original,
source-faithful MoonBit recipes across 21 categories. The creature gallery ports
the reference silhouettes, scene layers and motion using original geometry and
palettes; no Pixelfx sprite arrays or JavaScript modules are bundled.

Pixel Foundry's original MoonBit creature bases adapt the documented ideas of
silhouette-first overlapping masses, fixed joint hierarchies, travelling spine
waves, phase-lagged secondary motion, tiny facial animation, and botanical
leaf/petal shaping. All geometry, animation keys, palettes and MoonBit code are
original; no Pixelfx sprite arrays or JavaScript modules are bundled.

Pixelfx credits two upstream sources adapted by its own `src/core/sim.js` and
`src/core/act.js`:

### Sprite Fusion pixel-art VFX

- https://www.spritefusion.com/pixel-art-vfx
- Copyright (c) 2026 Hugo Duprez
- Referenced for particle roles, light falloff, impact choreography, and
  simulated debris.

### Hollow Crown

- https://github.com/rehan-remade/hollow-crown
- Copyright (c) 2026 rehan-remade
- Referenced for 12 fps pose holds, hit-stop, camera shake, and spring target
  reactions.

## MIT License

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in
all copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
THE SOFTWARE.
