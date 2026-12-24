// Deterministic acceptance probe for pure named-event creature effects.
// Usage: node engine/scripts/creature-effect-acceptance.mjs [--png=dir] [--zoom=2]
import { mkdirSync, writeFileSync } from 'node:fs';
import { loadRaw } from './raw-test-utils.mjs';
import { createRawCreatureApi } from './raw-foundry-api.mjs';
import { encodePng, stack } from './png.mjs';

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
const hash = (bytes) => {
  let value = 2166136261 >>> 0;
  for (let i = 0; i < bytes.length; i++) value = Math.imul(value ^ bytes[i], 16777619) >>> 0;
  return value.toString(16).padStart(8, '0');
};
const expected = [
  ['HIT SPARK', 500, ['release', 'impact', 'cool'], 'impact'],
  ['SWORD SLASH', 750, ['release', 'edge', 'hold', 'trail'], 'edge'],
  ['SHIELD BLOCK', 1100, ['impact', 'ripple', 'crack'], 'impact'],
  ['FROST NOVA', 3400, ['charge', 'release', 'impact', 'hold', 'melt'], 'impact'],
  ['LIGHTNING STRIKE', 3000, ['charge', 'leader', 'stroke', 'restrike', 'cool'], 'stroke'],
  ['FIRE PILLAR', 4000, ['ignite', 'roar', 'collapse', 'smoke'], 'roar'],
];
const count = api.effectCount();
if (count !== expected.length) throw new Error(`expected ${expected.length} effects, got ${count}`);

function checkFrame(name, label) {
  const size = api.effectSize();
  if (size.width !== 160 || size.height !== 120) throw new Error(`${name}/${label}: effect field size`);
  const indices = api.effectIndices();
  const pixels = api.effectPixels();
  const palette = api.effectPalette();
  if (palette.length !== 30) throw new Error(`${name}/${label}: expected six five-stop ramps`);
  for (let i = 0; i < indices.length; i++) {
    const index = indices[i];
    const alpha = pixels[i * 4 + 3];
    if (index === 255) {
      if (alpha !== 0 || pixels[i * 4] !== 0 || pixels[i * 4 + 1] !== 0 || pixels[i * 4 + 2] !== 0) {
        throw new Error(`${name}/${label}: transparent index has colour`);
      }
    } else {
      if (index >= palette.length || alpha !== 255) throw new Error(`${name}/${label}: bad opaque index`);
      const word = ((alpha << 24) | (pixels[i * 4 + 2] << 16) | (pixels[i * 4 + 1] << 8) | pixels[i * 4]) >>> 0;
      if (word !== palette[index]) throw new Error(`${name}/${label}: opaque pixel off palette`);
    }
  }
  return [hash(indices), hash(pixels), hash(api.effectLight())];
}

const rows = [];
const roster = [];
for (let effect = 0; effect < count; effect++) {
  const [name, duration, eventNames, heroName] = expected[effect];
  if (api.effectName(effect) !== name) throw new Error(`effect ${effect}: registry name changed`);
  if (api.effectDurationMs(effect) !== duration || api.effectFps(effect) !== 30) throw new Error(`${name}: registry timing changed`);
  if (api.effectEventCount(effect) !== eventNames.length) throw new Error(`${name}: event count changed`);
  const events = [];
  let previous = -1;
  for (let event = 0; event < eventNames.length; event++) {
    const eventName = api.effectEventName(effect, event);
    const timeMs = api.effectEventTimeMs(effect, event);
    if (eventName !== eventNames[event] || timeMs < previous || timeMs > duration) throw new Error(`${name}: event timeline changed`);
    previous = timeMs;
    // The first displayed frame at or after the named wall-clock threshold.
    const tick = Math.ceil(timeMs * 30 / 1000);
    const frameMs = tick * 1000 / 30;
    api.effectFrame({ effect, timeMs: frameMs, seed: 17 });
    const debug = Array.from(api.effectDebug());
    if (debug[0] !== tick || debug[5] !== 17) throw new Error(`${name}/${eventName}: fixed tick or seed mismatch`);
    const hashes = checkFrame(name, eventName);
    events.push({ event, name: eventName, timeMs, tick, frameMs, fx: debug[1], light: debug[2], peak: debug[3], colors: debug[4], hashes });
  }
  const heroEvent = events.find((event) => event.name === heroName);
  if (!heroEvent || heroEvent.fx <= 0 || heroEvent.light <= 0) throw new Error(`${name}: hero event is empty or unlit`);

  api.effectFrame({ effect, timeMs: duration * 0.5, seed: 17 });
  const middle = Array.from(api.effectDebug());
  checkFrame(name, 'midpoint');
  if (middle[1] <= 0 || middle[2] <= 0) throw new Error(`${name}: midpoint is empty`);

  api.effectFrame({ effect, timeMs: duration, seed: 17 });
  const end = Array.from(api.effectDebug());
  checkFrame(name, 'end');
  if (end[1] !== 0 || end[2] !== 0 || end[3] !== 0 || end[4] !== 0) throw new Error(`${name}: effect draws at its declared end`);

  api.effectFrame({ effect: (effect + 1) % count, timeMs: 0, seed: 99 });
  api.effectFrame({ effect, timeMs: heroEvent.frameMs, seed: 17 });
  const replay = checkFrame(name, 'replay');
  if (replay.some((value, index) => value !== heroEvent.hashes[index])) throw new Error(`${name}: seek replay changed`);

  const seedTime = Math.max(heroEvent.frameMs, duration * 0.37);
  api.effectFrame({ effect, timeMs: seedTime, seed: 17 });
  const seeded = hash(api.effectPixels());
  api.effectFrame({ effect, timeMs: seedTime, seed: 18 });
  if (hash(api.effectPixels()) === seeded) throw new Error(`${name}: seed does not affect the recipe`);

  api.renderEffectLab({ effect, timeMs: heroEvent.frameMs, seed: 17 });
  const card = Buffer.from(api.cardPixels('creatureEffect'));
  if (api.cardSize('creatureEffect').width !== 320 || api.cardSize('creatureEffect').height !== 170) throw new Error(`${name}: effect card size`);
  const eventCards = [];
  for (const event of events) {
    api.renderEffectLab({ effect, timeMs: event.frameMs, seed: 17 });
    eventCards.push({ width: 320, height: 170, rgba: Buffer.from(api.cardPixels('creatureEffect')) });
  }
  if (pngDir) {
    mkdirSync(pngDir, { recursive: true });
    const slug = name.toLowerCase().replaceAll(' ', '_');
    const height = eventCards.length * 170 + (eventCards.length - 1) * 4;
    const file = `${pngDir}/creature_effect_${effect}_${slug}_events.png`;
    writeFileSync(file, encodePng(320, height, stack(eventCards, 320, height, 4), zoom));
    console.log(`wrote ${file} (${320 * zoom}x${height * zoom})`);
  }
  roster.push({ width: 320, height: 170, rgba: card });
  rows.push({ effect, name, duration, fps: 30, hero: heroEvent.name, middle, end, events, card: hash(card) });
}

if (pngDir) {
  const height = roster.length * 170 + (roster.length - 1) * 4;
  const file = `${pngDir}/creature_effects_roster.png`;
  writeFileSync(file, encodePng(320, height, stack(roster, 320, height, 4), zoom));
  console.log(`wrote ${file} (${320 * zoom}x${height * zoom})`);
}
console.log(JSON.stringify(rows, null, 2));
console.log(`creature effect acceptance OK: ${count} pure recipes, ${expected.reduce((sum, item) => sum + item[2].length, 0)} named events, 30 fps ticks, palette-exact colour/light, empty ends, deterministic seek`);
