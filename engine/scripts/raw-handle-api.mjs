// Internal handle-based raw ABI adapters used by smoke.mjs and bench.mjs.
// Only operations exercised by those scripts are included.
import { rgba, surfacePixels, surfaceSize } from './raw-test-utils.mjs';

const pointPairs = (points, maxPoints, label) => {
  if (points.length % 2 !== 0) throw new RangeError(`${label} requires an even number of coordinates`);
  const count = Math.floor(points.length / 2);
  if (count > maxPoints) throw new RangeError(`${label} supports at most ${maxPoints} points`);
  return count;
};

export function createRawHandleApis({ raw, memory }) {
  const writePoints = (pointer, points, maxPoints, label, ArrayType) => {
    const count = pointPairs(points, maxPoints, label);
    const view = new ArrayType(memory.buffer, pointer, maxPoints * 2);
    for (let index = 0; index < count * 2; index++) view[index] = points[index];
    return count;
  };

  const surface = {
    create: (width, height) => raw.pf_surface_new(width | 0, height | 0) | 0,
    destroy: (handle) => raw.pf_surface_destroy(handle | 0),
    width: (handle) => raw.pf_surface_width(handle | 0) | 0,
    height: (handle) => raw.pf_surface_height(handle | 0) | 0,
    size: (handle) => surfaceSize(raw, memory, handle),
    pixels: (handle) => surfacePixels(raw, memory, handle),
    clear: (handle, color) => { raw.pf_surface_clear(handle | 0, color); return handle | 0; },
    getPixel: (handle, x, y) => raw.pf_surface_get_pixel(handle | 0, x | 0, y | 0) >>> 0,
    setPixel: (handle, x, y, color) => { raw.pf_surface_set_pixel(handle | 0, x | 0, y | 0, color); return handle | 0; },
    setPixelMode: (handle, x, y, color, mode) => { raw.pf_surface_set_pixel_mode(handle | 0, x | 0, y | 0, color, mode | 0); return handle | 0; },
    fillRect: (handle, x, y, width, height, color) => { raw.pf_surface_fill_rect(handle | 0, x | 0, y | 0, width | 0, height | 0, color); return handle | 0; },
    floodFill: (handle, x, y, color) => { raw.pf_surface_flood_fill(handle | 0, x | 0, y | 0, color); return handle | 0; },
    polygon(handle, points, color, fill = true) {
      const count = writePoints(raw.pf_surface_points(), points, 256, 'surface.polygon', Int32Array);
      raw.pf_surface_polygon(handle | 0, count, color, fill ? 1 : 0);
      return handle | 0;
    },
  };

  const spriteSize = (handle) => {
    const width = raw.pf_sprite_width(handle | 0) | 0;
    const height = raw.pf_sprite_height(handle | 0) | 0;
    if (width <= 0 || height <= 0) throw new Error(`invalid sprite handle ${handle}`);
    return { width, height };
  };
  const sprite = {
    create: (width, height) => raw.pf_sprite_new(width | 0, height | 0) | 0,
    destroy: (handle) => raw.pf_sprite_destroy(handle | 0),
    width: (handle) => raw.pf_sprite_width(handle | 0) | 0,
    height: (handle) => raw.pf_sprite_height(handle | 0) | 0,
    size: spriteSize,
    pixels(handle) {
      const { width, height } = spriteSize(handle);
      return new Int32Array(memory.buffer, raw.pf_sprite_pixels(handle | 0), width * height);
    },
    setPixel: (handle, x, y, color) => { raw.pf_sprite_set_pixel(handle | 0, x | 0, y | 0, color); return handle | 0; },
    getPixel: (handle, x, y) => raw.pf_sprite_get_pixel(handle | 0, x | 0, y | 0) >>> 0,
    draw: (surfaceHandle, spriteHandle, x, y, options = {}) => {
      raw.pf_sprite_draw(surfaceHandle | 0, spriteHandle | 0, x | 0, y | 0, (options.scale ?? 1) | 0, options.flipX ? 1 : 0, options.flipY ? 1 : 0);
      return surfaceHandle | 0;
    },
    sheetFrame: (sheetHandle, frameWidth, frameHeight, index = 0) => raw.pf_sprite_sheet_frame(sheetHandle | 0, index | 0, frameWidth | 0, frameHeight | 0) | 0,
  };

  const anim = {
    create(durations, loopMode = 0) {
      if (durations.length > 64) throw new RangeError('anim.create supports at most 64 frames');
      const count = durations.length | 0;
      if (count <= 0) return 0;
      const view = new Float64Array(memory.buffer, raw.pf_anim_durations(), 64);
      for (let index = 0; index < count; index++) view[index] = durations[index];
      return raw.pf_anim_new(count, loopMode | 0) | 0;
    },
    createEqual: (frameCount, fps = 8, loopMode = 0) => raw.pf_anim_new_equal(frameCount | 0, fps, loopMode | 0) | 0,
    destroy: (handle) => raw.pf_anim_destroy(handle | 0),
    frameCount: (handle) => raw.pf_anim_frame_count(handle | 0) | 0,
    totalDuration: (handle) => raw.pf_anim_total_duration(handle | 0),
    index: (handle) => raw.pf_anim_index(handle | 0) | 0,
    frameTime: (handle) => raw.pf_anim_frame_time(handle | 0),
    playing: (handle) => (raw.pf_anim_playing(handle | 0) | 0) !== 0,
    done: (handle) => (raw.pf_anim_done(handle | 0) | 0) !== 0,
    loopMode: (handle) => raw.pf_anim_loop_mode(handle | 0) | 0,
    advance: (handle, dt) => raw.pf_anim_advance(handle | 0, dt),
    pause: (handle) => raw.pf_anim_pause(handle | 0),
    indexAt: (handle, time) => raw.pf_anim_index_at(handle | 0, time) | 0,
    state(handle) {
      return {
        frameCount: anim.frameCount(handle), index: anim.index(handle), frameTime: anim.frameTime(handle),
        totalDuration: anim.totalDuration(handle), playing: anim.playing(handle), done: anim.done(handle),
        loopMode: anim.loopMode(handle),
      };
    },
  };

  const stackSize = (handle) => {
    const width = raw.pf_stack_width(handle | 0) | 0;
    const height = raw.pf_stack_height(handle | 0) | 0;
    const count = raw.pf_stack_count(handle | 0) | 0;
    if (width <= 0 || height <= 0 || count <= 0) throw new Error(`invalid stack handle ${handle}`);
    return { width, height, count };
  };
  const stackDrawArgs = (options = {}) => [
    options.x ?? 0, options.y ?? 0, options.yaw ?? 0, options.squash ?? 0.75,
    options.spacing ?? 1, options.scale ?? 1, options.swayX ?? 0, options.swayPhase ?? 0,
  ];
  const stack = {
    create: (width, height, count) => raw.pf_stack_new(width | 0, height | 0, count | 0) | 0,
    destroy: (handle) => raw.pf_stack_destroy(handle | 0),
    width: (handle) => raw.pf_stack_width(handle | 0) | 0,
    height: (handle) => raw.pf_stack_height(handle | 0) | 0,
    count: (handle) => raw.pf_stack_count(handle | 0) | 0,
    size: stackSize,
    pixels(handle) {
      const { width, height, count } = stackSize(handle);
      return new Int32Array(memory.buffer, raw.pf_stack_pixels(handle | 0), width * height * count);
    },
    set: (handle, z, x, y, color) => { raw.pf_stack_set(handle | 0, z | 0, x | 0, y | 0, color); return handle | 0; },
    get: (handle, z, x, y) => raw.pf_stack_get(handle | 0, z | 0, x | 0, y | 0) >>> 0,
    buildNormals: (handle) => raw.pf_stack_build_normals(handle | 0),
    setEmissive: (handle, z, x, y, strength) => raw.pf_stack_set_emissive(handle | 0, z | 0, x | 0, y | 0, strength | 0),
    getEmissive: (handle, z, x, y) => raw.pf_stack_get_emissive(handle | 0, z | 0, x | 0, y | 0) | 0,
    getNormal: (handle, z, x, y) => raw.pf_stack_get_normal(handle | 0, z | 0, x | 0, y | 0) >>> 0,
    drawLit(surfaceHandle, stackHandle, options = {}) {
      const args = stackDrawArgs(options);
      raw.pf_stack_draw_lit(
        surfaceHandle | 0, stackHandle | 0, ...args, options.lightX ?? 0.65, options.lightY ?? 0.22,
        options.lightZ ?? 0.73, options.ambient ?? 0.6,
      );
      return stackHandle | 0;
    },
    drawOutlined(surfaceHandle, scratchHandle, stackHandle, options = {}) {
      const args = stackDrawArgs(options);
      raw.pf_stack_draw_outlined(surfaceHandle | 0, scratchHandle | 0, stackHandle | 0, ...args, options.outlineColor ?? rgba(26, 28, 44));
      return stackHandle | 0;
    },
    drawPbrOutlined(surfaceHandle, scratchHandle, stackHandle, options = {}) {
      const args = stackDrawArgs(options);
      raw.pf_stack_draw_pbr_outlined(
        surfaceHandle | 0, scratchHandle | 0, stackHandle | 0, ...args,
        options.pitch ?? 0, options.roll ?? 0, options.lightX ?? 0.65, options.lightY ?? 0.22,
        options.lightZ ?? 0.73, options.ambient ?? 0.6, options.metallic ?? 0, options.roughness ?? 0.55,
        options.coat ?? 0, options.coatRoughness ?? 0.12, options.ibl ?? 0, options.outlineColor ?? rgba(26, 28, 44),
      );
      return stackHandle | 0;
    },
    drawTransmittance(surfaceHandle, stackHandle, options = {}) {
      const args = stackDrawArgs(options);
      raw.pf_stack_draw_transmittance(
        surfaceHandle | 0, stackHandle | 0, ...args,
        options.pitch ?? 0, options.roll ?? 0, options.lightX ?? 0.65, options.lightY ?? 0.22,
        options.lightZ ?? 0.73, options.ambient ?? 0.6, options.metallic ?? 0, options.roughness ?? 0.55,
        options.coat ?? 0, options.coatRoughness ?? 0.12, options.ibl ?? 0, options.atlasSize ?? 64,
        options.areaSamples ?? 4, options.areaRadius ?? 0.22, options.absorption ?? 0.16, options.softShadow ?? 0,
      );
      return stackHandle | 0;
    },
    drawTransmittanceOutlined(surfaceHandle, scratchHandle, stackHandle, options = {}) {
      const args = stackDrawArgs(options);
      raw.pf_stack_draw_transmittance_outlined(
        surfaceHandle | 0, scratchHandle | 0, stackHandle | 0, ...args,
        options.pitch ?? 0, options.roll ?? 0, options.lightX ?? 0.65, options.lightY ?? 0.22,
        options.lightZ ?? 0.73, options.ambient ?? 0.6, options.metallic ?? 0, options.roughness ?? 0.55,
        options.coat ?? 0, options.coatRoughness ?? 0.12, options.ibl ?? 0, options.atlasSize ?? 64,
        options.areaSamples ?? 4, options.areaRadius ?? 0.22, options.absorption ?? 0.16, options.softShadow ?? 0,
        options.outlineColor ?? rgba(26, 28, 44),
      );
      return stackHandle | 0;
    },
    carveFourViews: (top, side, front, back) => raw.pf_stack_carve_four_views(top | 0, side | 0, front | 0, back | 0) | 0,
  };

  const clip = {
    create(stackHandles, durations, loopMode = 0) {
      if (stackHandles.length > 64) throw new RangeError('clip.create supports at most 64 frames');
      const count = stackHandles.length | 0;
      if (count <= 0 || durations.length < count) return 0;
      const handles = new Int32Array(memory.buffer, raw.pf_clip_scratch(), 64);
      const times = new Float64Array(memory.buffer, raw.pf_anim_durations(), 64);
      for (let index = 0; index < count; index++) {
        handles[index] = stackHandles[index] | 0;
        times[index] = durations[index];
      }
      return raw.pf_clip_new(count, loopMode | 0) | 0;
    },
    destroy: (handle) => raw.pf_clip_destroy(handle | 0),
    frameCount: (handle) => raw.pf_clip_frame_count(handle | 0) | 0,
    indexAt: (handle, time) => raw.pf_clip_index_at(handle | 0, time) | 0,
    draw(surfaceHandle, clipHandle, time, options = {}) {
      const args = stackDrawArgs(options);
      raw.pf_clip_draw(surfaceHandle | 0, clipHandle | 0, time, ...args, options.pitch ?? 0, options.roll ?? 0);
      return clipHandle | 0;
    },
  };

  return {
    surface,
    sprite,
    anim,
    stack,
    clip,
    flame: {
      render: (width, height, seed = 1, preset = 0, samples = 50000) => raw.pf_flame_render(width | 0, height | 0, seed | 0, preset | 0, samples | 0) | 0,
    },
    hq: {
      scale: (surfaceHandle, factor = 2) => raw.pf_hq_scale(surfaceHandle | 0, factor | 0) | 0,
    },
  };
}
