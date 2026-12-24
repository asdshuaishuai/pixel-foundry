// Source-level acceptance for the demo-only 69-card gallery.
import assert from 'node:assert/strict';
import { access, readFile } from 'node:fs/promises';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { runInNewContext } from 'node:vm';

const demoDir = dirname(fileURLToPath(import.meta.url));
const readDemo = (name) => readFile(resolve(demoDir, name), 'utf8');
const context = { window: {} };
runInNewContext(await readDemo('pxs-manifest.js'), context, { filename: 'pxs-manifest.js' });
const manifest = JSON.parse(JSON.stringify(context.window.PFPxsManifest));
const scenes = manifest.scenes;

const categoryMembers = {
  characters: ['forge', 'rig', 'scene-rig', 'scene-orrery', 'orrery', 'creatureStage', 'creatureAction'],
  worlds: [
    'scene', 'field', 'grammar', 'scene-2d', 'scene-25d', 'scene-reuse0', 'scene-reuse1',
    'scene-gallery', 'scene-library0', 'scene-library1', 'scene-nested', 'scene-solar',
    'scene-atmosphere', 'scene-city', 'scene-rotunda', 'gallery', 'atmosphere', 'solar', 'city',
    'windsong',
  ],
  objects: ['blend', 'pbr', 'transmittance', 'scene-3d', 'scene-matrix', 'studio', 'creaturePalette'],
  animation: ['timeline', 'scene-bouncer', 'physics', 'creatureMotion'],
  effects: ['flame', 'blackhole', 'creatureEffect', 'vfxGallery', 'vfxStage'],
  'pixel-art': [
    'tokens', 'hq', 'art-hero-16', 'art-hero-32', 'art-hero-64', 'art-preview-a4',
    'art-preview-a4d', 'art-preview-a8d', 'art-preview-b4', 'art-preview-b8', 'art-preview-b8d',
    'profile-legacy', 'profile-indexed16', 'profile-indexed32', 'profile-rgb565',
  ],
  tools: [
    'lab', 'pattern', 'snapshot', 'math', 'warp', 'curve', 'sdf', 'fourier', 'grid',
    'geometry', 'creaturePipeline',
  ],
};
const categoryCounts = { characters: 7, worlds: 20, objects: 7, animation: 4, effects: 5, 'pixel-art': 15, tools: 11 };
const categoryLabels = {
  characters: '角色、生物与机械',
  worlds: '世界、建筑与空间',
  objects: '物件与材质研究',
  animation: '动画与物理',
  effects: '特效与动作',
  'pixel-art': '像素艺术与风格化',
  tools: '工具与技术',
};

assert.ok(Array.isArray(scenes), 'manifest.scenes must be a flat array');
assert.equal(scenes.length, 69, 'expected exactly 69 cards');
assert.equal(new Set(scenes.map((scene) => scene.id)).size, 69, 'card IDs must be unique');
assert.equal(new Set(scenes.map((scene) => scene.canvas)).size, 69, 'canvas IDs must be unique');
for (const scene of scenes) assert.equal(scene.id, scene.canvas, `${scene.id}: card ID must equal canvas ID`);
for (const panel of ['labs', 'dsl', 'showcase', 'art', 'creatures', 'vfx']) {
  assert.equal(Object.hasOwn(manifest, panel), false, `legacy panel section ${panel} must be removed`);
}
assert.deepEqual(manifest.categories.map((category) => category.id), Object.keys(categoryCounts));
for (const category of manifest.categories) assert.equal(category.label, categoryLabels[category.id]);

const actualCounts = Object.fromEntries(Object.keys(categoryCounts).map((category) => [category, 0]));
for (const scene of scenes) {
  assert.ok(Object.hasOwn(actualCounts, scene.category), `${scene.id}: unknown category`);
  actualCounts[scene.category] += 1;
  assert.ok(categoryMembers[scene.category].includes(scene.id), `${scene.id}: unexpected category assignment`);
  for (const field of ['family', 'title', 'summary', 'layout', 'transport', 'clock']) {
    assert.equal(typeof scene[field], 'string', `${scene.id}: ${field} must be a string`);
    assert.ok(scene[field].trim(), `${scene.id}: ${field} must not be empty`);
  }
  assert.ok(['none', 'play', 'timeline'].includes(scene.transport), `${scene.id}: invalid transport`);
  assert.ok(['labs', 'dsl', 'showcase', 'art', 'creatures', 'vfx'].includes(scene.legacyPanel));
  await access(resolve(demoDir, scene.file));
  for (const library of scene.libraries || []) await access(resolve(demoDir, library.file));
}
assert.deepEqual(actualCounts, categoryCounts, 'category counts differ from the approved mix');
for (const [category, ids] of Object.entries(categoryMembers)) {
  assert.deepEqual(scenes.filter((scene) => scene.category === category).map((scene) => scene.id).sort(), ids.slice().sort(), `${category}: category membership differs`);
}

const profiles = [
  ['profile-legacy', 0],
  ['profile-indexed16', 1],
  ['profile-indexed32', 2],
  ['profile-rgb565', 3],
];
for (const [id, sceneIndex] of profiles) {
  const scene = scenes.find((entry) => entry.id === id);
  assert.ok(scene, `missing profile card ${id}`);
  assert.equal(scene.canvas, id);
  assert.equal(scene.file, './scenes/indexed_profile.pxs');
  assert.equal(scene.sceneIndex, sceneIndex);
  assert.equal(scene.legacyPanel, 'dsl');
  assert.equal(scene.goldenGroup, null);
  assert.equal(scene.goldenKey, null);
  assert.equal(scene.transport, 'none');
}
const blackholes = scenes.filter((scene) => scene.id === 'blackhole' || scene.goldenKey === 'blackhole' || scene.file.endsWith('/3d_blackhole.pxs'));
assert.equal(blackholes.length, 1, 'expected exactly one blackhole card');
assert.equal(blackholes[0].id, 'blackhole');
assert.equal(blackholes[0].file, './scenes/showcase_native.pxs');
assert.equal(blackholes[0].sceneIndex, 7);
for (const id of ['vfxGallery', 'vfxStage']) {
  const scene = scenes.find((entry) => entry.id === id);
  assert.equal(scene.clock, 'exact');
  assert.equal(scene.quantize, false);
}
const windsong = scenes.find((entry) => entry.id === 'windsong');
assert.ok(windsong, 'missing continuous Windsong card');
assert.equal(windsong.file, './scenes/windsong.pxs');
assert.equal(windsong.layout, 'wide');
assert.equal(windsong.transport, 'none');
assert.equal(windsong.loopMs, 27000);
assert.equal(windsong.fps, 30);
assert.equal(windsong.quantize, true);
assert.deepEqual(windsong.sequence, [
  { sceneIndex: 0, durationMs: 3000 },
  { sceneIndex: 1, durationMs: 5000 },
  { sceneIndex: 2, durationMs: 5200 },
  { sceneIndex: 3, durationMs: 5200 },
  { sceneIndex: 4, durationMs: 8600 },
]);

const golden = JSON.parse(await readFile(resolve(demoDir, '../engine/scripts/pxs-pre-unification-golden.json'), 'utf8'));
const goldenEntries = new Set();
for (const scene of scenes) {
  if (scene.goldenGroup === null) continue;
  for (const timeMs of golden.times) {
    const entry = scene.goldenGroup === 'art'
      ? golden.art?.[`${scene.goldenKey}@${timeMs}`]
      : golden[scene.goldenGroup]?.[String(timeMs)]?.[scene.goldenKey];
    assert.match(entry || '', /^[a-f0-9]{64}$/, `${scene.id}@${timeMs}: frozen golden missing`);
    goldenEntries.add(`${scene.goldenGroup}|${timeMs}|${scene.goldenKey}`);
  }
}
assert.equal(goldenEntries.size, 235, 'legacy metadata must cover exactly 235 frozen goldens');

const html = await readDemo('index.html');
assert.equal(/<canvas\b/i.test(html), false, 'index.html must not hardcode canvases');
assert.equal(/\b(?:id|aria-controls|aria-labelledby)\s*=\s*["'](?:tab-|panel-)/.test(html), false, 'legacy panel/tab IDs remain');
assert.ok(html.indexOf("loadScript('./demo-gallery-dom.js'") < html.indexOf("loadScript('./demo-gallery.js'"), 'demo-gallery-dom.js must load before demo-gallery.js');
assert.ok(html.indexOf("loadScript('./demo-gallery.js'") < html.indexOf("loadScript('./unified-app.js'"), 'demo-gallery.js must load before unified-app.js');

const galleryDom = await readDemo('demo-gallery-dom.js');
const gallery = await readDemo('demo-gallery.js');
const pxsApp = await readDemo('pxs-app.js');
const unifiedApp = await readDemo('unified-app.js');
assert.match(galleryDom, /manifest\.scenes/);
assert.match(galleryDom, /document\.createElement\(\s*['"]canvas['"]\s*\)/);
assert.match(galleryDom, /demo-category-heading/);
assert.match(gallery, /new IntersectionObserver/);
assert.match(gallery, /rootMargin:\s*PRELOAD_MARGIN/);
assert.match(gallery, /MAX_SCENES\s*=\s*24/);
assert.match(gallery, /MAX_HANDLES\s*=\s*31/);
assert.match(gallery, /requestAnimationFrame/);
assert.match(gallery, /window\.__pfDemoGallery\s*=\s*api/);
assert.match(pxsApp, /function renderCardControls/);
assert.match(pxsApp, /scene\.timeMs \+= delta/);
assert.match(pxsApp, /const renderTimeMs = scene\.timeMs - scene\.chapter\.startMs/);
assert.match(pxsApp, /pf\.dsl\.render\(scene\.handle, renderTimeMs\)/);
assert.match(pxsApp, /if \(scene\.definition\.quantize\)/);
assert.match(pxsApp, /scene\.chapters/);
assert.match(unifiedApp, /Gallery\.create\(/);
assert.equal(/panelKeys|panel-/.test(unifiedApp), false, 'unified bootstrap retains gallery policy');

console.log('DEMO GALLERY CHECK OK: 69 unique cards, exact categories, 4 profiles, 1 blackhole, 235 goldens, continuous Windsong sequence, minimal shell, lazy gallery controller split');
