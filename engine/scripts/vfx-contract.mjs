// Shared two-phase VFX capture/diff/promote contract. The command-line wrappers
// only select the main regression or raw-sidecar schema; neither check mode
// writes a baseline or manifest.
import { createHash, randomUUID } from 'node:crypto';
import { access, link, readFile, rename, unlink, writeFile } from 'node:fs/promises';
import { basename, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { isDeepStrictEqual } from 'node:util';
import { loadRaw } from './raw-test-utils.mjs';
import { createRawVfxApi } from './raw-foundry-api.mjs';

export const REGRESSION_SCHEMA = 'pixel-foundry.vfx-regression.v2';
export const RAW_SCHEMA = 'pixel-foundry.vfx-raw-invariant.v2';
export const MANIFEST_SCHEMA = 'pixel-foundry.vfx-change-manifest.v2';
const LEGACY_SCHEMA = 'pixel-foundry.vfx-regression.v1';
const EFFECT_COUNT = 244;
const SEED = 17;
const SCALES = [1, 2];
const COVERAGE_CONTRACT = 'raw per-pixel CreatureField.coverage bytes from pf_vfx_coverage';
const LEGACY_NEW_CHANNELS = new Set(['fieldDisplayHash', 'paletteHash', 'materials', 'generation']);
const OLD_FRAME_FIELDS = [
  'width', 'height', 'sizeHash', 'indexHash', 'rgbaHash', 'lightHash',
  'displayHash', 'coverageHash', 'coveragePixels', 'coverageSum',
  'tick', 'fxPixels', 'lightSum', 'lightPeak', 'uniqueColors', 'debugHash',
];

const policyText = await readFile(new URL('./vfx-coverage-policy.json', import.meta.url), 'utf8');
export const COVERAGE_POLICY = JSON.parse(policyText);
const CANONICAL_GOLDEN_PATHS = [
  new URL('./vfx-golden.json', import.meta.url),
  new URL('./vfx-raw-golden.json', import.meta.url),
].map((url) => resolve(fileURLToPath(url)));
const CANONICAL_MANIFEST_PATH = resolve(fileURLToPath(new URL('./vfx-change-manifest.json', import.meta.url)));
const RAW_MANIFEST_PATH = resolve(fileURLToPath(new URL('./vfx-raw-manifest.json', import.meta.url)));
const CANONICAL_GUARDED_PATHS = [...CANONICAL_GOLDEN_PATHS, CANONICAL_MANIFEST_PATH];
const samePath = (left, right) => resolve(left) === resolve(right);

export const sha256 = (bytes) => createHash('sha256').update(bytes).digest('hex');
const isSha256 = (value) => typeof value === 'string' && /^[a-f0-9]{64}$/.test(value);

const canonicalValue = (value) => {
  if (Array.isArray(value)) return value.map(canonicalValue);
  if (value && typeof value === 'object') {
    return Object.fromEntries(Object.keys(value).sort().map((key) => [key, canonicalValue(value[key])]));
  }
  return value;
};
export const canonicalJson = (value) => JSON.stringify(canonicalValue(value));
export const policySha256 = () => sha256(canonicalJson(COVERAGE_POLICY));

const effectLabel = (effect) => `${effect.id}/${effect.name}`;
const aliasKey = (scale, timeMs) => `${scale}:${timeMs}`;
const frameIdentity = (frame) => [
  frame.effect, frame.scale, frame.canonicalTick, frame.seed, [...frame.channels].sort().join('+'),
].join(':');
const frameBaseIdentity = (frame) => [frame.effect, frame.scale, frame.canonicalTick, frame.seed].join(':');
const changeKey = (change) => [
  `effect=${change.effect}`, `scale=${change.scale}`, `canonicalTick=${change.canonicalTick}`,
  `seed=${change.seed}`, `channels=${[...change.channels].sort().join('+')}`,
].join(';');

const comparableFrame = (frame) => {
  const { timeMs, tags, generation, ...rest } = frame;
  return rest;
};

const RENDER_FIELDS = [
  'width', 'height', 'sizeHash', 'indexHash', 'rgbaHash', 'lightHash',
  'displayHash', 'fieldDisplayHash', 'coverageHash', 'coveragePixels', 'coverageSum',
  'paletteHash', 'materials', 'fxPixels', 'lightSum', 'lightPeak', 'uniqueColors',
];
const CHANNEL_BY_FIELD = {
  width: 'size', height: 'size', sizeHash: 'size',
  indexHash: 'index', rgbaHash: 'rgba', lightHash: 'light', displayHash: 'display',
  fieldDisplayHash: 'fieldDisplay', coverageHash: 'coverage',
  coveragePixels: 'coverageStats', coverageSum: 'coverageStats',
  paletteHash: 'palette', materials: 'materials', fxPixels: 'fx',
  lightSum: 'light', lightPeak: 'light', uniqueColors: 'colors',
};
const comparableRenderFrame = (frame) => Object.fromEntries(RENDER_FIELDS.map((field) => [field, frame[field]]));

const metadataHashFor = (effect) => {
  const metadata = {
    id: effect.id,
    name: effect.name,
    category: effect.category,
    kind: effect.kind,
    variant: effect.variant,
    durationMs: effect.durationMs,
    fps: effect.fps,
    looping: effect.looping,
    sourceWidth: effect.sourceWidth,
    sourceHeight: effect.sourceHeight,
    events: effect.events,
  };
  return sha256(JSON.stringify(metadata));
};

function nextValue(args, index, name) {
  const value = args[index + 1];
  if (!value || value.startsWith('--')) throw new Error(`${name} requires a value`);
  return value;
}

function option(args, index, name) {
  const arg = args[index];
  if (arg === name) return { value: nextValue(args, index, name), consumed: 2 };
  const prefix = `${name}=`;
  if (arg.startsWith(prefix)) {
    const value = arg.slice(prefix.length);
    if (!value) throw new Error(`${name} requires a value`);
    return { value, consumed: 1 };
  }
  return null;
}

function parseArgs(args) {
  const options = {
    writeCandidate: null, baseline: null, diff: null, init: null, promote: null,
    check: null, manifest: null, out: null,
  };
  const operations = [];
  for (let index = 0; index < args.length; index++) {
    const arg = args[index];
    let matched = null;
    for (const name of ['writeCandidate', 'baseline', 'diff', 'init', 'promote', 'check', 'manifest', 'out']) {
      const flag = `--${name.replace(/[A-Z]/g, (letter) => `-${letter.toLowerCase()}`)}`;
      const parsed = option(args, index, flag);
      if (parsed) {
        if (options[name] !== null) throw new Error(`${flag} may only be supplied once`);
        if (name === 'diff' || name === 'promote') {
          const second = args[index + 2];
          if (!second || second.startsWith('--')) throw new Error(`${flag} requires two paths`);
          options[name] = [parsed.value, second];
          index += 2;
        } else {
          options[name] = parsed.value;
          index += parsed.consumed - 1;
        }
        matched = name;
        break;
      }
    }
    if (!matched) throw new Error(`unknown argument: ${arg}`);
    if (['writeCandidate', 'diff', 'init', 'promote', 'check'].includes(matched)) operations.push(matched);
  }
  if (operations.length !== 1) {
    throw new Error('usage: vfx-contract --write-candidate <candidate> [--baseline <baseline>] | --init <candidate> --out <manifest> | --diff <baseline> <candidate> --out <manifest> | --promote <candidate> <baseline> --manifest <manifest> | --check <baseline> --manifest <manifest>');
  }
  if (options.writeCandidate) {
    if (CANONICAL_GUARDED_PATHS.includes(resolve(options.writeCandidate)) ||
        (options.baseline && samePath(options.writeCandidate, options.baseline))) {
      throw new Error('--write-candidate refuses to overwrite a canonical golden/manifest or its baseline');
    }
    if (options.diff || options.init || options.promote || options.check || options.manifest || options.out) {
      throw new Error('--write-candidate only accepts an optional --baseline');
    }
  } else if (options.init) {
    if (!options.out || options.baseline || options.diff || options.promote || options.check || options.manifest) {
      throw new Error('--init requires a candidate and --out');
    }
    if (CANONICAL_GUARDED_PATHS.includes(resolve(options.out)) || samePath(options.out, options.init)) {
      throw new Error('--init --out must be a non-canonical manifest path separate from the candidate');
    }
  } else if (options.diff) {
    if (!options.out || options.baseline || options.init || options.promote || options.check || options.manifest) {
      throw new Error('--diff requires exactly two paths and --out');
    }
    if (samePath(options.out, options.diff[0]) || samePath(options.out, options.diff[1]) ||
        CANONICAL_GUARDED_PATHS.includes(resolve(options.out))) {
      throw new Error('--diff --out must not overwrite either capture or a canonical golden/manifest');
    }
  } else if (options.promote) {
    if (!options.manifest || options.baseline || options.init || options.check || options.out) {
      throw new Error('--promote requires exactly two paths and --manifest');
    }
    if (samePath(options.manifest, options.promote[0]) || samePath(options.manifest, options.promote[1])) {
      throw new Error('--promote manifest must be separate from candidate and baseline');
    }
  } else if (options.check) {
    if (!options.manifest || options.baseline || options.init || options.out) {
      throw new Error('--check requires a baseline and --manifest');
    }
  }
  return options;
}

async function atomicWrite(path, text) {
  const temporary = `${path}.tmp-${process.pid}-${randomUUID()}`;
  try {
    await writeFile(temporary, text, { flag: 'wx' });
    await rename(temporary, path);
  } catch (error) {
    await unlink(temporary).catch(() => {});
    throw error;
  }
}

async function atomicCreate(path, bytes) {
  const temporary = `${path}.tmp-${process.pid}-${randomUUID()}`;
  try {
    await writeFile(temporary, bytes, { flag: 'wx' });
    // Hard-link creation is atomic and fails with EEXIST if another owner wins
    // the race after any preflight check; unlike rename it never clobbers.
    await link(temporary, path);
  } catch (error) {
    if (error && error.code === 'EEXIST') throw new Error(`initialization target already exists: ${path}`);
    throw error;
  } finally {
    await unlink(temporary).catch(() => {});
  }
}

const pathExists = async (path) => {
  try {
    await access(path);
    return true;
  } catch (error) {
    if (error && error.code === 'ENOENT') return false;
    throw error;
  }
};

async function loadCurrentWasm() {
  const bytes = await readFile(new URL('../wasm-pkg/pixel_foundry.wasm', import.meta.url));
  const wasmSha256 = sha256(bytes);
  const instance = await loadRaw(bytes);
  const api = createRawVfxApi(instance);
  const captureCapabilities = {
    fieldDisplay: typeof instance.raw.pf_vfx_field_display === 'function',
    generation: typeof instance.raw.pf_vfx_generation === 'function',
  };
  return { wasmSha256, api, captureCapabilities };
}

function isHdEffect(effect) {
  if (effect.kind === 2 && effect.variant === 2) return false;
  if (effect.kind === 8 && effect.variant === 7) return false;
  return effect.kind >= 0 && effect.kind <= 19;
}

function expectedSize(effect, scale) {
  const factor = scale === 2 && isHdEffect(effect) ? 2 : 1;
  return { width: 160 * factor, height: 120 * factor };
}

function readEvents(api, effect) {
  const count = api.eventCount(effect.id);
  if (count !== 3) throw new Error(`${effectLabel(effect)}: expected 3 events, got ${count}`);
  const events = [];
  let previous = -1;
  for (let index = 0; index < count; index++) {
    const name = api.eventName(effect.id, index);
    const timeMs = api.eventTimeMs(effect.id, index);
    if (!name || timeMs < previous || timeMs < 0 || timeMs > effect.durationMs) {
      throw new Error(`${effectLabel(effect)}: invalid event ${index}`);
    }
    previous = timeMs;
    events.push({ name, timeMs });
  }
  return events;
}

function sampleTimes(effect, events) {
  const samples = new Map();
  const add = (timeMs, tag) => {
    if (!Number.isFinite(timeMs) || timeMs < 0 || timeMs > effect.durationMs) return;
    const key = String(timeMs);
    const entry = samples.get(key);
    if (entry) entry.tags.add(tag);
    else samples.set(key, { timeMs, tags: new Set([tag]) });
  };
  events.forEach((event, index) => add(event.timeMs, `event:${index}:${event.name}`));
  const activeTick = Math.ceil(events[1].timeMs * effect.fps / 1000 - 0.0000001);
  add(activeTick * 1000 / effect.fps, 'event:active-aligned');
  if (COVERAGE_POLICY.extraFractionEffectIds.includes(effect.id) || COVERAGE_POLICY.holyIds.includes(effect.id)) {
    COVERAGE_POLICY.extraFractions.forEach((fraction) => add(Math.round(effect.durationMs * fraction), `fraction:${fraction}`));
    (COVERAGE_POLICY.focusTimes[String(effect.id)] || []).forEach((timeMs) => add(timeMs, 'focus'));
  }
  return [...samples.values()]
    .sort((left, right) => left.timeMs - right.timeMs)
    .map((sample) => ({ timeMs: sample.timeMs, tags: [...sample.tags].sort() }));
}

function canonicalTickFor(effect, timeMs) {
  const milliseconds = Number.isFinite(timeMs) && timeMs > 0 ? timeMs : 0;
  const cycleMs = effect.looping ? milliseconds % effect.durationMs : milliseconds;
  return Math.floor(cycleMs * effect.fps / 1000 + 0.0000001);
}

function captureFrame(api, effect, scale, sample, captureCapabilities) {
  const context = `${effectLabel(effect)} scale=${scale} time=${sample.timeMs}ms`;
  try {
    const size = api.frameAt({ effect: effect.id, timeMs: sample.timeMs, seed: SEED, scale });
    const expected = expectedSize(effect, scale);
    if (size.width !== expected.width || size.height !== expected.height) {
      throw new Error(`expected ${expected.width}x${expected.height}, got ${size.width}x${size.height}`);
    }
    const sizeHash = sha256(`${size.width}x${size.height}`);
    // Hash every live view before any subsequent render can reuse the pooled field.
    const indices = api.indices();
    const indexHash = sha256(indices);
    const rgba = api.pixels();
    const rgbaHash = sha256(rgba);
    const light = api.light();
    const lightHash = sha256(light);
    const display = api.displayPixels();
    const displayHash = sha256(display);
    const fieldDisplay = captureCapabilities.fieldDisplay ? api.fieldDisplay() : null;
    const fieldDisplayHash = fieldDisplay ? sha256(fieldDisplay) : null;
    const coverage = api.coverage();
    const coverageHash = sha256(coverage);
    const palette = api.palette();
    const paletteHash = sha256(palette);
    const materials = palette.length / 5;
    const generation = captureCapabilities.generation ? api.generation() : null;
    const pixelCount = size.width * size.height;
    if (indices.length !== pixelCount || rgba.length !== pixelCount * 4 ||
        light.length !== pixelCount || display.length !== pixelCount * 4 ||
        coverage.length !== pixelCount) {
      throw new Error('scratch buffer length does not match frame dimensions');
    }
    if (captureCapabilities.fieldDisplay && fieldDisplay.length !== pixelCount) {
      throw new Error('raw field display length does not match frame dimensions');
    }
    if (!Number.isInteger(materials) || materials <= 0 || palette.length !== materials * 5) {
      throw new Error('palette/materials scratch contract is invalid');
    }
    if (captureCapabilities.generation && (!Number.isInteger(generation) || generation <= 0)) {
      throw new Error('generation scratch contract is invalid');
    }
    let coveragePixels = 0;
    let coverageSum = 0;
    for (const value of coverage) {
      if (value !== 0) coveragePixels += 1;
      coverageSum += value;
    }
    const debugView = api.debug();
    const debugHash = sha256(debugView);
    const debug = Array.from(debugView);
    if (debug.length !== 11 || debug[5] !== SEED) throw new Error('unexpected debug scratch contract');
    return {
      effect: effect.id,
      scale,
      canonicalTick: canonicalTickFor(effect, sample.timeMs),
      seed: SEED,
      channels: [...COVERAGE_POLICY.frameChannels],
      timeMs: sample.timeMs,
      tags: sample.tags,
      width: size.width,
      height: size.height,
      sizeHash,
      indexHash,
      rgbaHash,
      lightHash,
      displayHash,
      fieldDisplayHash,
      coverageHash,
      coveragePixels,
      coverageSum,
      paletteHash,
      materials,
      generation,
      tick: debug[0],
      fxPixels: debug[1],
      lightSum: debug[2],
      lightPeak: debug[3],
      uniqueColors: debug[4],
      debugHash,
    };
  } catch (error) {
    throw new Error(`${context}: ${error && error.message ? error.message : String(error)}`, { cause: error });
  }
}

export async function buildManifest(api, wasmSha256, mode = 'regression', captureCapabilities = { fieldDisplay: true, generation: true }) {
  const count = api.count();
  if (count !== EFFECT_COUNT) throw new Error(`expected ${EFFECT_COUNT} effects, got ${count}`);
  const names = new Set();
  const categories = new Set();
  const effects = [];
  let expectedGeneration = 1;
  for (let id = 0; id < count; id++) {
    const effect = {
      id,
      name: api.name(id),
      category: api.category(id),
      kind: api.kind(id),
      variant: api.variant(id),
      durationMs: api.durationMs(id),
      fps: api.fps(id),
      looping: api.loop(id),
      sourceWidth: api.sourceWidth(id),
      sourceHeight: api.sourceHeight(id),
    };
    if (!effect.name || names.has(effect.name)) throw new Error(`effect ${id}: empty or duplicate name`);
    if (!effect.category || effect.kind < 0 || effect.kind > 20 || effect.variant < 0 ||
        effect.durationMs <= 0 || effect.fps <= 0 || effect.sourceWidth <= 0 || effect.sourceHeight <= 0) {
      throw new Error(`effect ${id}: invalid metadata`);
    }
    names.add(effect.name);
    categories.add(effect.category);
    const events = readEvents(api, effect);
    const metadataHash = metadataHashFor({ ...effect, events });
    const times = sampleTimes(effect, events);
    const frames = [];
    for (const scale of SCALES) {
      for (const sample of times) {
        const frame = captureFrame(api, effect, scale, sample, captureCapabilities);
        if (captureCapabilities.generation) {
          if (frame.generation !== expectedGeneration) {
            throw new Error(`effect ${id}: generation ${frame.generation} != ${expectedGeneration}`);
          }
          expectedGeneration += 1;
        }
        frames.push(frame);
      }
    }
    effects.push({ ...effect, events, metadataHash, frames });
  }
  if (categories.size !== 21) throw new Error(`expected 21 categories, got ${categories.size}`);
  const summary = {
    effects: effects.length,
    categories: categories.size,
    frames: effects.reduce((sum, effect) => sum + effect.frames.length, 0),
  };
  if (summary.frames !== COVERAGE_POLICY.expectedFrames) {
    throw new Error(`coverage policy expected ${COVERAGE_POLICY.expectedFrames} frames, got ${summary.frames}`);
  }
  return {
    schema: mode === 'raw' ? RAW_SCHEMA : REGRESSION_SCHEMA,
    hashAlgorithm: 'sha256',
    coverageContract: COVERAGE_CONTRACT,
    coveragePolicy: COVERAGE_POLICY,
    coveragePolicySha256: policySha256(),
    captureCapabilities,
    effectCount: EFFECT_COUNT,
    seed: SEED,
    scales: SCALES,
    wasmSha256,
    summary,
    effects,
  };
}

function assertLegacyCapture(manifest) {
  if (!manifest || manifest.schema !== LEGACY_SCHEMA || manifest.hashAlgorithm !== 'sha256' ||
      manifest.effectCount !== EFFECT_COUNT || manifest.seed !== SEED ||
      !isDeepStrictEqual(manifest.scales, SCALES) || !Array.isArray(manifest.effects) ||
      manifest.effects.length !== EFFECT_COUNT || !isSha256(manifest.wasmSha256)) {
    throw new Error(`unsupported legacy baseline contract; expected ${LEGACY_SCHEMA}`);
  }
  manifest.effects.forEach((effect, index) => {
    if (!effect || effect.id !== index || !Array.isArray(effect.events) || effect.events.length !== 3 ||
        !Array.isArray(effect.frames) || !isSha256(effect.metadataHash)) {
      throw new Error(`legacy baseline effect ${index}: invalid metadata or frames`);
    }
    const keys = new Set();
    for (const frame of effect.frames) {
      const key = aliasKey(frame.scale, frame.timeMs);
      if (keys.has(key)) throw new Error(`legacy baseline effect ${index}: duplicate frame ${key}`);
      if (frame.scale !== 1 && frame.scale !== 2) throw new Error(`legacy baseline effect ${index}: invalid scale`);
      for (const field of OLD_FRAME_FIELDS) {
        if (frame[field] === undefined) throw new Error(`legacy baseline effect ${index}: missing ${field}`);
      }
      keys.add(key);
    }
  });
}

function normalizeLegacyCapture(manifest) {
  return {
    ...manifest,
    effects: manifest.effects.map((effect) => ({
      ...effect,
      frames: effect.frames.map((frame) => ({
        ...frame,
        effect: effect.id,
        canonicalTick: canonicalTickFor(effect, frame.timeMs),
        seed: SEED,
        channels: [...COVERAGE_POLICY.frameChannels],
        fieldDisplayHash: null,
        paletteHash: null,
        materials: null,
        generation: null,
      })),
    })),
  };
}

function assertCaptureContract(manifest, mode) {
  const expectedSchema = mode === 'raw' ? RAW_SCHEMA : REGRESSION_SCHEMA;
  if (!manifest || manifest.schema !== expectedSchema || manifest.hashAlgorithm !== 'sha256' ||
      manifest.effectCount !== EFFECT_COUNT || manifest.seed !== SEED ||
      !isDeepStrictEqual(manifest.scales, SCALES) || !isSha256(manifest.wasmSha256) ||
      manifest.coverageContract !== COVERAGE_CONTRACT ||
      !isDeepStrictEqual(manifest.coveragePolicy, COVERAGE_POLICY) ||
      manifest.coveragePolicySha256 !== policySha256()) {
    throw new Error(`capture schema/hash/policy contract differs from ${expectedSchema}`);
  }
  if (!Array.isArray(manifest.effects) || manifest.effects.length !== EFFECT_COUNT) {
    throw new Error(`capture must contain exactly ${EFFECT_COUNT} effects`);
  }
  if (manifest.captureCapabilities !== undefined &&
      (typeof manifest.captureCapabilities?.fieldDisplay !== 'boolean' ||
       typeof manifest.captureCapabilities?.generation !== 'boolean')) {
    throw new Error('captureCapabilities must contain boolean fieldDisplay/generation values');
  }
  const fieldDisplayAvailable = manifest.captureCapabilities?.fieldDisplay !== false;
  const generationAvailable = manifest.captureCapabilities?.generation !== false;
  let totalFrames = 0;
  let expectedGeneration = 1;
  manifest.effects.forEach((effect, index) => {
    if (!effect || effect.id !== index || !Array.isArray(effect.events) || effect.events.length !== 3 ||
        !Array.isArray(effect.frames) || !isSha256(effect.metadataHash) ||
        effect.metadataHash !== metadataHashFor(effect)) {
      throw new Error(`capture effect ${index}: invalid id, events, metadata hash or frame list`);
    }
    const expectedAliases = new Set();
    for (const scale of SCALES) {
      for (const sample of sampleTimes(effect, effect.events)) expectedAliases.add(aliasKey(scale, sample.timeMs));
    }
    const aliases = new Set();
    const identities = new Map();
    for (const frame of effect.frames) {
      const alias = aliasKey(frame.scale, frame.timeMs);
      if (aliases.has(alias)) throw new Error(`capture effect ${index}: duplicate frame alias ${alias}`);
      if (!expectedAliases.has(alias)) throw new Error(`capture effect ${index}: unexpected frame alias ${alias}`);
      if (frame.effect !== index || frame.seed !== SEED || !isDeepStrictEqual(frame.channels, COVERAGE_POLICY.frameChannels) ||
          frame.canonicalTick !== canonicalTickFor(effect, frame.timeMs) ||
          frame.tick !== Math.floor(frame.timeMs * effect.fps / 1000 + 0.0000001)) {
        throw new Error(`capture effect ${index}: frame identity differs from canonical policy`);
      }
      for (const field of ['sizeHash', 'indexHash', 'rgbaHash', 'lightHash', 'displayHash', 'coverageHash', 'paletteHash', 'debugHash']) {
        if (!isSha256(frame[field])) throw new Error(`capture effect ${index}: invalid ${field}`);
      }
      if (fieldDisplayAvailable ? !isSha256(frame.fieldDisplayHash) : frame.fieldDisplayHash !== null) {
        throw new Error(`capture effect ${index}: fieldDisplayHash does not match capture capabilities`);
      }
      if (!Number.isInteger(frame.materials) || frame.materials <= 0) {
        throw new Error(`capture effect ${index}: invalid materials`);
      }
      if (generationAvailable) {
        if (!Number.isInteger(frame.generation) || frame.generation !== expectedGeneration) {
          throw new Error(`capture effect ${index}: invalid generation sequence`);
        }
        expectedGeneration += 1;
      } else if (frame.generation !== null) {
        throw new Error(`capture effect ${index}: generation must be null without the ABI`);
      }
      const identity = frameIdentity(frame);
      const comparable = canonicalJson(comparableRenderFrame(frame));
      if (identities.has(identity) && identities.get(identity) !== comparable) {
        throw new Error(`capture effect ${index}: aliases disagree for canonical frame ${identity}`);
      }
      identities.set(identity, comparable);
      aliases.add(alias);
    }
    if (aliases.size !== expectedAliases.size) throw new Error(`capture effect ${index}: incomplete frame coverage`);
    totalFrames += effect.frames.length;
  });
  if (totalFrames !== COVERAGE_POLICY.expectedFrames || manifest.summary?.frames !== totalFrames ||
      manifest.summary?.effects !== EFFECT_COUNT || manifest.summary?.categories !== 21 ||
      (generationAvailable && expectedGeneration !== totalFrames + 1)) {
    throw new Error(`capture frame/generation count differs from policy ${COVERAGE_POLICY.expectedFrames}`);
  }
}

async function loadCapture(path, mode, allowLegacy = false) {
  const bytes = await readFile(path);
  const original = JSON.parse(bytes.toString('utf8'));
  if (allowLegacy && original?.schema === LEGACY_SCHEMA) {
    assertLegacyCapture(original);
    return { bytes, sha256: sha256(bytes), original, manifest: normalizeLegacyCapture(original), legacy: true };
  }
  assertCaptureContract(original, mode);
  return { bytes, sha256: sha256(bytes), original, manifest: original, legacy: false };
}

function groupFrames(effect) {
  const groups = new Map();
  for (const frame of effect.frames) {
    const identity = frameIdentity(frame);
    let group = groups.get(identity);
    if (!group) {
      group = { frame, aliases: [], frames: [] };
      groups.set(identity, group);
    }
    group.aliases.push({ timeMs: frame.timeMs, tags: frame.tags });
    group.frames.push(frame);
  }
  for (const group of groups.values()) {
    group.frames.sort((left, right) => left.timeMs - right.timeMs);
    group.frame = group.frames[0];
    group.aliases.sort((left, right) => left.timeMs - right.timeMs);
  }
  return groups;
}

function compareCaptures(candidateInfo, baselineInfo) {
  const current = candidateInfo.manifest;
  const baseline = baselineInfo.manifest;
  const changes = [];
  const baselineFieldDisplayAvailable = !baselineInfo.legacy && baseline.captureCapabilities?.fieldDisplay !== false;
  const baselineGenerationAvailable = !baselineInfo.legacy && baseline.captureCapabilities?.generation !== false;
  const currentFieldDisplayAvailable = current.captureCapabilities?.fieldDisplay !== false;
  const currentGenerationAvailable = current.captureCapabilities?.generation !== false;
  const extensionsExpanded =
    (currentFieldDisplayAvailable && !baselineFieldDisplayAvailable) ||
    (currentGenerationAvailable && !baselineGenerationAvailable);
  if (extensionsExpanded) {
    changes.push({
      key: 'capabilities;fieldDisplay;generation',
      kind: 'coverage-capabilities',
      channels: [
        ...(currentFieldDisplayAvailable && !baselineFieldDisplayAvailable ? ['fieldDisplay'] : []),
        ...(currentGenerationAvailable && !baselineGenerationAvailable ? ['generation'] : []),
      ],
      changedFields: ['captureCapabilities'],
      before: {
        fieldDisplay: baselineFieldDisplayAvailable,
        generation: baselineGenerationAvailable,
      },
      after: {
        fieldDisplay: currentFieldDisplayAvailable,
        generation: currentGenerationAvailable,
      },
    });
  }
  const policyChanged = !isDeepStrictEqual(current.coveragePolicy, baseline.coveragePolicy) ||
    current.coveragePolicySha256 !== baseline.coveragePolicySha256 || baselineInfo.legacy;
  if (policyChanged) {
    changes.push({
      key: `policy;version=${COVERAGE_POLICY.version};sha256=${policySha256()}`,
      kind: 'coverage-policy',
      channels: ['coveragePolicy'],
      changedFields: ['coveragePolicy'],
      before: baselineInfo.legacy ? { schema: LEGACY_SCHEMA, samplePolicy: baselineInfo.original.samplePolicy } : {
        id: baseline.coveragePolicy.id, version: baseline.coveragePolicy.version, sha256: baseline.coveragePolicySha256,
      },
      after: { id: COVERAGE_POLICY.id, version: COVERAGE_POLICY.version, sha256: policySha256() },
    });
  }
  let coverageChangedFrames = 0;
  let pixelChangedFrames = 0;
  current.effects.forEach((effect) => {
    const expected = baseline.effects[effect.id];
    if (effect.metadataHash !== expected.metadataHash) {
      changes.push({
        key: `effect=${effect.id};scale=0;canonicalTick=-1;seed=${SEED};channels=metadata`,
        effect: effect.id,
        scale: 0,
        canonicalTick: -1,
        seed: SEED,
        channels: ['metadata'],
        kind: 'metadata',
        changedFields: ['metadata'],
        before: { metadataHash: expected.metadataHash },
        after: { metadataHash: effect.metadataHash },
      });
    }
    const expectedFrames = groupFrames(expected);
    const actualFrames = groupFrames(effect);
    const identities = new Set([...expectedFrames.keys(), ...actualFrames.keys()]);
    for (const identity of identities) {
      const beforeGroup = expectedFrames.get(identity);
      const afterGroup = actualFrames.get(identity);
      const before = beforeGroup?.frame || null;
      const after = afterGroup?.frame || null;
      if (!before || !after) {
        const available = before || after;
        const change = {
          key: changeKey({
            effect: effect.id, scale: available.scale, canonicalTick: available.canonicalTick,
            seed: available.seed, channels: ['sample-set'],
          }),
          effect: effect.id,
          scale: available.scale,
          canonicalTick: available.canonicalTick,
          seed: available.seed,
          channels: ['sample-set'],
          kind: 'coverage',
          changedFields: ['sample-set'],
          before,
          after,
          aliases: { before: beforeGroup?.aliases || [], after: afterGroup?.aliases || [] },
        };
        changes.push(change);
        coverageChangedFrames += 1;
        continue;
      }
      const changedFields = RENDER_FIELDS.filter((field) => !isDeepStrictEqual(after[field], before[field]));
      const aliasesChanged = !isDeepStrictEqual(beforeGroup.aliases, afterGroup.aliases);
      const beforeByAlias = new Map(beforeGroup.frames.map((frame) => [frame.timeMs, frame]));
      const afterByAlias = new Map(afterGroup.frames.map((frame) => [frame.timeMs, frame]));
      const aliasDiffs = [];
      for (const timeMs of new Set([...beforeByAlias.keys(), ...afterByAlias.keys()])) {
        const beforeAlias = beforeByAlias.get(timeMs) || null;
        const afterAlias = afterByAlias.get(timeMs) || null;
        const beforeDebug = beforeAlias ? { tick: beforeAlias.tick, debugHash: beforeAlias.debugHash } : null;
        const afterDebug = afterAlias ? { tick: afterAlias.tick, debugHash: afterAlias.debugHash } : null;
        if (!isDeepStrictEqual(beforeDebug, afterDebug)) aliasDiffs.push({ timeMs, before: beforeDebug, after: afterDebug });
      }
      if (!changedFields.length && !aliasesChanged && !aliasDiffs.length) continue;
      if ((baselineInfo.legacy || !baselineFieldDisplayAvailable || !baselineGenerationAvailable) &&
          changedFields.length && changedFields.every((field) => LEGACY_NEW_CHANNELS.has(field)) &&
          !aliasesChanged && !aliasDiffs.length) {
        // v1 had no raw field display/palette/materials/generation channels. Their
        // first appearance is coverage metadata, not an authorized pixel delta.
        continue;
      }
      const channels = [...new Set(changedFields.map((field) => CHANNEL_BY_FIELD[field]))];
      if (aliasDiffs.length) channels.push('debug');
      if (aliasesChanged) channels.push('alias-set');
      if (!channels.length) channels.push('alias-set');
      const pixelChange = changedFields.length > 0 || aliasDiffs.length > 0;
      const change = {
        key: changeKey({
          effect: effect.id, scale: after.scale, canonicalTick: after.canonicalTick,
          seed: after.seed, channels,
        }),
        effect: effect.id,
        scale: after.scale,
        canonicalTick: after.canonicalTick,
        seed: after.seed,
        channels,
        kind: pixelChange ? 'pixel' : 'coverage',
        changedFields: changedFields.length ? changedFields : (aliasesChanged ? ['alias-set'] : ['debug']),
        before,
        after,
        aliases: { before: beforeGroup.aliases, after: afterGroup.aliases },
        aliasDiffs,
      };
      changes.push(change);
      if (pixelChange) pixelChangedFrames += 1;
      else coverageChangedFrames += 1;
    }
  });
  changes.sort((left, right) => {
    const leftEffect = left.effect ?? -1;
    const rightEffect = right.effect ?? -1;
    return leftEffect - rightEffect || (left.scale ?? 0) - (right.scale ?? 0) ||
      (left.canonicalTick ?? -1) - (right.canonicalTick ?? -1) || left.key.localeCompare(right.key);
  });
  const changedEffects = new Set(changes.filter((change) => change.effect !== undefined).map((change) => change.effect));
  return {
    changes,
    summary: {
      changedEffects: changedEffects.size,
      changedFrames: coverageChangedFrames + pixelChangedFrames,
      coverageChangedFrames,
      pixelChangedFrames,
      policyChanged,
    },
  };
}

const captureReference = (path, info) => ({
  file: basename(path),
  sha256: info.sha256,
  schema: info.original.schema,
  wasmSha256: info.original.wasmSha256,
  captureCapabilities: info.original.captureCapabilities || null,
  summary: info.original.summary,
});

async function companionBaseline(mode, required = true) {
  const path = new URL(mode === 'raw' ? './vfx-golden.json' : './vfx-raw-golden.json', import.meta.url);
  try {
    const bytes = await readFile(path);
    const manifest = JSON.parse(bytes.toString('utf8'));
    if (!isSha256(manifest.wasmSha256)) throw new Error(`companion baseline lacks WASM SHA-256: ${path.pathname}`);
    return {
      file: basename(path.pathname),
      sha256: sha256(bytes),
      schema: manifest.schema,
      wasmSha256: manifest.wasmSha256,
    };
  } catch (error) {
    if (error && error.code === 'ENOENT') {
      if (!required) return null;
      throw new Error(`required companion baseline is absent: ${mode === 'raw' ? 'engine/scripts/vfx-golden.json' : 'engine/scripts/vfx-raw-golden.json'}`);
    }
    throw error;
  }
}

async function changeManifestBody(baselinePath, baselineInfo, candidatePath, candidateInfo, mode, requireCompanion = false) {
  const comparison = compareCaptures(candidateInfo, baselineInfo);
  const companion = await companionBaseline(mode, requireCompanion);
  return {
    schema: MANIFEST_SCHEMA,
    hashAlgorithm: 'sha256',
    coveragePolicy: {
      schema: COVERAGE_POLICY.schema,
      id: COVERAGE_POLICY.id,
      version: COVERAGE_POLICY.version,
      sha256: policySha256(),
    },
    baseline: captureReference(baselinePath, baselineInfo),
    candidate: captureReference(candidatePath, candidateInfo),
    companionBaseline: companion,
    companionPending: companion === null,
    metadataChanges: comparison.changes.filter((change) => change.kind === 'coverage-policy' || change.kind === 'coverage-capabilities'),
    changes: comparison.changes.filter((change) => change.kind !== 'coverage-policy' && change.kind !== 'coverage-capabilities'),
    summary: comparison.summary,
    performanceBaselineSha256: candidateInfo.sha256,
  };
}

async function initializationManifestBody(candidatePath, candidateInfo, mode) {
  const provenance = candidateInfo.original.provenance;
  if (!provenance || !isSha256(provenance.baselineSha256) || !isSha256(provenance.baselineWasmSha256) ||
      provenance.preChangeWasmSha256 !== candidateInfo.original.wasmSha256 ||
      provenance.preservedPreChangeWasmRequired !== true) {
    throw new Error('initialization requires candidate --baseline provenance and an explicit pre-change WASM SHA');
  }
  return {
    schema: MANIFEST_SCHEMA,
    hashAlgorithm: 'sha256',
    initialization: true,
    provenance,
    coveragePolicy: {
      schema: COVERAGE_POLICY.schema,
      id: COVERAGE_POLICY.id,
      version: COVERAGE_POLICY.version,
      sha256: policySha256(),
    },
    baseline: null,
    candidate: captureReference(candidatePath, candidateInfo),
    companionBaseline: await companionBaseline(mode),
    companionPending: false,
    metadataChanges: [],
    changes: [],
    summary: {
      changedEffects: 0,
      changedFrames: 0,
      coverageChangedFrames: 0,
      pixelChangedFrames: 0,
      policyChanged: false,
    },
    performanceBaselineSha256: candidateInfo.sha256,
  };
}

const sealManifest = (body) => ({ ...body, manifestSha256: sha256(canonicalJson(body)) });

async function createChangeManifest(baselinePath, candidatePath, mode) {
  const baselineInfo = await loadCapture(baselinePath, mode, true);
  const candidateInfo = await loadCapture(candidatePath, mode, false);
  return sealManifest(await changeManifestBody(baselinePath, baselineInfo, candidatePath, candidateInfo, mode));
}

async function createInitializationManifest(candidatePath, mode) {
  const candidateInfo = await loadCapture(candidatePath, mode, false);
  return sealManifest(await initializationManifestBody(candidatePath, candidateInfo, mode));
}

async function readManifest(path) {
  const bytes = await readFile(path);
  const manifest = JSON.parse(bytes.toString('utf8'));
  if (!manifest || manifest.schema !== MANIFEST_SCHEMA || manifest.hashAlgorithm !== 'sha256' ||
      !isSha256(manifest.manifestSha256)) {
    throw new Error(`manifest schema/hash contract differs from ${MANIFEST_SCHEMA}`);
  }
  const { manifestSha256, ...body } = manifest;
  if (sha256(canonicalJson(body)) !== manifestSha256) throw new Error('change manifest SHA-256 mismatch');
  return manifest;
}

function verifyManifestReferences(manifest, baselineInfo, candidateInfo, allowPendingCompanion = false) {
  if (manifest.baseline?.sha256 !== baselineInfo.sha256 || manifest.candidate?.sha256 !== candidateInfo.sha256 ||
      manifest.baseline?.schema !== baselineInfo.original.schema || manifest.candidate?.schema !== candidateInfo.original.schema ||
      manifest.baseline?.wasmSha256 !== baselineInfo.original.wasmSha256 ||
      manifest.candidate?.wasmSha256 !== candidateInfo.original.wasmSha256 ||
      !isDeepStrictEqual(manifest.baseline?.captureCapabilities || null, baselineInfo.original.captureCapabilities || null) ||
      !isDeepStrictEqual(manifest.candidate?.captureCapabilities || null, candidateInfo.original.captureCapabilities || null)) {
    throw new Error('change manifest baseline/candidate SHA or provenance mismatch');
  }
  if (manifest.coveragePolicy?.sha256 !== policySha256() ||
      candidateInfo.original.coveragePolicySha256 !== policySha256() ||
      (!baselineInfo.legacy && baselineInfo.original.coveragePolicySha256 !== policySha256())) {
    throw new Error('change manifest coverage policy SHA mismatch');
  }
  if (manifest.performanceBaselineSha256 !== candidateInfo.sha256 ||
      (!allowPendingCompanion && (!manifest.companionBaseline || manifest.companionPending !== false))) {
    throw new Error('change manifest performance/companion baseline contract mismatch');
  }
}

function verifyPromotedBaseline(manifest, baselineInfo) {
  if (manifest.candidate?.schema !== baselineInfo.original.schema) {
    throw new Error(`manifest candidate schema ${manifest.candidate?.schema} does not match baseline schema ${baselineInfo.original.schema}; use the matching regression/raw manifest`);
  }
  if (manifest.candidate?.sha256 !== baselineInfo.sha256) {
    const baselineCapabilities = baselineInfo.original.captureCapabilities || { fieldDisplay: true, generation: true };
    if (baselineCapabilities.fieldDisplay === false || baselineCapabilities.generation === false) {
      throw new Error('raw/regression baseline predates the reviewed post-build candidate; promote the matching post-build baseline before check');
    }
    throw new Error('checked baseline is not the promoted candidate recorded by the manifest');
  }
  if (manifest.candidate?.schema !== baselineInfo.original.schema ||
      manifest.candidate?.wasmSha256 !== baselineInfo.original.wasmSha256 ||
      !isDeepStrictEqual(manifest.candidate?.captureCapabilities || null, baselineInfo.original.captureCapabilities || null)) {
    throw new Error('checked baseline is not the reviewed candidate recorded by the manifest');
  }
  if (manifest.coveragePolicy?.sha256 !== policySha256() ||
      baselineInfo.original.coveragePolicySha256 !== policySha256()) {
    throw new Error('checked baseline coverage policy SHA mismatch');
  }
  if (manifest.performanceBaselineSha256 !== baselineInfo.sha256) {
    throw new Error('performance baseline SHA does not match the promoted baseline');
  }
  if (!manifest.companionBaseline || manifest.companionPending !== false) throw new Error('change manifest is missing its required companion baseline');
}

function verifyInitializationManifest(manifest, candidateInfo) {
  if (manifest.initialization !== true || manifest.baseline !== null ||
      manifest.candidate?.sha256 !== candidateInfo.sha256 ||
      manifest.candidate?.schema !== candidateInfo.original.schema ||
      manifest.candidate?.wasmSha256 !== candidateInfo.original.wasmSha256 ||
      !isDeepStrictEqual(manifest.candidate?.captureCapabilities || null, candidateInfo.original.captureCapabilities || null) ||
      manifest.coveragePolicy?.sha256 !== policySha256() ||
      candidateInfo.original.coveragePolicySha256 !== policySha256() ||
      manifest.performanceBaselineSha256 !== candidateInfo.sha256 ||
      !manifest.companionBaseline || manifest.companionPending !== false || !Array.isArray(manifest.changes) || manifest.changes.length !== 0 ||
      !Array.isArray(manifest.metadataChanges) || manifest.metadataChanges.length !== 0 ||
      manifest.summary?.changedEffects !== 0 || manifest.summary?.changedFrames !== 0 ||
      manifest.summary?.pixelChangedFrames !== 0 || manifest.summary?.coverageChangedFrames !== 0 ||
      !isDeepStrictEqual(manifest.provenance, candidateInfo.original.provenance) ||
      !isSha256(manifest.provenance?.baselineSha256) ||
      !isSha256(manifest.provenance?.baselineWasmSha256) ||
      manifest.provenance?.preChangeWasmSha256 !== candidateInfo.original.wasmSha256 ||
      manifest.provenance?.preservedPreChangeWasmRequired !== true) {
    throw new Error('initialization manifest candidate/policy/companion/performance contract mismatch');
  }
}

async function verifyCompanionBaseline(manifest, mode) {
  const reference = manifest.companionBaseline;
  if (!reference || manifest.companionPending !== false) throw new Error('change manifest is missing its required companion baseline');
  const path = new URL(mode === 'raw' ? './vfx-golden.json' : './vfx-raw-golden.json', import.meta.url);
  const bytes = await readFile(path);
  const companion = JSON.parse(bytes.toString('utf8'));
  if (sha256(bytes) !== reference.sha256 || companion.schema !== reference.schema ||
      companion.wasmSha256 !== reference.wasmSha256 || !isSha256(reference.wasmSha256)) {
    throw new Error('companion golden baseline SHA/WASM provenance differs from the change manifest');
  }
}

function validateManifestAgainstBaseline(manifest, baselineInfo) {
  const baseline = baselineInfo.manifest;
  for (const change of manifest.changes) {
    if (change.effect === undefined) continue;
    const effect = baseline.effects[change.effect];
    if (!effect) throw new Error(`manifest effect ${change.effect} is absent from promoted baseline`);
    if (change.kind === 'metadata') {
      if (change.after?.metadataHash !== effect.metadataHash) {
        throw new Error(`manifest metadata after-state differs for effect ${change.effect}`);
      }
      continue;
    }
    const groups = groupFrames(effect);
    const group = [...groups.values()].find((entry) => frameBaseIdentity(entry.frame) ===
      [change.effect, change.scale, change.canonicalTick, change.seed].join(':'));
    if (change.after === null) {
      if (group) throw new Error(`manifest removed frame still exists for effect ${change.effect}`);
      continue;
    }
    if (!group || canonicalJson(comparableFrame(group.frame)) !== canonicalJson(comparableFrame(change.after))) {
      throw new Error(`manifest per-frame after-state differs for ${change.key}`);
    }
    for (const aliasDiff of change.aliasDiffs || []) {
      const aliasFrame = group.frames.find((frame) => frame.timeMs === aliasDiff.timeMs) || null;
      const actualDebug = aliasFrame ? { tick: aliasFrame.tick, debugHash: aliasFrame.debugHash } : null;
      if (canonicalJson(actualDebug) !== canonicalJson(aliasDiff.after)) {
        throw new Error(`manifest alias debug after-state differs for ${change.key} at ${aliasDiff.timeMs}ms`);
      }
    }
  }
}

async function recordRawManifest(mode, manifest) {
  if (mode === 'raw') await atomicWrite(RAW_MANIFEST_PATH, `${JSON.stringify(manifest, null, 2)}\n`);
}

function printSummary(manifest) {
  const summary = manifest.summary;
  console.log(`VFX change manifest: ${summary.changedEffects} effects, ${summary.changedFrames} frames (${summary.pixelChangedFrames} pixel, ${summary.coverageChangedFrames} coverage), policyChanged=${summary.policyChanged}`);
  for (const change of manifest.changes) {
    console.log(`  ${change.kind} ${change.key}`);
  }
}

export async function runVfxContractCli(mode, args) {
  const options = parseArgs(args);
  if (options.writeCandidate) {
    let provenance = options.baseline ? await loadCapture(options.baseline, mode, true) : null;
    let provenanceFile = options.baseline;
    if (!provenance && mode === 'raw') {
      const companion = await companionBaseline('raw');
      provenance = { sha256: companion.sha256, original: { schema: companion.schema, wasmSha256: companion.wasmSha256 } };
      provenanceFile = companion.file;
    }
    const { wasmSha256, api, captureCapabilities } = await loadCurrentWasm();
    const candidate = await buildManifest(api, wasmSha256, mode, captureCapabilities);
    if (provenance) {
      candidate.provenance = {
        baselineFile: basename(provenanceFile),
        baselineSha256: provenance.sha256,
        baselineSchema: provenance.original.schema,
        baselineWasmSha256: provenance.original.wasmSha256,
        preChangeWasmSha256: candidate.wasmSha256,
        preservedPreChangeWasmRequired: true,
      };
    }
    await atomicWrite(options.writeCandidate, `${JSON.stringify(candidate, null, 2)}\n`);
    console.log(`VFX CANDIDATE WRITTEN: ${candidate.summary.effects} effects, ${candidate.summary.frames} frames, wasm ${wasmSha256}, ${options.writeCandidate}`);
    return;
  }
  if (options.init) {
    const manifest = await createInitializationManifest(options.init, mode);
    await atomicWrite(options.out, `${JSON.stringify(manifest, null, 2)}\n`);
    console.log(`VFX INITIALIZATION MANIFEST WRITTEN: ${manifest.manifestSha256}, candidate ${manifest.candidate.sha256}, ${options.out}`);
    return;
  }
  if (options.diff) {
    const baselineExists = await pathExists(options.diff[0]);
    const manifest = baselineExists
      ? await createChangeManifest(options.diff[0], options.diff[1], mode)
      : await createInitializationManifest(options.diff[1], mode);
    await atomicWrite(options.out, `${JSON.stringify(manifest, null, 2)}\n`);
    printSummary(manifest);
    console.log(`VFX CHANGE MANIFEST WRITTEN: ${manifest.manifestSha256}, ${options.out}${baselineExists ? '' : ' (initialization)'}`);
    return;
  }
  let activeManifestPath = options.manifest;
  let manifest = await readManifest(activeManifestPath);
  if (mode === 'raw' && manifest.candidate?.schema !== RAW_SCHEMA && await pathExists(RAW_MANIFEST_PATH)) {
    activeManifestPath = RAW_MANIFEST_PATH;
    manifest = await readManifest(activeManifestPath);
    console.log(`VFX RAW MANIFEST RESOLVED: ${activeManifestPath}`);
  }
  if (options.promote) {
    const [candidatePath, baselinePath] = options.promote;
    const candidateInfo = await loadCapture(candidatePath, mode, false);
    const { wasmSha256 } = await loadCurrentWasm();
    if (wasmSha256 !== candidateInfo.original.wasmSha256) {
      throw new Error('current wasm-pkg/pixel_foundry.wasm SHA differs from the reviewed candidate; regenerate --write-candidate and --diff after the unique build before promote');
    }
    if (manifest.initialization === true) {
      verifyInitializationManifest(manifest, candidateInfo);
      await verifyCompanionBaseline(manifest, mode);
      validateManifestAgainstBaseline(manifest, candidateInfo);
      await atomicCreate(baselinePath, candidateInfo.bytes);
      await recordRawManifest(mode, manifest);
      console.log(`VFX BASELINE INITIALIZED: ${candidateInfo.sha256}, manifest ${manifest.manifestSha256}, ${baselinePath}`);
      printSummary(manifest);
      return;
    }
    const baselineInfo = await loadCapture(baselinePath, mode, true);
    const pendingCompanion = manifest.companionPending === true;
    verifyManifestReferences(manifest, baselineInfo, candidateInfo, pendingCompanion);
    const expectedBody = await changeManifestBody(baselinePath, baselineInfo, candidatePath, candidateInfo, mode, true);
    const { manifestSha256, ...actualBody } = manifest;
    const withoutCompanion = ({ companionBaseline, companionPending, ...rest }) => rest;
    if (!isDeepStrictEqual(withoutCompanion(actualBody), withoutCompanion(expectedBody))) {
      throw new Error('change manifest per-frame diff is stale or modified');
    }
    validateManifestAgainstBaseline(manifest, candidateInfo);
    if (pendingCompanion) {
      if (!expectedBody.companionBaseline || expectedBody.companionPending !== false) {
        throw new Error('companion baseline is still absent; cannot hydrate manifest');
      }
      const hydrated = sealManifest(expectedBody);
      await atomicWrite(activeManifestPath, `${JSON.stringify(hydrated, null, 2)}\n`);
      await atomicWrite(baselinePath, candidateInfo.bytes);
      await recordRawManifest(mode, hydrated);
      console.log(`VFX MANIFEST HYDRATED: ${hydrated.manifestSha256}, companion ${hydrated.companionBaseline.sha256}`);
      console.log(`VFX BASELINE PROMOTED: ${candidateInfo.sha256}, manifest ${hydrated.manifestSha256}, ${baselinePath}`);
      printSummary(hydrated);
      return;
    }
    if (!isDeepStrictEqual(actualBody, expectedBody)) throw new Error('change manifest per-frame diff is stale or modified');
    await atomicWrite(baselinePath, candidateInfo.bytes);
    await recordRawManifest(mode, manifest);
    console.log(`VFX BASELINE PROMOTED: ${candidateInfo.sha256}, manifest ${manifestSha256}, ${baselinePath}`);
    printSummary(manifest);
    return;
  }
  const baselineInfo = await loadCapture(options.check, mode, false);
  verifyPromotedBaseline(manifest, baselineInfo);
  await verifyCompanionBaseline(manifest, mode);
  if (baselineInfo.sha256 !== manifest.candidate.sha256) throw new Error('checked baseline is not the promoted candidate');
  validateManifestAgainstBaseline(manifest, baselineInfo);
  const { wasmSha256, api, captureCapabilities } = await loadCurrentWasm();
  if (wasmSha256 !== baselineInfo.original.wasmSha256) {
    const baselineCapabilities = baselineInfo.original.captureCapabilities || { fieldDisplay: true, generation: true };
    if (baselineCapabilities.fieldDisplay === false || baselineCapabilities.generation === false) {
      throw new Error('baseline predates the current WASM/ABI; run --write-candidate and --diff after the build, then promote the matching baseline before check');
    }
    throw new Error('current WASM SHA differs from the frozen baseline');
  }
  const current = await buildManifest(api, wasmSha256, mode, captureCapabilities);
  const comparison = compareCaptures(
    { manifest: current, original: current, sha256: baselineInfo.sha256, legacy: false },
    baselineInfo,
  );
  if (comparison.changes.length) {
    for (const change of comparison.changes) console.error(`  unapproved ${change.kind} ${change.key}`);
    throw new Error(`unapproved VFX changes: ${comparison.summary.changedEffects} effects, ${comparison.summary.changedFrames} frames`);
  }
  console.log(`VFX CONTRACT OK: ${current.summary.effects} effects, ${current.summary.frames} frames, policy ${COVERAGE_POLICY.id}@${COVERAGE_POLICY.version}, baseline ${baselineInfo.sha256}, manifest ${manifest.manifestSha256}`);
}
