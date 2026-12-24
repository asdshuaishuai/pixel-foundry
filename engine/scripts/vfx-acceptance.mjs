// Deterministic acceptance probe for the independent VFX Foundry registry.
// Usage: node engine/scripts/vfx-acceptance.mjs [--png=dir] [--zoom=2]
import { mkdirSync, writeFileSync } from 'node:fs';
import { readFile } from 'node:fs/promises';
import { loadPixelFoundry } from '../pkg/index.js';
import { loadRaw } from './raw-test-utils.mjs';
import { createRawVfxApi } from './raw-foundry-api.mjs';
import { encodePng } from './png.mjs';

const args = process.argv.slice(2);
const option = (name, fallback) => {
  const prefix = `--${name}=`;
  const inline = args.find((arg) => arg.startsWith(prefix));
  return inline ? inline.slice(prefix.length) : fallback;
};
const pngDir = option('png', '');
const zoom = Math.max(1, Math.min(4, Number(option('zoom', 2)) | 0));
const instance = await loadRaw();
const api = createRawVfxApi(instance);
const hash = (bytes) => {
  let value = 2166136261 >>> 0;
  for (let i = 0; i < bytes.length; i++) value = Math.imul(value ^ bytes[i], 16777619) >>> 0;
  return value.toString(16).padStart(8, '0');
};
const count = api.count();
if (count !== 244) throw new Error(`expected 244 effects, got ${count}`);
const categories = new Map();
const names = new Set();
const records = [];
const frames = [];
const started = performance.now();

function inspect(id, timeMs, label) {
  try {
    api.frame({ effect: id, timeMs, seed: 17 });
  } catch (error) {
    throw new Error(`${id}/${label}: ${error && error.message ? error.message : String(error)}`);
  }
  const size = api.size();
  if (size.width !== 160 || size.height !== 120) throw new Error(`${id}/${label}: frame size ${size.width}x${size.height}`);
  const indices = api.indices();
  const pixels = api.pixels();
  const display = api.displayPixels();
  const palette = api.palette();
  if (palette.length !== 30) throw new Error(`${id}/${label}: palette length ${palette.length}`);
  let empty = 0;
  for (let i = 0; i < indices.length; i++) {
    const index = indices[i];
    const alpha = pixels[i * 4 + 3];
    if (index === 255) {
      empty += 1;
      if (alpha !== 0 || pixels[i * 4] !== 0 || pixels[i * 4 + 1] !== 0 || pixels[i * 4 + 2] !== 0) throw new Error(`${id}/${label}: transparent index has colour`);
    } else {
      if (index >= palette.length || alpha !== 255) throw new Error(`${id}/${label}: bad opaque index`);
      const word = ((alpha << 24) | (pixels[i * 4 + 2] << 16) | (pixels[i * 4 + 1] << 8) | pixels[i * 4]) >>> 0;
      if (word !== palette[index]) throw new Error(`${id}/${label}: opaque pixel off palette`);
    }
  }
  const debug = Array.from(api.debug());
  if (debug.length !== 11 || debug[5] !== 17) throw new Error(`${id}/${label}: debug contract`);
  return { size, indices, pixels, display, debug, empty, hashes: [hash(indices), hash(pixels), hash(api.light())] };
}

for (let id = 0; id < count; id++) {
  const name = api.name(id);
  const category = api.category(id);
  const kind = api.kind(id);
  const variant = api.variant(id);
  const durationMs = api.durationMs(id);
  const fps = api.fps(id);
  const looping = api.loop(id);
  if (!name || names.has(name)) throw new Error(`effect ${id}: empty or duplicate name`);
  names.add(name);
  if (!category || kind < 0 || kind > 20 || variant < 0 || durationMs <= 0 || fps <= 0) throw new Error(`${name}: invalid metadata`);
  if (api.sourceWidth(id) <= 0 || api.sourceHeight(id) <= 0) throw new Error(`${name}: invalid source size`);
  if (!categories.has(category)) categories.set(category, []);
  categories.get(category).push(id);
  const eventCount = api.eventCount(id);
  if (eventCount !== 3) throw new Error(`${name}: expected three canonical events`);
  let previous = -1;
  const events = [];
  for (let event = 0; event < eventCount; event++) {
    const eventName = api.eventName(id, event);
    const timeMs = api.eventTimeMs(id, event);
    if (!eventName || timeMs < previous || timeMs > durationMs) throw new Error(`${name}: invalid event timeline`);
    previous = timeMs;
    events.push({ name: eventName, timeMs });
  }
  const peak = events[1].timeMs;
  const tick = Math.ceil(peak * fps / 1000 - 0.0000001);
  const alignedMs = tick * 1000 / fps;
  const hero = inspect(id, alignedMs, 'hero');
  if (hero.debug[1] <= 0) throw new Error(`${name}: hero event is empty`);
  if (category === 'critters' && hero.empty > hero.indices.length * 0.05) throw new Error(`${name}: critter scene is missing its backdrop`);
  if (hero.debug[0] !== tick) throw new Error(`${name}: event tick misaligned`);
  const middle = inspect(id, durationMs * 0.5, 'middle');
  if (middle.debug[1] <= 0) throw new Error(`${name}: midpoint is empty`);
  if (looping) {
    const wrap = inspect(id, durationMs, 'wrap');
    const start = inspect(id, 0, 'start');
    if (wrap.hashes.some((value, index) => value !== start.hashes[index])) throw new Error(`${name}: loop seam changed`);
  } else {
    const end = inspect(id, durationMs, 'end');
    if (end.debug[1] !== 0 || end.debug[2] !== 0 || end.debug[3] !== 0 || end.debug[4] !== 0) throw new Error(`${name}: one-shot end is not empty`);
  }
  inspect((id + 17) % count, 0, 'unrelated');
  const replay = inspect(id, alignedMs, 'replay');
  if (replay.hashes.some((value, index) => value !== hero.hashes[index])) throw new Error(`${name}: seek replay changed`);
  records.push({ id, name, category, kind, variant, durationMs, fps, looping, events, hero: hero.hashes, card: hash(hero.pixels) });
  frames.push({ id, name, category, rgba: Buffer.from(hero.display) });
}

if (categories.size !== 21) throw new Error(`expected 21 categories, got ${categories.size}`);
const heroSignatures = records.map((row) => row.hero.join('/'));
if (new Set(heroSignatures).size !== count) throw new Error('duplicate hero frames: effects must be visually distinct');

function gridPng(items, columns, cellWidth, cellHeight, scale) {
  const rows = Math.ceil(items.length / columns);
  const width = columns * cellWidth;
  const height = rows * cellHeight;
  const canvas = Buffer.alloc(width * height * 4);
  for (let i = 0; i < width * height; i++) {
    canvas[i * 4] = 20;
    canvas[i * 4 + 1] = 18;
    canvas[i * 4 + 2] = 36;
    canvas[i * 4 + 3] = 255;
  }
  items.forEach((item, index) => {
    const x = (index % columns) * cellWidth;
    const y = Math.floor(index / columns) * cellHeight;
    for (let row = 0; row < 120; row++) {
      for (let column = 0; column < 160; column++) {
        const source = (row * 160 + column) * 4;
        if (item.rgba[source + 3] === 0) continue;
        const destination = ((y + row) * width + x + column) * 4;
        canvas[destination] = item.rgba[source];
        canvas[destination + 1] = item.rgba[source + 1];
        canvas[destination + 2] = item.rgba[source + 2];
        canvas[destination + 3] = 255;
      }
    }
  });
  return { width, height, rgba: canvas, scale };
}

if (pngDir) {
  mkdirSync(pngDir, { recursive: true });
  for (const [category, ids] of categories) {
    const items = ids.map((id) => frames[id]);
    const sheet = gridPng(items, 4, 160, 120, zoom);
    const file = `${pngDir}/vfx_${category.replaceAll('-', '_')}_contact.png`;
    writeFileSync(file, encodePng(sheet.width, sheet.height, sheet.rgba, zoom));
    console.log(`wrote ${file} (${sheet.width * zoom}x${sheet.height * zoom})`);
  }
  const roster = gridPng(frames, 8, 160, 120, 1);
  const file = `${pngDir}/vfx_roster.png`;
  writeFileSync(file, encodePng(roster.width, roster.height, roster.rgba, 1));
  console.log(`wrote ${file} (${roster.width}x${roster.height})`);
}

// User-facing gallery/inspector acceptance through the public .pxs DSL. The
// exhaustive registry loop above remains the raw indexed/light/event contract.
{
  const pf = await loadPixelFoundry();
  const source = await readFile(new URL('../../demo/scenes/vfx_foundry.pxs', import.meta.url), 'utf8');
  if (pf.dsl.sceneCount(source) !== 2) throw new Error('vfx_foundry.pxs: expected 2 scenes');
  for (const [sceneIndex, name, width, height] of [[0, 'vfxGallery', 960, 540], [1, 'vfxStage', 480, 300]]) {
    const handle = pf.dsl.load(source, { sceneIndex });
    if (!handle) throw new Error(`${name}: ${pf.dsl.error()}`);
    try {
      const description = pf.dsl.describe(handle);
      if (description.size.width !== width || description.size.height !== height) throw new Error(`${name}: DSL size`);
      const values = Object.fromEntries(description.params.map((param) => [param.name, param.defaultValue]));
      pf.dsl.setParams(handle, values);
      const hashes = [];
      for (const timeMs of [0, 500, 1000, 1500, 2000]) {
        if (!pf.dsl.render(handle, timeMs)) throw new Error(`${name}@${timeMs}: ${pf.dsl.error()}`);
        const pixels = pf.dsl.pixels(handle);
        if (pixels.length !== width * height * 4) throw new Error(`${name}@${timeMs}: RGBA length`);
        let nonzero = 0;
        for (let offset = 0; offset < pixels.length; offset += 4) {
          if (pixels[offset] || pixels[offset + 1] || pixels[offset + 2] || pixels[offset + 3]) nonzero += 1;
        }
        if (nonzero < 100) throw new Error(`${name}@${timeMs}: DSL frame looks empty`);
        hashes.push(hash(pixels));
      }
      if (new Set(hashes).size < 2) throw new Error(`${name}: DSL frame did not animate`);
    } finally {
      pf.dsl.destroy(handle);
    }
  }
  console.log('VFX DSL OK: gallery/inspector panels render through pf.dsl');
}

const elapsed = performance.now() - started;
console.log(JSON.stringify(records, null, 2));
console.log(`VFX ACCEPTANCE OK: ${count} effects, ${categories.size} categories, ${records.reduce((sum, row) => sum + row.events.length, 0)} events, palette-exact colour/light, loop seams, empty one-shot ends, deterministic seek; ${elapsed.toFixed(1)}ms`);
