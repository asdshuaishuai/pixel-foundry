import { readFile } from 'node:fs/promises';
import { fileURLToPath } from 'node:url';
import { dirname, resolve } from 'node:path';
import { loadPixelFoundry } from '../pkg/index.js';
import { loadRaw, rgba } from './raw-test-utils.mjs';
import { createRawHandleApis } from './raw-handle-api.mjs';
import { createRawArtApi, createRawCreatureApi } from './raw-foundry-api.mjs';

const root = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const repoRoot = resolve(root, '..');
const args = process.argv.slice(2);

function optionValue(name, fallback) {
  const prefix = `--${name}=`;
  const inline = args.find((arg) => arg.startsWith(prefix));
  if (inline) return inline.slice(prefix.length);
  const index = args.indexOf(`--${name}`);
  if (index >= 0) {
    const value = args[index + 1];
    if (!value || value.startsWith('--')) throw new Error(`--${name} requires a value`);
    return value;
  }
  return fallback;
}

function positiveIntegerOption(name, fallback) {
  const value = Number(optionValue(name, fallback));
  if (!Number.isInteger(value) || value <= 0) throw new Error(`--${name} must be a positive integer`);
  return value;
}

const frames = positiveIntegerOption('frames', 300);
const rounds = positiveIntegerOption('rounds', 1);
const suite = optionValue('suite', 'dsl');
const requested = args.filter((arg, index) => (
  !arg.startsWith('--') && !['--frames', '--rounds', '--suite'].includes(args[index - 1])
));
const defaultScenes = [
  '2d_garden',
  '2.5d_harbor',
  '3d_studio',
  '3d_bouncer',
  '3d_rig',
  '3d_orrery',
  '3d_gallery',
];

if (!['dsl', 'native', 'kernel', 'performance', 'art', 'creature', 'all'].includes(suite)) {
  throw new Error('--suite must be one of: dsl, native, kernel, performance, art, creature, all');
}

const pf = await loadPixelFoundry();
const instance = await loadRaw();
const { raw, memory } = instance;
const handles = createRawHandleApis(instance);
const art = createRawArtApi(instance);
const creatureApi = createRawCreatureApi(instance);
const results = [];

const percentile = (sorted, fraction) => {
  if (!sorted.length) return 0;
  const index = Math.max(0, Math.min(sorted.length - 1, Math.ceil(sorted.length * fraction) - 1));
  return sorted[index];
};

const summarize = (samples) => {
  const sorted = [...samples].sort((a, b) => a - b);
  const median = percentile(sorted, 0.5);
  const result = {
    msPerFrame: median,
    fps: 1000 / median,
  };
  if (rounds > 1) {
    result.rounds = rounds;
    result.medianMsPerFrame = median;
    result.p95MsPerFrame = percentile(sorted, 0.95);
    result.minMsPerFrame = sorted[0];
    result.maxMsPerFrame = sorted[sorted.length - 1];
    result.samplesMsPerFrame = samples;
  }
  return result;
};

const measure = (scene, renderFrame) => {
  renderFrame(0); // Warm up allocators, caches and lazy wasm paths.
  const samples = [];
  for (let round = 0; round < rounds; round++) {
    const start = performance.now();
    for (let frame = 1; frame <= frames; frame++) renderFrame(frame * (1000 / 60));
    samples.push((performance.now() - start) / frames);
  }
  results.push({ scene, frames, ...summarize(samples) });
};

const benchmarkDslSource = async (scene, sourceText) => {
  let handle = 0;
  try {
    handle = pf.dsl.load(sourceText, { width: 320, height: 180 });
    if (!handle) throw new Error(`${scene}: ${pf.dsl.error()}`);
    const renderFrame = (timeMs) => {
      if (!pf.dsl.render(handle, timeMs)) throw new Error(`${scene}: render failed at ${timeMs} ms`);
    };
    measure(scene, renderFrame);
  } finally {
    if (handle) pf.dsl.destroy(handle);
  }
};

const benchmarkDsl = async (scene) => {
  const source = await readFile(resolve(repoRoot, 'demo/scenes', `${scene}.pxs`), 'utf8');
  await benchmarkDslSource(scene, source);
};

const nativeWorkloads = [
  { scene: 'native:labs', render: (timeMs) => raw.pf_render_all(timeMs) },
  { scene: 'native:showcase', render: (timeMs) => raw.pf_render_showcase(timeMs) },
];

const kernelFrame = (timeMs) => {
  const phase = (timeMs / 1000) | 0;
  raw.pf_canvas_clear(rgba(8, 11, 21));
  for (let i = 0; i < 24; i++) {
    const x = (i * 37 + phase * 3) & 255;
    const y = (i * 53 + phase * 5) & 255;
    raw.pf_canvas_fill_rect(x, y, 12, 12, rgba((i * 29) & 255, (i * 47) & 255, (i * 71) & 255));
    raw.pf_canvas_line(x, y, (x + 31) & 255, (y + 17) & 255, rgba(255, 205, 117), 1);
    raw.pf_canvas_circle((x + 64) & 255, (y + 64) & 255, 4 + (i & 7), rgba(65, 166, 246), 1);
  }
};

const kernelWorkloads = [{ scene: 'kernel:canvas', render: kernelFrame }];

const populateStack = (handle, alpha) => {
  const { width, height, count } = handles.stack.size(handle);
  const pixels = handles.stack.pixels(handle);
  for (let z = 0; z < count; z++) {
    for (let y = 0; y < height; y++) {
      for (let x = 0; x < width; x++) {
        const nx = (x - (width - 1) / 2) / Math.max(1, width / 2);
        const ny = (y - (height - 1) / 2) / Math.max(1, height / 2);
        if (nx * nx + ny * ny > 1) continue;
        const stripe = (x + y * 2 + z) % 5;
        pixels[(z * height + y) * width + x] = rgba(
          36 + z * 8 + stripe * 6,
          82 + z * 7 + stripe * 5,
          142 + z * 5 + stripe * 4,
          typeof alpha === 'function' ? alpha(z) : alpha,
        );
      }
    }
  }
  handles.stack.buildNormals(handle);
};

const benchmarkFourierLongContour = () => {
  const pointCount = 1024;
  const terms = 32;
  const samples = 256;
  const scratchLength = 2048;
  const inputPointer = raw.pf_fourier_input_ptr() | 0;
  const outputPointer = raw.pf_fourier_output_ptr() | 0;
  if (inputPointer < 0 || outputPointer < 0 ||
      inputPointer + scratchLength * 8 > memory.buffer.byteLength ||
      outputPointer + scratchLength * 8 > memory.buffer.byteLength) {
    throw new Error('fourier:long-contour-1024: scratch buffer is outside wasm memory');
  }
  const input = new Float64Array(memory.buffer, inputPointer, scratchLength);
  const output = new Float64Array(memory.buffer, outputPointer, scratchLength);
  try {
    for (let i = 0; i < pointCount; i++) {
      const angle = i / pointCount * Math.PI * 2;
      const radius = 80 + 24 * Math.sin(angle * 3) + 8 * Math.cos(angle * 7);
      input[i * 2] = 128 + radius * Math.cos(angle);
      input[i * 2 + 1] = 128 + radius * 0.65 * Math.sin(angle);
    }
    measure('fourier:long-contour-1024', () => {
      const count = raw.pf_fourier_contour(pointCount, terms, samples) | 0;
      if (count !== samples + 1) throw new Error(`fourier:long-contour-1024: unexpected output count ${count}`);
    });
  } finally {
    input.fill(0);
    output.fill(0);
  }
};

const benchmarkTransmittanceStack = () => {
  let surface = 0;
  let stack = 0;
  try {
    surface = handles.surface.create(96, 96);
    if (!surface) throw new Error('stack:transmittance-offscreen: surface allocation failed');
    stack = handles.stack.create(20, 20, 10);
    if (!stack) throw new Error('stack:transmittance-offscreen: stack allocation failed');
    populateStack(stack, (z) => 150 + (z % 4) * 15);
    measure('stack:transmittance-offscreen', (timeMs) => {
      handles.surface.clear(surface, rgba(8, 11, 21));
      const result = handles.stack.drawTransmittance(surface, stack, {
        x: 48,
        y: 256,
        yaw: 0.35 + timeMs * 0.0004,
        squash: 0.72,
        spacing: 1.1,
        scale: 2,
        swayX: 1.5,
        swayPhase: timeMs * 0.001,
        pitch: 0.08,
        roll: -0.05,
        lightX: 0.4,
        lightY: -0.3,
        lightZ: 0.85,
        ambient: 0.45,
        metallic: 0.1,
        roughness: 0.35,
        coat: 0.2,
        coatRoughness: 0.2,
        ibl: 0.1,
        atlasSize: 32,
        areaSamples: 4,
        areaRadius: 0.18,
        absorption: 0.12,
        softShadow: 0.25,
      });
      if (result !== surface) throw new Error('stack:transmittance-offscreen: draw returned the wrong surface');
    });
  } finally {
    if (stack) handles.stack.destroy(stack);
    if (surface) handles.surface.destroy(surface);
  }
};

const benchmarkScale4Stack = () => {
  let surface = 0;
  let stack = 0;
  try {
    surface = handles.surface.create(160, 160);
    if (!surface) throw new Error('stack:scale4: surface allocation failed');
    stack = handles.stack.create(24, 24, 12);
    if (!stack) throw new Error('stack:scale4: stack allocation failed');
    populateStack(stack, 255);
    measure('stack:scale4', (timeMs) => {
      handles.surface.clear(surface, rgba(8, 11, 21));
      const result = handles.stack.drawLit(surface, stack, {
        x: 80,
        y: 126,
        yaw: 0.35 + timeMs * 0.0004,
        squash: 0.72,
        spacing: 1.25,
        scale: 4,
        swayX: 1.5,
        swayPhase: timeMs * 0.001,
        lightX: 0.4,
        lightY: -0.3,
        lightZ: 0.85,
        ambient: 0.45,
      });
      if (result !== stack) throw new Error('stack:scale4: draw returned the wrong stack');
    });
  } finally {
    if (stack) handles.stack.destroy(stack);
    if (surface) handles.surface.destroy(surface);
  }
};

const benchmarkHq = (factor) => {
  const scene = `hq:${factor}x`;
  let source = 0;
  try {
    source = handles.surface.create(64, 48);
    if (!source) throw new Error(`${scene}: source surface allocation failed`);
    const pixels = handles.surface.pixels(source);
    for (let y = 0; y < 48; y++) {
      for (let x = 0; x < 64; x++) {
        const diagonal = Math.abs(x - y * 2) < 3;
        const checker = ((x >> 2) + (y >> 3)) & 1;
        pixels[y * 64 + x] = rgba(
          diagonal ? 245 : checker ? 55 : 120,
          diagonal ? 205 : checker ? 165 : 80,
          diagonal ? 117 : checker ? 220 : 190,
          (x + y) % 19 === 0 ? 128 : 255,
        );
      }
    }
    measure(scene, () => {
      let output = 0;
      try {
        output = handles.hq.scale(source, factor) | 0;
        if (!output) throw new Error(`${scene}: scale returned 0`);
        if (handles.surface.width(output) !== 64 * factor || handles.surface.height(output) !== 48 * factor) {
          throw new Error(`${scene}: unexpected output dimensions`);
        }
      } finally {
        if (output) handles.surface.destroy(output);
      }
    });
  } finally {
    if (source) handles.surface.destroy(source);
  }
};

let rigSourcePromise = null;
const loadRigSource = () => {
  if (!rigSourcePromise) rigSourcePromise = readFile(resolve(repoRoot, 'demo/scenes/3d_rig.pxs'), 'utf8');
  return rigSourcePromise;
};

const rigVariantSource = (base, dynamic, outlined) => {
  let source = dynamic ? base : base.replace(/\bt\b/g, '0');
  let entityCount = 0;
  source = source.replace(/^(\s*entity\s+bot\s+[^\n]*)$/gm, (line) => {
    entityCount += 1;
    let updated = /\blit=/.test(line)
      ? line.replace(/\blit=(?:true|false)\b/, 'lit=false')
      : line + ' lit=false';
    if (!/\boutline=(?:true|false)\b/.test(updated)) throw new Error('rig benchmark source is missing outline=true|false');
    updated = updated.replace(/\boutline=(?:true|false)\b/, `outline=${outlined}`);
    return updated;
  });
  if (entityCount !== 1) throw new Error(`rig benchmark source matched ${entityCount} bot entities`);
  return source;
};

const benchmarkRig = async (dynamic, outlined) => {
  const scene = `rig:${dynamic ? 'dynamic' : 'static'}-${outlined ? 'outlined' : 'plain'}`;
  const source = rigVariantSource(await loadRigSource(), dynamic, outlined);
  await benchmarkDslSource(scene, source);
};

const performanceWorkloads = [
  { scene: 'fourier:long-contour-1024', run: benchmarkFourierLongContour },
  { scene: 'stack:transmittance-offscreen', run: benchmarkTransmittanceStack },
  { scene: 'stack:scale4', run: benchmarkScale4Stack },
  { scene: 'hq:2x', run: () => benchmarkHq(2) },
  { scene: 'hq:3x', run: () => benchmarkHq(3) },
  { scene: 'hq:4x', run: () => benchmarkHq(4) },
  { scene: 'rig:static-outlined', run: () => benchmarkRig(false, true) },
  { scene: 'rig:static-plain', run: () => benchmarkRig(false, false) },
  { scene: 'rig:dynamic-outlined', run: () => benchmarkRig(true, true) },
  { scene: 'rig:dynamic-plain', run: () => benchmarkRig(true, false) },
];
const artWorkloads = [
  {
    scene: 'art:cold-generate',
    run: () => measure('art:cold-generate', (timeMs) => {
      const profile = ((timeMs / 16) | 0) % 3;
      const variant = ((timeMs / 48) | 0) % 8;
      art.render(profile, variant, timeMs);
    }),
  },
  {
    scene: 'art:animated-cold',
    run: () => {
      let frame = 0;
      measure('art:animated-cold', () => {
        const profile = frame % 3;
        const tickMs = frame * (1000 / 12);
        art.render(profile, 14, tickMs);
        frame += 1;
      });
    },
  },
  ...[0, 1, 2].map((profile) => ({
    scene: `art:hot-p${[16, 32, 64][profile]}`,
    run: () => {
      art.render(profile, 0, 0);
      measure(`art:hot-p${[16, 32, 64][profile]}`, (timeMs) => art.render(profile, 0, timeMs));
    },
  })),
  ...[0, 1, 2].map((profile) => ({
    scene: `art:animated-hot-p${[16, 32, 64][profile]}`,
    run: () => {
      art.render(profile, 14, 0);
      measure(`art:animated-hot-p${[16, 32, 64][profile]}`, (timeMs) => art.render(profile, 14, 0));
    },
  })),
];
// Creature Foundry: a native frame, a 3x HD re-render, the live lab cards and
// the motion / palette sheets, each cycling through the whole roster.
const creatureWorkloads = [
  {
    scene: 'creature:frame-1x',
    run: () => {
      let tick = 0;
      measure('creature:frame-1x', () => {
        const creature = tick % creatureApi.count();
        creatureApi.frame({ creature, clip: (tick / 5) % 2, phase: (tick % 8) / 8, yaw: (tick % 8) * 45, scale: 1, style: 5, tones: 5 });
        tick += 1;
      });
    },
  },
  {
    scene: 'creature:frame-3x',
    run: () => {
      let tick = 0;
      measure('creature:frame-3x', () => {
        const creature = tick % creatureApi.count();
        creatureApi.frame({ creature, clip: (tick / 5) % 2, phase: (tick % 8) / 8, yaw: (tick % 8) * 45, scale: 3, style: 7, tones: 5 });
        tick += 1;
      });
    },
  },
  {
    scene: 'creature:lab',
    run: () => {
      let tick = 0;
      measure('creature:lab', (timeMs) => {
        creatureApi.renderLab({ creature: tick % creatureApi.count(), clip: 1, style: 5, tones: 5, yaw: 0, timeMs });
        tick += 1;
      });
    },
  },
  {
    scene: 'creature:sheets',
    run: () => {
      let tick = 0;
      measure('creature:sheets', () => {
        creatureApi.renderSheets({ creature: tick % creatureApi.count(), clip: 1, style: 5, tones: 5 });
        tick += 1;
      });
    },
  },
  {
    scene: 'creature:action-1x',
    run: () => {
      let tick = 0;
      measure('creature:action-1x', () => {
        const action = tick % creatureApi.actionCount();
        creatureApi.actionFrame({ creature: action, action, timeMs: (tick % 32) * 1000 / 12, yaw: (tick % 8) * 45, scale: 1, style: 5, tones: 5 });
        tick += 1;
      });
    },
  },
  {
    scene: 'creature:action-lab',
    run: () => {
      let tick = 0;
      measure('creature:action-lab', (timeMs) => {
        const action = tick % creatureApi.actionCount();
        creatureApi.renderActionLab({ creature: action, action, style: 5, tones: 5, yaw: 0, timeMs });
        tick += 1;
      });
    },
  },
];
const dslWorkloads = defaultScenes.map((scene) => ({ scene, render: null }));
const allWorkloads = [...dslWorkloads, ...nativeWorkloads, ...kernelWorkloads, ...performanceWorkloads, ...artWorkloads, ...creatureWorkloads];
const selectedWorkloads = suite === 'all'
  ? allWorkloads
  : suite === 'native'
    ? nativeWorkloads
    : suite === 'kernel'
      ? kernelWorkloads
      : suite === 'performance'
        ? performanceWorkloads
        : suite === 'art'
          ? artWorkloads
          : suite === 'creature'
            ? creatureWorkloads
            : dslWorkloads;
const workloads = requested.length
  ? selectedWorkloads.filter((workload) => requested.includes(workload.scene) || requested.includes(workload.scene.replace(/^[^:]+:/, '')))
  : selectedWorkloads;
if (!workloads.length) throw new Error(`no scenes matched for --suite=${suite}`);

for (const workload of workloads) {
  if (workload.run) await workload.run();
  else if (suite === 'dsl' || (suite === 'all' && workload.render === null)) await benchmarkDsl(workload.scene);
  else measure(workload.scene, workload.render);
}

if (args.includes('--json')) {
  console.log(JSON.stringify(results, null, 2));
} else {
  for (const result of results) {
    const stats = rounds > 1
      ? `  p95 ${result.p95MsPerFrame.toFixed(3)} ms/frame`
      : '';
    console.log(`${result.scene.padEnd(16)} ${result.msPerFrame.toFixed(3)} ms/frame  ${result.fps.toFixed(1)} fps${stats}`);
  }
}
