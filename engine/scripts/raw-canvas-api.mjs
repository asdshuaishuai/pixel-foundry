// Internal raw canvas adapter for the mathematical drawing smoke contract.
import { nativeSurfacePixels, nativeSurfaceSize } from './raw-test-utils.mjs';

const pointPairs = (points, label) => {
  if (points.length % 2 !== 0) throw new RangeError(`${label} requires an even number of coordinates`);
  const count = Math.floor(points.length / 2);
  if (count > 256) throw new RangeError(`${label} supports at most 256 points`);
  return count;
};

export function createRawCanvasApi({ raw, memory }) {
  const api = {};
  const writePoints = (points, label = 'canvas polygon') => {
    const count = pointPairs(points, label);
    const view = new Int32Array(memory.buffer, raw.pf_canvas_points(), 512);
    for (let index = 0; index < count * 2; index++) view[index] = points[index] | 0;
    return count;
  };
  const chain = (draw) => { draw(); return api; };
  api.size = () => nativeSurfaceSize(raw, 'canvas');
  api.pixels = () => nativeSurfacePixels(raw, memory, 'canvas');
  api.clear = (color) => chain(() => raw.pf_canvas_clear(color));
  api.fillRect = (x, y, width, height, color) => chain(() => raw.pf_canvas_fill_rect(x, y, width, height, color));
  api.line = (x0, y0, x1, y1, color, thickness = 1) => chain(() => raw.pf_canvas_line(x0, y0, x1, y1, color, thickness));
  api.strokeRect = (x, y, width, height, color, thickness = 1) => chain(() => raw.pf_canvas_stroke_rect(x, y, width, height, color, thickness));
  api.circle = (cx, cy, radius, color, fill = false) => chain(() => raw.pf_canvas_circle(cx, cy, radius, color, fill ? 1 : 0));
  api.polygon = (points, color, fill = true) => chain(() => raw.pf_canvas_polygon(writePoints(points), color, fill ? 1 : 0));
  api.floodFill = (x, y, color) => chain(() => raw.pf_canvas_flood_fill(x, y, color));
  api.text = (x, y, text, color, scale = 1) => chain(() => {
    const scaled = Math.max(1, Math.floor(scale));
    let penX = x | 0;
    let penY = y | 0;
    for (const character of String(text)) {
      const code = character.codePointAt(0);
      if (code === 10) {
        penX = x | 0;
        penY += 9 * scaled;
      } else {
        penX = raw.pf_canvas_char(penX, penY, code, color, scaled) | 0;
      }
    }
  });
  api.textWidth = (text, scale = 1) => {
    const scaled = Math.max(1, Math.floor(scale));
    let line = 0;
    let max = 0;
    let hasCharacters = false;
    for (const character of String(text)) {
      if (character === '\n') {
        if (hasCharacters) max = Math.max(max, line - scaled);
        line = 0;
        hasCharacters = false;
      } else {
        line += 6 * scaled;
        hasCharacters = true;
      }
    }
    return hasCharacters ? Math.max(max, line - scaled) : max;
  };
  api.lineAA = (x0, y0, x1, y1, color, thickness = 1) => chain(() => raw.pf_canvas_line_aa(x0, y0, x1, y1, color, thickness));
  api.polygonAA = (points, color, fill = true) => chain(() => raw.pf_canvas_polygon_aa(writePoints(points), color, fill ? 1 : 0));
  api.bezierAA = (points, color, thickness = 1, tolerance = 0.5) => chain(() => raw.pf_canvas_bezier_aa(writePoints(points), color, thickness, tolerance));
  api.perlinRect = (x, y, width, height, scale, octaves, seed, colorA, colorB) => chain(() => raw.pf_canvas_perlin_rect(x, y, width, height, scale, octaves, seed, colorA, colorB));
  api.simplexRect = (x, y, width, height, scale, octaves, seed, colorA, colorB) => chain(() => raw.pf_canvas_simplex_rect(x, y, width, height, scale, octaves, seed, colorA, colorB));
  api.polynomialRect = (x, y, width, height, scale, octaves, seed, colorA, colorB) => chain(() => raw.pf_canvas_polynomial_rect(x, y, width, height, scale, octaves, seed, colorA, colorB));
  api.polynomialTerrain = (x, y, width, height, scale, seed, low, mid, high, peak) => chain(() => raw.pf_canvas_polynomial_terrain(x, y, width, height, scale, seed, low, mid, high, peak));
  api.marbleRect = (x, y, width, height, scale, seed, colorA, colorB) => chain(() => raw.pf_canvas_marble_rect(x, y, width, height, scale, seed, colorA, colorB));
  api.woodRect = (x, y, width, height, scale, seed, colorA, colorB) => chain(() => raw.pf_canvas_wood_rect(x, y, width, height, scale, seed, colorA, colorB));
  api.stoneRect = (x, y, width, height, scale, seed, colorA, colorB) => chain(() => raw.pf_canvas_stone_rect(x, y, width, height, scale, seed, colorA, colorB));
  api.warpRect = (x, y, width, height, preset, scale, seed, colorA, colorB) => chain(() => raw.pf_canvas_warp_rect(x, y, width, height, preset, scale, seed, colorA, colorB));
  api.dashedPolyline = (points, closed, dash, gap, phase, color, thickness = 1) => chain(() => raw.pf_canvas_dashed_polyline(writePoints(points, 'canvas dashed polyline'), closed ? 1 : 0, dash, gap, phase, color, thickness));
  api.parabola = (a, b, c, x0, x1, color, thickness = 1) => chain(() => raw.pf_canvas_parabola(a, b, c, x0, x1, color, thickness));
  api.cardioid = (cx, cy, size, color, thickness = 1, rotation = 0) => chain(() => raw.pf_canvas_cardioid(cx, cy, size, rotation, color, thickness));
  api.rose = (cx, cy, radius, petals, color, thickness = 1, rotation = 0) => chain(() => raw.pf_canvas_rose(cx, cy, radius, petals, rotation, color, thickness));
  api.bezier = (points, color, thickness = 1, steps = 128) => chain(() => raw.pf_canvas_bezier(writePoints(points), color, thickness, steps));
  api.bspline = (points, color, thickness = 1, steps = 24) => chain(() => raw.pf_canvas_bspline(writePoints(points), color, thickness, steps));
  api.fourier = (points, terms, color, thickness = 1) => chain(() => raw.pf_canvas_fourier(writePoints(points), terms, color, thickness));
  api.koch = (cx, cy, size, depth, color, thickness = 1) => chain(() => raw.pf_canvas_koch(cx, cy, size, depth, color, thickness));
  api.lsystem = (iterations, angle, step, color, thickness = 1) => chain(() => raw.pf_canvas_lsystem(iterations, angle, step, color, thickness));
  api.noiseRect = (x, y, width, height, scale, octaves, seed, colorA, colorB) => chain(() => raw.pf_canvas_noise_rect(x, y, width, height, scale, octaves, seed, colorA, colorB));
  api.cloudRect = (x, y, width, height, scale, seed, threshold, skyColor, cloudColor) => chain(() => raw.pf_canvas_cloud_rect(x, y, width, height, scale, seed, threshold, skyColor, cloudColor));
  api.terrainRect = (x, y, width, height, scale, seed, low, mid, high, peak) => chain(() => raw.pf_canvas_terrain_rect(x, y, width, height, scale, seed, low, mid, high, peak));
  api.mandelbrot = (x, y, width, height, maxIterations, insideColor, outsideColor) => chain(() => raw.pf_canvas_mandelbrot(x, y, width, height, maxIterations, insideColor, outsideColor));
  return api;
}
