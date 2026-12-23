// Deterministic acceptance probe for the indexed art keyframe and profiles.
import { createHash } from 'node:crypto';
import { readFile } from 'node:fs/promises';
import { loadPixelFoundry } from '../pkg/index.js';

const args = process.argv.slice(2);
function option(name, fallback) {
  const prefix = `--${name}=`;
  const inline = args.find((arg) => arg.startsWith(prefix));
  if (inline) return inline.slice(prefix.length);
  const index = args.indexOf(`--${name}`);
  if (index >= 0) return args[index + 1];
  return fallback;
}

const tick = Number(option('tick', 0));
if (!Number.isFinite(tick) || tick < 0) throw new Error('--tick must be a non-negative finite number');
const pf = await loadPixelFoundry();
const wasm = await readFile(new URL('../pkg/pixel_foundry.wasm', import.meta.url));
const wasmSha256 = createHash('sha256').update(wasm).digest('hex');
const capacities = [16, 32, 64];

function fnv1a(bytes) {
  let hash = 2166136261 >>> 0;
  for (let i = 0; i < bytes.length; i++) hash = Math.imul(hash ^ bytes[i], 16777619) >>> 0;
  return hash.toString(16).padStart(8, '0');
}

function rgbKey(r, g, b) {
  return ((r & 255) << 16) | ((g & 255) << 8) | (b & 255);
}

function paletteKeys(palette) {
  const keys = new Set();
  for (const color of palette) {
    const r = color & 255;
    const g = (color >>> 8) & 255;
    const b = (color >>> 16) & 255;
    keys.add(rgbKey(r, g, b));
  }
  return keys;
}

function inspect(profile, variant, timeMs = tick) {
  pf.art.render(profile, variant, timeMs);
  const size = pf.art.size();
  const pixels = pf.art.pixels();
  const indices = pf.art.indices();
  const palette = pf.art.palette();
  if (size.width !== 256 || size.height !== 224) throw new Error(`art p${capacities[profile]}: wrong size ${size.width}x${size.height}`);
  if (pixels.length !== size.width * size.height * 4) throw new Error(`art p${capacities[profile]}: wrong RGBA length`);
  if (indices.length !== size.width * size.height) throw new Error(`art p${capacities[profile]}: wrong index length`);
  if (palette.length !== capacities[profile]) throw new Error(`art p${capacities[profile]}: palette length ${palette.length}`);
  const allowed = paletteKeys(palette);
  const used = new Set();
  for (let i = 0; i < pixels.length; i += 4) {
    if (pixels[i + 3] !== 255) throw new Error(`art p${capacities[profile]}: non-opaque pixel at ${i / 4}`);
    const key = rgbKey(pixels[i], pixels[i + 1], pixels[i + 2]);
    if (!allowed.has(key)) throw new Error(`art p${capacities[profile]}: off-palette pixel at ${i / 4}`);
    used.add(key);
  }
  if (used.size > capacities[profile]) throw new Error(`art p${capacities[profile]}: color budget exceeded`);
  return {
    profile: capacities[profile],
    variant,
    uniqueColors: used.size,
    indexHash: fnv1a(indices),
    rgbaHash: fnv1a(pixels),
  };
}

const records = [];
for (let profile = 0; profile < capacities.length; profile++) {
  const base = inspect(profile, 0);
  const repeat = inspect(profile, 0);
  if (base.indexHash !== repeat.indexHash || base.rgbaHash !== repeat.rgbaHash) {
    throw new Error(`art p${capacities[profile]}: repeated render is not deterministic`);
  }
  const paletteB = inspect(profile, 1);
  if (base.indexHash !== paletteB.indexHash) throw new Error(`art p${capacities[profile]}: palette A/B changed the index mask`);
  if (base.rgbaHash === paletteB.rgbaHash) throw new Error(`art p${capacities[profile]}: palette A/B did not change colors`);
  const rampB = inspect(profile, 2);
  if (base.indexHash === rampB.indexHash) throw new Error(`art p${capacities[profile]}: ramp A/B did not change indices`);
  const ditherB = inspect(profile, 4);
  if (base.indexHash === ditherB.indexHash) throw new Error(`art p${capacities[profile]}: dither A/B did not change indices`);
  records.push({ ...base, paletteBRgbaHash: paletteB.rgbaHash, rampBIndexHash: rampB.indexHash, ditherBIndexHash: ditherB.indexHash });
}

const animationRecords = [];
for (let profile = 0; profile < capacities.length; profile++) {
  const first = inspect(profile, 14, 0);
  const repeat = inspect(profile, 14, 0);
  if (first.indexHash !== repeat.indexHash || first.rgbaHash !== repeat.rgbaHash) {
    throw new Error(`animated art p${capacities[profile]}: tick 0 is not deterministic`);
  }
  const later = inspect(profile, 14, 1000);
  if (first.indexHash === later.indexHash && first.rgbaHash === later.rgbaHash) {
    throw new Error(`animated art p${capacities[profile]}: tick 12 did not change the frame`);
  }
  const seekBack = inspect(profile, 14, 0);
  if (first.indexHash !== seekBack.indexHash || first.rgbaHash !== seekBack.rgbaHash) {
    throw new Error(`animated art p${capacities[profile]}: backward seek is not deterministic`);
  }
  const paletteB = inspect(profile, 15, 0);
  if (first.indexHash !== paletteB.indexHash) throw new Error(`animated art p${capacities[profile]}: palette A/B changed indices`);
  if (first.rgbaHash === paletteB.rgbaHash) throw new Error(`animated art p${capacities[profile]}: palette A/B did not change colors`);
  const rampB = inspect(profile, 12, 0);
  if (first.indexHash === rampB.indexHash) throw new Error(`animated art p${capacities[profile]}: ramp A/B did not change indices`);
  const ditherB = inspect(profile, 10, 0);
  if (first.indexHash === ditherB.indexHash) throw new Error(`animated art p${capacities[profile]}: dither A/B did not change indices`);
  animationRecords.push({
    ...first,
    tick12IndexHash: later.indexHash,
    tick12RgbaHash: later.rgbaHash,
    paletteBRgbaHash: paletteB.rgbaHash,
    rampBIndexHash: rampB.indexHash,
    ditherBIndexHash: ditherB.indexHash,
  });
}

const manifest = {
  seed: 1337,
  tick,
  width: 256,
  height: 224,
  wasmSha256,
  records,
  animationRecords,
};
if (args.includes('--json')) console.log(JSON.stringify(manifest, null, 2));
else {
  for (const record of records) {
    console.log(`p${record.profile}: ${record.uniqueColors} colors, index ${record.indexHash}, rgba ${record.rgbaHash}`);
  }
  for (const record of animationRecords) {
    console.log(`animated p${record.profile}: ${record.uniqueColors} colors, t0 ${record.rgbaHash}, t12 ${record.tick12RgbaHash}`);
  }
  console.log(`ART ACCEPTANCE OK: static + animated 16/32/64 profiles, palette/ramp/dither A/B, deterministic tick ${tick}`);
}
