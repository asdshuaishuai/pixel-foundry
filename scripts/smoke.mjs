// Node smoke test for pkg/index.js: loads the wasm, renders all demo scenes,
// exercises the JS-facing canvas drawing API and verifies pixels.
import { loadPixelFoundry, rgba } from '../pkg/index.js';

const pf = await loadPixelFoundry(new URL('../pkg/pixel_foundry.wasm', import.meta.url));
console.log('pixel-foundry-wasm', pf.version);
console.log('surfaces', pf.size('scene'), pf.size('lab'), pf.size('tokens'), pf.size('forge'), pf.size('rig'), pf.size('timeline'), pf.size('canvas'));

pf.render(1234);
const scene = pf.pixels('scene');
let opaque = 0;
for (let i = 3; i < scene.length; i += 4) if (scene[i] !== 0) opaque++;
if (opaque < 50000) throw new Error(`scene render looks empty (${opaque})`);
const forge = pf.pixels('forge');
let forgeOpaque = 0;
for (let i = 3; i < forge.length; i += 4) if (forge[i] !== 0) forgeOpaque++;
if (forgeOpaque < 40000) throw new Error(`forge render looks empty (${forgeOpaque})`);
const rig = pf.pixels('rig');
let rigOpaque = 0;
for (let i = 3; i < rig.length; i += 4) if (rig[i] !== 0) rigOpaque++;
if (rigOpaque < 25000) throw new Error(`rig render looks empty (${rigOpaque})`);
const blend = pf.pixels('blend');
let blendOpaque = 0;
for (let i = 3; i < blend.length; i += 4) if (blend[i] !== 0) blendOpaque++;
if (blendOpaque < 35000) throw new Error(`blend render looks empty (${blendOpaque})`);
const pat = pf.pixels('pattern');
let patOpaque = 0;
for (let i = 3; i < pat.length; i += 4) if (pat[i] !== 0) patOpaque++;
if (patOpaque < 40000) throw new Error(`pattern render looks empty (${patOpaque})`);
const snap = pf.pixels('snapshot');
let snapOpaque = 0;
for (let i = 3; i < snap.length; i += 4) if (snap[i] !== 0) snapOpaque++;
if (snapOpaque < 35000) throw new Error(`snapshot render looks empty (${snapOpaque})`);
const tlPix = pf.pixels('timeline');
let tlOpaque = 0;
for (let i = 3; i < tlPix.length; i += 4) if (tlPix[i] !== 0) tlOpaque++;
if (tlOpaque < 35000) throw new Error(`timeline render looks empty (${tlOpaque})`);

pf.canvas
  .clear(rgba(10, 20, 30))
  .fillRect(10, 10, 20, 20, rgba(255, 0, 0))
  .line(0, 0, 50, 50, rgba(0, 255, 0), 2)
  .circle(128, 128, 20, rgba(0, 0, 255), true);
pf.canvas.polygon([10, 110, 100, 110, 10, 180], rgba(255, 255, 0), true);
pf.canvas.strokeRect(140, 140, 40, 40, rgba(255, 255, 255), 2).floodFill(160, 160, rgba(255, 0, 255));
pf.canvas.text(10, 200, 'A', rgba(0, 255, 255), 2);
const cp = pf.pixels('canvas');
const pixel = (x, y) => Array.from(cp.slice((y * 256 + x) * 4, (y * 256 + x) * 4 + 4));
if (pixel(25, 12)[0] !== 255) throw new Error('fillRect failed');
if (pixel(128, 128)[2] !== 255) throw new Error('circle failed');
if (pixel(20, 130)[0] !== 255 || pixel(20, 130)[1] !== 255) throw new Error('polygon failed');
if (pixel(160, 160)[0] !== 255 || pixel(160, 160)[2] !== 255) throw new Error('floodFill failed');
if (pixel(12, 200)[0] !== 0 || pixel(12, 200)[2] !== 255) throw new Error('text failed');
if (pf.canvas.textWidth('AB', 2) !== 22) throw new Error('textWidth failed');
console.log('SMOKE OK: scene', opaque, 'opaque pixels; canvas bg', pixel(0, 255).join(','), 'red', pixel(25, 12).join(','), 'blue', pixel(128, 128).join(','));

// ===== Handle-based SDK smoke tests =====
const RED = rgba(255, 0, 0);
const GREEN = rgba(0, 255, 0);
const BLUE = rgba(0, 0, 255);

// Surface handles
const s = pf.surface.create(16, 16);
if (!s || pf.surface.width(s) !== 16 || pf.surface.height(s) !== 16) throw new Error('surface.create failed');
if (pf.surface.pixels(s).length !== 16 * 16 * 4) throw new Error('surface.pixels length failed');
pf.surface.clear(s, BLUE);
pf.surface.fillRect(s, 2, 2, 4, 4, RED);
pf.surface.setPixelMode(s, 0, 0, GREEN, 1);
if (pf.surface.getPixel(s, 2, 2) !== RED) throw new Error('surface.fillRect failed');
if (pf.surface.getPixel(s, 0, 0) !== rgba(0, 255, 255)) throw new Error('surface.setPixelMode ADD failed');
pf.surface.polygon(s, [8, 8, 14, 8, 8, 14], GREEN, true);
if (pf.surface.getPixel(s, 9, 9) !== GREEN) throw new Error('surface.polygon failed');

// Sprite handles + sheet slicing
const sp = pf.sprite.create(2, 2);
pf.sprite.setPixel(sp, 0, 0, RED);
pf.sprite.setPixel(sp, 1, 0, GREEN);
if (pf.sprite.getPixel(sp, 0, 0) !== RED) throw new Error('sprite.setPixel failed');
if (pf.sprite.pixels(sp).length !== 4) throw new Error('sprite.pixels length failed');
const dst = pf.surface.create(8, 8);
pf.sprite.draw(dst, sp, 1, 1, { scale: 2 });
if (pf.surface.getPixel(dst, 1, 1) !== RED || pf.surface.getPixel(dst, 3, 1) !== GREEN) throw new Error('sprite.draw failed');
const sheet = pf.sprite.create(4, 2);
pf.sprite.setPixel(sheet, 0, 0, RED);
pf.sprite.setPixel(sheet, 2, 0, GREEN);
const frame1 = pf.sprite.sheetFrame(sheet, 2, 1, 1);
if (pf.sprite.getPixel(frame1, 0, 0) !== GREEN) throw new Error('sprite.sheetFrame failed');

// Animation handles
const anim = pf.anim.create([0.1, 0.2], 0);
if (pf.anim.frameCount(anim) !== 2) throw new Error('anim.create failed');
pf.anim.advance(anim, 0.15);
const astate = pf.anim.state(anim);
if (astate.index !== 1 || !astate.playing || astate.done) throw new Error('anim.advance/state failed');
if (Math.abs(astate.totalDuration - 0.3) > 1e-9) throw new Error('anim.totalDuration failed');
if (pf.anim.indexAt(anim, 0.05) !== 0) throw new Error('anim.indexAt failed');
pf.anim.pause(anim);
if (pf.anim.playing(anim)) throw new Error('anim.pause failed');
const animOnce = pf.anim.createEqual(2, 10, 1);
pf.anim.advance(animOnce, 0.25);
if (!pf.anim.done(animOnce)) throw new Error('anim.createEqual ONCE failed');

// SliceStack handles
const stack = pf.stack.create(2, 1, 2);
pf.stack.set(stack, 0, 0, 0, RED);
pf.stack.set(stack, 0, 1, 0, RED);
pf.stack.set(stack, 1, 0, 0, GREEN);
pf.stack.set(stack, 1, 1, 0, GREEN);
pf.stack.buildNormals(stack);
pf.stack.setEmissive(stack, 1, 0, 0, 255);
if (!(pf.stack.getNormal(stack, 0, 0, 0) !== 0)) throw new Error('stack.buildNormals failed');
if (pf.stack.getEmissive(stack, 1, 0, 0) !== 255) throw new Error('stack.setEmissive failed');
if (pf.stack.pixels(stack).length !== 2 * 1 * 2) throw new Error('stack.pixels length failed');
const sdst = pf.surface.create(12, 12);
pf.stack.drawLit(sdst, stack, { x: 5.5, y: 5.0, squash: 1, spacing: 1, scale: 1, lightX: 0, lightY: 0, lightZ: 1, ambient: 1 });
if (pf.surface.getPixel(sdst, 5, 5) !== RED) throw new Error('stack.drawLit failed');
const scratch = pf.surface.create(12, 12);
pf.stack.drawOutlined(sdst, scratch, stack, { x: 5.5, y: 5.0, squash: 1, spacing: 1, scale: 1, outlineColor: BLUE });
if (pf.surface.getPixel(sdst, 5, 4) !== GREEN) throw new Error('stack.drawOutlined stack pixel failed');
if (pf.surface.getPixel(sdst, 5, 3) !== BLUE) throw new Error('stack.drawOutlined outline failed');

// Four-view carve via sprite handles
const top = pf.sprite.create(2, 2), side = pf.sprite.create(2, 2), front = pf.sprite.create(2, 2), back = pf.sprite.create(2, 2);
for (let i = 0; i < 2; i++) {
  for (let j = 0; j < 2; j++) {
    pf.sprite.setPixel(top, i, j, RED);
    pf.sprite.setPixel(side, i, j, RED);
    pf.sprite.setPixel(front, i, j, RED);
    pf.sprite.setPixel(back, i, j, RED);
  }
}
const carved = pf.stack.carveFourViews(top, side, front, back);
if (pf.stack.width(carved) !== 2 || pf.stack.count(carved) !== 2) throw new Error('stack.carveFourViews failed');
if (pf.stack.get(carved, 0, 1, 1) !== RED) throw new Error('stack.carveFourViews content failed');

// StackClip handles
const st2 = pf.stack.create(2, 1, 1);
pf.stack.set(st2, 0, 0, 0, BLUE);
pf.stack.set(st2, 0, 1, 0, BLUE);
const clip = pf.clip.create([stack, st2], [0.1, 0.2], 0);
if (pf.clip.frameCount(clip) !== 2) throw new Error('clip.create failed');
if (pf.clip.indexAt(clip, 0.15) !== 1) throw new Error('clip.indexAt failed');
const cdst = pf.surface.create(12, 12);
pf.clip.draw(cdst, clip, 0.15, { x: 5.5, y: 5.0, squash: 1, spacing: 0, scale: 1 });
if (pf.surface.getPixel(cdst, 5, 5) !== BLUE) throw new Error('clip.draw failed');

// Destroy handles: invalid handles report 0 / throw for pixel access
pf.surface.destroy(s);
if (pf.surface.width(s) !== 0) throw new Error('surface.destroy failed');
pf.sprite.destroy(sp);
if (pf.sprite.width(sp) !== 0) throw new Error('sprite.destroy failed');
pf.anim.destroy(anim);
pf.anim.destroy(animOnce);
if (pf.anim.frameCount(anim) !== 0) throw new Error('anim.destroy failed');
pf.stack.destroy(stack);
pf.stack.destroy(st2);
pf.stack.destroy(carved);
if (pf.stack.width(stack) !== 0) throw new Error('stack.destroy failed');
pf.clip.destroy(clip);
if (pf.clip.frameCount(clip) !== 0) throw new Error('clip.destroy failed');
pf.surface.destroy(dst);
pf.surface.destroy(sdst);
pf.surface.destroy(cdst);
pf.surface.destroy(scratch);
pf.sprite.destroy(sheet);
pf.sprite.destroy(frame1);
pf.sprite.destroy(top);
pf.sprite.destroy(side);
pf.sprite.destroy(front);
pf.sprite.destroy(back);
console.log('SDK handles OK: surface/sprite/anim/stack/carve/clip');

// ===== .pxs DSL: parsed/compiled/rendered entirely inside wasm =====
import { readFile } from 'node:fs/promises';
const raw = pf.raw;
const dslBufferPtr = raw.pf_dsl_buffer();
const dslBufferCap = raw.pf_dsl_buffer_cap();

function dslErrorMessage() {
  const ep = raw.pf_dsl_error_ptr();
  const el = raw.pf_dsl_error_len();
  return new TextDecoder().decode(new Uint8Array(pf.memory.buffer, ep, el));
}

async function loadPxs(relPath, w = 0, h = 0) {
  const src = await readFile(new URL(relPath, import.meta.url));
  if (src.length > dslBufferCap) throw new Error(`pxs source too large: ${src.length}`);
  new Uint8Array(pf.memory.buffer, dslBufferPtr, src.length).set(src);
  const handle = raw.pf_dsl_load(src.length, w, h);
  if (!handle) throw new Error(`${relPath}: ${dslErrorMessage()}`);
  return handle;
}

for (const [file, minColors] of [
  ['../demo/scenes/2d_garden.pxs', 28],
  ['../demo/scenes/2.5d_harbor.pxs', 40],
  ['../demo/scenes/3d_studio.pxs', 30],
  ['../demo/scenes/3d_bouncer.pxs', 30],
  ['../demo/scenes/3d_rig.pxs', 30],
]) {
  const h = await loadPxs(file);
  if (raw.pf_dsl_size(h) !== 320 || raw.pf_dsl_height(h) !== 180) throw new Error(`${file}: wrong size`);
  if (raw.pf_dsl_render(h, 1234) !== 1) throw new Error(`${file}: render failed`);
  const ptr = raw.pf_dsl_pixels(h);
  const view = new Uint8ClampedArray(pf.memory.buffer, ptr, 320 * 180 * 4);
  let opaque = 0;
  const colors = new Set();
  for (let i = 0; i < view.length; i += 4) {
    if (view[i + 3] === 255) opaque++;
    colors.add((view[i] << 16) | (view[i + 1] << 8) | view[i + 2]);
  }
  if (opaque !== 320 * 180) throw new Error(`${file}: not fully opaque (${opaque})`);
  if (colors.size < minColors) throw new Error(`${file}: too few colours (${colors.size})`);
  if (raw.pf_dsl_destroy(h) !== 1) throw new Error(`${file}: destroy failed`);
  if (raw.pf_dsl_render(h, 1234) !== 0) throw new Error(`${file}: destroyed handle still renders`);
  console.log(`DSL OK: ${file.split('/').pop()} opaque=${opaque} colours=${colors.size}`);
}

// invalid .pxs must return 0 and leave a line:col diagnostic in the wasm buffer
{
  const bad = new TextEncoder().encode('scene bad 16x12 space=2d {\n  bogus here\n}\n');
  new Uint8Array(pf.memory.buffer, dslBufferPtr, bad.length).set(bad);
  const h = raw.pf_dsl_load(bad.length, 0, 0);
  if (h !== 0) throw new Error('invalid .pxs unexpectedly loaded');
  const msg = dslErrorMessage();
  if (!msg.startsWith('2:') || !msg.includes('unknown scene statement')) {
    throw new Error(`bad DSL diagnostic: ${msg}`);
  }
  console.log('DSL ERROR OK:', msg);
}
console.log('SMOKE DSL OK: 2d / 2.5d / 3d / physics / rig .pxs scenes');
