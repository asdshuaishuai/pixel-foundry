// Internal raw adapters for the mathematical SDK smoke checks.
import { rgba } from './raw-test-utils.mjs';

const pointPairs = (points, maxPoints, label) => {
  if (points.length % 2 !== 0) throw new RangeError(`${label} requires an even number of coordinates`);
  const count = Math.floor(points.length / 2);
  if (count > maxPoints) throw new RangeError(`${label} supports at most ${maxPoints} points`);
  return count;
};

export function createRawMathApis({ raw, memory }) {
  const writeCurvePoints = (points) => {
    const count = pointPairs(points, 256, 'curve points');
    const view = new Float64Array(memory.buffer, raw.pf_curve_in_ptr(), 512);
    for (let index = 0; index < count * 2; index++) view[index] = points[index];
    return count;
  };
  const readCurvePoints = () => {
    const count = raw.pf_curve_out_count() | 0;
    return Array.from(new Float64Array(memory.buffer, raw.pf_curve_out_ptr(), count * 2));
  };
  const warp = {
    sample(preset, x, y, seed = 0, strength = 1) {
      raw.pf_warp_sample(preset | 0, x, y, seed | 0, strength);
      const values = new Float64Array(memory.buffer, raw.pf_warp_sample_ptr(), 9);
      return {
        x: values[0], y: values[1],
        jacobian: [[values[2], values[3]], [values[4], values[5]]],
        normal: { x: values[6], y: values[7], z: values[8] },
      };
    },
  };
  const curve = {
    length: (points, closed = false) => raw.pf_curve_length(writeCurvePoints(points), closed ? 1 : 0),
    resample(points, spacing, closed = false) {
      raw.pf_curve_resample(writeCurvePoints(points), closed ? 1 : 0, spacing);
      return readCurvePoints();
    },
    simplify(points, tolerance, closed = false) {
      raw.pf_curve_simplify(writeCurvePoints(points), closed ? 1 : 0, tolerance);
      return readCurvePoints();
    },
    offset(points, distance, closed = false) {
      raw.pf_curve_offset(writeCurvePoints(points), closed ? 1 : 0, distance);
      return readCurvePoints();
    },
    frechet(a, b) {
      const countA = pointPairs(a, 256, 'curve.frechet a');
      const countB = pointPairs(b, 256, 'curve.frechet b');
      if (countA + countB > 256) throw new RangeError('curve.frechet supports at most 256 points across both inputs');
      const view = new Float64Array(memory.buffer, raw.pf_curve_in_ptr(), 512);
      for (let index = 0; index < countA * 2; index++) view[index] = a[index];
      for (let index = 0; index < countB * 2; index++) view[countA * 2 + index] = b[index];
      return raw.pf_curve_frechet(countA, countB);
    },
  };
  const sdf = {
    bake: (points, width, height, padding = 4) => raw.pf_sdf_bake(writeCurvePoints(points), width | 0, height | 0, padding | 0) | 0,
    destroy: (handle) => raw.pf_sdf_destroy(handle | 0),
    width: (handle) => raw.pf_sdf_width(handle | 0) | 0,
    height: (handle) => raw.pf_sdf_height(handle | 0) | 0,
    sample: (handle, x, y) => raw.pf_sdf_sample(handle | 0, x, y),
    draw(surfaceHandle, handle, x, y, scale = 1, color = rgba(255, 255, 255), edge = 1, glow = 0) {
      raw.pf_sdf_draw(surfaceHandle | 0, handle | 0, x | 0, y | 0, scale | 0, color, edge, glow);
      return surfaceHandle | 0;
    },
    atlas(handles, padding = 4, maxWidth = 256) {
      if (handles.length > 16) throw new RangeError('sdf.atlas supports at most 16 handles');
      const view = new Int32Array(memory.buffer, raw.pf_sdf_atlas_handles_ptr(), 16);
      for (let index = 0; index < handles.length; index++) view[index] = handles[index] | 0;
      return raw.pf_sdf_atlas_build(handles.length, padding | 0, maxWidth | 0) | 0;
    },
    destroyAtlas: (handle) => raw.pf_sdf_atlas_destroy(handle | 0),
    atlasEntryCount: (handle) => raw.pf_sdf_atlas_entry_count(handle | 0) | 0,
    sampleAtlas: (handle, entryIndex, x, y) => raw.pf_sdf_atlas_sample(handle | 0, entryIndex | 0, x, y),
  };
  const pbr = {
    shade(base, normal, light, view, material, ambient = 0.3) {
      return raw.pf_pbr_shade(
        base, normal.x, normal.y, normal.z, light.x, light.y, light.z, view.x, view.y, view.z,
        material.metallic ?? 0, material.roughness ?? 0.55, material.coat ?? 0,
        material.coatRoughness ?? 0.12, material.ibl ?? 0, ambient,
      ) >>> 0;
    },
  };
  const fourier = {
    fft(real, imag = null) {
      const count = real.length | 0;
      if (count < 2 || count > 256 || (count & (count - 1)) !== 0) throw new Error('fourier.fft requires a power-of-two length from 2..256');
      if (imag !== null && imag.length !== count) throw new Error('fourier.fft real/imag length mismatch');
      const input = new Float64Array(memory.buffer, raw.pf_fourier_input_ptr(), count * 2);
      for (let index = 0; index < count; index++) {
        input[index * 2] = real[index];
        input[index * 2 + 1] = imag === null ? 0 : imag[index];
      }
      const transformed = raw.pf_fourier_fft(count) | 0;
      if (!transformed) throw new Error('fourier.fft failed');
      const output = new Float64Array(memory.buffer, raw.pf_fourier_output_ptr(), transformed * 2);
      const outReal = new Array(transformed);
      const outImag = new Array(transformed);
      for (let index = 0; index < transformed; index++) {
        outReal[index] = output[index * 2];
        outImag[index] = output[index * 2 + 1];
      }
      return { real: outReal, imag: outImag };
    },
    contour(points, terms = 8, samples = 128) {
      const count = (points.length / 2) | 0;
      if (count < 3 || count > 1024 || points.length !== count * 2) throw new Error('fourier.contour requires interleaved x/y points');
      new Float64Array(memory.buffer, raw.pf_fourier_input_ptr(), count * 2).set(points);
      const outputCount = raw.pf_fourier_contour(count, terms | 0, samples | 0) | 0;
      if (!outputCount) throw new Error('fourier.contour failed');
      return Array.from(new Float64Array(memory.buffer, raw.pf_fourier_output_ptr(), outputCount * 2));
    },
    morph(a, b, t, terms = 8, samples = 128) {
      const countA = (a.length / 2) | 0;
      const countB = (b.length / 2) | 0;
      if (countA < 3 || countB < 3 || countA + countB > 1024 || a.length !== countA * 2 || b.length !== countB * 2) {
        throw new Error('fourier.morph requires interleaved x/y points');
      }
      const input = new Float64Array(memory.buffer, raw.pf_fourier_input_ptr(), (countA + countB) * 2);
      input.set(a);
      input.set(b, countA * 2);
      const outputCount = raw.pf_fourier_morph(countA, countB, t, terms | 0, samples | 0) | 0;
      if (!outputCount) throw new Error('fourier.morph failed');
      return Array.from(new Float64Array(memory.buffer, raw.pf_fourier_output_ptr(), outputCount * 2));
    },
  };
  const grammar = {
    presetCount: () => raw.pf_grammar_preset_count() | 0,
    generate: (preset, derivationStep, angle = 22.5, stepLength = 1, seed = 0) => raw.pf_grammar_generate(preset | 0, derivationStep | 0, angle, stepLength, seed | 0) | 0,
    segmentCount: (handle) => raw.pf_grammar_segment_count(handle | 0) | 0,
    segments(handle) {
      const count = raw.pf_grammar_segment_count(handle | 0) | 0;
      return count ? Array.from(new Float64Array(memory.buffer, raw.pf_grammar_segment_ptr(handle | 0), count * 8)) : [];
    },
    leafCount: (handle) => raw.pf_grammar_leaf_count(handle | 0) | 0,
    leaves(handle) {
      const count = raw.pf_grammar_leaf_count(handle | 0) | 0;
      return count ? Array.from(new Float64Array(memory.buffer, raw.pf_grammar_leaf_ptr(handle | 0), count * 6)) : [];
    },
    destroy: (handle) => raw.pf_grammar_destroy(handle | 0),
  };
  const grid = {
    create: (width, height) => raw.pf_grid_new(width | 0, height | 0) | 0,
    destroy: (handle) => raw.pf_grid_destroy(handle | 0),
    set: (handle, x, y, value) => raw.pf_grid_set(handle | 0, x | 0, y | 0, value),
    get: (handle, x, y) => raw.pf_grid_get(handle | 0, x | 0, y | 0),
    valid: (handle, x, y) => (raw.pf_grid_valid(handle | 0, x | 0, y | 0) | 0) !== 0,
    smooth: (handle, iterations = 4, strength = 0.5) => raw.pf_grid_smooth(handle | 0, iterations | 0, strength),
    cleanup: (handle) => raw.pf_grid_cleanup(handle | 0) | 0,
    laplacian: (handle, x, y) => raw.pf_grid_laplacian(handle | 0, x | 0, y | 0),
    curvature: (handle, x, y) => raw.pf_grid_curvature(handle | 0, x | 0, y | 0),
    data(handle) {
      const width = raw.pf_grid_width(handle | 0) | 0;
      const height = raw.pf_grid_height(handle | 0) | 0;
      return width && height ? Array.from(new Float64Array(memory.buffer, raw.pf_grid_data_ptr(handle | 0), width * height)) : [];
    },
  };
  const geometry = {
    read(count) {
      return count ? Array.from(new Float64Array(memory.buffer, raw.pf_geometry_output_ptr(), count)) : null;
    },
    planeFromPoints(a, b, c) {
      return this.read(raw.pf_geometry_plane_from_points(
        a[0], a[1], a[2], a[3] ?? 1, b[0], b[1], b[2], b[3] ?? 1, c[0], c[1], c[2], c[3] ?? 1,
      ) | 0);
    },
    joinPoints(a, b) {
      return this.read(raw.pf_geometry_join_points(a[0], a[1], a[2], a[3] ?? 1, b[0], b[1], b[2], b[3] ?? 1) | 0);
    },
    meetPlanes(a, b) {
      return this.read(raw.pf_geometry_meet_planes(a[0], a[1], a[2], a[3], b[0], b[1], b[2], b[3]) | 0);
    },
    pointPlaneDistance: (point, plane) => raw.pf_geometry_point_plane_distance(point[0], point[1], point[2], point[3] ?? 1, plane[0], plane[1], plane[2], plane[3]),
    frustumContains(eye, target, up, fov, aspect, near, far, point) {
      return (raw.pf_geometry_frustum_contains(
        eye[0], eye[1], eye[2], target[0], target[1], target[2], up[0], up[1], up[2],
        fov, aspect, near, far, point[0], point[1], point[2], point[3] ?? 1,
      ) | 0) !== 0;
    },
  };
  return { warp, curve, sdf, pbr, fourier, grammar, grid, geometry };
}
