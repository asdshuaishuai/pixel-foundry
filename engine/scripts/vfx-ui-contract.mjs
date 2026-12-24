// Source-level UI reuse contract: VFX cards contain exact-time cursors and
// event labels, so the generic controller must not quantize their redraw clock.
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { loadPxsManifest, validatePxsManifest } from './pxs-manifest-contract.mjs';

const demoDir = resolve(dirname(fileURLToPath(import.meta.url)), '../../demo');
const controller = await readFile(resolve(demoDir, 'pxs-app.js'), 'utf8');
const manifest = await loadPxsManifest(demoDir);
await validatePxsManifest(manifest, demoDir);

assert.ok(controller.includes('scene.timeMs += delta'), 'controller no longer advances exact timeMs');
assert.ok(controller.includes('const renderTimeMs = scene.timeMs - scene.chapter.startMs'), 'render no longer maps sequence time to local chapter time');
assert.ok(controller.includes('pf.dsl.render(scene.handle, renderTimeMs)'), 'render no longer receives isolated chapter time');
assert.ok(controller.includes('if (scene.definition.quantize)'), 'controller has no explicit per-scene quantization gate');
assert.equal(/if\s*\([^)]*tick[^)]*===[^)]*lastTick[^)]*\)\s*return/.test(controller), false, 'controller uses a tick-only early return');

// Select by regression/clock metadata rather than the removed `vfx: {}`
// manifest section. The union also catches an exact-clock card accidentally
// lost from the VFX golden group.
const vfxGoldenCards = manifest.scenes.filter((scene) => scene.goldenGroup === 'vfx');
const exactClockCards = manifest.scenes.filter((scene) => scene.clock === 'exact');
const selectedCards = [...new Map(
  [...vfxGoldenCards, ...exactClockCards].map((scene) => [scene.id, scene]),
).values()];
assert.deepEqual(vfxGoldenCards.map((scene) => scene.id).sort(), ['vfxGallery', 'vfxStage'], 'VFX golden metadata must select the gallery and inspector');
for (const scene of vfxGoldenCards) {
  assert.equal(scene.clock, 'exact', `${scene.id}: VFX cards must redraw at exact timeMs`);
  assert.equal(scene.quantize, false, `${scene.id}: VFX cards must disable quantization`);
}
for (const scene of selectedCards) {
  assert.notEqual(scene.quantize, true, `${scene.id}: exact-clock card must not opt into tick quantization`);
  assert.equal(scene.sequence, undefined, `${scene.id}: exact-clock card must not use a chapter sequence`);
}

console.log(`VFX UI CONTRACT OK: ${vfxGoldenCards.length} VFX cards selected by metadata; exact timeMs reaches redraw; quantization is opt-in`);
