// Deterministic acceptance probe for the Creature Foundry roster and lab.
// Usage: node engine/scripts/creature-acceptance.mjs [--png=dir] [--zoom=2]
// With --png it also writes one lab sheet (stage / pipeline / motion / palette / action)
// per creature as nearest-neighbour PNGs, encoded with Node's zlib only.
import { mkdirSync, writeFileSync } from 'node:fs';
import { readFile } from 'node:fs/promises';
import { loadPixelFoundry } from '../pkg/index.js';
import { encodePng, stack } from './png.mjs';
import { loadRaw } from './raw-test-utils.mjs';
import { createRawCreatureApi } from './raw-foundry-api.mjs';

const args = process.argv.slice(2);
const option = (name, fallback) => {
  const prefix = `--${name}=`;
  const inline = args.find((arg) => arg.startsWith(prefix));
  return inline ? inline.slice(prefix.length) : fallback;
};
const pngDir = option('png', '');
const zoom = Math.max(1, Math.min(6, Number(option('zoom', 2)) | 0));
const instance = await loadRaw();
const api = createRawCreatureApi(instance);
const YAWS = [0, 45, 90, 135, 180, 225, 270, 315];
const CARDS = [['creatureStage', 320, 160], ['creaturePipeline', 320, 150], ['creatureMotion', 320, 144], ['creaturePalette', 320, 84], ['creatureAction', 320, 170]];
const ACTION_CONTACTS = [10, 14, 16, 12, 16, 12, 14, 10, 12, 16];

function fnv1a(bytes, stride = 1) {
  let hash = 2166136261 >>> 0;
  for (let i = 0; i < bytes.length; i += stride) hash = Math.imul(hash ^ bytes[i], 16777619) >>> 0;
  return hash.toString(16).padStart(8, '0');
}

function inspect(creature, clip, phase, scale, style, tones, yaw = 0) {
  const name = `${api.name(creature)}[${creature}] clip ${api.clipName(creature, clip)}`;
  const size = api.frame({ creature, clip, phase, yaw, scale, style, tones });
  const pixels = api.pixels();
  const indices = api.indices();
  const palette = api.palette();
  const materials = palette.length / 5;
  if (palette.length !== materials * 5 || materials < 3) throw new Error(`${name}: palette length ${palette.length}`);
  if (size.width !== expectedWidth(creature) * scale || size.height !== expectedHeight(creature) * scale) {
    throw new Error(`${name}: unexpected size ${size.width}x${size.height} at scale ${scale}`);
  }
  if (pixels.length !== size.width * size.height * 4 || indices.length !== size.width * size.height) {
    throw new Error(`${name}: buffer length mismatch`);
  }
  const antiAlias = (style & 2) !== 0;
  const used = new Set();
  let opaque = 0;
  for (let i = 0; i < indices.length; i++) {
    const alpha = pixels[i * 4 + 3];
    const index = indices[i];
    if (alpha === 0) {
      if (index !== 255) throw new Error(`${name}: transparent pixel ${i} carries index ${index}`);
      continue;
    }
    if (!antiAlias && alpha !== 255) throw new Error(`${name}: partial alpha ${alpha} at ${i} without anti-aliasing`);
    if (index >= palette.length) throw new Error(`${name}: index ${index} out of palette at ${i}`);
    const word = ((pixels[i * 4 + 3] << 24) | (pixels[i * 4 + 2] << 16) | (pixels[i * 4 + 1] << 8) | pixels[i * 4]) >>> 0;
    // Anti-aliased ring pixels carry their source colour at a partial alpha.
    const exact = alpha === 255 ? word === palette[index] : (word & 0xFFFFFF) === (palette[index] & 0xFFFFFF);
    if (!exact) throw new Error(`${name}: pixel ${i} is off-palette (${word.toString(16)} != ${palette[index].toString(16)})`);
    used.add(index);
    if (alpha === 255) opaque += 1;
  }
  const minOpaque = api.name(creature) === 'SERPENT' ? 20 : 40;
  if (opaque < minOpaque) throw new Error(`${name}: only ${opaque} opaque pixels`);
  if (used.size > palette.length) throw new Error(`${name}: colour budget exceeded`);
  if (tones < 5 && used.size > tones * materials) throw new Error(`${name}: ${used.size} colours exceed ${tones} tones x ${materials} materials`);
  return { name, width: size.width, height: size.height, opaque, colors: used.size, indexHash: fnv1a(indices), rgbaHash: fnv1a(pixels, 4) + '/' + fnv1a(pixels.subarray(1), 4) + '/' + fnv1a(pixels.subarray(2), 4) };
}

const expectedWidth = (creature) => baseSizes[creature].width;
const expectedHeight = (creature) => baseSizes[creature].height;

const count = api.count();
if (count !== 10) throw new Error(`creature roster: expected 10 creatures, found ${count}`);
// Native boxes come from a scale-1 frame of each creature.
const baseSizes = [];
for (let creature = 0; creature < count; creature++) {
  if (!api.name(creature)) throw new Error(`creature ${creature}: empty name`);
  if (api.clipCount(creature) < 2) throw new Error(`${api.name(creature)}: expected an idle and a motion clip`);
  baseSizes.push(api.frame({ creature, clip: 0, scale: 1 }));
}
if (api.frame({ creature: 4, clip: 1, scale: 6 }).width !== baseSizes[4].width * 6) throw new Error('scale 6 frame rejected');

// Bounds of the opaque ink of the last frame.
function inkBounds(creature, clip, phase, yaw) {
  inspect(creature, clip, phase, 1, 5, 5, yaw);
  const indices = api.indices();
  const size = api.size();
  let x0 = size.width; let y0 = size.height; let x1 = -1; let y1 = -1;
  for (let i = 0; i < indices.length; i++) {
    if (indices[i] === 255) continue;
    const x = i % size.width; const y = (i / size.width) | 0;
    if (x < x0) x0 = x; if (x > x1) x1 = x; if (y < y0) y0 = y; if (y > y1) y1 = y;
  }
  return { x0, y0, x1, y1, width: x1 - x0 + 1, height: y1 - y0 + 1 };
}

const records = [];
for (let creature = 0; creature < count; creature++) {
  for (let clip = 0; clip < api.clipCount(creature); clip++) {
    const base = inspect(creature, clip, 0, 1, 5, 5);
    const repeat = inspect(creature, clip, 0, 1, 5, 5);
    if (base.indexHash !== repeat.indexHash || base.rgbaHash !== repeat.rgbaHash) throw new Error(`${base.name}: repeated frame is not deterministic`);
    // A loop is a real cycle: eight phases give at least three distinct frames.
    const cycle = new Set();
    for (let step = 1; step < 8; step++) cycle.add(inspect(creature, clip, step / 8, 1, 5, 5).indexHash);
    cycle.add(base.indexHash);
    if (cycle.size < 3) throw new Error(`${base.name}: the loop only produces ${cycle.size} distinct frame(s)`);
    for (const yaw of YAWS) inspect(creature, clip, 0.25, 1, 5, 5, yaw);
    const plain = inspect(creature, clip, 0, 1, 4, 5);
    if (plain.indexHash === base.indexHash) throw new Error(`${base.name}: outline off did not change indices`);
    const toned = inspect(creature, clip, 0, 1, 5, 3);
    if (toned.indexHash === base.indexHash) throw new Error(`${base.name}: 3 tones did not change the frame`);
    if (toned.colors > base.colors) throw new Error(`${base.name}: 3 tones use more colours (${toned.colors}) than 5 (${base.colors})`);
    const smooth = inspect(creature, clip, 0, 1, 7, 5);
    if (smooth.opaque < base.opaque) throw new Error(`${base.name}: anti-aliasing removed opaque pixels`);
    const hd = inspect(creature, clip, 0, 3, 7, 5);
    if (hd.opaque < base.opaque * 3) throw new Error(`${base.name}: HD frame is not a denser re-render`);
    records.push({ ...base, colors3: toned.colors, frames: cycle.size, loopMs: api.clipMs(creature, clip) });
  }
  // `yaw` is degrees: a quarter turn swaps bone depth into screen width and
  // a full turn lands back on the profile silhouette.
  const profile = inkBounds(creature, 0, 0, 0);
  const front = inkBounds(creature, 0, 0, 90);
  if (front.width > profile.width - 3) throw new Error(`${api.name(creature)}: front view ${front.width} px is not narrower than the profile ${profile.width} px (yaw unit?)`);
  const full = inkBounds(creature, 0, 0, 360);
  if (full.width !== profile.width || full.x0 !== profile.x0 || full.height !== profile.height) throw new Error(`${api.name(creature)}: 360 degrees did not return to the profile silhouette`);
  if (api.clipMs(creature, 0) <= api.clipMs(creature, 1)) throw new Error(`${api.name(creature)}: idle loop should be slower than the motion loop`);
}

for (const [name, width, height] of CARDS) {
  const size = api.cardSize(name);
  if (size.width !== width || size.height !== height) throw new Error(`lab card ${name}: ${size.width}x${size.height}`);
}
const labSignature = (creature) => {
  api.frame({ creature, clip: 1, phase: 0, scale: 1, style: 5, tones: 5 });
  const palette = new Set(api.palette());
  api.renderSheets({ creature, clip: 1, style: 5, tones: 5 });
  api.renderLab({ creature, clip: 1, style: 5, tones: 5, yaw: 0, timeMs: 350 });
  const signature = {};
  for (const [name] of CARDS) signature[name] = fnv1a(api.cardPixels(name), 4);
  // The stage card must show this creature: opaque pixels of its own palette.
  const stage = api.cardPixels('creatureStage');
  let onPalette = 0;
  for (let i = 0; i < stage.length; i += 4) {
    if (stage[i + 3] === 255 && palette.has(((stage[i + 3] << 24) | (stage[i + 2] << 16) | (stage[i + 1] << 8) | stage[i]) >>> 0)) onPalette += 1;
  }
  return { signature, onPalette };
};
const signatures = [];
for (let creature = 0; creature < count; creature++) {
  const first = labSignature(creature);
  const again = labSignature(creature);
  for (const [name] of CARDS) {
    if (first.signature[name] !== again.signature[name]) throw new Error(`lab card ${name}: creature ${creature} is not deterministic`);
  }
  if (first.onPalette < 60) throw new Error(`${api.name(creature)}: the stage card shows only ${first.onPalette} palette pixels`);
  for (const other of signatures) {
    if (other.creatureStage === first.signature.creatureStage) throw new Error(`lab card creatureStage: two creatures paint the same card`);
  }
  signatures.push(first.signature);
}

// User-facing card acceptance through the public .pxs DSL. The exhaustive raw
// roster checks above remain the internal indexed/light/debug invariant contract.
{
  const pf = await loadPixelFoundry();
  const source = await readFile(new URL('../../demo/scenes/creature_foundry.pxs', import.meta.url), 'utf8');
  if (pf.dsl.sceneCount(source) !== 6) throw new Error('creature_foundry.pxs: expected 6 scenes');
  const cards = [
    [0, 'creatureStage', 320, 160],
    [4, 'creatureAction', 320, 170],
    [5, 'creatureEffect', 320, 170],
  ];
  for (const [sceneIndex, name, width, height] of cards) {
    const handle = pf.dsl.load(source, { sceneIndex });
    if (!handle) throw new Error(`${name}: ${pf.dsl.error()}`);
    try {
      const description = pf.dsl.describe(handle);
      if (description.size.width !== width || description.size.height !== height) throw new Error(`${name}: DSL card size`);
      const values = Object.fromEntries(description.params.map((param) => [param.name, param.defaultValue]));
      pf.dsl.setParams(handle, values);
      const hashes = [];
      for (const timeMs of [0, 500, 1000]) {
        if (!pf.dsl.render(handle, timeMs)) throw new Error(`${name}@${timeMs}: ${pf.dsl.error()}`);
        const pixels = pf.dsl.pixels(handle);
        if (pixels.length !== width * height * 4) throw new Error(`${name}@${timeMs}: RGBA length`);
        let nonzero = 0;
        const colors = new Set();
        for (let offset = 0; offset < pixels.length; offset += 4) {
          if (pixels[offset] || pixels[offset + 1] || pixels[offset + 2] || pixels[offset + 3]) nonzero += 1;
          colors.add(((pixels[offset] << 24) | (pixels[offset + 1] << 16) | (pixels[offset + 2] << 8) | pixels[offset + 3]) >>> 0);
        }
        if (nonzero < 100 || colors.size < 2) throw new Error(`${name}@${timeMs}: DSL card looks empty`);
        hashes.push(fnv1a(pixels));
      }
      if (new Set(hashes).size < 2) throw new Error(`${name}: DSL card did not animate`);
    } finally {
      pf.dsl.destroy(handle);
    }
  }
  console.log('CREATURE DSL OK: stage/action/effect cards render through pf.dsl');
}

for (const record of records) {
  console.log(`${record.name.padEnd(18)} ${record.width}x${record.height}  ink ${String(record.opaque).padStart(4)}  colors ${String(record.colors).padStart(2)} (3 tones ${String(record.colors3).padStart(2)})  frames ${record.frames}  loop ${String(record.loopMs).padStart(4)} ms  index ${record.indexHash}  rgba ${record.rgbaHash}`);
}
console.log(`creature acceptance OK: ${count} creatures, ${records.length} clips, ${YAWS.length} yaws each, ${CARDS.length} lab cards`);

// ---- Lab sheets as PNG: the four cards of every creature stacked in a column ----
function exportSheets() {
  if (!pngDir) return;
  mkdirSync(pngDir, { recursive: true });
  const roster = [];
  for (let creature = 0; creature < count; creature++) {
    api.renderSheets({ creature, clip: 1, style: 5, tones: 5 });
    api.renderLab({ creature, clip: 1, style: 5, tones: 5, yaw: 0, timeMs: 350 });
    api.renderActionLab({ creature, action: creature, style: 5, tones: 5, yaw: 0, timeMs: ACTION_CONTACTS[creature] * 1000 / 12 });
    const sheets = CARDS.map(([name, width, height]) => ({ width, height, rgba: Buffer.from(api.cardPixels(name)) }));
    const width = sheets[0].width;
    const height = sheets.reduce((sum, sheet) => sum + sheet.height, 0);
    const canvas = stack(sheets, width, height, 0);
    const file = `${pngDir}/creature_${creature}_${api.name(creature).toLowerCase()}.png`;
    writeFileSync(file, encodePng(width, height, canvas, zoom));
    console.log(`wrote ${file} (${width * zoom}x${height * zoom})`);
    roster.push({ width, height: 160, rgba: Buffer.from(sheets[0].rgba) });
  }
  // The roster strip: every stage card in one image.
  const width = roster[0].width;
  const height = roster.reduce((sum, card) => sum + card.height + 4, 0) - 4;
  const file = `${pngDir}/creatures_roster.png`;
  writeFileSync(file, encodePng(width, height, stack(roster, width, height, 4), zoom));
  console.log(`wrote ${file} (${width * zoom}x${height * zoom})`);
}

exportSheets();
