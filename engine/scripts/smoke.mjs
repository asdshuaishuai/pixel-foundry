// Node smoke test for pkg/index.js: loads the wasm, renders all demo scenes,
// exercises the JS-facing canvas drawing API and verifies pixels.
import { loadPixelFoundry, rgba } from '../pkg/index.js';

function hashBytes(bytes) {
  let hash = 2166136261 >>> 0;
  for (let i = 0; i < bytes.length; i++) {
    hash ^= bytes[i];
    hash = Math.imul(hash, 16777619) >>> 0;
  }
  return hash.toString(16).padStart(8, '0');
}

const pf = await loadPixelFoundry(new URL('../pkg/pixel_foundry.wasm', import.meta.url));
console.log('pixel-foundry-wasm', pf.version);
console.log('surfaces', pf.size('scene'), pf.size('lab'), pf.size('tokens'), pf.size('forge'), pf.size('rig'), pf.size('timeline'), pf.size('canvas'));

const nativeGolden = [
  ['scene:e0ddf1b5', 'lab:a7a3b6ff', 'tokens:a7ef9a33', 'forge:7beafee0', 'rig:bb9faca9', 'blend:15d70cec', 'pattern:944f5d5b', 'snapshot:213d7cb9', 'timeline:94b10cfe', 'math:79aed652', 'field:69fc4eea', 'warp:a33a6846', 'curve:bd3df350', 'sdf:192f7e17', 'pbr:2669feb7', 'transmittance:01d70134', 'fourier:491c2a7a', 'grammar:83194cbe', 'grid:e8d6fda0', 'geometry:c7ff1791', 'flame:e204fa9f', 'hq:0b22eaf0'],
  ['scene:b3566f7f', 'lab:14092800', 'tokens:dcc4d69f', 'forge:a03adbe4', 'rig:e83dbb28', 'blend:fa2155d4', 'pattern:f36c507e', 'snapshot:9f18769d', 'timeline:78d7d8ab', 'math:2083b2bd', 'field:01d23312', 'warp:692d4cf7', 'curve:fd0db921', 'sdf:92c81763', 'pbr:f8fa7eb7', 'transmittance:2ce19550', 'fourier:2a551c18', 'grammar:83194cbe', 'grid:e8d6fda0', 'geometry:3e62bbc4', 'flame:e204fa9f', 'hq:0b22eaf0'],
  ['scene:31f187a3', 'lab:5d53ca01', 'tokens:4b8df003', 'forge:2d5fb813', 'rig:961a7e44', 'blend:62aab9cf', 'pattern:9f6de22a', 'snapshot:52c69b75', 'timeline:c111ce3e', 'math:5f8866f4', 'field:9c4017f6', 'warp:23a876f4', 'curve:c52675ab', 'sdf:fa81ba35', 'pbr:00a09ad6', 'transmittance:e7052562', 'fourier:cab31226', 'grammar:de04ecfa', 'grid:e8d6fda0', 'geometry:e802253a', 'flame:e204fa9f', 'hq:0b22eaf0'],
];
for (let frame = 0; frame < nativeGolden.length; frame++) {
  pf.render(frame * 1000);
  for (const entry of nativeGolden[frame]) {
    const [name, expected] = entry.split(':');
    const actual = hashBytes(pf.pixels(name));
    if (actual !== expected) throw new Error(`native golden ${name}@${frame * 1000}: ${actual} != ${expected}`);
  }
}

const showcaseGolden = [
  ['studio:86e29216', 'gallery:1487cccd', 'orrery:490dddf0', 'physics:da5a8d25', 'atmosphere:cb7f5df5', 'solar:bfa9b56c', 'city:36e7c23b', 'blackhole:c8728e9c'],
  ['studio:54d435b9', 'gallery:2b87ce7d', 'orrery:d0a57bbc', 'physics:0eae85cd', 'atmosphere:7c5a07ac', 'solar:5b2a2057', 'city:3976c0db', 'blackhole:62b1bfc0'],
  ['studio:34027a17', 'gallery:ca25bead', 'orrery:fddaf6ae', 'physics:b66d1670', 'atmosphere:83257564', 'solar:7daa3faf', 'city:ddb8d578', 'blackhole:4f36184f'],
];
for (let frame = 0; frame < showcaseGolden.length; frame++) {
  pf.renderShowcase(frame * 1000);
  for (const entry of showcaseGolden[frame]) {
    const [name, expected] = entry.split(':');
    const actual = hashBytes(pf.pixels(name));
    if (actual !== expected) throw new Error(`showcase golden ${name}@${frame * 1000}: ${actual} != ${expected}`);
  }
}
console.log('GOLDEN OK: 30 native surfaces at 0/1000/2000 ms');

pf.render(1234);
const scene = pf.pixels('scene');
let opaque = 0;
for (let i = 3; i < scene.length; i += 4) if (scene[i] !== 0) opaque++;
if (opaque < 50000) throw new Error(`scene render looks empty (${opaque})`);
const forge = pf.pixels('forge');
let forgeOpaque = 0;
for (let i = 3; i < forge.length; i += 4) if (forge[i] !== 0) forgeOpaque++;
if (forgeOpaque < 40000) throw new Error(`forge render looks empty (${forgeOpaque})`);
const rig = pf.pixels('rig');
let rigOpaque = 0;
for (let i = 3; i < rig.length; i += 4) if (rig[i] !== 0) rigOpaque++;
if (rigOpaque < 25000) throw new Error(`rig render looks empty (${rigOpaque})`);
const blend = pf.pixels('blend');
let blendOpaque = 0;
for (let i = 3; i < blend.length; i += 4) if (blend[i] !== 0) blendOpaque++;
if (blendOpaque < 35000) throw new Error(`blend render looks empty (${blendOpaque})`);
const pat = pf.pixels('pattern');
let patOpaque = 0;
for (let i = 3; i < pat.length; i += 4) if (pat[i] !== 0) patOpaque++;
if (patOpaque < 40000) throw new Error(`pattern render looks empty (${patOpaque})`);
const snap = pf.pixels('snapshot');
let snapOpaque = 0;
for (let i = 3; i < snap.length; i += 4) if (snap[i] !== 0) snapOpaque++;
if (snapOpaque < 35000) throw new Error(`snapshot render looks empty (${snapOpaque})`);
const tlPix = pf.pixels('timeline');
let tlOpaque = 0;
for (let i = 3; i < tlPix.length; i += 4) if (tlPix[i] !== 0) tlOpaque++;
if (tlOpaque < 35000) throw new Error(`timeline render looks empty (${tlOpaque})`);

pf.canvas
  .clear(rgba(10, 20, 30))
  .fillRect(10, 10, 20, 20, rgba(255, 0, 0))
  .line(0, 0, 50, 50, rgba(0, 255, 0), 2)
  .circle(128, 128, 20, rgba(0, 0, 255), true);
pf.canvas.polygon([10, 110, 100, 110, 10, 180], rgba(255, 255, 0), true);
pf.canvas.strokeRect(140, 140, 40, 40, rgba(255, 255, 255), 2).floodFill(160, 160, rgba(255, 0, 255));
pf.canvas.text(10, 200, 'A', rgba(0, 255, 255), 2);
const cp = pf.pixels('canvas');
const pixel = (x, y) => Array.from(cp.slice((y * 256 + x) * 4, (y * 256 + x) * 4 + 4));
if (pixel(25, 12)[0] !== 255) throw new Error('fillRect failed');
if (pixel(128, 128)[2] !== 255) throw new Error('circle failed');
if (pixel(20, 130)[0] !== 255 || pixel(20, 130)[1] !== 255) throw new Error('polygon failed');
if (pixel(160, 160)[0] !== 255 || pixel(160, 160)[2] !== 255) throw new Error('floodFill failed');
if (pixel(12, 200)[0] !== 0 || pixel(12, 200)[2] !== 255) throw new Error('text failed');
if (pf.canvas.textWidth('AB', 2) !== 22) throw new Error('textWidth failed');
console.log('SMOKE OK: scene', opaque, 'opaque pixels; canvas bg', pixel(0, 255).join(','), 'red', pixel(25, 12).join(','), 'blue', pixel(128, 128).join(','));
pf.canvas.clear(rgba(0, 0, 0)).fillRect(0, 0, 8, 8, rgba(255, 0, 0));
pf.canvas.floodFill(0, 0, rgba(0, 0, 0, 0));
pf.canvas.floodFill(0, 0, rgba(255, 0, 0, 1));
if (pixel(0, 0)[0] !== 255) throw new Error('canvas floodFill no-op altered fill');

// Mathematical graphics APIs: analytic curves, splines, Fourier, fractals,
// L-systems and procedural noise all execute inside wasm.
pf.canvas
  .clear(rgba(0, 0, 0))
  .parabola(0.02, 0, 20, 0, 255, rgba(255, 80, 80))
  .cardioid(64, 64, 18, rgba(255, 120, 200), 1, 0)
  .rose(192, 64, 28, 5, rgba(120, 200, 255), 1, 0)
  .bezier([8, 200, 60, 120, 120, 260, 248, 160], rgba(100, 255, 160), 1, 96)
  .bspline([8, 230, 70, 140, 150, 250, 248, 150], rgba(255, 220, 100), 1, 20)
  .fourier([128, 40, 160, 70, 210, 60, 190, 120, 150, 100, 110, 140, 70, 110, 90, 60], 6, rgba(180, 120, 255))
  .koch(48, 180, 22, 3, rgba(120, 240, 240))
  .lsystem(4, 22.5, 1.5, rgba(100, 220, 120))
  .noiseRect(100, 150, 60, 50, 12, 5, 7, rgba(20, 30, 60), rgba(80, 160, 220))
  .cloudRect(170, 150, 60, 50, 14, 9, 0.42, rgba(20, 30, 60), rgba(220, 230, 255))
  .terrainRect(100, 210, 60, 40, 10, 11, rgba(20, 60, 30), rgba(40, 140, 70), rgba(120, 100, 70), rgba(240, 240, 240))
  .lineAA(0, 0, 255, 255, rgba(255, 255, 255), 1)
  .polygonAA([120, 100, 150, 90, 170, 130, 130, 150], rgba(255, 80, 180), true)
  .bezierAA([10, 120, 60, 60, 120, 180, 250, 100], rgba(80, 255, 220), 1, 0.35)
  .perlinRect(0, 0, 48, 48, 9, 5, 21, rgba(10, 20, 40), rgba(60, 120, 200))
  .simplexRect(48, 0, 48, 48, 9, 5, 22, rgba(40, 20, 10), rgba(220, 160, 60))
  .polynomialRect(96, 0, 48, 48, 9, 5, 23, rgba(10, 30, 20), rgba(80, 180, 90))
  .polynomialTerrain(0, 48, 48, 48, 8, 24, rgba(10, 40, 20), rgba(30, 120, 60), rgba(120, 100, 70), rgba(240, 240, 240))
  .marbleRect(48, 48, 48, 48, 8, 25, rgba(25, 25, 35), rgba(235, 225, 215))
  .woodRect(96, 48, 48, 48, 6, 26, rgba(45, 24, 12), rgba(215, 150, 80))
  .stoneRect(144, 48, 48, 48, 7, 27, rgba(28, 28, 34), rgba(185, 185, 175))
  .warpRect(0, 96, 64, 64, 0, 10, 31, rgba(20, 20, 30), rgba(235, 225, 215))
  .warpRect(64, 96, 64, 64, 3, 10, 52, rgba(10, 20, 50), rgba(80, 220, 240))
  .dashedPolyline([0, 0, 20, 0, 40, 10, 60, 0], false, 4, 3, 0, rgba(255, 220, 100), 1)
  .mandelbrot(170, 210, 60, 40, 48, rgba(0, 0, 0), rgba(255, 255, 255));
let mathInk = 0;
for (let i = 0; i < cp.length; i += 4) {
  if (cp[i] !== 0 || cp[i + 1] !== 0 || cp[i + 2] !== 0) mathInk++;
}
if (mathInk < 1000) throw new Error(`math canvas looks empty (${mathInk})`);
console.log('MATH CANVAS OK: coverage AA/adaptive spline/Fourier/fractal/L-system/Perlin/Simplex/FieldKit/WarpGraph/CurveCore/SDF');
const warpSample = pf.warp.sample(3, 0.2, 0.3, 52, 2);
if (!Number.isFinite(warpSample.x) || !Number.isFinite(warpSample.y)) throw new Error('warp.sample coordinates failed');
const normalLength = Math.hypot(warpSample.normal.x, warpSample.normal.y, warpSample.normal.z);
if (Math.abs(normalLength - 1) > 1e-6) throw new Error('warp.sample normal failed');
console.log('WARP SDK OK: sample/jacobian/normal');
const curvePoints = [0, 0, 5, 3, 10, 0, 15, 3, 20, 0];
if (Math.abs(pf.curve.length(curvePoints) - 23.323807579381203) > 1e-9) throw new Error('curve.length failed');
if (pf.curve.resample(curvePoints, 2).length < 10) throw new Error('curve.resample failed');
if (pf.curve.simplify(curvePoints, 0.5).length !== curvePoints.length) throw new Error('curve.simplify failed');
if (pf.curve.offset(curvePoints, 2).length !== curvePoints.length) throw new Error('curve.offset failed');
if (pf.curve.frechet(curvePoints, [0, 0, 20, 0]) !== 10) throw new Error('curve.frechet failed');
console.log('CURVE SDK OK: length/resample/simplify/offset/frechet');
function expectRangeError(label, fn) {
  let error = null;
  try { fn(); } catch (err) { error = err; }
  if (!(error instanceof RangeError)) throw new Error(`${label}: expected RangeError, got ${error}`);
}
expectRangeError('canvas odd points', () => pf.canvas.polygon([0, 0, 1], rgba(255, 0, 0)));
expectRangeError('canvas point cap', () => pf.canvas.polygon(new Array(514).fill(0), rgba(255, 0, 0)));
expectRangeError('curve point cap', () => pf.curve.length(new Array(514).fill(0)));
expectRangeError('curve frechet combined cap', () => pf.curve.frechet(new Array(402).fill(0), new Array(402).fill(0)));
expectRangeError('sdf atlas cap', () => pf.sdf.atlas(new Array(17).fill(1)));
expectRangeError('anim frame cap', () => pf.anim.create(new Array(65).fill(0.1)));
expectRangeError('clip frame cap', () => pf.clip.create(new Array(65).fill(1), new Array(65).fill(0.1)));
expectRangeError('dsl library cap', () => pf.dsl.loadLibrary('library cap_probe', { libraries: new Array(33).fill(1) }));
console.log('SDK LIMITS OK: oversized/odd inputs throw RangeError');
const sdfHandle = pf.sdf.bake([0, 0, 10, 0, 10, 10, 0, 10], 32, 32, 4);
if (!sdfHandle || pf.sdf.width(sdfHandle) !== 32 || pf.sdf.height(sdfHandle) !== 32) throw new Error('sdf.bake failed');
if (!(pf.sdf.sample(sdfHandle, 16, 16) < 0) || !(pf.sdf.sample(sdfHandle, 1, 1) > 0)) throw new Error('sdf.sample sign failed');
const sdfSurface = pf.surface.create(64, 64);
pf.sdf.draw(sdfSurface, sdfHandle, 16, 16, 1, rgba(255, 0, 0), 1, 3);
if (pf.surface.getPixel(sdfSurface, 32, 32) !== rgba(255, 0, 0)) throw new Error('sdf.draw failed');
const sdfAtlas = pf.sdf.atlas([sdfHandle, sdfHandle], 4, 64);
if (pf.sdf.atlasEntryCount(sdfAtlas) !== 2 || !(pf.sdf.sampleAtlas(sdfAtlas, 0, 16, 16) < 0)) throw new Error('sdf.atlas failed');
pf.sdf.destroyAtlas(sdfAtlas);
pf.sdf.destroy(sdfHandle);
pf.surface.destroy(sdfSurface);
console.log('SDF SDK OK: bake/sample/draw/atlas');
const pbrBase = rgba(128, 64, 32);
const pbrNormal = { x: 0, y: 0, z: 1 };
const pbrLight = { x: 0, y: 0, z: 1 };
const pbrView = { x: 0, y: 0, z: 1 };
const pbrDiffuse = pf.pbr.shade(pbrBase, pbrNormal, pbrLight, pbrView, { metallic: 0, roughness: 0.55 }, 0.3);
const pbrMetal = pf.pbr.shade(pbrBase, pbrNormal, pbrLight, pbrView, { metallic: 1, roughness: 0.2, coat: 1, coatRoughness: 0.1 }, 0.3);
if (pbrDiffuse !== 0xff14274e || pbrMetal === pbrDiffuse) throw new Error('pbr.shade failed');
console.log('PBR SDK OK: GGX/Smith/Fresnel/coat');
const fftImpulse = pf.fourier.fft([1, 0, 0, 0]);
if (fftImpulse.real.some((value) => Math.abs(value - 1) > 1e-9) || fftImpulse.imag.some((value) => Math.abs(value) > 1e-9)) throw new Error('fourier.fft impulse failed');
const fourierSquare = [0, 0, 10, 0, 10, 10, 0, 10];
const fourierDiamond = [5, -5, 15, 5, 5, 15, -5, 5];
const fourierContour = pf.fourier.contour(fourierSquare, 4, 16);
if (fourierContour.length !== 34 || fourierContour[0] !== fourierContour[32] || fourierContour[1] !== fourierContour[33]) throw new Error('fourier.contour closure failed');
const fourierMorph = pf.fourier.morph(fourierSquare, fourierDiamond, 0.5, 4, 16);
if (fourierMorph.length !== 34 || !fourierMorph.every(Number.isFinite) || fourierMorph[0] !== fourierMorph[32] || fourierMorph[1] !== fourierMorph[33]) throw new Error('fourier.morph failed');
console.log('FOURIER SDK OK: radix-2 FFT/contour/morph');
if (pf.grammar.presetCount() !== 4) throw new Error('grammar.presetCount failed');
const grammarPlant = pf.grammar.generate(0, 3, 22.5, 0.7, 17);
const grammarSegments = pf.grammar.segments(grammarPlant);
const grammarLeaves = pf.grammar.leaves(grammarPlant);
if (!grammarPlant || pf.grammar.segmentCount(grammarPlant) < 1 || grammarSegments.length !== pf.grammar.segmentCount(grammarPlant) * 8) throw new Error('grammar.generate/segments failed');
if (grammarLeaves.length !== pf.grammar.leafCount(grammarPlant) * 6 || !grammarSegments.every(Number.isFinite)) throw new Error('grammar.leaves failed');
pf.grammar.destroy(grammarPlant);
if (pf.grammar.segmentCount(grammarPlant) !== 0) throw new Error('grammar.destroy failed');
console.log('GRAMMAR SDK OK: deterministic 3D segments/leaves');
const grid = pf.grid.create(5, 5);
for (let y = 0; y < 5; y++) for (let x = 0; x < 5; x++) pf.grid.set(grid, x, y, 0);
pf.grid.set(grid, 2, 2, 1);
if (!(pf.grid.laplacian(grid, 2, 2) < 0) || !(pf.grid.curvature(grid, 2, 2) > 0)) throw new Error('grid.laplacian/curvature failed');
pf.grid.smooth(grid, 4, 0.5);
if (!(pf.grid.get(grid, 2, 2) < 1) || !(pf.grid.get(grid, 1, 2) > 0) || pf.grid.data(grid).length !== 25) throw new Error('grid.smooth/data failed');
pf.grid.destroy(grid);
if (pf.grid.data(grid).length !== 0) throw new Error('grid.destroy failed');
const isolated = pf.grid.create(3, 3);
pf.grid.set(isolated, 0, 0, 1);
if (pf.grid.cleanup(isolated) !== 1 || pf.grid.valid(isolated, 0, 0)) throw new Error('grid.cleanup failed');
pf.grid.destroy(isolated);
console.log('GRID SDK OK: cotangent Laplacian/smoothing/cleanup');
const geometryPlane = pf.geometry.planeFromPoints([0, 0, 2], [1, 0, 2], [0, 1, 2]);
const geometryLine = pf.geometry.joinPoints([0, 1, 0], [2, 1, 0]);
const geometryMeet = pf.geometry.meetPlanes([1, 0, 0, -1], [0, 1, 0, -2]);
if (!geometryPlane || Math.abs(pf.geometry.pointPlaneDistance([0, 0, 5], geometryPlane) - 3) > 1e-9) throw new Error('geometry.planeFromPoints/distance failed');
if (!geometryLine || !geometryMeet || geometryLine.length !== 6 || geometryMeet.length !== 6) throw new Error('geometry.join/meet failed');
if (!pf.geometry.frustumContains([0, 0, 0], [0, 0, -1], [0, 1, 0], 60, 1, 0.1, 20, [0, 0, -5]) || pf.geometry.frustumContains([0, 0, 0], [0, 0, -1], [0, 1, 0], 60, 1, 0.1, 20, [20, 0, -5])) throw new Error('geometry.frustumContains failed');
console.log('GEOMETRY SDK OK: plane/join/meet/frustum');
const flameHandle = pf.flame.render(48, 32, 1234, 0, 12000);
if (!flameHandle || pf.surface.width(flameHandle) !== 48 || pf.surface.height(flameHandle) !== 32 || pf.surface.pixels(flameHandle).length !== 48 * 32 * 4) throw new Error('flame.render failed');
pf.surface.destroy(flameHandle);
if (pf.surface.width(flameHandle) !== 0) throw new Error('flame surface destroy failed');
console.log('FLAME SDK OK: fixed-seed/fixed-sample/log-density');
const hqSource = pf.surface.create(3, 3);
pf.surface.clear(hqSource, rgba(26, 28, 44));
pf.surface.setPixel(hqSource, 1, 1, rgba(255, 205, 117));
const hqScaled = pf.hq.scale(hqSource, 4);
if (!hqScaled || pf.surface.width(hqScaled) !== 12 || pf.surface.height(hqScaled) !== 12) throw new Error('hq.scale dimensions failed');
if (pf.surface.getPixel(hqScaled, 4, 4) !== rgba(255, 205, 117) || pf.surface.getPixel(hqScaled, 0, 0) !== rgba(26, 28, 44)) throw new Error('hq.scale pixel preservation failed');
if (pf.hq.scale(hqSource, 5) !== 0 || pf.hq.scale(0, 2) !== 0) throw new Error('hq.scale invalid input handling failed');
pf.surface.destroy(hqScaled);
pf.surface.destroy(hqSource);
if (pf.surface.width(hqScaled) !== 0) throw new Error('hq scaled surface destroy failed');
console.log('HQ SDK OK: deterministic edge-aware 2x/3x/4x scale');

const artGolden = [
  ['d95837a7', '008618b0'],
  ['59f92452', '383f0f7b'],
  ['d0dd53e0', '68271d56'],
];
for (let profile = 0; profile < artGolden.length; profile++) {
  pf.art.render(profile, 6, 0);
  const size = pf.art.size();
  const indices = pf.art.indices();
  const pixels = pf.art.pixels();
  const palette = pf.art.palette();
  if (size.width !== 256 || size.height !== 224) throw new Error(`art p${[16, 32, 64][profile]}: wrong size`);
  if (indices.length !== 256 * 224 || pixels.length !== 256 * 224 * 4) throw new Error('art buffer length failed');
  if (palette.length !== [16, 32, 64][profile]) throw new Error('art palette length failed');
  const indexHash = hashBytes(indices);
  const rgbaHash = hashBytes(pixels);
  if (indexHash !== artGolden[profile][0] || rgbaHash !== artGolden[profile][1]) {
    throw new Error(`art p${[16, 32, 64][profile]} golden: ${indexHash}/${rgbaHash} != ${artGolden[profile].join('/')}`);
  }
  const colors = new Set();
  for (let i = 0; i < pixels.length; i += 4) colors.add((pixels[i] << 16) | (pixels[i + 1] << 8) | pixels[i + 2]);
  if (colors.size > palette.length) throw new Error('art color budget failed');
  pf.art.render(profile, 6, 98765);
  if (hashBytes(pf.art.indices()) !== indexHash || hashBytes(pf.art.pixels()) !== rgbaHash) {
    throw new Error('art static tick/cache determinism failed');
  }
}
console.log('INDEXED ART OK: 16/32/64 hero goldens, palette budgets and static cache');

const animatedArtGolden = [
  ['a23b37b5', 'c6fec03c', 'e3eb26d6', '7efadba6'],
  ['554f3845', 'feebd1d2', 'e24974bb', '60fc6dda'],
  ['476a723f', '35677497', '4ce1cfae', '82d73eb7'],
];
for (let profile = 0; profile < animatedArtGolden.length; profile++) {
  const expected = animatedArtGolden[profile];
  for (const [timeMs, offset] of [[0, 0], [1000, 2]]) {
    pf.art.render(profile, 14, timeMs);
    const indexHash = hashBytes(pf.art.indices());
    const rgbaHash = hashBytes(pf.art.pixels());
    if (indexHash !== expected[offset] || rgbaHash !== expected[offset + 1]) {
      throw new Error(`animated art p${[16, 32, 64][profile]}@${timeMs}: ${indexHash}/${rgbaHash} != ${expected[offset]}/${expected[offset + 1]}`);
    }
    const colors = new Set();
    const pixels = pf.art.pixels();
    for (let i = 0; i < pixels.length; i += 4) colors.add((pixels[i] << 16) | (pixels[i + 1] << 8) | pixels[i + 2]);
    if (colors.size > [16, 32, 64][profile]) throw new Error('animated art color budget failed');
  }
  pf.art.render(profile, 14, 0);
  if (hashBytes(pf.art.indices()) !== expected[0] || hashBytes(pf.art.pixels()) !== expected[1]) {
    throw new Error('animated art backward seek failed');
  }
}
console.log('ANIMATED ART OK: 12fps tick0/tick12 goldens, palette budgets and backward seek');

// Creature Foundry: native index/RGBA of every roster creature at its motion
// clip, the HD quarter-turn re-render, and the four lab cards of the traveler.
const creatureGolden = [
  ['c7ae6cba', '44cf41c3', '4b460d9e', '8351704d'],
  ['5cf10f20', 'c4358901', 'a9b1b101', '6bc28214'],
  ['7ceeaec5', '82b675e0', 'bdc68b7a', 'b93905eb'],
  ['f4f46af4', '3e68cce7', 'f916b908', '96084a77'],
  ['641a8f31', '7be0b429', '0ef7bdb3', '36c7c010'],
  ['41717e6b', 'e4b05ad6', 'b7c09f8b', 'b6081f13'],
  ['68148752', '7f1d4c91', 'be1fd7bf', 'f678810e'],
  ['7438cc5b', 'a7ee2b1e', 'e360cfe2', 'b338d714'],
  ['b64a85e7', 'a6b48483', '96cf5b13', 'af0c8542'],
  ['47321c60', 'c145979b', 'f1aa7632', '6df43513'],
];
if (pf.creature.count() !== creatureGolden.length) throw new Error('creature roster size changed');
for (let creature = 0; creature < creatureGolden.length; creature++) {
  const expected = creatureGolden[creature];
  const name = pf.creature.name(creature);
  pf.creature.frame({ creature, clip: 1, phase: 0, yaw: 0, scale: 1, style: 5, tones: 5 });
  const native = [hashBytes(pf.creature.indices()), hashBytes(pf.creature.pixels())];
  pf.creature.frame({ creature, clip: 1, phase: 0, yaw: 90, scale: 3, style: 7, tones: 5 });
  const hd = [hashBytes(pf.creature.indices()), hashBytes(pf.creature.pixels())];
  if (native[0] !== expected[0] || native[1] !== expected[1] || hd[0] !== expected[2] || hd[1] !== expected[3]) {
    throw new Error(`creature golden ${name}: ${native.join('/')} ${hd.join('/')} != ${expected.join('/')}`);
  }
  const indices = pf.creature.indices();
  const pixels = pf.creature.pixels();
  const palette = pf.creature.palette();
  for (let i = 0; i < indices.length; i++) {
    if (indices[i] !== 255 && indices[i] >= palette.length) throw new Error(`creature golden ${name}: index out of palette`);
    if (pixels[i * 4 + 3] === 255 && ((pixels[i * 4 + 3] << 24 | pixels[i * 4 + 2] << 16 | pixels[i * 4 + 1] << 8 | pixels[i * 4]) >>> 0) !== palette[indices[i]]) {
      throw new Error(`creature golden ${name}: opaque pixel off palette`);
    }
  }
}
const creatureLabGolden = {
  creatureStage: '8fdc797e', creaturePipeline: 'c43e8c1e', creatureMotion: '57301b59', creaturePalette: '3d69bac6',
};
pf.creature.renderSheets({ creature: 0, clip: 1, style: 5, tones: 5 });
pf.creature.renderLab({ creature: 0, clip: 1, style: 5, tones: 5, yaw: 45, timeMs: 350 });
for (const [name, expected] of Object.entries(creatureLabGolden)) {
  const actual = hashBytes(pf.pixels(name));
  if (actual !== expected) throw new Error(`creature lab golden ${name}: ${actual} != ${expected}`);
}
const creatureActionGolden = [
  ['57bda46a', '578f3b9a', 'ad94ad9e', 'e6ed3567', 'b1aea9f6'],
  ['d55e9489', '192143b9', '6ebf7525', 'e6ed3567', '68eaa8f0'],
  ['44df3863', '4a3352cd', 'd7598bf5', 'e6ed3567', '1fceaf4e'],
  ['5b018c25', 'c02e8550', '70f206b1', 'e6ed3567', '8636f24d'],
  ['8234f6f6', '2bd83afa', '3c91eb69', 'e6ed3567', '9479023f'],
  ['b4b1fbe6', '06cd67a3', '400f139d', 'e6ed3567', 'ae04a41b'],
  ['7d416265', 'f8ed234e', '3943f7c9', 'e6ed3567', '047c4e96'],
  ['f79f0540', '6df49922', 'e52ace55', 'e6ed3567', '43636133'],
  ['ce813079', '46a06850', '9ba455ec', 'e6ed3567', 'd9ccd0c2'],
  ['41525495', 'ee9cfb78', 'df94dcf0', 'e6ed3567', 'd8c5da4f'],
];
if (pf.creature.actionCount() !== creatureActionGolden.length) throw new Error('creature action count changed');
const actionContacts = [10, 14, 16, 12, 16, 12, 14, 10, 12, 16];
for (let action = 0; action < creatureActionGolden.length; action++) {
  const expected = creatureActionGolden[action];
  const timeMs = actionContacts[action] * 1000 / 12;
  pf.creature.actionFrame({ creature: action, action, timeMs, yaw: 0, scale: 1, style: 5, tones: 5 });
  const actual = [hashBytes(pf.creature.actionIndices()), hashBytes(pf.creature.actionPixels()), hashBytes(pf.creature.actionLight()), hashBytes(pf.creature.actionTargetPixels())];
  pf.creature.renderActionLab({ creature: action, action, style: 5, tones: 5, yaw: 0, timeMs });
  actual.push(hashBytes(pf.pixels('creatureAction')));
  if (actual.some((value, index) => value !== expected[index])) {
    throw new Error(`creature action golden ${pf.creature.actionName(action)}: ${actual.join('/')} != ${expected.join('/')}`);
  }
  const debug = pf.creature.actionDebug();
  if (debug[5] <= 0 || debug[6] <= 0 || debug[3] <= 0 || debug[10] !== 0 || debug[13] !== 1000 || debug[16] <= 80) throw new Error(`creature action ${action} did not emit contact VFX and target reaction`);
}
const creatureStatusGolden = [
  ['dcac6753', 'df90fcff', '359c1143', 'bc766b19'],
  ['df4a04f5', 'd6e889fd', 'bd0ad5a5', '14a4d5f5'],
  ['eaf7ade9', '24d3a6e4', '5d696496', 'd650cd9f'],
  ['80a0e44a', 'd4690d90', 'a2ff6277', 'e1fea0b3'],
];
for (let status = 1; status <= 4; status++) {
  const expected = creatureStatusGolden[status - 1];
  const timeMs = actionContacts[0] * 1000 / 12;
  pf.creature.actionFrame({ creature: 0, action: 0, timeMs, yaw: 0, scale: 1, style: 5, tones: 5, status, statusIntensity: 1 });
  const actual = [hashBytes(pf.creature.actionIndices()), hashBytes(pf.creature.actionPixels()), hashBytes(pf.creature.actionLight())];
  pf.creature.renderActionLab({ creature: 0, action: 0, style: 5, tones: 5, yaw: 0, timeMs, status, statusIntensity: 1 });
  actual.push(hashBytes(pf.pixels('creatureAction')));
  if (actual.some((value, index) => value !== expected[index])) throw new Error(`creature status ${status}: ${actual.join('/')} != ${expected.join('/')}`);
}
const creatureEffectGolden = [
  ['6f266372', '6ae845e5', '44ed95cc', '923d5e2d'],
  ['0ef9a174', '36db000d', '421fe72c', '64f96ab9'],
  ['b5e502a4', 'd4d808f1', 'e60b032d', '1c28a27b'],
  ['cf9c8fcf', 'd36f5256', '05766df3', '9ab0135b'],
  ['7f0f559a', 'e4db74f4', 'ab1638ee', 'fb2396d5'],
  ['33472499', 'bd4677c4', '5b4d5090', '4566e088'],
];
if (pf.creature.effectCount() !== creatureEffectGolden.length) throw new Error('creature effect count changed');
const effectHeroes = [1000 / 30, 2000 / 30, 0, 900, 2100, 600];
for (let effect = 0; effect < creatureEffectGolden.length; effect++) {
  const expected = creatureEffectGolden[effect];
  const timeMs = effectHeroes[effect];
  pf.creature.effectFrame({ effect, timeMs, seed: 17 });
  const actual = [hashBytes(pf.creature.effectIndices()), hashBytes(pf.creature.effectPixels()), hashBytes(pf.creature.effectLight())];
  pf.creature.renderEffectLab({ effect, timeMs, seed: 17 });
  actual.push(hashBytes(pf.pixels('creatureEffect')));
  if (actual.some((value, index) => value !== expected[index])) {
    throw new Error(`creature effect golden ${pf.creature.effectName(effect)}: ${actual.join('/')} != ${expected.join('/')}`);
  }
  if (pf.creature.effectFps(effect) !== 30 || pf.creature.effectEventCount(effect) < 3) throw new Error(`creature effect ${effect}: timeline facts changed`);
}
if (pf.creature.clipMs(0, 0) !== 2400 || pf.creature.clipMs(0, 1) !== 700 || pf.creature.name(3) !== 'KOI') throw new Error('creature roster facts changed');
console.log('CREATURE FOUNDRY OK: 10 creatures x native/HD goldens, palette-exact indices, 4 loop lab cards, 10 action/target goldens, 4 body-status goldens, 6 pure-effect goldens');

// ===== VFX Foundry: one golden from every procedural family =====
const vfxGolden = [
  [0, 'moves', '39f1c214', 'e469be49', 'ea29049c', 'c1ec772c', 'd004a633'],
  [12, 'fire', '5c44583a', '7f06c972', 'cdf0c9f5', '28ba3206', '332bf7be'],
  [24, 'explosions', 'cb50fc4c', '544ad3df', '63ee3527', '7373ad0a', 'eeed588c'],
  [36, 'water', '757ce352', '32ecf869', 'b5349657', '1e211a73', '03a59a79'],
  [48, 'ice', 'c8fe45cd', 'e719f629', '21c3a36f', 'cd5efada', '11914428'],
  [58, 'lightning', '39d488d6', '050be1b2', '936f477a', 'f4d1a3a7', '007851f9'],
  [69, 'scifi', 'ddaec1bd', 'e0ae51a5', '97e95613', '307446db', 'bdb58b18'],
  [81, 'melee', 'd7f91bbf', 'a40f27d5', 'b71c1972', 'c4544962', '5b3c7aa1'],
  [93, 'impacts', 'aacbd492', 'a1ede518', 'b952d9c5', 'c9a41dea', 'fc0af0d7'],
  [104, 'projectiles', 'f1526bad', 'e08fe359', '4a169e47', '231ac172', '51e4b6a8'],
  [117, 'spawn', '34ed9bdd', 'cd338d57', '36ba38d8', '68843660', '223c899a'],
  [127, 'arcane', '6f130331', '448f985d', 'b6c40092', 'fa8dd7ea', '85190b14'],
  [139, 'holy', '47f780f3', '8d009e83', 'b952d9c5', 'a9ffc3bc', '438c76bf'],
  [149, 'shadow', '35b98c25', '544217b9', '48c6c8de', 'e61e837b', 'f5d87650'],
  [161, 'status', '1bd8e21c', '360dfa86', 'e6a0a5e6', '9465fe0d', '7ec353c0'],
  [174, 'nature', '1be9c981', '1e6ad30b', 'ac0df270', '35363d86', 'd58c8093'],
  [187, 'weather', 'e96b67e9', 'a8c22af6', '6625e757', '4099ca4d', '09e823f3'],
  [199, 'ui', '7aaa6f8b', '50bc80a2', '1bb1bd28', 'ac51c008', '7f8a7a9f'],
  [211, 'pickups', '902e7065', 'b754b3dc', 'ce15bb53', 'f47e2b6b', '8ac19122'],
  [222, 'transitions', 'fedd6642', '4f534fcb', '005ba2c5', 'b1cd068a', '853a4f12'],
  [232, 'critters', 'fc254d32', 'b71e83c1', 'deb2a4f9', '36461af5', '7dd2a0bd'],
  [233, 'critters', 'fb117333', '0a0a7fe0', '1652a1df', '561d0eb8', 'e8f3c414'],
  [234, 'critters', '1284d3b6', 'd62307aa', '67c2ef08', 'e9652694', 'bebd82d5'],
  [235, 'critters', '5d229888', '101b54d3', 'b3a768cb', '07875440', 'd23ed822'],
  [236, 'critters', '48b211e1', '9727a996', '7cedbb18', '9ad9175a', '0aca8b9a'],
  [237, 'critters', '47384a6d', 'a0b8a298', 'ca7a4285', '619d062f', 'f65222ad'],
  [238, 'critters', '2d705d1d', '1978b8cf', '66eeb3ac', '9e8f65e0', '8fea3550'],
  [239, 'critters', 'e618d9ba', 'df858592', 'a9b4532e', '2cc90396', 'b23ef14f'],
  [240, 'critters', '60fd03f7', '4b5aa0d1', '40cb6a46', 'f2c001bc', '254fe153'],
  [241, 'critters', 'd412f737', '94292a3b', '36d4801e', 'a13405dd', 'c96d0ea5'],
  [242, 'critters', 'a3e92e10', 'e2f51b9d', '30157763', 'b2a943bd', '91ea085e'],
  [243, 'critters', '6899350f', '263b1599', '7c8c9c07', 'd54ce303', '68915f63'],
];
if (pf.vfx.count() !== 244) throw new Error('VFX registry count changed');
for (const [id, category, ...expected] of vfxGolden) {
  if (pf.vfx.category(id) !== category) throw new Error(`VFX category ${id} changed`);
  const peak = pf.vfx.eventTimeMs(id, 1);
  const tick = Math.ceil(peak * pf.vfx.fps(id) / 1000 - 0.0000001);
  const timeMs = tick * 1000 / pf.vfx.fps(id);
  pf.vfx.frame({ effect: id, timeMs, seed: 17 });
  const actual = [hashBytes(pf.vfx.indices()), hashBytes(pf.vfx.pixels()), hashBytes(pf.vfx.light()), hashBytes(pf.vfx.displayPixels())];
  pf.vfx.renderLab({ effect: id, timeMs, seed: 17 });
  actual.push(hashBytes(pf.pixels('vfxStage')));
  if (actual.some((value, index) => value !== expected[index])) {
    throw new Error(`VFX golden ${pf.vfx.name(id)}: ${actual.join('/')} != ${expected.join('/')}`);
  }
}
console.log('VFX FOUNDRY OK: 244-effect registry, 21 category + 12 critter goldens, palette-exact indexed colour/emission, final display composite');

// ===== Handle-based SDK smoke tests =====
const RED = rgba(255, 0, 0);
const GREEN = rgba(0, 255, 0);
const BLUE = rgba(0, 0, 255);

// Surface handles
const s = pf.surface.create(16, 16);
if (!s || pf.surface.width(s) !== 16 || pf.surface.height(s) !== 16) throw new Error('surface.create failed');
if (pf.surface.pixels(s).length !== 16 * 16 * 4) throw new Error('surface.pixels length failed');
pf.surface.clear(s, BLUE);
pf.surface.fillRect(s, 2, 2, 4, 4, RED);
pf.surface.setPixelMode(s, 0, 0, GREEN, 1);
if (pf.surface.getPixel(s, 2, 2) !== RED) throw new Error('surface.fillRect failed');
if (pf.surface.getPixel(s, 0, 0) !== rgba(0, 255, 255)) throw new Error('surface.setPixelMode ADD failed');
pf.surface.polygon(s, [8, 8, 14, 8, 8, 14], GREEN, true);
if (pf.surface.getPixel(s, 9, 9) !== GREEN) throw new Error('surface.polygon failed');
const noopFill = pf.surface.create(8, 8);
pf.surface.fillRect(noopFill, 0, 0, 8, 8, RED);
pf.surface.floodFill(noopFill, 0, 0, rgba(0, 0, 0, 0));
pf.surface.floodFill(noopFill, 0, 0, rgba(255, 0, 0, 1));
if (pf.surface.getPixel(noopFill, 0, 0) !== RED) throw new Error('surface.floodFill no-op altered fill');
pf.surface.destroy(noopFill);

// Sprite handles + sheet slicing
const sp = pf.sprite.create(2, 2);
pf.sprite.setPixel(sp, 0, 0, RED);
pf.sprite.setPixel(sp, 1, 0, GREEN);
if (pf.sprite.getPixel(sp, 0, 0) !== RED) throw new Error('sprite.setPixel failed');
if (pf.sprite.pixels(sp).length !== 4) throw new Error('sprite.pixels length failed');
const dst = pf.surface.create(8, 8);
pf.sprite.draw(dst, sp, 1, 1, { scale: 2 });
if (pf.surface.getPixel(dst, 1, 1) !== RED || pf.surface.getPixel(dst, 3, 1) !== GREEN) throw new Error('sprite.draw failed');
const sheet = pf.sprite.create(4, 2);
pf.sprite.setPixel(sheet, 0, 0, RED);
pf.sprite.setPixel(sheet, 2, 0, GREEN);
const frame1 = pf.sprite.sheetFrame(sheet, 2, 1, 1);
if (pf.sprite.getPixel(frame1, 0, 0) !== GREEN) throw new Error('sprite.sheetFrame failed');

// Animation handles
const anim = pf.anim.create([0.1, 0.2], 0);
if (pf.anim.frameCount(anim) !== 2) throw new Error('anim.create failed');
pf.anim.advance(anim, 0.15);
const astate = pf.anim.state(anim);
if (astate.index !== 1 || !astate.playing || astate.done) throw new Error('anim.advance/state failed');
if (Math.abs(astate.totalDuration - 0.3) > 1e-9) throw new Error('anim.totalDuration failed');
if (pf.anim.indexAt(anim, 0.05) !== 0) throw new Error('anim.indexAt failed');
pf.anim.pause(anim);
if (pf.anim.playing(anim)) throw new Error('anim.pause failed');
const animOnce = pf.anim.createEqual(2, 10, 1);
pf.anim.advance(animOnce, 0.25);
if (!pf.anim.done(animOnce)) throw new Error('anim.createEqual ONCE failed');

// SliceStack handles
const stack = pf.stack.create(2, 1, 2);
pf.stack.set(stack, 0, 0, 0, RED);
pf.stack.set(stack, 0, 1, 0, RED);
pf.stack.set(stack, 1, 0, 0, GREEN);
pf.stack.set(stack, 1, 1, 0, GREEN);
pf.stack.buildNormals(stack);
pf.stack.setEmissive(stack, 1, 0, 0, 255);
if (!(pf.stack.getNormal(stack, 0, 0, 0) !== 0)) throw new Error('stack.buildNormals failed');
if (pf.stack.getEmissive(stack, 1, 0, 0) !== 255) throw new Error('stack.setEmissive failed');
if (pf.stack.pixels(stack).length !== 2 * 1 * 2) throw new Error('stack.pixels length failed');
const sdst = pf.surface.create(12, 12);
pf.stack.drawLit(sdst, stack, { x: 5.5, y: 5.0, squash: 1, spacing: 1, scale: 1, lightX: 0, lightY: 0, lightZ: 1, ambient: 1 });
if (pf.surface.getPixel(sdst, 5, 5) !== RED) throw new Error('stack.drawLit failed');
const scratch = pf.surface.create(12, 12);
pf.stack.drawOutlined(sdst, scratch, stack, { x: 5.5, y: 5.0, squash: 1, spacing: 1, scale: 1, outlineColor: BLUE });
if (pf.surface.getPixel(sdst, 5, 4) !== GREEN) throw new Error('stack.drawOutlined stack pixel failed');
if (pf.surface.getPixel(sdst, 5, 3) !== BLUE) throw new Error('stack.drawOutlined outline failed');
pf.surface.clear(sdst, rgba(0, 0, 0, 0));
pf.stack.drawPbrOutlined(sdst, scratch, stack, {
  x: 5.5, y: 5.0, squash: 1, spacing: 1, scale: 1,
  lightX: 0, lightY: 0, lightZ: 1, ambient: 0.5,
  metallic: 0.5, roughness: 0.3, coat: 0.25, coatRoughness: 0.1, outlineColor: BLUE,
});
if (((pf.surface.getPixel(sdst, 5, 4) & 0xff000000) >>> 0) !== 0xff000000) throw new Error('stack.drawPbrOutlined failed');
pf.surface.clear(sdst, rgba(0, 0, 0, 0));
pf.stack.drawTransmittanceOutlined(sdst, scratch, stack, {
  x: 5.5, y: 5.0, squash: 1, spacing: 1, scale: 1,
  lightX: 0, lightY: 0, lightZ: 1, ambient: 0.5,
  metallic: 0.25, roughness: 0.35, coat: 0.2, coatRoughness: 0.1, ibl: 0.2,
  atlasSize: 32, areaSamples: 4, areaRadius: 0.2, absorption: 0.25, softShadow: 0.3, outlineColor: BLUE,
});
if (((pf.surface.getPixel(sdst, 5, 4) & 0xff000000) >>> 0) !== 0xff000000) throw new Error('stack.drawTransmittanceOutlined failed');

// Four-view carve via sprite handles
const top = pf.sprite.create(2, 2), side = pf.sprite.create(2, 2), front = pf.sprite.create(2, 2), back = pf.sprite.create(2, 2);
for (let i = 0; i < 2; i++) {
  for (let j = 0; j < 2; j++) {
    pf.sprite.setPixel(top, i, j, RED);
    pf.sprite.setPixel(side, i, j, RED);
    pf.sprite.setPixel(front, i, j, RED);
    pf.sprite.setPixel(back, i, j, RED);
  }
}
const carved = pf.stack.carveFourViews(top, side, front, back);
if (pf.stack.width(carved) !== 2 || pf.stack.count(carved) !== 2) throw new Error('stack.carveFourViews failed');
if (pf.stack.get(carved, 0, 1, 1) !== RED) throw new Error('stack.carveFourViews content failed');

// StackClip handles
const st2 = pf.stack.create(2, 1, 1);
pf.stack.set(st2, 0, 0, 0, BLUE);
pf.stack.set(st2, 0, 1, 0, BLUE);
const clip = pf.clip.create([stack, st2], [0.1, 0.2], 0);
if (pf.clip.frameCount(clip) !== 2) throw new Error('clip.create failed');
if (pf.clip.indexAt(clip, 0.15) !== 1) throw new Error('clip.indexAt failed');
const cdst = pf.surface.create(12, 12);
pf.clip.draw(cdst, clip, 0.15, { x: 5.5, y: 5.0, squash: 1, spacing: 0, scale: 1 });
if (pf.surface.getPixel(cdst, 5, 5) !== BLUE) throw new Error('clip.draw failed');

// Destroy handles: invalid handles report 0 / throw for pixel access
pf.surface.destroy(s);
if (pf.surface.width(s) !== 0) throw new Error('surface.destroy failed');
pf.sprite.destroy(sp);
if (pf.sprite.width(sp) !== 0) throw new Error('sprite.destroy failed');
pf.anim.destroy(anim);
pf.anim.destroy(animOnce);
if (pf.anim.frameCount(anim) !== 0) throw new Error('anim.destroy failed');
pf.stack.destroy(stack);
pf.stack.destroy(st2);
pf.stack.destroy(carved);
if (pf.stack.width(stack) !== 0) throw new Error('stack.destroy failed');
pf.clip.destroy(clip);
if (pf.clip.frameCount(clip) !== 0) throw new Error('clip.destroy failed');
pf.surface.destroy(dst);
pf.surface.destroy(sdst);
pf.surface.destroy(cdst);
pf.surface.destroy(scratch);
pf.sprite.destroy(sheet);
pf.sprite.destroy(frame1);
pf.sprite.destroy(top);
pf.sprite.destroy(side);
pf.sprite.destroy(front);
pf.sprite.destroy(back);
console.log('SDK handles OK: surface/sprite/anim/stack/carve/clip/PBR/transmittance');

// ===== .pxs DSL: parsed/compiled/rendered entirely inside wasm =====
import { readFile } from 'node:fs/promises';
const raw = pf.raw;
const dslBufferPtr = raw.pf_dsl_buffer();
const dslBufferCap = raw.pf_dsl_buffer_cap();

function writeDslSource(src) {
  if (!Number.isInteger(dslBufferCap) || dslBufferCap <= 0) throw new Error(`invalid .pxs scratch capacity ${dslBufferCap}`);
  if (src.length > dslBufferCap) throw new Error(`pxs source too large: ${src.length} > ${dslBufferCap}`);
  if (dslBufferPtr <= 0 || dslBufferPtr + src.length > pf.memory.buffer.byteLength) {
    throw new Error('.pxs scratch buffer is outside wasm memory');
  }
  new Uint8Array(pf.memory.buffer, dslBufferPtr, src.length).set(src);
  return src.length;
}

function dslErrorMessage() {
  const ep = raw.pf_dsl_error_ptr();
  const el = raw.pf_dsl_error_len();
  return new TextDecoder().decode(new Uint8Array(pf.memory.buffer, ep, el));
}

async function loadPxs(relPath, w = 0, h = 0) {
  const src = await readFile(new URL(relPath, import.meta.url));
  writeDslSource(src);
  const handle = raw.pf_dsl_load(src.length, w, h);
  if (!handle) throw new Error(`${relPath}: ${dslErrorMessage()}`);
  return handle;
}

let capRejected = false;
try { writeDslSource(new Uint8Array(dslBufferCap + 1)); } catch (err) { capRejected = err instanceof Error; }
if (!capRejected) throw new Error('raw DSL capacity guard did not reject oversized input');
if (raw.pf_dsl_load(dslBufferCap + 1, 0, 0) !== 0 || !dslErrorMessage().includes('source length out of range')) {
  throw new Error('raw DSL backend length guard failed');
}
console.log('DSL BUFFER OK: raw writes and backend reject oversized sources');

const dslGolden = {
  '2d_garden': ['f1db69cf', '259f2d00', '02b3be7c'],
  '2.5d_harbor': ['7d3b64a8', '1ca87fa0', '8ab82ea5'],
  '3d_studio': ['4d646990', 'ad4ae8b4', '15a3b48c'],
  '3d_bouncer': ['73f9ac2b', '54940909', '6c9e6e3f'],
  '3d_rig': ['2044641f', '162fe8be', 'b40b9bcc'],
  '3d_orrery': ['80251e0d', '84ea1926', '7bb8a64e'],
  '3d_gallery': ['607c4b8f', '05b12053', '2aafdcb1'],
  '3d_material_matrix': ['49bc3c60', 'ff69b73e', '5709f1c7'],
  '3d_solar': ['fdbd0377', '74aa0433', 'db5ab586'],
  '3d_atmosphere': ['4709e45e', '246bffb7', 'a20620a7'],
  '3d_city': ['bff873ec', '820d2b18', 'd4635b16'],
  '3d_rotunda': ['d2e8d288', 'e41040eb', '21656911'],
};
for (const [scene, expectedHashes] of Object.entries(dslGolden)) {
  const handle = await loadPxs(`../../demo/scenes/${scene}.pxs`);
  for (let frame = 0; frame < expectedHashes.length; frame++) {
    raw.pf_dsl_render(handle, frame * 1000);
    const view = new Uint8ClampedArray(pf.memory.buffer, raw.pf_dsl_pixels(handle), 320 * 180 * 4);
    const actual = hashBytes(view);
    if (actual !== expectedHashes[frame]) {
      throw new Error(`DSL golden ${scene}@${frame * 1000}: ${actual} != ${expectedHashes[frame]}`);
    }
  }
  raw.pf_dsl_destroy(handle);
}
console.log('GOLDEN OK: 12 DSL scenes at 0/1000/2000 ms');

// Indexed profiles: legacy stays RGBA; indexed scenes enforce palette budgets.
{
  const source = await readFile(new URL('../../demo/scenes/indexed_profile.pxs', import.meta.url));
  writeDslSource(source);
  const count = raw.pf_dsl_scene_count(source.length);
  if (count !== 4) throw new Error(`indexed_profile.pxs: expected 4 scenes, got ${count}`);
  const expected = [
    ['09915451', '09915451', '09915451'],
    ['296d8fea', '296d8fea', '296d8fea'],
    ['705a17c0', '705a17c0', '705a17c0'],
    ['10876458', '10876458', '10876458'],
  ];
  for (let sceneIndex = 0; sceneIndex < count; sceneIndex++) {
    const handle = raw.pf_dsl_load_at(source.length, sceneIndex, 0, 0) | 0;
    if (!handle) throw new Error(`indexed_profile.pxs[${sceneIndex}]: ${dslErrorMessage()}`);
    try {
      const width = raw.pf_dsl_size(handle) | 0;
      const height = raw.pf_dsl_height(handle) | 0;
      for (let frame = 0; frame < 3; frame++) {
        raw.pf_dsl_render(handle, frame * 1000);
        const view = new Uint8ClampedArray(pf.memory.buffer, raw.pf_dsl_pixels(handle), width * height * 4);
        const actual = hashBytes(view);
        if (actual !== expected[sceneIndex][frame]) {
          throw new Error(`indexed_profile[${sceneIndex}]@${frame * 1000}: ${actual} != ${expected[sceneIndex][frame]}`);
        }
        const unique = raw.pf_dsl_unique_colors(handle) | 0;
        if (sceneIndex === 1 && unique > 16) throw new Error(`indexed16 color budget exceeded: ${unique}`);
        if (sceneIndex === 2 && unique > 32) throw new Error(`indexed32 color budget exceeded: ${unique}`);
        if (sceneIndex === 1 || sceneIndex === 2) {
          const paletteCount = raw.pf_dsl_palette_count(handle) | 0;
          const palettePointer = raw.pf_dsl_palette(handle) | 0;
          const palette = new Uint32Array(pf.memory.buffer, palettePointer, paletteCount);
          const allowed = new Set();
          for (const color of palette) allowed.add(((color & 255) << 16) | (((color >>> 8) & 255) << 8) | ((color >>> 16) & 255));
          for (let i = 0; i < view.length; i += 4) {
            const key = (view[i] << 16) | (view[i + 1] << 8) | view[i + 2];
            if (!allowed.has(key)) throw new Error(`indexed_profile[${sceneIndex}] off-palette pixel at ${i / 4}`);
          }
        }
      }
    } finally {
      raw.pf_dsl_destroy(handle);
    }
  }
}
console.log('INDEXED DSL OK: legacy/indexed16/indexed32/rgb565, palette membership and budgets');

// Cross-file asset library: one compiled library, two imported scenes.
{
  const librarySource = await readFile(new URL('../../demo/scenes/assets/common.pxs', import.meta.url));
  writeDslSource(librarySource);
  const libraryHandle = raw.pf_dsl_library_load(librarySource.length);
  if (!libraryHandle) throw new Error(`common.pxs: ${dslErrorMessage()}`);
  const sceneSource = await readFile(new URL('../../demo/scenes/3d_library.pxs', import.meta.url));
  const expected = [
    ['22e70950', '35a6b581', '5d9d3129'],
    ['9f30450a', '78c6477f', '61c6178f'],
  ];
  for (let sceneIndex = 0; sceneIndex < expected.length; sceneIndex++) {
    writeDslSource(sceneSource);
    const handle = raw.pf_dsl_load_at_with_library(sceneSource.length, libraryHandle, sceneIndex, 0, 0);
    if (!handle) throw new Error(`3d_library[${sceneIndex}]: ${dslErrorMessage()}`);
    for (let frame = 0; frame < expected[sceneIndex].length; frame++) {
      raw.pf_dsl_render(handle, frame * 1000);
      const view = new Uint8ClampedArray(pf.memory.buffer, raw.pf_dsl_pixels(handle), 160 * 120 * 4);
      const actual = hashBytes(view);
      if (actual !== expected[sceneIndex][frame]) {
        throw new Error(`library golden ${sceneIndex}@${frame * 1000}: ${actual} != ${expected[sceneIndex][frame]}`);
      }
    }
    raw.pf_dsl_destroy(handle);
  }
  if (raw.pf_dsl_library_destroy(libraryHandle) !== 1) throw new Error('library destroy failed');
  console.log('DSL LIBRARY OK: shared assets imported into 2 scenes');
}

// High-level JS DSL SDK: strings in, framebuffer views out, no pointer juggling.
{
  const libraryText = await readFile(new URL('../../demo/scenes/assets/common.pxs', import.meta.url), 'utf8');
  const sceneText = await readFile(new URL('../../demo/scenes/3d_library.pxs', import.meta.url), 'utf8');
  const library = pf.dsl.loadLibrary(libraryText);
  if (!library) throw new Error(`dsl.loadLibrary: ${pf.dsl.error()}`);
  if (pf.dsl.sceneCount(sceneText) !== 2) throw new Error('dsl.sceneCount failed');
  const handle = pf.dsl.load(sceneText, { library, sceneIndex: 1 });
  if (!handle) throw new Error(`dsl.load: ${pf.dsl.error()}`);
  if (pf.dsl.render(handle, 1000) !== 1) throw new Error('dsl.render failed');
  const size = pf.dsl.size(handle);
  if (size.width !== 160 || size.height !== 120) throw new Error('dsl.size failed');
  if (pf.dsl.pixels(handle).length !== 160 * 120 * 4) throw new Error('dsl.pixels failed');
  pf.dsl.destroy(handle);
  pf.dsl.destroyLibrary(library);
  console.log('DSL SDK OK: loadLibrary/load/sceneCount/render/pixels/size/destroy');
}

// Nested libraries flatten at compile time; independent compiler errors aggregate.
{
  const commonText = await readFile(new URL('../../demo/scenes/assets/common.pxs', import.meta.url), 'utf8');
  const leafText = await readFile(new URL('../../demo/scenes/assets/leaf.pxs', import.meta.url), 'utf8');
  const sceneText = await readFile(new URL('../../demo/scenes/3d_nested_library.pxs', import.meta.url), 'utf8');
  const common = pf.dsl.loadLibrary(commonText);
  const leaf = pf.dsl.loadLibrary(leafText, { libraries: [common] });
  if (!common || !leaf) throw new Error(`nested library load: ${pf.dsl.error()}`);
  const handle = pf.dsl.load(sceneText, { libraries: [leaf] });
  if (!handle) throw new Error(`nested scene load: ${pf.dsl.error()}`);
  const expected = ['8069dd24', '69f68b7a', '05a519dc'];
  for (let frame = 0; frame < expected.length; frame++) {
    pf.dsl.render(handle, frame * 1000);
    const actual = hashBytes(pf.dsl.pixels(handle));
    if (actual !== expected[frame]) throw new Error(`nested library golden @${frame * 1000}: ${actual} != ${expected[frame]}`);
  }
  pf.dsl.destroy(handle);
  pf.dsl.destroyLibrary(leaf);
  pf.dsl.destroyLibrary(common);
  const bad = pf.dsl.load('palette p { k #1a1c2c }\npalette p { r #b13e53 }\nmodel orb { sphere size=3 slices=3 colors=(k,k,k,k) }\nmodel orb { sphere size=3 slices=3 colors=(k,k,k,k) }\nscene s 16x12 space=3d { backdrop gradient from=k to=k }\n');
  const diagnostic = pf.dsl.error();
  if (bad || !diagnostic.includes("duplicate palette 'p'") || !diagnostic.includes("duplicate model 'orb'") || !diagnostic.includes('\n')) throw new Error(`multi-error diagnostics failed: ${diagnostic}`);
  console.log('DSL NESTED/MULTI-ERROR OK: common → leaf → scene, aggregated diagnostics');
}

// Loaded handles invalidate on destroy; scene pixels are golden-checked above.
{
  const h = await loadPxs('../../demo/scenes/2d_garden.pxs');
  if (raw.pf_dsl_size(h) !== 320 || raw.pf_dsl_height(h) !== 180) throw new Error('2d_garden: wrong size');
  if (raw.pf_dsl_render(h, 1234) !== 1) throw new Error('2d_garden: render failed');
  if (raw.pf_dsl_destroy(h) !== 1) throw new Error('2d_garden: destroy failed');
  if (raw.pf_dsl_render(h, 1234) !== 0) throw new Error('2d_garden: destroyed handle still renders');
  console.log('DSL LIFECYCLE OK: render/destroy invalidates handle');
}

// multi-scene source: one asset table, two scenes via pf_dsl_load_at
{
  const src = await readFile(new URL('../../demo/scenes/reuse_duo.pxs', import.meta.url));
  writeDslSource(src);
  const count = raw.pf_dsl_scene_count(src.length);
  if (count !== 2) throw new Error(`reuse_duo.pxs scene count ${count}`);
  const golden = [
    ['59e5fa7c', 'd245639f', '502dac68'],
    ['751f7b70', 'e8915f52', 'b78fc8aa'],
  ];
  for (let idx = 0; idx < 2; idx++) {
    const h = raw.pf_dsl_load_at(src.length, idx, 0, 0);
    if (!h) throw new Error(`reuse_duo[${idx}]: ${dslErrorMessage()}`);
    if (raw.pf_dsl_size(h) !== 160 || raw.pf_dsl_height(h) !== 120) throw new Error(`reuse_duo[${idx}]: wrong size`);
    for (let frame = 0; frame < 3; frame++) {
      if (raw.pf_dsl_render(h, frame * 1000) !== 1) throw new Error(`reuse_duo[${idx}]@${frame * 1000}: render failed`);
      const view = new Uint8ClampedArray(pf.memory.buffer, raw.pf_dsl_pixels(h), 160 * 120 * 4);
      const actual = hashBytes(view);
      if (actual !== golden[idx][frame]) {
        throw new Error(`reuse_duo[${idx}] golden @${frame * 1000}: ${actual} != ${golden[idx][frame]}`);
      }
      if (frame === 0) {
        let opaque = 0;
        const colors = new Set();
        for (let i = 0; i < view.length; i += 4) {
          if (view[i + 3] === 255) opaque++;
          colors.add((view[i] << 16) | (view[i + 1] << 8) | view[i + 2]);
        }
        if (opaque !== 160 * 120) throw new Error(`reuse_duo[${idx}]: not fully opaque (${opaque})`);
        if (colors.size < 32) throw new Error(`reuse_duo[${idx}]: too few colours (${colors.size})`);
      }
    }
    if (raw.pf_dsl_render(h, 1000) !== 1) throw new Error(`reuse_duo[${idx}]: repeat render failed`);
    if (raw.pf_dsl_destroy(h) !== 1) throw new Error(`reuse_duo[${idx}]: destroy failed`);
    if (raw.pf_dsl_render(h, 1000) !== 0) throw new Error(`reuse_duo[${idx}]: destroyed handle still renders`);
  }
  if (golden[0][0] === golden[1][0]) throw new Error('reuse_duo scenes unexpectedly identical');
  const bad = raw.pf_dsl_load_at(src.length, 2, 0, 0);
  if (bad !== 0 || !dslErrorMessage().includes('out of range')) throw new Error('scene index diagnostic failed');
  console.log('DSL REUSE OK: 2 scenes x 3 frames golden, shared assets, lifecycle and diagnostics');
}

// invalid .pxs must return 0 and leave a line:col diagnostic in the wasm buffer
{
  const bad = new TextEncoder().encode('scene bad 16x12 space=2d {\n  bogus here\n}\n');
  writeDslSource(bad);
  const h = raw.pf_dsl_load(bad.length, 0, 0);
  if (h !== 0) throw new Error('invalid .pxs unexpectedly loaded');
  const msg = dslErrorMessage();
  if (!msg.startsWith('2:') || !msg.includes('unknown scene statement')) {
    throw new Error(`bad DSL diagnostic: ${msg}`);
  }
  console.log('DSL ERROR OK:', msg);
}
console.log('SMOKE DSL OK: 2d / 2.5d / 3d / physics / rig / orrery / gallery / material matrix / solar / atmosphere / city / rotunda / library import / multi-scene reuse .pxs scenes');
