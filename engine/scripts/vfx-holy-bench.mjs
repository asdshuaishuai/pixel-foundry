// Auxiliary Holy pillar report comparator: native inspector frames, the actual
// inspector card, and an active held single-card gallery at 1x/2x. This is not
// the approved A/B performance gate; scripts/vfx-gallery-bench.mjs is the sole
// 5-round same-process AB/BA gate. No browser/rAF/GPU work is timed.
// Usage: node engine/scripts/vfx-holy-bench.mjs [--frames 30] [--warmup 5] --out <json>
//        [--baseline <report.json> --compare 1.1] [--max-memory-growth 0]
import { createHash } from 'node:crypto';
import { readFile, writeFile } from 'node:fs/promises';
import { loadRaw, nativeSurfacePixels, nativeSurfaceSize } from './raw-test-utils.mjs';
import { createRawVfxApi } from './raw-foundry-api.mjs';

const EFFECT_ID = 145;
const SEED = 17;
const sha256 = (bytes) => createHash('sha256').update(bytes).digest('hex');

function optionValue(args, name, fallback = null) {
  const prefix = `--${name}=`;
  const inline = args.find((arg) => arg.startsWith(prefix));
  if (inline !== undefined) {
    const value = inline.slice(prefix.length);
    if (!value) throw new Error(`--${name} requires a value`);
    return value;
  }
  const index = args.indexOf(`--${name}`);
  if (index >= 0) {
    const value = args[index + 1];
    if (!value || value.startsWith('--')) throw new Error(`--${name} requires a value`);
    return value;
  }
  return fallback;
}

function positiveIntegerOption(args, name, fallback) {
  const value = Number(optionValue(args, name, fallback));
  if (!Number.isInteger(value) || value <= 0) throw new Error(`--${name} must be a positive integer`);
  return value;
}

function nonNegativeIntegerOption(args, name, fallback) {
  const value = Number(optionValue(args, name, fallback));
  if (!Number.isInteger(value) || value < 0) throw new Error(`--${name} must be a non-negative integer`);
  return value;
}

function positiveNumberOption(args, name, fallback) {
  const value = Number(optionValue(args, name, fallback));
  if (!Number.isFinite(value) || value <= 0) throw new Error(`--${name} must be a positive number`);
  return value;
}

function parseArgs(args) {
  const known = new Set([
    '--frames', '--warmup', '--out', '--baseline', '--compare',
    '--max-memory-growth', '--golden',
  ]);
  for (let index = 0; index < args.length; index++) {
    const arg = args[index];
    const name = arg.split('=', 1)[0];
    if (!known.has(name)) throw new Error(`unknown argument: ${arg}`);
    if (arg === name) {
      const value = args[index + 1];
      if (!value || value.startsWith('--')) throw new Error(`${name} requires a value`);
      index += 1;
    }
  }
  const baseline = optionValue(args, 'baseline');
  const compare = optionValue(args, 'compare');
  if (compare !== null && !baseline) throw new Error('--compare requires --baseline');
  return {
    frames: positiveIntegerOption(args, 'frames', 30),
    warmup: positiveIntegerOption(args, 'warmup', 5),
    out: optionValue(args, 'out'),
    baseline,
    compare: baseline ? positiveNumberOption(args, 'compare', 1.1) : null,
    maxMemoryGrowth: nonNegativeIntegerOption(args, 'max-memory-growth', 0),
    golden: optionValue(args, 'golden'),
  };
}

const percentile = (sorted, fraction) => {
  if (!sorted.length) return 0;
  const index = Math.max(0, Math.min(sorted.length - 1, Math.ceil(sorted.length * fraction) - 1));
  return sorted[index];
};

const summarize = (samples) => {
  const sorted = [...samples].sort((left, right) => left - right);
  return {
    medianMs: percentile(sorted, 0.5),
    p95Ms: percentile(sorted, 0.95),
    minMs: sorted[0],
    maxMs: sorted[sorted.length - 1],
    samples: sorted.length,
  };
};

const nowNs = () => process.hrtime.bigint();
const elapsedMs = (start) => Number(nowNs() - start) / 1e6;

function measure(pf, render, frames, warmup) {
  let memoryHighWaterBytes = pf.memory.buffer.byteLength;
  const sampleMemory = () => {
    memoryHighWaterBytes = Math.max(memoryHighWaterBytes, pf.memory.buffer.byteLength);
  };
  for (let index = 0; index < warmup; index++) {
    render();
    sampleMemory();
  }
  const memoryAfterWarmup = pf.memory.buffer.byteLength;
  const samples = [];
  for (let index = 0; index < frames; index++) {
    const start = nowNs();
    render();
    samples.push(elapsedMs(start));
    sampleMemory();
  }
  return {
    ...summarize(samples),
    samplesMs: samples,
    memoryAfterWarmup,
    memoryAfter: pf.memory.buffer.byteLength,
    memoryDelta: pf.memory.buffer.byteLength - memoryAfterWarmup,
    memoryHighWaterBytes,
  };
}

const debugSnapshot = (api) => {
  const debug = Array.from(api.debug());
  return {
    tick: debug[0],
    fxPixels: debug[1],
    lightSum: debug[2],
    lightPeak: debug[3],
    uniqueColors: debug[4],
    seed: debug[5],
  };
};

function setClarity(pf, mode) {
  pf.vfx.setClarity(mode);
  const size = pf.size('vfxGallery');
  const expected = mode === 1 ? { width: 960, height: 840 } : { width: 960, height: 540 };
  if (size.width !== expected.width || size.height !== expected.height) {
    throw new Error(`clarity ${mode}: expected ${expected.width}x${expected.height}, got ${size.width}x${size.height}`);
  }
}

function benchmarkInspectorFrame(pf, timeMs, scale, options) {
  const api = pf.vfx;
  const expected = scale === 2 ? { width: 320, height: 240 } : { width: 160, height: 120 };
  const render = () => {
    const size = api.frameAt({ effect: EFFECT_ID, timeMs, seed: SEED, scale });
    if (size.width !== expected.width || size.height !== expected.height) {
      throw new Error(`inspector frame ${scale}x: expected ${expected.width}x${expected.height}, got ${size.width}x${size.height}`);
    }
  };
  return {
    api: 'vfx.frameAt',
    nativeScale: scale,
    outputSize: expected,
    ...measure(pf, render, options.frames, options.warmup),
    debug: debugSnapshot(api),
  };
}

function benchmarkInspectorCard(pf, timeMs, mode, options) {
  const api = pf.vfx;
  const render = () => api.renderLab({ effect: EFFECT_ID, timeMs, seed: SEED });
  const result = measure(pf, render, options.frames, options.warmup);
  const outputSize = pf.size('vfxStage');
  if (outputSize.width !== 480 || outputSize.height !== 300) {
    throw new Error(`inspector card: expected 480x300, got ${outputSize.width}x${outputSize.height}`);
  }
  return {
    api: 'vfx.renderLab',
    clarityMode: mode,
    nativeScale: 1,
    outputSize,
    note: 'The inspector card remains canonical 1x; use inspector.nativeFrame for true 2x rendering.',
    ...result,
    debug: debugSnapshot(api),
  };
}

function benchmarkActiveGallery(pf, timeMs, mode, options) {
  const api = pf.vfx;
  setClarity(pf, mode);
  const render = () => api.renderGallery({ ids: [EFFECT_ID], selected: EFFECT_ID, timeMs, seed: SEED });
  const result = measure(pf, render, options.frames, options.warmup);
  return {
    api: 'vfx.renderGallery',
    clarityMode: mode,
    nativeScale: mode === 1 ? 2 : 1,
    cardCount: 1,
    selectedId: EFFECT_ID,
    timeMode: 'active-held',
    outputSize: pf.size('vfxGallery'),
    galleryPixelHash: sha256(pf.pixels('vfxGallery')),
    ...result,
  };
}

function compareReports(current, baseline, ratio, maxMemoryGrowth) {
  if (!baseline || baseline.schema !== 'pixel-foundry.vfx-holy-bench.v2') {
    throw new Error('--baseline must be a v2 Holy benchmark report with memory high-water and gallery hashes');
  }
  if (!/^[a-f0-9]{64}$/.test(baseline.wasmSha256 || '')) throw new Error('--baseline report lacks a valid WASM SHA-256');
  const failures = [];
  const comparisons = [];
  for (const mode of current.modes) {
    const before = baseline.modes.find((entry) => entry.scale === mode.scale && entry.clarityMode === mode.clarityMode);
    if (!before) throw new Error(`baseline report lacks clarity mode ${mode.clarityMode}`);
    for (const [workload, metric, beforeMetric] of [
      ['inspectorNativeFrame', mode.inspector.nativeFrame, before.inspector.nativeFrame],
      ['inspectorCard', mode.inspector.card, before.inspector.card],
      ['activeSingleCardGallery', mode.activeSingleCardGallery, before.activeSingleCardGallery],
    ]) {
      for (const statistic of ['medianMs', 'p95Ms']) {
        const actual = metric[statistic];
        const limit = beforeMetric[statistic] * ratio;
        const passed = actual <= limit;
        comparisons.push({ scale: mode.scale, workload, statistic, actual, baseline: beforeMetric[statistic], limit, passed });
        if (!passed) failures.push(`${mode.scale}x ${workload} ${statistic}: ${actual} > ${limit}`);
      }
      const memoryGrowth = metric.memoryHighWaterBytes - beforeMetric.memoryHighWaterBytes;
      if (!Number.isInteger(metric.memoryHighWaterBytes) || !Number.isInteger(beforeMetric.memoryHighWaterBytes)) {
        throw new Error(`baseline/current ${workload} lacks memoryHighWaterBytes`);
      }
      if (memoryGrowth > maxMemoryGrowth) {
        failures.push(`${mode.scale}x ${workload} memory growth ${memoryGrowth} > ${maxMemoryGrowth}`);
      }
    }
    if (mode.activeSingleCardGallery.galleryPixelHash !== before.activeSingleCardGallery.galleryPixelHash) {
      failures.push(`${mode.scale}x gallery pixel hash differs from baseline`);
    }
  }
  return { ratio, maxMemoryGrowthBytes: maxMemoryGrowth, baselineWasmSha256: baseline.wasmSha256, comparisons, failures };
}

async function main() {
  const options = parseArgs(process.argv.slice(2));
  const baselineReport = options.baseline ? JSON.parse(await readFile(options.baseline, 'utf8')) : null;
  const wasmBytes = await readFile(new URL('../wasm-pkg/pixel_foundry.wasm', import.meta.url));
  const wasmSha256 = createHash('sha256').update(wasmBytes).digest('hex');
  let golden = null;
  if (options.golden) {
    const bytes = await readFile(options.golden);
    golden = { sha256: sha256(bytes), wasmSha256: JSON.parse(bytes.toString('utf8')).wasmSha256 };
    if (golden.wasmSha256 !== wasmSha256) throw new Error('--golden wasmSha256 does not match the current artifact');
  }
  const instance = await loadRaw(wasmBytes);
  const api = createRawVfxApi(instance);
  const pf = {
    raw: instance.raw,
    memory: instance.memory,
    vfx: api,
    size: (name) => nativeSurfaceSize(instance.raw, name),
    pixels: (name) => nativeSurfacePixels(instance.raw, instance.memory, name),
  };
  if (api.count() !== 244) throw new Error(`expected 244 effects, got ${api.count()}`);
  if (api.name(EFFECT_ID) !== 'Holy pillar' || api.category(EFFECT_ID) !== 'holy' ||
      api.kind(EFFECT_ID) !== 12 || api.variant(EFFECT_ID) !== 6) {
    throw new Error('effect 145 is not the fixed Holy pillar registry entry');
  }
  const activeEventMs = api.eventTimeMs(EFFECT_ID, 1);
  const activeTick = Math.ceil(activeEventMs * api.fps(EFFECT_ID) / 1000 - 0.0000001);
  const timeMs = activeTick * 1000 / api.fps(EFFECT_ID);
  const modes = [];
  try {
    for (const mode of [0, 1]) {
      setClarity(pf, mode);
      const scale = mode === 1 ? 2 : 1;
      modes.push({
        scale,
        clarityMode: mode,
        inspector: {
          nativeFrame: benchmarkInspectorFrame(pf, timeMs, scale, options),
          card: benchmarkInspectorCard(pf, timeMs, mode, options),
        },
        activeSingleCardGallery: benchmarkActiveGallery(pf, timeMs, mode, options),
      });
    }
  } finally {
    api.setClarity(0);
  }
  const comparison = baselineReport ? compareReports({ modes }, baselineReport, options.compare, options.maxMemoryGrowth) : null;
  const failures = comparison?.failures || [];
  const report = {
    schema: 'pixel-foundry.vfx-holy-bench.v2',
    role: 'auxiliary-report-comparator',
    approvedGate: 'scripts/vfx-gallery-bench.mjs',
    status: baselineReport ? (failures.length ? 'failed' : 'passed') : 'measured',
    effect: { id: EFFECT_ID, name: api.name(EFFECT_ID), category: api.category(EFFECT_ID) },
    seed: SEED,
    timeMs,
    activeEventMs,
    activeTick,
    timeMode: 'active-held',
    frames: options.frames,
    warmup: options.warmup,
    percentileMethod: 'nearest-rank',
    runtime: { node: process.version, platform: process.platform, arch: process.arch },
    wasmSha256,
    golden,
    comparison,
    modes,
  };
  const json = `${JSON.stringify(report, null, 2)}\n`;
  if (options.out) await writeFile(options.out, json);
  if (!baselineReport) {
    console.log(json);
    console.log(`HOLY BENCH AUXILIARY MEASURED: effect ${EFFECT_ID}, ${options.frames} frames + ${options.warmup} warmup per workload (no --baseline comparison; approved gate is vfx-gallery-bench.mjs)`);
    return;
  }
  console.log(JSON.stringify({
    status: report.status,
    modes: modes.map((mode) => ({
      scale: mode.scale,
      inspectorNativeFrameMedianMs: mode.inspector.nativeFrame.medianMs,
      inspectorNativeFrameP95Ms: mode.inspector.nativeFrame.p95Ms,
      inspectorCardMedianMs: mode.inspector.card.medianMs,
      inspectorCardP95Ms: mode.inspector.card.p95Ms,
      galleryMedianMs: mode.activeSingleCardGallery.medianMs,
      galleryP95Ms: mode.activeSingleCardGallery.p95Ms,
      galleryPixelHash: mode.activeSingleCardGallery.galleryPixelHash,
    })),
    failures,
  }, null, 2));
  if (failures.length) throw new Error(failures.join('; '));
  console.log(`HOLY BENCH AUXILIARY OK: effect ${EFFECT_ID}, ${options.frames} frames + ${options.warmup} warmup per workload, ratio ${options.compare}, memory budget ${options.maxMemoryGrowth} bytes; approved gate is vfx-gallery-bench.mjs`);
}

main().catch((error) => {
  console.error(`HOLY BENCH FAILED: ${error && error.message ? error.message : String(error)}`);
  process.exitCode = 1;
});
