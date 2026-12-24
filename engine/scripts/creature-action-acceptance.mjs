// Deterministic acceptance probe for creature actions, hit-stop and VFX.
// Usage: node engine/scripts/creature-action-acceptance.mjs [--png=dir] [--zoom=2]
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
const count = api.actionCount();
if (count !== 10) throw new Error(`expected 10 actions, got ${count}`);
const rows = [];
const cards = [];
const statusCards = [];
for (let action = 0; action < count; action++) {
  const creature = api.actionCreature(action);
  const name = api.actionName(action);
  const ticks = Math.round(api.actionMs(action) * 12 / 1000);
  // Find contact from the debug clock by scanning for the first freeze frame.
  let contact = -1;
  let freeze = 0;
  for (let tick = 0; tick < ticks; tick++) {
    api.actionFrame({ creature, action, timeMs: tick * 1000 / 12, yaw: 0, scale: 1, style: 5, tones: 5 });
    const debug = api.actionDebug();
    if (debug[3] > 0) {
      contact = tick;
      freeze = debug[3] - 1;
      break;
    }
  }
  if (contact < 0 || freeze <= 0) throw new Error(`${name}: no contact freeze`);
  const before = contact * 1000 / 12 - 1000 / 12;
  api.actionFrame({ creature, action, timeMs: before, yaw: 0, scale: 1, style: 5, tones: 5 });
  if (api.actionDebug()[5] !== 0 || api.actionDebug()[6] !== 0) throw new Error(`${name}: VFX before contact`);
  api.actionFrame({ creature, action, timeMs: contact * 1000 / 12, yaw: 0, scale: 1, style: 5, tones: 5 });
  const hitDebug = Array.from(api.actionDebug());
  if (hitDebug[3] !== freeze + 1 || hitDebug[5] <= 0 || hitDebug[6] <= 0) throw new Error(`${name}: bad contact frame`);
  if (hitDebug[10] !== 0 || hitDebug[11] <= 0 || hitDebug[12] !== 0 || hitDebug[13] !== 1000) throw new Error(`${name}: bad target contact reaction`);
  const targetSize = api.actionTargetSize();
  if (targetSize.width !== 32 || targetSize.height !== 44 || hitDebug[16] <= 80) throw new Error(`${name}: bad target field`);
  const hit = [hash(api.actionIndices()), hash(api.actionPixels()), hash(api.actionLight())];
  const targetHit = hash(api.actionTargetPixels());
  const size = api.actionSize();
  const indices = api.actionIndices();
  const pixels = api.actionPixels();
  const palette = api.actionPalette();
  for (let i = 0; i < indices.length; i++) {
    if (indices[i] !== 255 && indices[i] >= palette.length) throw new Error(`${name}: index out of palette`);
    if (pixels[i * 4 + 3] === 255 && ((pixels[i * 4 + 3] << 24 | pixels[i * 4 + 2] << 16 | pixels[i * 4 + 1] << 8 | pixels[i * 4]) >>> 0) !== palette[indices[i]]) {
      throw new Error(`${name}: opaque pixel off palette`);
    }
  }
  api.actionFrame({ creature, action, timeMs: (contact + freeze) * 1000 / 12, yaw: 0, scale: 1, style: 5, tones: 5 });
  const lastFreeze = Array.from(api.actionDebug());
  if (lastFreeze[1] !== contact || lastFreeze[2] !== contact || lastFreeze[3] !== 1) throw new Error(`${name}: freeze did not hold pose and FX`);
  if (lastFreeze[10] !== hitDebug[10] || lastFreeze[11] !== hitDebug[11] || lastFreeze[12] !== hitDebug[12] || lastFreeze[13] !== hitDebug[13]) throw new Error(`${name}: target moved during freeze`);
  api.actionFrame({ creature, action, timeMs: (contact + freeze + 1) * 1000 / 12, yaw: 0, scale: 1, style: 5, tones: 5 });
  if (api.actionDebug()[4] !== 3 || api.actionDebug()[3] !== 0) throw new Error(`${name}: recovery boundary`);
  if (api.actionDebug()[10] !== 1 || api.actionDebug()[15] <= 0) throw new Error(`${name}: target did not react and shed debris`);
  api.actionFrame({ creature: (creature + 1) % count, action: (creature + 1) % count, timeMs: 0, yaw: 90, scale: 3, style: 7, tones: 5 });
  api.actionFrame({ creature, action, timeMs: contact * 1000 / 12, yaw: 0, scale: 1, style: 5, tones: 5 });
  const replay = [hash(api.actionIndices()), hash(api.actionPixels()), hash(api.actionLight())];
  if (replay.some((value, index) => value !== hit[index])) throw new Error(`${name}: seek replay changed`);
  if (hash(api.actionTargetPixels()) !== targetHit) throw new Error(`${name}: target seek replay changed`);
  const low = hash(api.actionLight());
  api.actionFrame({ creature, action, timeMs: contact * 1000 / 12, yaw: 0, scale: 1, style: 5, tones: 3 });
  if (hash(api.actionLight()) !== low) throw new Error(`${name}: light depends on tone count`);
  if (action === 0) {
    const bodyMaterials = api.actionPalette().length / 5 - 4;
    for (let status = 1; status <= 4; status++) {
      api.actionFrame({ creature, action, timeMs: contact * 1000 / 12, yaw: 0, scale: 1, style: 5, tones: 5, status, statusIntensity: 1 });
      const statusIndices = api.actionIndices();
      const statusPalette = api.actionPalette();
      if (statusPalette.length !== (bodyMaterials + 4) * 5) throw new Error(`status ${status}: palette length`);
      let statusPixels = 0;
      for (const index of statusIndices) {
        if (index >= bodyMaterials * 5 && index !== 255) statusPixels += 1;
      }
      if (statusPixels < 4) throw new Error(`status ${status}: not attached to the body`);
      api.renderActionLab({ creature, action, style: 5, tones: 5, yaw: 0, timeMs: contact * 1000 / 12, status, statusIntensity: 1 });
      const statusCard = Buffer.from(api.cardPixels('creatureAction'));
      statusCards.push({ width: 320, height: 170, rgba: statusCard });
      if (pngDir) {
        mkdirSync(pngDir, { recursive: true });
        const file = `${pngDir}/creature_status_${status}_${api.name(creature).toLowerCase()}.png`;
        writeFileSync(file, encodePng(320, 170, statusCard, zoom));
        console.log(`wrote ${file} (${320 * zoom}x${170 * zoom})`);
      }
    }
  }
  api.renderActionLab({ creature, action, style: 5, tones: 5, yaw: 0, timeMs: contact * 1000 / 12 });
  const card = Buffer.from(api.cardPixels('creatureAction'));
  if (api.cardSize('creatureAction').width !== 320 || api.cardSize('creatureAction').height !== 170) throw new Error(`${name}: action card size`);
  rows.push({ action, creature, name, ticks, contact, freeze, size, targetSize, hit, targetHit, card: hash(card) });
  cards.push({ width: 320, height: 170, rgba: card });
  if (pngDir) {
    mkdirSync(pngDir, { recursive: true });
    const file = `${pngDir}/creature_action_${creature}_${api.name(creature).toLowerCase()}.png`;
    writeFileSync(file, encodePng(320, 170, card, zoom));
    console.log(`wrote ${file} (${320 * zoom}x${170 * zoom})`);
  }
}
if (pngDir) {
  const height = cards.reduce((sum, card) => sum + card.height + 4, 0) - 4;
  const file = `${pngDir}/creature_actions_roster.png`;
  writeFileSync(file, encodePng(320, height, stack(cards, 320, height, 4), zoom));
  console.log(`wrote ${file} (${320 * zoom}x${height * zoom})`);
  const statusHeight = statusCards.reduce((sum, card) => sum + card.height + 4, 0) - 4;
  const statusFile = `${pngDir}/creature_statuses_roster.png`;
  writeFileSync(statusFile, encodePng(320, statusHeight, stack(statusCards, 320, statusHeight, 4), zoom));
  console.log(`wrote ${statusFile} (${320 * zoom}x${statusHeight * zoom})`);
}
console.log(JSON.stringify(rows, null, 2));
console.log(`creature action acceptance OK: ${count} actions, target reaction, contact freeze, 4 body statuses, palette-exact colour/light, deterministic seek`);
