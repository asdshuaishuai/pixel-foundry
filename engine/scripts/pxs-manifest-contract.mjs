// Shared source contract for the consolidated 69-card .pxs gallery.
import assert from 'node:assert/strict';
import { access, readFile } from 'node:fs/promises';
import { resolve } from 'node:path';
import { runInNewContext } from 'node:vm';

export const CARD_COUNT = 69;
export const FROZEN_TIMES = [0, 500, 1000, 1500, 2000];
export const CATEGORY_COUNTS = Object.freeze({
  characters: 7,
  worlds: 20,
  objects: 7,
  animation: 4,
  effects: 5,
  'pixel-art': 15,
  tools: 11,
});
export const GOLDEN_COMPARISON_COUNTS = Object.freeze({
  labs: 110,
  showcase: 40,
  art: 45,
  creature: 30,
  vfx: 10,
});
export const BEHAVIORS = new Set([
  'timeline',
  'native-physics',
  'dsl-physics',
  'vfx-gallery',
  'vfx-inspector',
  'default',
]);

const legacyPanels = ['labs', 'dsl', 'showcase', 'art', 'creatures', 'vfx'];
const profileCards = [
  ['profile-legacy', 0],
  ['profile-indexed16', 1],
  ['profile-indexed32', 2],
  ['profile-rgb565', 3],
];
const commonLibrary = { id: 'common', file: './scenes/assets/common.pxs' };
const leafLibrary = { id: 'leaf', file: './scenes/assets/leaf.pxs', dependencies: ['common'] };
export const WINDSONG_SEQUENCE = Object.freeze([
  { sceneIndex: 0, durationMs: 3000 },
  { sceneIndex: 1, durationMs: 5000 },
  { sceneIndex: 2, durationMs: 5200 },
  { sceneIndex: 3, durationMs: 5200 },
  { sceneIndex: 4, durationMs: 8600 },
]);

function card(id, file, legacyPanel, sceneIndex, goldenKey = null, behavior = 'default', libraries) {
  const goldenGroup = goldenKey === null
    ? null
    : legacyPanel === 'creatures' ? 'creature' : legacyPanel;
  return {
    id,
    canvas: id,
    file: `./scenes/${file}`,
    ...(sceneIndex === undefined ? {} : { sceneIndex }),
    legacyPanel,
    goldenGroup,
    goldenKey,
    behavior,
    ...(libraries ? { libraries } : {}),
  };
}

// Card IDs are the stable canvas IDs from the pre-gallery demo. goldenKey keeps
// the former panel-local scene ID for frozen regression lookups.
export const EXPECTED_CARDS = Object.freeze([
  ...Array.from({ length: 22 }, (_, sceneIndex) => card(
    ['scene', 'lab', 'tokens', 'forge', 'rig', 'blend', 'pattern', 'snapshot', 'timeline', 'math', 'field', 'warp', 'curve', 'sdf', 'pbr', 'transmittance', 'fourier', 'grammar', 'grid', 'geometry', 'flame', 'hq'][sceneIndex],
    'labs.pxs',
    'labs',
    sceneIndex,
    ['scene', 'lab', 'tokens', 'forge', 'rig', 'blend', 'pattern', 'snapshot', 'timeline', 'math', 'field', 'warp', 'curve', 'sdf', 'pbr', 'transmittance', 'fourier', 'grammar', 'grid', 'geometry', 'flame', 'hq'][sceneIndex],
    sceneIndex === 8 ? 'timeline' : 'default',
  )),
  card('scene-2d', '2d_garden.pxs', 'dsl'),
  card('scene-25d', '2.5d_harbor.pxs', 'dsl'),
  card('scene-3d', '3d_studio.pxs', 'dsl'),
  card('scene-bouncer', '3d_bouncer.pxs', 'dsl', undefined, null, 'dsl-physics'),
  card('scene-rig', '3d_rig.pxs', 'dsl'),
  card('scene-reuse0', 'reuse_duo.pxs', 'dsl', 0),
  card('scene-reuse1', 'reuse_duo.pxs', 'dsl', 1),
  card('scene-orrery', '3d_orrery.pxs', 'dsl'),
  card('scene-gallery', '3d_gallery.pxs', 'dsl'),
  card('scene-library0', '3d_library.pxs', 'dsl', 0, null, 'default', [commonLibrary]),
  card('scene-library1', '3d_library.pxs', 'dsl', 1, null, 'default', [commonLibrary]),
  card('scene-nested', '3d_nested_library.pxs', 'dsl', undefined, null, 'default', [commonLibrary, leafLibrary]),
  card('scene-matrix', '3d_material_matrix.pxs', 'dsl'),
  card('scene-solar', '3d_solar.pxs', 'dsl'),
  card('scene-atmosphere', '3d_atmosphere.pxs', 'dsl'),
  card('scene-city', '3d_city.pxs', 'dsl'),
  card('scene-rotunda', '3d_rotunda.pxs', 'dsl'),
  card('studio', 'showcase_native.pxs', 'showcase', 0, 'studio'),
  card('gallery', 'showcase_native.pxs', 'showcase', 1, 'gallery'),
  card('orrery', 'showcase_native.pxs', 'showcase', 2, 'orrery'),
  card('physics', 'showcase_native.pxs', 'showcase', 3, 'physics', 'native-physics'),
  card('atmosphere', 'showcase_native.pxs', 'showcase', 4, 'atmosphere'),
  card('solar', 'showcase_native.pxs', 'showcase', 5, 'solar'),
  card('city', 'showcase_native.pxs', 'showcase', 6, 'city'),
  card('blackhole', 'showcase_native.pxs', 'showcase', 7, 'blackhole'),
  card('art-hero-16', 'art_sand_ruins.pxs', 'art', 0, 'art-hero-16'),
  card('art-hero-32', 'art_sand_ruins.pxs', 'art', 1, 'art-hero-32'),
  card('art-hero-64', 'art_sand_ruins.pxs', 'art', 2, 'art-hero-64'),
  card('art-preview-a4', 'art_sand_ruins.pxs', 'art', 3, 'art-preview-a4'),
  card('art-preview-a4d', 'art_sand_ruins.pxs', 'art', 4, 'art-preview-a4d'),
  card('art-preview-a8d', 'art_sand_ruins.pxs', 'art', 5, 'art-preview-a8d'),
  card('art-preview-b4', 'art_sand_ruins.pxs', 'art', 6, 'art-preview-b4'),
  card('art-preview-b8', 'art_sand_ruins.pxs', 'art', 7, 'art-preview-b8'),
  card('art-preview-b8d', 'art_sand_ruins.pxs', 'art', 8, 'art-preview-b8d'),
  card('creatureStage', 'creature_foundry.pxs', 'creatures', 0, 'creatureStage'),
  card('creaturePipeline', 'creature_foundry.pxs', 'creatures', 1, 'creaturePipeline'),
  card('creatureMotion', 'creature_foundry.pxs', 'creatures', 2, 'creatureMotion'),
  card('creaturePalette', 'creature_foundry.pxs', 'creatures', 3, 'creaturePalette'),
  card('creatureAction', 'creature_foundry.pxs', 'creatures', 4, 'creatureAction'),
  card('creatureEffect', 'creature_foundry.pxs', 'creatures', 5, 'creatureEffect'),
  card('vfxGallery', 'vfx_foundry.pxs', 'vfx', 0, 'gallery', 'vfx-gallery'),
  card('vfxStage', 'vfx_foundry.pxs', 'vfx', 1, 'lab', 'vfx-inspector'),
  card('windsong', 'windsong.pxs', 'dsl', 0),
  ...profileCards.map(([id, sceneIndex]) => card(id, 'indexed_profile.pxs', 'dsl', sceneIndex)),
]);

const expectedById = new Map(EXPECTED_CARDS.map((definition) => [definition.id, definition]));

export async function loadPxsManifest(demoDir) {
  const context = { window: {} };
  const filename = resolve(demoDir, 'pxs-manifest.js');
  runInNewContext(await readFile(filename, 'utf8'), context, { filename });
  const manifest = context.window.PFPxsManifest;
  assert.ok(manifest, 'PFPxsManifest was not registered');
  // Manifest data is JSON-shaped. Normalize VM-realm arrays/objects before
  // deep comparisons and before handing definitions to the controller.
  return JSON.parse(JSON.stringify(manifest));
}

function requireText(definition, field, { nullable = false } = {}) {
  if (nullable && definition[field] === null) return;
  assert.equal(typeof definition[field], 'string', `${definition.id}: ${field} must be a string`);
  assert.ok(definition[field].trim(), `${definition.id}: ${field} must not be empty`);
}

export async function validatePxsManifest(manifest, demoDir) {
  assert.ok(manifest && typeof manifest === 'object', 'PFPxsManifest must be an object');
  assert.ok(Array.isArray(manifest.scenes), 'PFPxsManifest.scenes must be a flat array');
  for (const panel of legacyPanels) {
    assert.equal(Object.hasOwn(manifest, panel), false, `PFPxsManifest.${panel} legacy panel section must be removed`);
  }

  const scenes = manifest.scenes;
  assert.equal(scenes.length, CARD_COUNT, `expected exactly ${CARD_COUNT} gallery cards`);
  assert.equal(new Set(scenes.map((scene) => scene.id)).size, CARD_COUNT, 'gallery card IDs must be unique');
  assert.equal(new Set(scenes.map((scene) => scene.canvas)).size, CARD_COUNT, 'gallery canvas IDs must be unique');

  const categoryCounts = Object.fromEntries(Object.keys(CATEGORY_COUNTS).map((category) => [category, 0]));
  for (const definition of scenes) {
    assert.ok(definition && typeof definition === 'object', 'each gallery card must be an object');
    const expected = expectedById.get(definition.id);
    assert.ok(expected, `unexpected gallery card id: ${definition.id}`);
    assert.equal(definition.canvas, expected.canvas, `${definition.id}: canvas must match the approved card ID`);
    assert.equal(definition.file, expected.file, `${definition.id}: unexpected .pxs source`);
    if (expected.sceneIndex === undefined) {
      assert.ok(definition.sceneIndex === undefined || definition.sceneIndex === 0, `${definition.id}: unexpected sceneIndex`);
    } else {
      assert.equal(definition.sceneIndex, expected.sceneIndex, `${definition.id}: unexpected sceneIndex`);
    }
    assert.equal(definition.legacyPanel, expected.legacyPanel, `${definition.id}: unexpected legacyPanel`);
    assert.equal(definition.goldenGroup, expected.goldenGroup, `${definition.id}: unexpected goldenGroup`);
    assert.equal(definition.goldenKey, expected.goldenKey, `${definition.id}: unexpected goldenKey`);
    assert.equal(definition.behavior, expected.behavior, `${definition.id}: unexpected behavior`);
    assert.ok(BEHAVIORS.has(definition.behavior), `${definition.id}: unsupported behavior`);

    for (const field of ['category', 'family', 'title', 'summary', 'layout', 'transport', 'clock']) {
      requireText(definition, field);
    }
    assert.ok(Object.hasOwn(categoryCounts, definition.category), `${definition.id}: unknown category ${definition.category}`);
    categoryCounts[definition.category] += 1;

    if (expected.libraries) {
      assert.deepEqual(definition.libraries, expected.libraries, `${definition.id}: library dependencies changed`);
    }
    if (definition.goldenGroup === null) {
      assert.equal(definition.goldenKey, null, `${definition.id}: non-golden card must have a null goldenKey`);
    } else {
      requireText(definition, 'goldenGroup');
      requireText(definition, 'goldenKey');
    }
    if (definition.goldenGroup === 'vfx') {
      assert.equal(definition.clock, 'exact', `${definition.id}: VFX cards must use the exact clock`);
      assert.equal(definition.quantize, false, `${definition.id}: VFX cards must disable quantization`);
    }
    if (definition.sequence !== undefined) {
      assert.ok(Array.isArray(definition.sequence) && definition.sequence.length > 0, `${definition.id}: sequence must be a non-empty array`);
      let totalMs = 0;
      for (let sequenceIndex = 0; sequenceIndex < definition.sequence.length; sequenceIndex++) {
        const chapter = definition.sequence[sequenceIndex];
        assert.ok(chapter && typeof chapter === 'object', `${definition.id}: sequence[${sequenceIndex}] must be an object`);
        assert.ok(Number.isInteger(chapter.sceneIndex) && chapter.sceneIndex >= 0, `${definition.id}: sequence[${sequenceIndex}] sceneIndex must be a non-negative integer`);
        assert.ok(Number.isFinite(chapter.durationMs) && chapter.durationMs > 0, `${definition.id}: sequence[${sequenceIndex}] durationMs must be positive`);
        totalMs += chapter.durationMs;
      }
      assert.equal(definition.loopMs, totalMs, `${definition.id}: loopMs must equal sequence duration`);
    }
    if (definition.id === 'windsong') {
      assert.deepEqual(definition.sequence, WINDSONG_SEQUENCE, 'windsong: continuous film sequence differs');
      assert.equal(definition.transport, 'none', 'windsong: continuous film must autoplay without controls');
      assert.equal(definition.layout, 'wide', 'windsong: continuous film must use the wide card');
      assert.equal(definition.quantize, true, 'windsong: 30fps quantization must stay enabled');
      assert.equal(definition.family, 'windsong', 'windsong: family changed');
    }

    await access(resolve(demoDir, definition.file));
    for (const library of definition.libraries || []) await access(resolve(demoDir, library.file));
  }
  assert.deepEqual(categoryCounts, CATEGORY_COUNTS, 'gallery category counts differ from the approved 69-card mix');

  for (const [id, sceneIndex] of profileCards) {
    const definition = scenes.find((scene) => scene.id === id);
    assert.ok(definition, `missing indexed profile card: ${id}`);
    assert.equal(definition.canvas, id, `${id}: profile canvas must match its card ID`);
    assert.equal(definition.file, './scenes/indexed_profile.pxs', `${id}: profile source must be indexed_profile.pxs`);
    assert.equal(definition.sceneIndex, sceneIndex, `${id}: profile sceneIndex must be ${sceneIndex}`);
  }

  const blackholes = scenes.filter((definition) => (
    definition.id === 'blackhole'
    || definition.goldenKey === 'blackhole'
    || definition.file.endsWith('/3d_blackhole.pxs')
  ));
  assert.equal(blackholes.length, 1, 'gallery must contain exactly one blackhole card');
  assert.equal(blackholes[0].id, 'blackhole', 'the blackhole card must use the approved card ID');
  assert.equal(blackholes[0].file, './scenes/showcase_native.pxs', 'blackhole must come from showcase_native.pxs');
  assert.equal(blackholes[0].sceneIndex, 7, 'blackhole must use showcase_native.pxs sceneIndex 7');
  assert.equal(scenes.some((definition) => definition.file.endsWith('/3d_blackhole.pxs')), false, 'standalone 3d_blackhole.pxs must stay excluded');

  return { scenes, categoryCounts };
}

function goldenEntry(frozen, group, timeMs, key) {
  return group === 'art'
    ? frozen.art?.[`${key}@${timeMs}`]
    : frozen[group]?.[String(timeMs)]?.[key];
}

export function validateFrozenGolden(manifest, frozen) {
  assert.ok(frozen && typeof frozen === 'object', 'frozen pre-unification golden is required');
  assert.deepEqual(frozen.times, FROZEN_TIMES, 'frozen golden time matrix differs from acceptance matrix');
  assert.match(frozen.wasmSha256, /^[a-f0-9]{64}$/, 'frozen golden lacks a WASM SHA-256');
  assert.deepEqual(
    Object.keys(frozen).sort(),
    ['art', 'creature', 'labs', 'showcase', 'times', 'vfx', 'wasmSha256'].sort(),
    'frozen golden group set changed',
  );
  for (const group of Object.keys(GOLDEN_COMPARISON_COUNTS)) {
    if (group !== 'art') {
      assert.deepEqual(
        Object.keys(frozen[group]).sort(),
        FROZEN_TIMES.map(String).sort(),
        `${group}: frozen golden time keys differ from the acceptance matrix`,
      );
    }
  }

  const expectedEntries = new Set();
  const comparisonCounts = Object.fromEntries(Object.keys(GOLDEN_COMPARISON_COUNTS).map((group) => [group, 0]));
  for (const definition of manifest.scenes) {
    if (definition.goldenGroup === null) continue;
    const group = definition.goldenGroup;
    assert.ok(Object.hasOwn(GOLDEN_COMPARISON_COUNTS, group), `${definition.id}: unknown golden group ${group}`);
    for (const timeMs of FROZEN_TIMES) {
      const entry = `${group}|${timeMs}|${definition.goldenKey}`;
      assert.equal(expectedEntries.has(entry), false, `duplicate frozen golden mapping: ${entry}`);
      assert.match(goldenEntry(frozen, group, timeMs, definition.goldenKey) || '', /^[a-f0-9]{64}$/, `${definition.id}@${timeMs}: frozen golden entry is missing`);
      expectedEntries.add(entry);
      comparisonCounts[group] += 1;
    }
  }
  assert.deepEqual(comparisonCounts, GOLDEN_COMPARISON_COUNTS, 'manifest golden metadata does not cover the frozen comparison counts');

  const actualEntries = new Set();
  for (const group of Object.keys(GOLDEN_COMPARISON_COUNTS)) {
    if (group === 'art') {
      for (const key of Object.keys(frozen.art)) {
        const match = /^(.*)@(\d+)$/.exec(key);
        assert.ok(match, `invalid Art golden key: ${key}`);
        actualEntries.add(`${group}|${Number(match[2])}|${match[1]}`);
      }
    } else {
      for (const timeMs of FROZEN_TIMES) {
        for (const key of Object.keys(frozen[group]?.[String(timeMs)] || {})) {
          actualEntries.add(`${group}|${timeMs}|${key}`);
        }
      }
    }
  }
  assert.deepEqual([...actualEntries].sort(), [...expectedEntries].sort(), 'manifest golden metadata must consume every frozen golden entry');
  assert.equal(expectedEntries.size, 235, 'frozen golden must yield exactly 235 comparisons');
  return expectedEntries;
}

export function frozenGoldenHash(definition, timeMs, frozen) {
  if (!frozen || definition.goldenGroup === null) return null;
  return goldenEntry(frozen, definition.goldenGroup, timeMs, definition.goldenKey) || null;
}
