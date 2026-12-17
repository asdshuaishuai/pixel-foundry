// pixel-foundry-wasm: JS wrapper around the MoonBit engine's WebAssembly module.
// Colours are packed 0xAABBGGRR so their raw little-endian memory bytes are
// [R, G, B, A] per pixel, ready to back a Canvas ImageData directly.

const SURFACES = {
  scene: { pixels: 'pf_scene_pixels', width: 'pf_scene_size', height: 'pf_scene_height' },
  lab: { pixels: 'pf_lab_pixels', width: 'pf_lab_size', height: 'pf_lab_height' },
  tokens: { pixels: 'pf_tokens_pixels', width: 'pf_tokens_size', height: 'pf_tokens_height' },
  forge: { pixels: 'pf_forge_pixels', width: 'pf_forge_size', height: 'pf_forge_height' },
  rig: { pixels: 'pf_rig_pixels', width: 'pf_rig_size', height: 'pf_rig_height' },
  blend: { pixels: 'pf_blend_pixels', width: 'pf_blend_size', height: 'pf_blend_height' },
  pattern: { pixels: 'pf_pattern_pixels', width: 'pf_pattern_size', height: 'pf_pattern_height' },
  snapshot: { pixels: 'pf_snapshot_pixels', width: 'pf_snapshot_size', height: 'pf_snapshot_height' },
  timeline: { pixels: 'pf_timeline_pixels', width: 'pf_timeline_size', height: 'pf_timeline_height' },
  studio: { pixels: 'pf_studio_pixels', width: 'pf_studio_size', height: 'pf_studio_height' },
  gallery: { pixels: 'pf_gallery_pixels', width: 'pf_gallery_size', height: 'pf_gallery_height' },
  orrery: { pixels: 'pf_orrery_pixels', width: 'pf_orrery_size', height: 'pf_orrery_height' },
  physics: { pixels: 'pf_physics_pixels', width: 'pf_physics_size', height: 'pf_physics_height' },
  atmosphere: { pixels: 'pf_atmosphere_pixels', width: 'pf_atmosphere_size', height: 'pf_atmosphere_height' },
  solar: { pixels: 'pf_solar_pixels', width: 'pf_solar_size', height: 'pf_solar_height' },
  city: { pixels: 'pf_city_pixels', width: 'pf_city_size', height: 'pf_city_height' },
  blackhole: { pixels: 'pf_blackhole_pixels', width: 'pf_blackhole_size', height: 'pf_blackhole_height' },
  canvas: { pixels: 'pf_canvas_pixels', width: 'pf_canvas_width', height: 'pf_canvas_height' },
};

/** Pack an opaque/directed RGBA colour into the engine's 0xAABBGGRR word. */
export const rgba = (r, g, b, a = 255) =>
  (((a & 255) << 24) | ((b & 255) << 16) | ((g & 255) << 8) | (r & 255)) >>> 0;

async function fetchBytes(source) {
  if (source instanceof ArrayBuffer) return source;
  if (ArrayBuffer.isView(source)) {
    return source.buffer.slice(source.byteOffset, source.byteOffset + source.byteLength);
  }
  if (typeof fetch === 'function') {
    try {
      const res = await fetch(source);
      if (res.ok) return await res.arrayBuffer();
      if (typeof window !== 'undefined') throw new Error(`failed to fetch wasm: ${res.status}`);
    } catch (err) {
      if (typeof window !== 'undefined') throw err;
    }
  }
  if (typeof process !== 'undefined') {
    const { readFile } = await import('node:fs/promises');
    const { fileURLToPath } = await import('node:url');
    const path = source instanceof URL ? fileURLToPath(source) : source;
    const buf = await readFile(path);
    return buf.buffer.slice(buf.byteOffset, buf.byteOffset + buf.byteLength);
  }
  throw new Error('pass an ArrayBuffer to loadPixelFoundry in this environment');
}

export async function loadPixelFoundry(source = new URL('./pixel_foundry.wasm', import.meta.url)) {
  const bytes = await fetchBytes(source);
  const { instance } = await WebAssembly.instantiate(bytes, {});
  const raw = instance.exports;
  const memory = raw.memory;

  const api = {
    raw,
    memory,
    version: '0.1.0',

    /** Render every demo surface for this timestamp (milliseconds). */
    render(timeMs) {
      raw.pf_render_all(timeMs);
      return api;
    },

    /** Render every native pixel-3D capability sample surface for this timestamp (ms). */
    renderShowcase(timeMs) {
      raw.pf_render_showcase(timeMs);
      return api;
    },

    /** Raw RGBA byte view of a named surface, directly over wasm linear memory. */
    pixels(name) {
      const s = SURFACES[name];
      if (!s) throw new Error(`unknown surface: ${name}`);
      const ptr = raw[s.pixels]();
      const width = raw[s.width]();
      const height = raw[s.height]();
      return new Uint8ClampedArray(memory.buffer, ptr, width * height * 4);
    },

    /** ImageData view over the wasm framebuffer (browser only, no copy). */
    imageData(name) {
      const s = SURFACES[name];
      if (!s) throw new Error(`unknown surface: ${name}`);
      return new ImageData(api.pixels(name), raw[s.width](), raw[s.height]());
    },

    size(name) {
      const s = SURFACES[name];
      if (!s) throw new Error(`unknown surface: ${name}`);
      return { width: raw[s.width](), height: raw[s.height]() };
    },
  };

  // Convenience drawing API over the engine's 256x256 canvas (all drawing runs in wasm).
  const c = (v) => v >>> 0;
  api.canvas = {
    size: () => api.size('canvas'),
    pixels: () => api.pixels('canvas'),
    imageData: () => api.imageData('canvas'),
    clear: (color = rgba(0, 0, 0)) => { raw.pf_canvas_clear(c(color)); return api.canvas; },
    setPixel: (x, y, color) => { raw.pf_canvas_set_pixel(x, y, c(color)); return api.canvas; },
    fillRect: (x, y, w, h, color) => { raw.pf_canvas_fill_rect(x, y, w, h, c(color)); return api.canvas; },
    line: (x0, y0, x1, y1, color, thickness = 1) => { raw.pf_canvas_line(x0, y0, x1, y1, c(color), thickness); return api.canvas; },
    strokeRect: (x, y, w, h, color, thickness = 1) => { raw.pf_canvas_stroke_rect(x, y, w, h, c(color), thickness); return api.canvas; },
    circle: (cx, cy, r, color, fill = false) => { raw.pf_canvas_circle(cx, cy, r, c(color), fill ? 1 : 0); return api.canvas; },
    ellipse: (cx, cy, rx, ry, color, fill = false) => { raw.pf_canvas_ellipse(cx, cy, rx, ry, c(color), fill ? 1 : 0); return api.canvas; },
    ditherRect: (x, y, w, h, color, level = 0.5) => { raw.pf_canvas_dither_rect(x, y, w, h, c(color), level); return api.canvas; },
    polygon: (points, color, fill = true) => {
      const n = Math.min(256, Math.floor(points.length / 2));
      const view = new Int32Array(memory.buffer, raw.pf_canvas_points(), 512);
      for (let i = 0; i < n * 2; i++) view[i] = points[i];
      raw.pf_canvas_polygon(n, c(color), fill ? 1 : 0);
      return api.canvas;
    },
    floodFill: (x, y, color) => { raw.pf_canvas_flood_fill(x, y, c(color)); return api.canvas; },
    text: (x, y, text, color, scale = 1) => {
      const sc = Math.max(1, Math.floor(scale));
      let penX = x | 0;
      let penY = y | 0;
      for (const ch of String(text)) {
        const code = ch.codePointAt(0);
        if (code === 10) {
          penX = x | 0;
          penY += 9 * sc;
        } else {
          penX = raw.pf_canvas_char(penX, penY, code, c(color), sc) | 0;
        }
      }
      return api.canvas;
    },
    textWidth: (text, scale = 1) => {
      const sc = Math.max(1, Math.floor(scale));
      let line = 0;
      let max = 0;
      let has = false;
      for (const ch of String(text)) {
        if (ch === '\n') {
          if (has) max = Math.max(max, line - sc);
          line = 0;
          has = false;
        } else {
          line += 6 * sc;
          has = true;
        }
      }
      if (has) max = Math.max(max, line - sc);
      return max;
    },
    blend: (color, dst) => raw.pf_canvas_blend(c(color), c(dst)) >>> 0,
  };

  // ===== Handle-based WASM SDK =====
  const hColor = (v) => v >>> 0;
  const invalid = (name) => { throw new Error(`invalid ${name} handle`); };
  const surfaceDims = (h) => {
    const width = raw.pf_surface_width(h) | 0;
    const height = raw.pf_surface_height(h) | 0;
    if (width <= 0 || height <= 0) invalid('surface');
    return { width, height };
  };

  api.surface = {
    create(width, height) { return raw.pf_surface_new(width | 0, height | 0) | 0; },
    destroy(h) { raw.pf_surface_destroy(h | 0); },
    width(h) { return raw.pf_surface_width(h | 0) | 0; },
    height(h) { return raw.pf_surface_height(h | 0) | 0; },
    size(h) { return surfaceDims(h); },
    pixels(h) {
      const { width, height } = surfaceDims(h);
      return new Uint8ClampedArray(memory.buffer, raw.pf_surface_pixels(h | 0), width * height * 4);
    },
    imageData(h) {
      const { width, height } = surfaceDims(h);
      const view = new Uint8ClampedArray(memory.buffer, raw.pf_surface_pixels(h | 0), width * height * 4);
      return new ImageData(view, width, height);
    },
    setClip(h, x, y, w, ht) { raw.pf_surface_set_clip(h | 0, x | 0, y | 0, w | 0, ht | 0); return h | 0; },
    resetClip(h) { raw.pf_surface_reset_clip(h | 0); return h | 0; },
    clear(h, color) { raw.pf_surface_clear(h | 0, c(color)); return h | 0; },
    getPixel(h, x, y) { return hColor(raw.pf_surface_get_pixel(h | 0, x | 0, y | 0)); },
    setPixel(h, x, y, color) { raw.pf_surface_set_pixel(h | 0, x | 0, y | 0, c(color)); return h | 0; },
    setPixelMode(h, x, y, color, mode) { raw.pf_surface_set_pixel_mode(h | 0, x | 0, y | 0, c(color), mode | 0); return h | 0; },
    fillRect(h, x, y, w, ht, color) { raw.pf_surface_fill_rect(h | 0, x | 0, y | 0, w | 0, ht | 0, c(color)); return h | 0; },
    fillRectMode(h, x, y, w, ht, color, mode) { raw.pf_surface_fill_rect_mode(h | 0, x | 0, y | 0, w | 0, ht | 0, c(color), mode | 0); return h | 0; },
    strokeRect(h, x, y, w, ht, color, thickness = 1) { raw.pf_surface_stroke_rect(h | 0, x | 0, y | 0, w | 0, ht | 0, c(color), thickness | 0); return h | 0; },
    line(h, x0, y0, x1, y1, color, thickness = 1) { raw.pf_surface_line(h | 0, x0 | 0, y0 | 0, x1 | 0, y1 | 0, c(color), thickness | 0); return h | 0; },
    circle(h, cx, cy, r, color, fill = false) { raw.pf_surface_circle(h | 0, cx | 0, cy | 0, r | 0, c(color), fill ? 1 : 0); return h | 0; },
    ellipse(h, cx, cy, rx, ry, color, fill = false) { raw.pf_surface_ellipse(h | 0, cx | 0, cy | 0, rx | 0, ry | 0, c(color), fill ? 1 : 0); return h | 0; },
    ditherRect(h, x, y, w, ht, color, level = 0.5) { raw.pf_surface_dither_rect(h | 0, x | 0, y | 0, w | 0, ht | 0, c(color), level); return h | 0; },
    floodFill(h, x, y, color) { raw.pf_surface_flood_fill(h | 0, x | 0, y | 0, c(color)); return h | 0; },
    outline(h, color) { raw.pf_surface_outline(h | 0, c(color)); return h | 0; },
    blitMode(dstH, srcH, x, y, mode = 0) { raw.pf_surface_blit_mode(dstH | 0, srcH | 0, x | 0, y | 0, mode | 0); return dstH | 0; },
    polygon(h, points, color, fill = true) {
      const n = Math.min(256, Math.floor(points.length / 2));
      const view = new Int32Array(memory.buffer, raw.pf_surface_points(), 512);
      for (let i = 0; i < n * 2; i++) view[i] = points[i] | 0;
      raw.pf_surface_polygon(h | 0, n, c(color), fill ? 1 : 0);
      return h | 0;
    },
  };

  api.sprite = {
    create(width, height) { return raw.pf_sprite_new(width | 0, height | 0) | 0; },
    fromSurface(surfaceH) { return raw.pf_sprite_from_surface(surfaceH | 0) | 0; },
    destroy(h) { raw.pf_sprite_destroy(h | 0); },
    width(h) { return raw.pf_sprite_width(h | 0) | 0; },
    height(h) { return raw.pf_sprite_height(h | 0) | 0; },
    size(h) {
      const width = raw.pf_sprite_width(h | 0) | 0;
      const height = raw.pf_sprite_height(h | 0) | 0;
      if (width <= 0 || height <= 0) invalid('sprite');
      return { width, height };
    },
    pixels(h) {
      const { width, height } = api.sprite.size(h);
      return new Int32Array(memory.buffer, raw.pf_sprite_pixels(h | 0), width * height);
    },
    setPixel(h, x, y, color) { raw.pf_sprite_set_pixel(h | 0, x | 0, y | 0, c(color)); return h | 0; },
    getPixel(h, x, y) { return hColor(raw.pf_sprite_get_pixel(h | 0, x | 0, y | 0)); },
    draw(surfaceH, spriteH, x, y, options = {}) {
      const { scale = 1, flipX = false, flipY = false } = options;
      raw.pf_sprite_draw(surfaceH | 0, spriteH | 0, x | 0, y | 0, scale | 0, flipX ? 1 : 0, flipY ? 1 : 0);
      return surfaceH | 0;
    },
    sheetFrame(sheetH, frameWidth, frameHeight, index = 0) {
      return raw.pf_sprite_sheet_frame(sheetH | 0, index | 0, frameWidth | 0, frameHeight | 0) | 0;
    },
  };

  api.anim = {
    create(durations, loopMode = 0) {
      const count = Math.min(64, durations.length | 0);
      if (count <= 0) return 0;
      const dv = new Float64Array(memory.buffer, raw.pf_anim_durations(), 64);
      for (let i = 0; i < count; i++) dv[i] = durations[i];
      return raw.pf_anim_new(count, loopMode | 0) | 0;
    },
    createEqual(frameCount, fps = 8, loopMode = 0) {
      return raw.pf_anim_new_equal(frameCount | 0, fps, loopMode | 0) | 0;
    },
    destroy(h) { raw.pf_anim_destroy(h | 0); },
    frameCount(h) { return raw.pf_anim_frame_count(h | 0) | 0; },
    totalDuration(h) { return raw.pf_anim_total_duration(h | 0); },
    index(h) { return raw.pf_anim_index(h | 0) | 0; },
    frameTime(h) { return raw.pf_anim_frame_time(h | 0); },
    playing(h) { return (raw.pf_anim_playing(h | 0) | 0) !== 0; },
    done(h) { return (raw.pf_anim_done(h | 0) | 0) !== 0; },
    loopMode(h) { return raw.pf_anim_loop_mode(h | 0) | 0; },
    advance(h, dt) { raw.pf_anim_advance(h | 0, dt); return h | 0; },
    play(h) { raw.pf_anim_play(h | 0); return h | 0; },
    pause(h) { raw.pf_anim_pause(h | 0); return h | 0; },
    reset(h) { raw.pf_anim_reset(h | 0); return h | 0; },
    step(h, delta = 1) { raw.pf_anim_step(h | 0, delta | 0); return h | 0; },
    setSpeed(h, speed) { raw.pf_anim_set_speed(h | 0, speed); return h | 0; },
    setLoopMode(h, mode) { raw.pf_anim_set_loop_mode(h | 0, mode | 0); return h | 0; },
    indexAt(h, time) { return raw.pf_anim_index_at(h | 0, time) | 0; },
    state(h) {
      return {
        frameCount: raw.pf_anim_frame_count(h | 0) | 0,
        index: raw.pf_anim_index(h | 0) | 0,
        frameTime: raw.pf_anim_frame_time(h | 0),
        totalDuration: raw.pf_anim_total_duration(h | 0),
        playing: (raw.pf_anim_playing(h | 0) | 0) !== 0,
        done: (raw.pf_anim_done(h | 0) | 0) !== 0,
        loopMode: raw.pf_anim_loop_mode(h | 0) | 0,
      };
    },
  };

  const stackDims = (h) => {
    const width = raw.pf_stack_width(h | 0) | 0;
    const height = raw.pf_stack_height(h | 0) | 0;
    const count = raw.pf_stack_count(h | 0) | 0;
    if (width <= 0 || height <= 0 || count <= 0) invalid('stack');
    return { width, height, count };
  };
  const stackDrawArgs = (opts = {}) => [
    opts.x ?? 0, opts.y ?? 0, opts.yaw ?? 0, opts.squash ?? 0.75,
    opts.spacing ?? 1, opts.scale ?? 1, opts.swayX ?? 0, opts.swayPhase ?? 0,
  ];

  api.stack = {
    create(width, height, count) { return raw.pf_stack_new(width | 0, height | 0, count | 0) | 0; },
    destroy(h) { raw.pf_stack_destroy(h | 0); },
    width(h) { return raw.pf_stack_width(h | 0) | 0; },
    height(h) { return raw.pf_stack_height(h | 0) | 0; },
    count(h) { return raw.pf_stack_count(h | 0) | 0; },
    size(h) { return stackDims(h); },
    pixels(h) {
      const { width, height, count } = stackDims(h);
      return new Int32Array(memory.buffer, raw.pf_stack_pixels(h | 0), width * height * count);
    },
    set(h, z, x, y, color) { raw.pf_stack_set(h | 0, z | 0, x | 0, y | 0, c(color)); return h | 0; },
    get(h, z, x, y) { return hColor(raw.pf_stack_get(h | 0, z | 0, x | 0, y | 0)); },
    sliceEllipse(h, z, cx, cy, rx, ry, color) { raw.pf_stack_slice_ellipse(h | 0, z | 0, cx | 0, cy | 0, rx | 0, ry | 0, c(color)); return h | 0; },
    buildNormals(h) { raw.pf_stack_build_normals(h | 0); return h | 0; },
    setEmissive(h, z, x, y, strength) { raw.pf_stack_set_emissive(h | 0, z | 0, x | 0, y | 0, strength | 0); return h | 0; },
    getEmissive(h, z, x, y) { return raw.pf_stack_get_emissive(h | 0, z | 0, x | 0, y | 0) | 0; },
    getNormal(h, z, x, y) { return hColor(raw.pf_stack_get_normal(h | 0, z | 0, x | 0, y | 0)); },
    draw(surfaceH, stackH, opts = {}) {
      const a = stackDrawArgs(opts);
      raw.pf_stack_draw(surfaceH | 0, stackH | 0, a[0], a[1], a[2], a[3], a[4], a[5] | 0, a[6], a[7]);
      return stackH | 0;
    },
    drawTilt(surfaceH, stackH, opts = {}) {
      const a = stackDrawArgs(opts);
      raw.pf_stack_draw_tilt(surfaceH | 0, stackH | 0, a[0], a[1], a[2], a[3], a[4], a[5] | 0, a[6], a[7], opts.pitch ?? 0, opts.roll ?? 0);
      return stackH | 0;
    },
    drawReveal(surfaceH, stackH, opts = {}) {
      const a = stackDrawArgs(opts);
      raw.pf_stack_draw_reveal(surfaceH | 0, stackH | 0, a[0], a[1], a[2], a[3], a[4], a[5] | 0, a[6], a[7], opts.reveal ?? 0, opts.blend ?? 2);
      return stackH | 0;
    },
    drawLit(surfaceH, stackH, opts = {}) {
      const a = stackDrawArgs(opts);
      raw.pf_stack_draw_lit(surfaceH | 0, stackH | 0, a[0], a[1], a[2], a[3], a[4], a[5] | 0, a[6], a[7], opts.lightX ?? 0.65, opts.lightY ?? 0.22, opts.lightZ ?? 0.73, opts.ambient ?? 0.6);
      return stackH | 0;
    },
    drawOutlined(surfaceH, scratchH, stackH, opts = {}) {
      const a = stackDrawArgs(opts);
      raw.pf_stack_draw_outlined(surfaceH | 0, scratchH | 0, stackH | 0, a[0], a[1], a[2], a[3], a[4], a[5] | 0, a[6], a[7], c(opts.outlineColor ?? rgba(26, 28, 44)));
      return stackH | 0;
    },
    drawTiltOutlined(surfaceH, scratchH, stackH, opts = {}) {
      const a = stackDrawArgs(opts);
      raw.pf_stack_draw_tilt_outlined(surfaceH | 0, scratchH | 0, stackH | 0, a[0], a[1], a[2], a[3], a[4], a[5] | 0, a[6], a[7], opts.pitch ?? 0, opts.roll ?? 0, c(opts.outlineColor ?? rgba(26, 28, 44)));
      return stackH | 0;
    },
    carveFourViews(topH, sideH, frontH, backH) {
      return raw.pf_stack_carve_four_views(topH | 0, sideH | 0, frontH | 0, backH | 0) | 0;
    },
  };

  api.clip = {
    create(stackHandles, durations, loopMode = 0) {
      const count = Math.min(64, stackHandles.length | 0);
      if (count <= 0 || durations.length < count) return 0;
      const iv = new Int32Array(memory.buffer, raw.pf_clip_scratch(), 64);
      for (let i = 0; i < count; i++) iv[i] = stackHandles[i] | 0;
      const dv = new Float64Array(memory.buffer, raw.pf_anim_durations(), 64);
      for (let i = 0; i < count; i++) dv[i] = durations[i];
      return raw.pf_clip_new(count, loopMode | 0) | 0;
    },
    destroy(h) { raw.pf_clip_destroy(h | 0); },
    frameCount(h) { return raw.pf_clip_frame_count(h | 0) | 0; },
    indexAt(h, time) { return raw.pf_clip_index_at(h | 0, time) | 0; },
    draw(surfaceH, clipH, time, opts = {}) {
      const a = stackDrawArgs(opts);
      raw.pf_clip_draw(surfaceH | 0, clipH | 0, time, a[0], a[1], a[2], a[3], a[4], a[5] | 0, a[6], a[7], opts.pitch ?? 0, opts.roll ?? 0);
      return clipH | 0;
    },
  };

  return api;
}

export default loadPixelFoundry;
