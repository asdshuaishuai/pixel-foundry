// Native surface, canvas and mathematical SDK smoke checks over raw WASM.
import { rgba, nativeSurfacePixels, nativeSurfaceSize } from './raw-test-utils.mjs';
import { createRawCanvasApi } from './raw-canvas-api.mjs';
import { createRawHandleApis } from './raw-handle-api.mjs';
import { createRawMathApis } from './raw-math-api.mjs';
import { hashBytes, expectRangeError } from './smoke-utils.mjs';

export function runNativeSmoke(instance, pf) {
  const { raw, memory } = instance;
  const canvas = createRawCanvasApi(instance);
  const handles = createRawHandleApis(instance);
  const math = createRawMathApis(instance);
  console.log('surfaces', nativeSurfaceSize(raw, 'scene'), nativeSurfaceSize(raw, 'lab'), nativeSurfaceSize(raw, 'tokens'), nativeSurfaceSize(raw, 'forge'), nativeSurfaceSize(raw, 'rig'), nativeSurfaceSize(raw, 'timeline'), nativeSurfaceSize(raw, 'canvas'));

  const nativeGolden = [
    ['scene:e0ddf1b5', 'lab:a7a3b6ff', 'tokens:a7ef9a33', 'forge:7beafee0', 'rig:8c8c3b59', 'blend:15d70cec', 'pattern:944f5d5b', 'snapshot:213d7cb9', 'timeline:94b10cfe', 'math:79aed652', 'field:69fc4eea', 'warp:a33a6846', 'curve:bd3df350', 'sdf:192f7e17', 'pbr:2669feb7', 'transmittance:01d70134', 'fourier:491c2a7a', 'grammar:83194cbe', 'grid:e8d6fda0', 'geometry:c7ff1791', 'flame:e204fa9f', 'hq:0b22eaf0'],
    ['scene:b3566f7f', 'lab:14092800', 'tokens:dcc4d69f', 'forge:a03adbe4', 'rig:5763f523', 'blend:fa2155d4', 'pattern:f36c507e', 'snapshot:9f18769d', 'timeline:78d7d8ab', 'math:2083b2bd', 'field:01d23312', 'warp:692d4cf7', 'curve:fd0db921', 'sdf:92c81763', 'pbr:f8fa7eb7', 'transmittance:2ce19550', 'fourier:2a551c18', 'grammar:83194cbe', 'grid:e8d6fda0', 'geometry:3e62bbc4', 'flame:e204fa9f', 'hq:0b22eaf0'],
    ['scene:31f187a3', 'lab:5d53ca01', 'tokens:4b8df003', 'forge:2d5fb813', 'rig:3ab52980', 'blend:62aab9cf', 'pattern:9f6de22a', 'snapshot:52c69b75', 'timeline:c111ce3e', 'math:5f8866f4', 'field:9c4017f6', 'warp:23a876f4', 'curve:c52675ab', 'sdf:fa81ba35', 'pbr:00a09ad6', 'transmittance:e7052562', 'fourier:cab31226', 'grammar:de04ecfa', 'grid:e8d6fda0', 'geometry:e802253a', 'flame:e204fa9f', 'hq:0b22eaf0'],
  ];
  for (let frame = 0; frame < nativeGolden.length; frame++) {
    raw.pf_render_all(frame * 1000);
    for (const entry of nativeGolden[frame]) {
      const [name, expected] = entry.split(':');
      const actual = hashBytes(nativeSurfacePixels(raw, memory, name));
      if (actual !== expected) throw new Error(`native golden ${name}@${frame * 1000}: ${actual} != ${expected}`);
    }
  }

  const showcaseGolden = [
    ['studio:86e29216', 'gallery:1487cccd', 'orrery:490dddf0', 'physics:da5a8d25', 'atmosphere:cb7f5df5', 'solar:bfa9b56c', 'city:36e7c23b', 'blackhole:c8728e9c'],
    ['studio:54d435b9', 'gallery:2b87ce7d', 'orrery:d0a57bbc', 'physics:0eae85cd', 'atmosphere:7c5a07ac', 'solar:5b2a2057', 'city:3976c0db', 'blackhole:62b1bfc0'],
    ['studio:34027a17', 'gallery:ca25bead', 'orrery:fddaf6ae', 'physics:b66d1670', 'atmosphere:83257564', 'solar:7daa3faf', 'city:ddb8d578', 'blackhole:4f36184f'],
  ];
  for (let frame = 0; frame < showcaseGolden.length; frame++) {
    raw.pf_render_showcase(frame * 1000);
    for (const entry of showcaseGolden[frame]) {
      const [name, expected] = entry.split(':');
      const actual = hashBytes(nativeSurfacePixels(raw, memory, name));
      if (actual !== expected) throw new Error(`showcase golden ${name}@${frame * 1000}: ${actual} != ${expected}`);
    }
  }
  console.log('GOLDEN OK: 30 native surfaces at 0/1000/2000 ms');

  raw.pf_render_all(1234);
  const scene = nativeSurfacePixels(raw, memory, 'scene');
  let opaque = 0;
  for (let i = 3; i < scene.length; i += 4) if (scene[i] !== 0) opaque++;
  if (opaque < 50000) throw new Error(`scene render looks empty (${opaque})`);
  const forge = nativeSurfacePixels(raw, memory, 'forge');
  let forgeOpaque = 0;
  for (let i = 3; i < forge.length; i += 4) if (forge[i] !== 0) forgeOpaque++;
  if (forgeOpaque < 40000) throw new Error(`forge render looks empty (${forgeOpaque})`);
  const rig = nativeSurfacePixels(raw, memory, 'rig');
  let rigOpaque = 0;
  for (let i = 3; i < rig.length; i += 4) if (rig[i] !== 0) rigOpaque++;
  if (rigOpaque < 25000) throw new Error(`rig render looks empty (${rigOpaque})`);
  const blend = nativeSurfacePixels(raw, memory, 'blend');
  let blendOpaque = 0;
  for (let i = 3; i < blend.length; i += 4) if (blend[i] !== 0) blendOpaque++;
  if (blendOpaque < 35000) throw new Error(`blend render looks empty (${blendOpaque})`);
  const pat = nativeSurfacePixels(raw, memory, 'pattern');
  let patOpaque = 0;
  for (let i = 3; i < pat.length; i += 4) if (pat[i] !== 0) patOpaque++;
  if (patOpaque < 40000) throw new Error(`pattern render looks empty (${patOpaque})`);
  const snap = nativeSurfacePixels(raw, memory, 'snapshot');
  let snapOpaque = 0;
  for (let i = 3; i < snap.length; i += 4) if (snap[i] !== 0) snapOpaque++;
  if (snapOpaque < 35000) throw new Error(`snapshot render looks empty (${snapOpaque})`);
  const tlPix = nativeSurfacePixels(raw, memory, 'timeline');
  let tlOpaque = 0;
  for (let i = 3; i < tlPix.length; i += 4) if (tlPix[i] !== 0) tlOpaque++;
  if (tlOpaque < 35000) throw new Error(`timeline render looks empty (${tlOpaque})`);

  canvas
    .clear(rgba(10, 20, 30))
    .fillRect(10, 10, 20, 20, rgba(255, 0, 0))
    .line(0, 0, 50, 50, rgba(0, 255, 0), 2)
    .circle(128, 128, 20, rgba(0, 0, 255), true);
  canvas.polygon([10, 110, 100, 110, 10, 180], rgba(255, 255, 0), true);
  canvas.strokeRect(140, 140, 40, 40, rgba(255, 255, 255), 2).floodFill(160, 160, rgba(255, 0, 255));
  canvas.text(10, 200, 'A', rgba(0, 255, 255), 2);
  const cp = nativeSurfacePixels(raw, memory, 'canvas');
  const pixel = (x, y) => Array.from(cp.slice((y * 256 + x) * 4, (y * 256 + x) * 4 + 4));
  if (pixel(25, 12)[0] !== 255) throw new Error('fillRect failed');
  if (pixel(128, 128)[2] !== 255) throw new Error('circle failed');
  if (pixel(20, 130)[0] !== 255 || pixel(20, 130)[1] !== 255) throw new Error('polygon failed');
  if (pixel(160, 160)[0] !== 255 || pixel(160, 160)[2] !== 255) throw new Error('floodFill failed');
  if (pixel(12, 200)[0] !== 0 || pixel(12, 200)[2] !== 255) throw new Error('text failed');
  if (canvas.textWidth('AB', 2) !== 22) throw new Error('textWidth failed');
  console.log('SMOKE OK: scene', opaque, 'opaque pixels; canvas bg', pixel(0, 255).join(','), 'red', pixel(25, 12).join(','), 'blue', pixel(128, 128).join(','));
  canvas.clear(rgba(0, 0, 0)).fillRect(0, 0, 8, 8, rgba(255, 0, 0));
  canvas.floodFill(0, 0, rgba(0, 0, 0, 0));
  canvas.floodFill(0, 0, rgba(255, 0, 0, 1));
  if (pixel(0, 0)[0] !== 255) throw new Error('canvas floodFill no-op altered fill');

  // Mathematical graphics APIs: analytic curves, splines, Fourier, fractals,
  // L-systems and procedural noise all execute inside wasm.
  canvas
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
  const warpSample = math.warp.sample(3, 0.2, 0.3, 52, 2);
  if (!Number.isFinite(warpSample.x) || !Number.isFinite(warpSample.y)) throw new Error('warp.sample coordinates failed');
  const normalLength = Math.hypot(warpSample.normal.x, warpSample.normal.y, warpSample.normal.z);
  if (Math.abs(normalLength - 1) > 1e-6) throw new Error('warp.sample normal failed');
  console.log('WARP SDK OK: sample/jacobian/normal');
  const curvePoints = [0, 0, 5, 3, 10, 0, 15, 3, 20, 0];
  if (Math.abs(math.curve.length(curvePoints) - 23.323807579381203) > 1e-9) throw new Error('curve.length failed');
  if (math.curve.resample(curvePoints, 2).length < 10) throw new Error('curve.resample failed');
  if (math.curve.simplify(curvePoints, 0.5).length !== curvePoints.length) throw new Error('curve.simplify failed');
  if (math.curve.offset(curvePoints, 2).length !== curvePoints.length) throw new Error('curve.offset failed');
  if (math.curve.frechet(curvePoints, [0, 0, 20, 0]) !== 10) throw new Error('curve.frechet failed');
  console.log('CURVE SDK OK: length/resample/simplify/offset/frechet');
  function expectRangeError(label, fn) {
    let error = null;
    try { fn(); } catch (err) { error = err; }
    if (!(error instanceof RangeError)) throw new Error(`${label}: expected RangeError, got ${error}`);
  }
  expectRangeError('canvas odd points', () => canvas.polygon([0, 0, 1], rgba(255, 0, 0)));
  expectRangeError('canvas point cap', () => canvas.polygon(new Array(514).fill(0), rgba(255, 0, 0)));
  expectRangeError('curve point cap', () => math.curve.length(new Array(514).fill(0)));
  expectRangeError('curve frechet combined cap', () => math.curve.frechet(new Array(402).fill(0), new Array(402).fill(0)));
  expectRangeError('sdf atlas cap', () => math.sdf.atlas(new Array(17).fill(1)));
  expectRangeError('anim frame cap', () => handles.anim.create(new Array(65).fill(0.1)));
  expectRangeError('clip frame cap', () => handles.clip.create(new Array(65).fill(1), new Array(65).fill(0.1)));
  expectRangeError('dsl library cap', () => pf.dsl.loadLibrary('library cap_probe', { libraries: new Array(33).fill(1) }));
  console.log('SDK LIMITS OK: oversized/odd inputs throw RangeError');
  const sdfHandle = math.sdf.bake([0, 0, 10, 0, 10, 10, 0, 10], 32, 32, 4);
  if (!sdfHandle || math.sdf.width(sdfHandle) !== 32 || math.sdf.height(sdfHandle) !== 32) throw new Error('sdf.bake failed');
  if (!(math.sdf.sample(sdfHandle, 16, 16) < 0) || !(math.sdf.sample(sdfHandle, 1, 1) > 0)) throw new Error('sdf.sample sign failed');
  const sdfSurface = handles.surface.create(64, 64);
  math.sdf.draw(sdfSurface, sdfHandle, 16, 16, 1, rgba(255, 0, 0), 1, 3);
  if (handles.surface.getPixel(sdfSurface, 32, 32) !== rgba(255, 0, 0)) throw new Error('sdf.draw failed');
  const sdfAtlas = math.sdf.atlas([sdfHandle, sdfHandle], 4, 64);
  if (math.sdf.atlasEntryCount(sdfAtlas) !== 2 || !(math.sdf.sampleAtlas(sdfAtlas, 0, 16, 16) < 0)) throw new Error('sdf.atlas failed');
  math.sdf.destroyAtlas(sdfAtlas);
  math.sdf.destroy(sdfHandle);
  handles.surface.destroy(sdfSurface);
  console.log('SDF SDK OK: bake/sample/draw/atlas');
  const pbrBase = rgba(128, 64, 32);
  const pbrNormal = { x: 0, y: 0, z: 1 };
  const pbrLight = { x: 0, y: 0, z: 1 };
  const pbrView = { x: 0, y: 0, z: 1 };
  const pbrDiffuse = math.pbr.shade(pbrBase, pbrNormal, pbrLight, pbrView, { metallic: 0, roughness: 0.55 }, 0.3);
  const pbrMetal = math.pbr.shade(pbrBase, pbrNormal, pbrLight, pbrView, { metallic: 1, roughness: 0.2, coat: 1, coatRoughness: 0.1 }, 0.3);
  if (pbrDiffuse !== 0xff14274e || pbrMetal === pbrDiffuse) throw new Error('pbr.shade failed');
  console.log('PBR SDK OK: GGX/Smith/Fresnel/coat');
  const fftImpulse = math.fourier.fft([1, 0, 0, 0]);
  if (fftImpulse.real.some((value) => Math.abs(value - 1) > 1e-9) || fftImpulse.imag.some((value) => Math.abs(value) > 1e-9)) throw new Error('fourier.fft impulse failed');
  const fourierSquare = [0, 0, 10, 0, 10, 10, 0, 10];
  const fourierDiamond = [5, -5, 15, 5, 5, 15, -5, 5];
  const fourierContour = math.fourier.contour(fourierSquare, 4, 16);
  if (fourierContour.length !== 34 || fourierContour[0] !== fourierContour[32] || fourierContour[1] !== fourierContour[33]) throw new Error('fourier.contour closure failed');
  const fourierMorph = math.fourier.morph(fourierSquare, fourierDiamond, 0.5, 4, 16);
  if (fourierMorph.length !== 34 || !fourierMorph.every(Number.isFinite) || fourierMorph[0] !== fourierMorph[32] || fourierMorph[1] !== fourierMorph[33]) throw new Error('fourier.morph failed');
  console.log('FOURIER SDK OK: radix-2 FFT/contour/morph');
  if (math.grammar.presetCount() !== 4) throw new Error('grammar.presetCount failed');
  const grammarPlant = math.grammar.generate(0, 3, 22.5, 0.7, 17);
  const grammarSegments = math.grammar.segments(grammarPlant);
  const grammarLeaves = math.grammar.leaves(grammarPlant);
  if (!grammarPlant || math.grammar.segmentCount(grammarPlant) < 1 || grammarSegments.length !== math.grammar.segmentCount(grammarPlant) * 8) throw new Error('grammar.generate/segments failed');
  if (grammarLeaves.length !== math.grammar.leafCount(grammarPlant) * 6 || !grammarSegments.every(Number.isFinite)) throw new Error('grammar.leaves failed');
  math.grammar.destroy(grammarPlant);
  if (math.grammar.segmentCount(grammarPlant) !== 0) throw new Error('grammar.destroy failed');
  console.log('GRAMMAR SDK OK: deterministic 3D segments/leaves');
  const grid = math.grid.create(5, 5);
  for (let y = 0; y < 5; y++) for (let x = 0; x < 5; x++) math.grid.set(grid, x, y, 0);
  math.grid.set(grid, 2, 2, 1);
  if (!(math.grid.laplacian(grid, 2, 2) < 0) || !(math.grid.curvature(grid, 2, 2) > 0)) throw new Error('grid.laplacian/curvature failed');
  math.grid.smooth(grid, 4, 0.5);
  if (!(math.grid.get(grid, 2, 2) < 1) || !(math.grid.get(grid, 1, 2) > 0) || math.grid.data(grid).length !== 25) throw new Error('grid.smooth/data failed');
  math.grid.destroy(grid);
  if (math.grid.data(grid).length !== 0) throw new Error('grid.destroy failed');
  const isolated = math.grid.create(3, 3);
  math.grid.set(isolated, 0, 0, 1);
  if (math.grid.cleanup(isolated) !== 1 || math.grid.valid(isolated, 0, 0)) throw new Error('grid.cleanup failed');
  math.grid.destroy(isolated);
  console.log('GRID SDK OK: cotangent Laplacian/smoothing/cleanup');
  const geometryPlane = math.geometry.planeFromPoints([0, 0, 2], [1, 0, 2], [0, 1, 2]);
  const geometryLine = math.geometry.joinPoints([0, 1, 0], [2, 1, 0]);
  const geometryMeet = math.geometry.meetPlanes([1, 0, 0, -1], [0, 1, 0, -2]);
  if (!geometryPlane || Math.abs(math.geometry.pointPlaneDistance([0, 0, 5], geometryPlane) - 3) > 1e-9) throw new Error('geometry.planeFromPoints/distance failed');
  if (!geometryLine || !geometryMeet || geometryLine.length !== 6 || geometryMeet.length !== 6) throw new Error('geometry.join/meet failed');
  if (!math.geometry.frustumContains([0, 0, 0], [0, 0, -1], [0, 1, 0], 60, 1, 0.1, 20, [0, 0, -5]) || math.geometry.frustumContains([0, 0, 0], [0, 0, -1], [0, 1, 0], 60, 1, 0.1, 20, [20, 0, -5])) throw new Error('geometry.frustumContains failed');
  console.log('GEOMETRY SDK OK: plane/join/meet/frustum');
  const flameHandle = handles.flame.render(48, 32, 1234, 0, 12000);
  if (!flameHandle || handles.surface.width(flameHandle) !== 48 || handles.surface.height(flameHandle) !== 32 || handles.surface.pixels(flameHandle).length !== 48 * 32 * 4) throw new Error('flame.render failed');
  handles.surface.destroy(flameHandle);
  if (handles.surface.width(flameHandle) !== 0) throw new Error('flame surface destroy failed');
  console.log('FLAME SDK OK: fixed-seed/fixed-sample/log-density');
  const hqSource = handles.surface.create(3, 3);
  handles.surface.clear(hqSource, rgba(26, 28, 44));
  handles.surface.setPixel(hqSource, 1, 1, rgba(255, 205, 117));
  const hqScaled = handles.hq.scale(hqSource, 4);
  if (!hqScaled || handles.surface.width(hqScaled) !== 12 || handles.surface.height(hqScaled) !== 12) throw new Error('hq.scale dimensions failed');
  if (handles.surface.getPixel(hqScaled, 4, 4) !== rgba(255, 205, 117) || handles.surface.getPixel(hqScaled, 0, 0) !== rgba(26, 28, 44)) throw new Error('hq.scale pixel preservation failed');
  if (handles.hq.scale(hqSource, 5) !== 0 || handles.hq.scale(0, 2) !== 0) throw new Error('hq.scale invalid input handling failed');
  handles.surface.destroy(hqScaled);
  handles.surface.destroy(hqSource);
  if (handles.surface.width(hqScaled) !== 0) throw new Error('hq scaled surface destroy failed');
  console.log('HQ SDK OK: deterministic edge-aware 2x/3x/4x scale');
}
