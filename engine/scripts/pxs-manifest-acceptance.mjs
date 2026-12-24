// Manifest-wide .pxs acceptance for the consolidated gallery. Cards are visited
// sequentially so the WASM scene-handle budget stays bounded; every controller
// is destroyed before the next card loads.
import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import { readFile } from 'node:fs/promises';
import { dirname, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { runInNewContext } from 'node:vm';
import { loadPixelFoundry } from '../pkg/index.js';
import { loadRawPixelFoundry } from '../wasm-pkg/index.js';
import {
  CARD_COUNT,
  FROZEN_TIMES,
  frozenGoldenHash,
  loadPxsManifest,
  validateFrozenGolden,
  validatePxsManifest,
} from './pxs-manifest-contract.mjs';
import { createRawArtApi } from './raw-foundry-api.mjs';

const TIMES = FROZEN_TIMES;
const MAX_ACTIVE_SCENE_HANDLES = 24;
const FROZEN_DEFAULT_PARAMS = {
  'art-hero-16': { variant: 14, seed: 1337 },
  'art-hero-32': { variant: 14, seed: 1337 },
  'art-hero-64': { variant: 14, seed: 1337 },
  creatureStage: { species: 'traveler', clip: 'walk', yaw: 45, style: 5, tones: 5 },
  creaturePipeline: { species: 'traveler', clip: 'walk', yaw: 45, style: 5, tones: 5 },
  creatureMotion: { species: 'traveler', style: 5, tones: 5 },
  creaturePalette: { species: 'traveler' },
  creatureAction: { species: 'traveler', action: 'strike', yaw: 0, style: 5, tones: 5, status: 1, status_intensity: 1 },
  creatureEffect: { effect: 'lightning', seed: 17 },
  vfxGallery: { selected: 233, seed: 17, clarity: 0 },
  vfxStage: { effect: 233, seed: 17 },
};
const demoDir = resolve(dirname(fileURLToPath(import.meta.url)), '../../demo');
const args = process.argv.slice(2);
const sourceOnly = args.includes('--source-only');
const goldenOption = args.find((arg) => arg.startsWith('--golden='));
const goldenIndex = args.indexOf('--golden');
if (goldenOption && goldenIndex >= 0) throw new Error('--golden may only be supplied once');
const goldenPath = goldenOption?.slice('--golden='.length) || (goldenIndex >= 0 ? args[goldenIndex + 1] : new URL('./pxs-pre-unification-golden.json', import.meta.url));
if (goldenIndex >= 0 && (!goldenPath || goldenPath.startsWith('--'))) throw new Error('--golden requires a path');
const unknownArgs = args.filter((arg, index) => !['--source-only', '--golden'].includes(arg) && !arg.startsWith('--golden=') && args[index - 1] !== '--golden');
if (unknownArgs.length) throw new Error(`unknown argument: ${unknownArgs[0]}`);

const sha256 = (bytes) => createHash('sha256').update(bytes).digest('hex');
const manifest = await loadPxsManifest(demoDir);
const { scenes: definitions, categoryCounts } = await validatePxsManifest(manifest, demoDir);
const golden = JSON.parse(await readFile(goldenPath, 'utf8'));
const rigWheelGolden = JSON.parse(await readFile(new URL('./pxs-rig-wheel-golden.json', import.meta.url), 'utf8'));
assert.deepEqual(rigWheelGolden.times, [0, 500, 1000, 1500, 2000], 'rig wheel golden time matrix differs');
for (const timeMs of rigWheelGolden.times) assert.match(rigWheelGolden.rig[String(timeMs)], /^[a-f0-9]{64}$/, `rig wheel golden ${timeMs} is invalid`);
validateFrozenGolden(manifest, golden);
console.log(`PXS MANIFEST SOURCE OK: ${CARD_COUNT} unique cards, categories ${JSON.stringify(categoryCounts)}, 235 frozen golden mappings`);
if (sourceOnly) process.exit(0);

if (typeof globalThis.ImageData !== 'function') {
  globalThis.ImageData = class ImageData {
    constructor(data, width, height) {
      this.data = data;
      this.width = width;
      this.height = height;
    }
  };
}

class FakeClassList {
  toggle() {}
  add() {}
  remove() {}
  contains() { return false; }
}
class FakeElement {
  constructor(tagName) {
    this.tagName = String(tagName).toUpperCase();
    this.children = [];
    this.dataset = {};
    this.attributes = {};
    this.classList = new FakeClassList();
    this.textContent = '';
  }
  appendChild(child) { this.children.push(child); return child; }
  replaceChildren(...children) { this.children = children; }
  setAttribute(name, value) { this.attributes[name] = String(value); }
  getAttribute(name) { return this.attributes[name]; }
  addEventListener() {}
  querySelector() { return null; }
}
class FakeCanvas extends FakeElement {
  constructor(id, width = 320, height = 180) {
    super('canvas');
    this.id = id;
    this.width = width;
    this.height = height;
    this.context = { imageSmoothingEnabled: true, putImageData() {} };
  }
  getContext() { return this.context; }
}

// The gallery shell intentionally has no hardcoded canvases. Build the same
// manifest-derived DOM surface that the browser gallery creates.
const canvases = new Map();
for (const definition of definitions) {
  canvases.set(definition.canvas, new FakeCanvas(definition.canvas));
}
const document = {
  baseURI: pathToFileURL(resolve(demoDir, 'index.html')).href,
  getElementById: (id) => canvases.get(id) || null,
  createElement: (tag) => new FakeElement(tag),
};
const fetchText = async (input) => {
  const url = new URL(input);
  const path = fileURLToPath(url);
  return { ok: true, text: async () => readFile(path, 'utf8') };
};
const appContext = { window: {}, document, fetch: fetchText, URL, ImageData: globalThis.ImageData };
runInNewContext(await readFile(resolve(demoDir, 'pxs-app.js'), 'utf8'), appContext, { filename: 'pxs-app.js' });
const PFPxsApp = appContext.window.PFPxsApp;
assert.ok(PFPxsApp, 'PFPxsApp was not registered');

const pf = await loadPixelFoundry();
const rawArt = createRawArtApi(await loadRawPixelFoundry());
const ART_PREVIEWS = {
  'art-preview-a4': { profile: 1, variant: 0 },
  'art-preview-a4d': { profile: 1, variant: 4 },
  'art-preview-a8d': { profile: 1, variant: 6 },
  'art-preview-b4': { profile: 1, variant: 1 },
  'art-preview-b8': { profile: 1, variant: 3 },
  'art-preview-b8d': { profile: 1, variant: 7 },
};
const nearestPreview = (source, width, height) => {
  const output = Buffer.alloc(width * height * 4);
  for (let y = 0; y < height; y++) {
    for (let x = 0; x < width; x++) {
      const src = (y * 2 * 256 + x * 2) * 4;
      const dst = (y * width + x) * 4;
      output[dst] = source[src];
      output[dst + 1] = source[src + 1];
      output[dst + 2] = source[src + 2];
      output[dst + 3] = source[src + 3];
    }
  }
  return output;
};

const createTrackingState = () => ({
  scenes: [],
  libraries: [],
  activeScenes: new Set(),
  activeLibraries: new Set(),
  destroyedScenes: new Set(),
  destroyedLibraries: new Set(),
  peakActiveScenes: 0,
  peakActiveLibraries: 0,
});
const trackedDsl = (state) => new Proxy(pf.dsl, {
  get(target, property) {
    const value = target[property];
    if (typeof value !== 'function') return value;
    if (property === 'load') return (...args) => {
      const handle = value(...args);
      if (handle) {
        state.scenes.push(handle);
        state.activeScenes.add(handle);
        state.peakActiveScenes = Math.max(state.peakActiveScenes, state.activeScenes.size);
      }
      return handle;
    };
    if (property === 'loadLibrary') return (...args) => {
      const handle = value(...args);
      if (handle) {
        state.libraries.push(handle);
        state.activeLibraries.add(handle);
        state.peakActiveLibraries = Math.max(state.peakActiveLibraries, state.activeLibraries.size);
      }
      return handle;
    };
    if (property === 'destroy') return (handle) => {
      const result = value(handle);
      state.destroyedScenes.add(handle);
      state.activeScenes.delete(handle);
      return result;
    };
    if (property === 'destroyLibrary') return (handle) => {
      const result = value(handle);
      state.destroyedLibraries.add(handle);
      state.activeLibraries.delete(handle);
      return result;
    };
    return value.bind(target);
  },
});

const pixelSummary = (pixels, width, height, label) => {
  assert.equal(pixels.length, width * height * 4, `${label}: RGBA length`);
  let nonzero = 0;
  const colors = new Set();
  for (let offset = 0; offset < pixels.length; offset += 4) {
    if (pixels[offset] || pixels[offset + 1] || pixels[offset + 2] || pixels[offset + 3]) nonzero += 1;
    colors.add(((pixels[offset] << 24) | (pixels[offset + 1] << 16) | (pixels[offset + 2] << 8) | pixels[offset + 3]) >>> 0);
  }
  assert.ok(nonzero > 0, `${label}: frame is empty`);
  assert.ok(colors.size > 1, `${label}: frame has no color variation`);
  return sha256(pixels);
};

const renderDirect = (scene, timeMs) => {
  pf.dsl.setParams(scene.handle, scene.values);
  assert.equal(pf.dsl.render(scene.handle, timeMs), true, `${scene.definition.id}@${timeMs}: ${pf.dsl.error()}`);
  const size = pf.dsl.size(scene.handle);
  const pixels = Buffer.from(pf.dsl.pixels(scene.handle));
  return { size, hash: pixelSummary(pixels, size.width, size.height, `${scene.definition.id}@${timeMs}`) };
};
const setParam = (controller, scene, name, value) => {
  controller.setParam(scene, name, value);
  assert.equal(scene.values[name], value, `${scene.definition.id}: controller did not retain ${name}`);
};
const controllerSeekMatchesDirect = (controller, scene, hashes, label) => {
  controller.seek(scene, 500);
  controller.paint(500);
  assert.equal(scene.dirty, false, `${label}: controller seek did not render`);
  assert.equal(sha256(pf.dsl.pixels(scene.handle)), hashes.get(500), `${label}: controller seek differs from direct DSL render`);
};
const exactVfxClockMatchesDirect = (controller, scene, label) => {
  controller.setPlaying(scene, true);
  controller.restart(scene);
  controller.paint(0);
  controller.paint(17);
  assert.equal(scene.timeMs, 17, `${label}: controller quantized the exact VFX clock`);
  const expected = renderDirect(scene, 17);
  assert.equal(sha256(pf.dsl.pixels(scene.handle)), expected.hash, `${label}: exact 17ms controller frame differs from direct DSL render`);
  controller.setPlaying(scene, false);
  return 1;
};

function releaseFallbackHandles(state) {
  for (const handle of state.activeScenes) pf.dsl.destroy(handle);
  for (let index = state.libraries.length - 1; index >= 0; index--) {
    const handle = state.libraries[index];
    if (state.activeLibraries.has(handle)) pf.dsl.destroyLibrary(handle);
  }
  state.activeScenes.clear();
  state.activeLibraries.clear();
}

async function withTrackedController(sceneDefinitions, callback) {
  const state = createTrackingState();
  const controller = PFPxsApp.create({ dsl: trackedDsl(state) }, { scenes: sceneDefinitions });
  let sceneHandles = [];
  let libraryHandles = [];
  let output;
  try {
    const result = await controller.init();
    sceneHandles = controller.scenes.flatMap((scene) => scene.chapters.map((chapter) => chapter.handle));
    libraryHandles = [...state.libraries];
    const failures = controller.failures.map((entry) => `${entry.definition.id}: ${entry.message}`).join('\n');
    assert.equal(result.failed, 0, `${result.failed} scene(s) failed to load\n${failures}`);
    assert.equal(result.loaded, sceneDefinitions.length, 'not every manifest card loaded');
    assert.equal(controller.scenes.length, sceneDefinitions.length, 'controller card count mismatch');
    assert.ok(state.peakActiveScenes <= MAX_ACTIVE_SCENE_HANDLES, `active scene handle budget exceeded: ${state.peakActiveScenes}`);
    output = await callback({ controller, state, result });
  } finally {
    controller.destroy();
    releaseFallbackHandles(state);
  }

  assert.equal(state.activeScenes.size, 0, 'controller left active scene handles');
  assert.equal(state.activeLibraries.size, 0, 'controller left active library handles');
  assert.equal(state.destroyedScenes.size, sceneHandles.length, 'not every scene handle was destroyed by the controller');
  assert.equal(state.destroyedLibraries.size, libraryHandles.length, 'not every library handle was destroyed by the controller');
  for (const handle of sceneHandles) assert.equal(pf.dsl.render(handle, 0), false, `destroyed scene handle ${handle} still renders`);
  for (const handle of libraryHandles) {
    const stale = pf.dsl.loadLibrary('library stale_probe', { libraries: [handle] });
    assert.equal(stale, 0, `destroyed library handle ${handle} was accepted`);
    assert.ok(pf.dsl.error(), `destroyed library handle ${handle} lacked a diagnostic`);
  }
  return { output, state, sceneHandles, libraryHandles };
}

let goldenComparisons = 0;
let runtimeRenders = 0;
let peakActiveScenes = 0;
let releasedSceneHandles = 0;
let releasedLibraryHandles = 0;
let labSeedChanged = false;
const visited = new Set();

for (const definition of definitions) {
  const { state, sceneHandles, libraryHandles } = await withTrackedController([definition], ({ controller }) => {
    const scene = controller.scenes[0];
    const label = definition.id;
    assert.equal(scene.canvas.width, scene.description.size.width, `${label}: canvas width was not bound`);
    assert.equal(scene.canvas.height, scene.description.size.height, `${label}: canvas height was not bound`);
    controller.setPlaying(scene, false);
    const defaults = { ...scene.values };
    for (const [name, value] of Object.entries(FROZEN_DEFAULT_PARAMS[definition.id] || {})) {
      assert.equal(defaults[name], value, `${label}: frozen default parameter ${name} differs`);
    }

    const hashes = new Map();
    for (const timeMs of TIMES) {
      const frame = renderDirect(scene, timeMs);
      runtimeRenders += 1;
      hashes.set(timeMs, frame.hash);
      const expected = definition.id === 'rig'
        ? rigWheelGolden.rig[String(timeMs)]
        : frozenGoldenHash(definition, timeMs, golden);
      const preview = ART_PREVIEWS[definition.id];
      if (preview) {
        // The frozen direct-API golden hashes the canonical 256x224 Art frame.
        // The demo preview is its exact nearest-neighbor 2x downsample.
        rawArt.render(preview.profile, preview.variant, timeMs);
        const source = Buffer.from(rawArt.pixels());
        assert.equal(sha256(source), expected, `${label}@${timeMs}: frozen full-resolution Art golden differs`);
        const downsampled = nearestPreview(source, 128, 112);
        assert.equal(sha256(downsampled), frame.hash, `${label}@${timeMs}: preview differs from canonical 2x downsample`);
        goldenComparisons += 1;
      } else if (expected) {
        assert.equal(frame.hash, expected, `${label}@${timeMs}: frozen pre-unification golden differs`);
        goldenComparisons += 1;
      } else {
        assert.equal(definition.goldenGroup, null, `${label}@${timeMs}: frozen golden entry is missing`);
      }

      if (definition.behavior === 'vfx-gallery') {
        setParam(controller, scene, 'clarity', 1);
        const double = renderDirect(scene, timeMs);
        runtimeRenders += 1;
        assert.deepEqual(double.size, { width: 960, height: 840 }, `${label}@${timeMs}: clarity 2x size`);
        assert.notEqual(double.hash, frame.hash, `${label}@${timeMs}: clarity 2x did not change the frame`);
        setParam(controller, scene, 'clarity', 0);
      }
    }

    switch (definition.behavior) {
      case 'timeline':
        // Native Timeline is sequential stateful: rewind resets its clock, then
        // each forward sample advances by the native clamped delta.
        controller.seek(scene, 0);
        controller.paint(0);
        controller.seek(scene, 500);
        controller.paint(500);
        assert.equal(sha256(pf.dsl.pixels(scene.handle)), hashes.get(500), `${label}: controller timeline sequence differs from native`);
        break;
      case 'native-physics':
        // Native Showcase physics ignores non-forward time. Repeated backward
        // seeks must keep the existing world and remain deterministic.
        controller.seek(scene, 500);
        controller.paint(500);
        const firstNative = sha256(pf.dsl.pixels(scene.handle));
        controller.seek(scene, 500);
        controller.paint(500);
        assert.equal(sha256(pf.dsl.pixels(scene.handle)), firstNative, `${label}: native physics backward seek changed the world`);
        break;
      case 'dsl-physics':
        // Physics rewinds replay absolute fixed steps from the pre-rolled initial
        // world, so equivalence is checked across repeated rewind/seek paths.
        controller.seek(scene, 0);
        controller.paint(0);
        controller.seek(scene, 500);
        controller.paint(500);
        const firstDsl = sha256(pf.dsl.pixels(scene.handle));
        controller.seek(scene, 0);
        controller.paint(0);
        controller.seek(scene, 500);
        controller.paint(500);
        assert.equal(sha256(pf.dsl.pixels(scene.handle)), firstDsl, `${label}: physics rewind/seek is not deterministic`);
        break;
      case 'vfx-gallery':
      case 'vfx-inspector':
        runtimeRenders += exactVfxClockMatchesDirect(controller, scene, label);
        controllerSeekMatchesDirect(controller, scene, hashes, label);
        break;
      default:
        controllerSeekMatchesDirect(controller, scene, hashes, label);
        break;
    }

    if (Object.hasOwn(defaults, 'seed')) {
      setParam(controller, scene, 'seed', defaults.seed + 1);
      const seeded = renderDirect(scene, 1000);
      runtimeRenders += 1;
      if (definition.legacyPanel === 'labs') labSeedChanged ||= seeded.hash !== hashes.get(1000);
      else assert.notEqual(seeded.hash, hashes.get(1000), `${label}: seed did not affect the frame`);
      setParam(controller, scene, 'seed', defaults.seed);
    }
    if (Object.hasOwn(defaults, 'selected')) {
      const alternate = defaults.selected === 145 ? 233 : 145;
      setParam(controller, scene, 'selected', alternate);
      const selected = renderDirect(scene, 1000);
      runtimeRenders += 1;
      assert.notEqual(selected.hash, hashes.get(1000), `${label}: selected effect did not affect the gallery`);
      setParam(controller, scene, 'selected', defaults.selected);
    }
    if (Object.hasOwn(defaults, 'clarity')) {
      setParam(controller, scene, 'clarity', 1);
      const double = renderDirect(scene, 1000);
      runtimeRenders += 1;
      assert.deepEqual(double.size, { width: 960, height: 840 }, `${label}: clarity 2x size`);
      setParam(controller, scene, 'clarity', 0);
      const restored = renderDirect(scene, 1000);
      runtimeRenders += 1;
      assert.equal(restored.hash, hashes.get(1000), `${label}: clarity restore changed the 1x frame`);
    }
    const seekBack = renderDirect(scene, 0);
    runtimeRenders += 1;
    if (definition.behavior === 'native-physics') {
      const repeated = renderDirect(scene, 0);
      runtimeRenders += 1;
      assert.equal(repeated.hash, seekBack.hash, `${label}: native physics rewind is not deterministic`);
    } else {
      assert.equal(seekBack.hash, hashes.get(0), `${label}: backward seek is not deterministic`);
    }

    if (definition.sequence) {
      assert.equal(scene.chapters.length, definition.sequence.length, `${label}: chapter handle count differs`);
      let expectedStart = 0;
      for (let chapterIndex = 0; chapterIndex < definition.sequence.length; chapterIndex++) {
        const expectedChapter = definition.sequence[chapterIndex];
        const chapter = scene.chapters[chapterIndex];
        assert.equal(chapter.sceneIndex, expectedChapter.sceneIndex, `${label}: chapter ${chapterIndex} sceneIndex differs`);
        assert.equal(chapter.startMs, expectedStart, `${label}: chapter ${chapterIndex} start differs`);
        assert.equal(chapter.durationMs, expectedChapter.durationMs, `${label}: chapter ${chapterIndex} duration differs`);
        expectedStart += expectedChapter.durationMs;
        const localProbe = Math.min(1000, Math.max(0, chapter.durationMs - 1));
        const at = chapter.startMs + localProbe;
        controller.seek(scene, at);
        controller.paint(at);
        assert.equal(scene.handle, chapter.handle, `${label}: chapter ${chapterIndex} is not active at ${at}ms`);
        assert.equal(scene.description.name, chapter.description.name, `${label}: chapter ${chapterIndex} description differs`);
        assert.equal(scene.canvas.width, chapter.description.size.width, `${label}: chapter ${chapterIndex} canvas width differs`);
        const frameHash = sha256(pf.dsl.pixels(scene.handle));
        assert.equal(pf.dsl.render(chapter.handle, localProbe), true, `${label}: chapter ${chapterIndex} local render failed`);
        runtimeRenders += 1;
        assert.equal(sha256(pf.dsl.pixels(chapter.handle)), frameHash, `${label}: chapter ${chapterIndex} does not render at local time ${localProbe}ms`);
      }
      assert.equal(scene.loopMs, expectedStart, `${label}: sequence loop duration differs`);
      controller.setPlaying(scene, false);
      controller.seek(scene, scene.loopMs - 10);
      controller.paint(scene.loopMs - 10);
      assert.equal(scene.handle, scene.chapters[scene.chapters.length - 1].handle, `${label}: last chapter is not active before wrap`);
      controller.setPlaying(scene, true);
      controller.paint(scene.loopMs + 20);
      assert.equal(scene.timeMs, 20, `${label}: sequence did not wrap to loop start`);
      assert.equal(scene.handle, scene.chapters[0].handle, `${label}: first chapter is not active after wrap`);
      assert.equal(scene.description.name, scene.chapters[0].description.name, `${label}: opening scene is not active after wrap`);
      controller.setPlaying(scene, false);
      runtimeRenders += definition.sequence.length + 2;
    }
  });

  visited.add(definition.id);
  peakActiveScenes = Math.max(peakActiveScenes, state.peakActiveScenes);
  releasedSceneHandles += sceneHandles.length;
  releasedLibraryHandles += libraryHandles.length;
}
assert.equal(visited.size, CARD_COUNT, 'not every gallery card was visited');
assert.ok(labSeedChanged, 'labs: no seed-sensitive generator was found');
assert.ok(peakActiveScenes <= MAX_ACTIVE_SCENE_HANDLES, `active scene handle budget exceeded: ${peakActiveScenes}`);
assert.equal(goldenComparisons, 235, `expected exactly 235 frozen golden comparisons, got ${goldenComparisons}`);

// Reactivate a frozen card after the full sweep. A fresh controller must load a
// fresh handle and reproduce the time-zero golden before releasing it again.
const sample = definitions.find((definition) => definition.goldenGroup === 'labs');
assert.ok(sample && visited.has(sample.id), 'missing reactivation sample');
const reactivation = await withTrackedController([sample], ({ controller }) => {
  const scene = controller.scenes[0];
  controller.setPlaying(scene, false);
  const frame = renderDirect(scene, 0);
  runtimeRenders += 1;
  assert.equal(frame.hash, frozenGoldenHash(sample, 0, golden), `${sample.id}: reactivated card did not reproduce its frozen golden`);
});
peakActiveScenes = Math.max(peakActiveScenes, reactivation.state.peakActiveScenes);
releasedSceneHandles += reactivation.sceneHandles.length;
releasedLibraryHandles += reactivation.libraryHandles.length;

// Concurrent cards must share one library handle instead of loading `common`
// twice. This is the browser gallery's library-cache contract.
const sharedState = createTrackingState();
const sharedDsl = trackedDsl(sharedState);
const sharedCache = PFPxsApp.createLibraryCache({ dsl: sharedDsl }, PFPxsApp.fetchText);
const sharedDefinitions = ['scene-library0', 'scene-library1'].map((id) => definitions.find((definition) => definition.id === id));
const sharedControllers = sharedDefinitions.map((definition) => PFPxsApp.create({ dsl: sharedDsl }, { scenes: [definition], libraryCache: sharedCache }));
try {
  const sharedResults = await Promise.all(sharedControllers.map((controller) => controller.init()));
  assert.deepEqual(sharedResults.map((result) => result.failed), [0, 0], 'concurrent library cards failed to load');
  assert.equal(sharedState.libraries.length, 1, 'concurrent cards loaded the shared library more than once');
  assert.equal(sharedState.activeLibraries.size, 1, 'shared library handle was not reused');
} finally {
  for (const controller of sharedControllers) controller.destroy();
  sharedCache.destroy();
  releaseFallbackHandles(sharedState);
}
assert.equal(sharedState.destroyedLibraries.size, 1, 'shared library handle was not released exactly once');
peakActiveScenes = Math.max(peakActiveScenes, sharedState.peakActiveScenes);
releasedSceneHandles += sharedState.scenes.length;
releasedLibraryHandles += sharedState.libraries.length;

console.log(`PXS MANIFEST ACCEPTANCE OK: ${CARD_COUNT} cards, ${runtimeRenders} renders, ${goldenComparisons} frozen goldens, peak ${peakActiveScenes}/${MAX_ACTIVE_SCENE_HANDLES} active scene handles, ${releasedSceneHandles} scene and ${releasedLibraryHandles} library handles released, ${sample.id} reactivation reload verified, concurrent library cache shared`);
