// Reproducible same-process interleaved A/B benchmark for VFX gallery/card/lab
// state. Five AB/BA rounds, nearest-rank median/p95, WASM memory high-water and
// exact pixel-sequence equality are mandatory; OK is printed only after all
// thresholds pass.
import { createHash } from 'node:crypto';
import { readFile, writeFile } from 'node:fs/promises';
import { loadRaw, nativeSurfacePixels } from './raw-test-utils.mjs';
import { createRawVfxApi } from './raw-foundry-api.mjs';

const EFFECT_ID = 145;
const SEED = 17;
const ROUNDS = 5;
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

function positiveInteger(args, name, fallback) {
  const value = Number(optionValue(args, name, fallback));
  if (!Number.isInteger(value) || value <= 0) throw new Error(`--${name} must be a positive integer`);
  return value;
}

function nonNegativeInteger(args, name, fallback) {
  const value = Number(optionValue(args, name, fallback));
  if (!Number.isInteger(value) || value < 0) throw new Error(`--${name} must be a non-negative integer`);
  return value;
}

function positiveNumber(args, name, fallback) {
  const value = Number(optionValue(args, name, fallback));
  if (!Number.isFinite(value) || value <= 0) throw new Error(`--${name} must be a positive number`);
  return value;
}

function parseArgs(args) {
  const known = new Set([
    '--baseline', '--candidate', '--golden', '--rounds', '--frames', '--warmup',
    '--budget-ratio', '--p95-budget-ratio', '--max-memory-growth', '--out',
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
  if (!baseline) throw new Error('--baseline <pre-change.wasm> is required');
  const rounds = positiveInteger(args, 'rounds', ROUNDS);
  if (rounds !== ROUNDS) throw new Error(`--rounds must be ${ROUNDS} for the approved A/B protocol`);
  return {
    baseline,
    candidate: optionValue(args, 'candidate', new URL('../wasm-pkg/pixel_foundry.wasm', import.meta.url)),
    golden: optionValue(args, 'golden'),
    rounds,
    frames: positiveInteger(args, 'frames', 20),
    warmup: nonNegativeInteger(args, 'warmup', 3),
    budgetRatio: positiveNumber(args, 'budget-ratio', 1.1),
    p95BudgetRatio: positiveNumber(args, 'p95-budget-ratio', 1.25),
    maxMemoryGrowth: nonNegativeInteger(args, 'max-memory-growth', 0),
    out: optionValue(args, 'out'),
  };
}

const percentile = (sorted, fraction) => sorted[Math.max(0, Math.min(sorted.length - 1, Math.ceil(sorted.length * fraction) - 1))];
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

async function loadWasm(path) {
  const bytes = await readFile(path);
  const instance = await loadRaw(bytes);
  const api = createRawVfxApi(instance);
  if (api.count() !== 244 || api.name(EFFECT_ID) !== 'Holy pillar') {
    throw new Error(`${path}: expected the 244-effect VFX registry with Holy pillar at 145`);
  }
  return {
    raw: instance.raw,
    memory: instance.memory,
    vfx: api,
    pixels: (name) => nativeSurfacePixels(instance.raw, instance.memory, name),
    bytes,
    sha256: sha256(bytes),
    memoryHighWaterBytes: instance.memory.buffer.byteLength,
  };
}

const updateMemory = (instance) => {
  instance.memoryHighWaterBytes = Math.max(instance.memoryHighWaterBytes, instance.memory.buffer.byteLength);
};

const galleryCases = [
  { clarity: 0, ids: [139, 140, 141, 142, 143], selected: 141, timeMs: 1000, seed: SEED },
  { clarity: 1, ids: [139, 145, 148], selected: 145, timeMs: 1200, seed: SEED },
  { clarity: 0, ids: [145], selected: 145, timeMs: 1000, seed: 99 },
  { clarity: 1, ids: [145], selected: 145, timeMs: 1010, seed: SEED },
];
const cardCases = [
  { timeMs: 1000, seed: SEED },
  { timeMs: 1010, seed: 99 },
  { timeMs: 1200, seed: SEED },
];

function renderGallery(pf, testCase) {
  pf.vfx.setClarity(testCase.clarity);
  pf.vfx.renderGallery({
    ids: testCase.ids,
    selected: testCase.selected,
    timeMs: testCase.timeMs,
    seed: testCase.seed,
  });
  return pf.pixels('vfxGallery');
}

function renderCard(pf, timeMs, seed) {
  pf.vfx.renderLab({ effect: EFFECT_ID, timeMs, seed });
  return pf.pixels('vfxStage');
}

function runWorkload(pf, workload) {
  const hashes = [];
  if (workload === 'gallery') {
    for (const testCase of galleryCases) hashes.push(sha256(renderGallery(pf, testCase)));
  } else if (workload === 'card') {
    for (const testCase of cardCases) hashes.push(sha256(renderCard(pf, testCase.timeMs, testCase.seed)));
  } else if (workload === 'lab') {
    for (const testCase of galleryCases) {
      hashes.push(sha256(renderGallery(pf, testCase)));
      hashes.push(sha256(renderCard(pf, testCase.timeMs, testCase.seed)));
    }
  } else if (workload === 'selectedSeed') {
    for (const selected of [139, 145, 148]) {
      for (const seed of [SEED, 99]) {
        const testCase = { clarity: selected === 145 ? 1 : 0, ids: [139, 145, 148], selected, timeMs: 1010, seed };
        hashes.push(sha256(renderGallery(pf, testCase)));
        hashes.push(sha256(renderCard(pf, testCase.timeMs, seed)));
        hashes.push(sha256(String(pf.vfx.debug()[5] | 0)));
      }
    }
  } else {
    throw new Error(`unknown workload ${workload}`);
  }
  pf.vfx.setClarity(0);
  return { sequenceHash: sha256(hashes.join('|')), frameHashes: hashes };
}

function measure(instance, workload, options) {
  const pf = instance;
  for (let index = 0; index < options.warmup; index++) {
    runWorkload(pf, workload);
    updateMemory(instance);
  }
  const samplesMs = [];
  let expected = null;
  let expectedFrames = null;
  for (let index = 0; index < options.frames; index++) {
    const start = nowNs();
    const result = runWorkload(pf, workload);
    samplesMs.push(elapsedMs(start));
    updateMemory(instance);
    if (expected === null) {
      expected = result.sequenceHash;
      expectedFrames = result.frameHashes;
    } else if (result.sequenceHash !== expected) throw new Error(`${workload}: pixel sequence changed between repetitions`);
  }
  return { samplesMs, sequenceHash: expected, frameHashes: expectedFrames };
}

async function main() {
  const options = parseArgs(process.argv.slice(2));
  const [baseline, candidate] = await Promise.all([loadWasm(options.baseline), loadWasm(options.candidate)]);
  let golden = null;
  if (options.golden) {
    const bytes = await readFile(options.golden);
    golden = JSON.parse(bytes.toString('utf8'));
    if (golden.wasmSha256 !== candidate.sha256) throw new Error('--golden wasmSha256 does not match --candidate');
  }
  const workloads = ['gallery', 'card', 'lab', 'selectedSeed'];
  const results = {};
  const failures = [];
  let rssHighWaterBytes = process.memoryUsage().rss;
  for (const workload of workloads) {
    const rounds = { baseline: [], candidate: [] };
    const sequences = {};
    const frameSequences = { baseline: null, candidate: null };
    for (let round = 0; round < options.rounds; round++) {
      const order = round % 2 === 0 ? ['baseline', 'candidate'] : ['candidate', 'baseline'];
      for (const side of order) {
        const instance = side === 'baseline' ? baseline : candidate;
        const measured = measure(instance, workload, options);
        rounds[side].push(measured.samplesMs.reduce((sum, value) => sum + value, 0));
        sequences[side] = measured.sequenceHash;
        frameSequences[side] = measured.frameHashes;
        rssHighWaterBytes = Math.max(rssHighWaterBytes, process.memoryUsage().rss);
      }
    }
    if (sequences.baseline !== sequences.candidate) {
      failures.push(`${workload}: pixel sequence ${sequences.baseline} != ${sequences.candidate}`);
    }
    const baselineSummary = summarize(rounds.baseline);
    const candidateSummary = summarize(rounds.candidate);
    if (candidateSummary.medianMs > baselineSummary.medianMs * options.budgetRatio) {
      failures.push(`${workload}: median ${candidateSummary.medianMs.toFixed(3)}ms > ${baselineSummary.medianMs.toFixed(3)}ms * ${options.budgetRatio}`);
    }
    if (candidateSummary.p95Ms > baselineSummary.p95Ms * options.p95BudgetRatio) {
      failures.push(`${workload}: p95 ${candidateSummary.p95Ms.toFixed(3)}ms > ${baselineSummary.p95Ms.toFixed(3)}ms * ${options.p95BudgetRatio}`);
    }
    results[workload] = { baseline: baselineSummary, candidate: candidateSummary, rounds, pixelSequenceHash: sequences, pixelFrameHashes: frameSequences };
  }
  const memoryGrowth = candidate.memoryHighWaterBytes - baseline.memoryHighWaterBytes;
  if (memoryGrowth > options.maxMemoryGrowth) {
    failures.push(`WASM memory high-water growth ${memoryGrowth} > ${options.maxMemoryGrowth} bytes`);
  }
  const report = {
    schema: 'pixel-foundry.vfx-gallery-bench.v2',
    status: failures.length ? 'failed' : 'passed',
    effect: { id: EFFECT_ID, name: 'Holy pillar' },
    seed: SEED,
    protocol: {
      rounds: options.rounds,
      interleaving: 'same-process AB/BA round-robin',
      framesPerRound: options.frames,
      warmup: options.warmup,
      percentileMethod: 'nearest-rank',
      unit: 'milliseconds per complete workload sequence',
    },
    thresholds: {
      medianRatio: options.budgetRatio,
      p95Ratio: options.p95BudgetRatio,
      maxMemoryGrowthBytes: options.maxMemoryGrowth,
    },
    runtime: { node: process.version, platform: process.platform, arch: process.arch },
    artifacts: {
      baseline: { wasmSha256: baseline.sha256, memoryHighWaterBytes: baseline.memoryHighWaterBytes },
      candidate: { wasmSha256: candidate.sha256, memoryHighWaterBytes: candidate.memoryHighWaterBytes },
      golden: golden ? { sha256: sha256(await readFile(options.golden)), wasmSha256: golden.wasmSha256 } : null,
    },
    memory: {
      wasmHighWaterGrowthBytes: memoryGrowth,
      processRssHighWaterBytes: rssHighWaterBytes,
    },
    workloads: results,
    failures,
  };
  const json = `${JSON.stringify(report, null, 2)}\n`;
  if (options.out) await writeFile(options.out, json);
  console.log(JSON.stringify({
    status: report.status,
    workloads: Object.fromEntries(Object.entries(results).map(([name, value]) => [name, {
      baselineMedianMs: value.baseline.medianMs,
      candidateMedianMs: value.candidate.medianMs,
      baselineP95Ms: value.baseline.p95Ms,
      candidateP95Ms: value.candidate.p95Ms,
      pixelsEqual: value.pixelSequenceHash.baseline === value.pixelSequenceHash.candidate,
    }])),
    memoryGrowth,
    failures,
  }, null, 2));
  if (failures.length) throw new Error(failures.join('; '));
  console.log(`GALLERY BENCH OK: ${options.rounds} interleaved rounds, ${workloads.length} workloads, memory growth ${memoryGrowth} bytes`);
}

main().catch((error) => {
  console.error(`GALLERY BENCH FAILED: ${error && error.message ? error.message : String(error)}`);
  process.exitCode = 1;
});
