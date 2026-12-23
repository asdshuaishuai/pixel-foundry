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
  math: { pixels: 'pf_math_pixels', width: 'pf_math_size', height: 'pf_math_height' },
  field: { pixels: 'pf_field_pixels', width: 'pf_field_size', height: 'pf_field_height' },
  warp: { pixels: 'pf_warp_pixels', width: 'pf_warp_size', height: 'pf_warp_height' },
  curve: { pixels: 'pf_curve_pixels', width: 'pf_curve_size', height: 'pf_curve_height' },
  sdf: { pixels: 'pf_sdf_surface_pixels', width: 'pf_sdf_surface_size', height: 'pf_sdf_surface_height' },
  pbr: { pixels: 'pf_pbr_surface_pixels', width: 'pf_pbr_surface_size', height: 'pf_pbr_surface_height' },
  transmittance: { pixels: 'pf_transmittance_surface_pixels', width: 'pf_transmittance_surface_size', height: 'pf_transmittance_surface_height' },
  fourier: { pixels: 'pf_fourier_surface_pixels', width: 'pf_fourier_surface_size', height: 'pf_fourier_surface_height' },
  grammar: { pixels: 'pf_grammar_surface_pixels', width: 'pf_grammar_surface_size', height: 'pf_grammar_surface_height' },
  grid: { pixels: 'pf_grid_surface_pixels', width: 'pf_grid_surface_size', height: 'pf_grid_surface_height' },
  geometry: { pixels: 'pf_geometry_surface_pixels', width: 'pf_geometry_surface_size', height: 'pf_geometry_surface_height' },
  flame: { pixels: 'pf_flame_surface_pixels', width: 'pf_flame_surface_size', height: 'pf_flame_surface_height' },
  hq: { pixels: 'pf_hq_surface_pixels', width: 'pf_hq_surface_size', height: 'pf_hq_surface_height' },
  studio: { pixels: 'pf_studio_pixels', width: 'pf_studio_size', height: 'pf_studio_height' },
  gallery: { pixels: 'pf_gallery_pixels', width: 'pf_gallery_size', height: 'pf_gallery_height' },
  orrery: { pixels: 'pf_orrery_pixels', width: 'pf_orrery_size', height: 'pf_orrery_height' },
  physics: { pixels: 'pf_physics_pixels', width: 'pf_physics_size', height: 'pf_physics_height' },
  atmosphere: { pixels: 'pf_atmosphere_pixels', width: 'pf_atmosphere_size', height: 'pf_atmosphere_height' },
  solar: { pixels: 'pf_solar_pixels', width: 'pf_solar_size', height: 'pf_solar_height' },
  city: { pixels: 'pf_city_pixels', width: 'pf_city_size', height: 'pf_city_height' },
  blackhole: { pixels: 'pf_blackhole_pixels', width: 'pf_blackhole_size', height: 'pf_blackhole_height' },
  canvas: { pixels: 'pf_canvas_pixels', width: 'pf_canvas_width', height: 'pf_canvas_height' },
  creatureStage: { pixels: 'pf_creature_stage_pixels', width: 'pf_creature_stage_size', height: 'pf_creature_stage_height' },
  creaturePipeline: { pixels: 'pf_creature_pipeline_pixels', width: 'pf_creature_pipeline_size', height: 'pf_creature_pipeline_height' },
  creatureMotion: { pixels: 'pf_creature_motion_pixels', width: 'pf_creature_motion_size', height: 'pf_creature_motion_height' },
  creaturePalette: { pixels: 'pf_creature_palette_pixels', width: 'pf_creature_palette_size', height: 'pf_creature_palette_height' },
  creatureAction: { pixels: 'pf_creature_action_card_pixels', width: 'pf_creature_action_card_size', height: 'pf_creature_action_card_height' },
  creatureEffect: { pixels: 'pf_creature_effect_card_pixels', width: 'pf_creature_effect_card_size', height: 'pf_creature_effect_card_height' },
  vfxStage: { pixels: 'pf_vfx_card_pixels', width: 'pf_vfx_card_size', height: 'pf_vfx_card_height' },
  vfxGallery: { pixels: 'pf_vfx_gallery_pixels', width: 'pf_vfx_gallery_size', height: 'pf_vfx_gallery_height' },
};

/** Pack an opaque/directed RGBA colour into the engine's 0xAABBGGRR word. */
export const rgba = (r, g, b, a = 255) =>
  (((a & 255) << 24) | ((b & 255) << 16) | ((g & 255) << 8) | (r & 255)) >>> 0;

const colorWord = (value) => value >>> 0;

const errorWithCause = (message, cause) => new Error(message, { cause });

const isLocalPath = (source) => {
  if (source instanceof URL) return source.protocol === 'file:';
  if (typeof source !== 'string') return false;
  if (/^file:/i.test(source)) return true;
  if (/^[A-Za-z]:[\\/]/.test(source)) return true;
  return !/^[A-Za-z][A-Za-z0-9+.-]*:/.test(source);
};

const readLocalBytes = async (source) => {
  const { readFile } = await import('node:fs/promises');
  const { fileURLToPath } = await import('node:url');
  let path = source;
  if (source instanceof URL || /^file:/i.test(source)) path = fileURLToPath(source instanceof URL ? source : new URL(source));
  const buf = await readFile(path);
  return buf.buffer.slice(buf.byteOffset, buf.byteOffset + buf.byteLength);
};

async function fetchBytes(source) {
  if (source instanceof ArrayBuffer) return source;
  if (ArrayBuffer.isView(source)) {
    return source.buffer.slice(source.byteOffset, source.byteOffset + source.byteLength);
  }
  const inBrowser = typeof window !== 'undefined';
  const inNode = typeof process !== 'undefined' && Boolean(process.versions && process.versions.node);
  const label = typeof source === 'string'
    ? source
    : source instanceof URL
      ? source.href
      : (source && typeof source.url === 'string' ? source.url : String(source));
  const isFileUrl = /^file:/i.test(label);
  const fileHint = isFileUrl
    ? '（不支持 file://，请使用本地 HTTP 服务打开页面，例如 python3 -m http.server 8898）'
    : '';
  const localPath = inNode && isLocalPath(source);

  if (inBrowser && isFileUrl) {
    throw errorWithCause(
      `failed to fetch wasm from ${label}: 浏览器不支持 file://，请使用本地 HTTP 服务（例如 python3 -m http.server 8898）`,
      new Error('file:// WASM sources are not supported in a browser'),
    );
  }

  if (typeof fetch === 'function') {
    let res;
    try {
      res = await fetch(source);
    } catch (err) {
      if (localPath) return readLocalBytes(source);
      const reason = err && err.message ? err.message : String(err);
      throw errorWithCause(`failed to fetch wasm from ${label}: ${reason}${fileHint}`, err);
    }
    if (!res.ok) {
      const statusText = res.statusText ? ` ${res.statusText}` : '';
      const cause = new Error(`HTTP ${res.status}${statusText}`);
      cause.status = res.status;
      cause.statusText = res.statusText;
      throw errorWithCause(`failed to fetch wasm from ${label}: HTTP ${res.status}${statusText}${fileHint}`, cause);
    }
    try {
      return await res.arrayBuffer();
    } catch (err) {
      const reason = err && err.message ? err.message : String(err);
      throw errorWithCause(`failed to read wasm response from ${label}: ${reason}`, err);
    }
  }

  if (localPath) {
    try {
      return await readLocalBytes(source);
    } catch (err) {
      const reason = err && err.message ? err.message : String(err);
      throw errorWithCause(`failed to read wasm from ${label}: ${reason}`, err);
    }
  }
  throw errorWithCause('pass an ArrayBuffer to loadPixelFoundry in this environment', new Error('no fetch implementation available'));
}

const REQUIRED_RAW_FUNCTIONS = [
  'pf_art_render',
  'pf_art_pixels',
  'pf_art_indices',
  'pf_art_palette',
  'pf_art_size',
  'pf_art_height',
  'pf_creature_count',
  'pf_creature_clip_count',
  'pf_creature_clip_ms',
  'pf_creature_materials',
  'pf_creature_name_ptr',
  'pf_creature_name_len',
  'pf_creature_clip_name_ptr',
  'pf_creature_frame',
  'pf_creature_pixels',
  'pf_creature_indices',
  'pf_creature_palette',
  'pf_creature_width',
  'pf_creature_height',
  'pf_creature_render_lab',
  'pf_creature_render_sheets',
  'pf_creature_stage_pixels',
  'pf_creature_stage_size',
  'pf_creature_stage_height',
  'pf_creature_pipeline_pixels',
  'pf_creature_pipeline_size',
  'pf_creature_pipeline_height',
  'pf_creature_motion_pixels',
  'pf_creature_motion_size',
  'pf_creature_motion_height',
  'pf_creature_palette_pixels',
  'pf_creature_palette_size',
  'pf_creature_palette_height',
  'pf_creature_action_count',
  'pf_creature_action_creature',
  'pf_creature_action_ms',
  'pf_creature_action_name_ptr',
  'pf_creature_action_name_len',
  'pf_creature_action_frame',
  'pf_creature_action_pixels',
  'pf_creature_action_indices',
  'pf_creature_action_palette',
  'pf_creature_action_materials',
  'pf_creature_action_light',
  'pf_creature_action_debug',
  'pf_creature_action_width',
  'pf_creature_action_height',
  'pf_creature_action_target_materials',
  'pf_creature_action_target_pixels',
  'pf_creature_action_target_indices',
  'pf_creature_action_target_palette',
  'pf_creature_action_target_light',
  'pf_creature_action_target_width',
  'pf_creature_action_target_height',
  'pf_creature_action_render_lab',
  'pf_creature_action_card_pixels',
  'pf_creature_action_card_size',
  'pf_creature_action_card_height',
  'pf_creature_effect_count',
  'pf_creature_effect_name_ptr',
  'pf_creature_effect_name_len',
  'pf_creature_effect_duration_ms',
  'pf_creature_effect_fps',
  'pf_creature_effect_event_count',
  'pf_creature_effect_event_name_ptr',
  'pf_creature_effect_event_time_ms',
  'pf_creature_effect_frame',
  'pf_creature_effect_pixels',
  'pf_creature_effect_indices',
  'pf_creature_effect_palette',
  'pf_creature_effect_materials',
  'pf_creature_effect_light',
  'pf_creature_effect_debug',
  'pf_creature_effect_width',
  'pf_creature_effect_height',
  'pf_creature_effect_render_lab',
  'pf_creature_effect_card_pixels',
  'pf_creature_effect_card_size',
  'pf_creature_effect_card_height',
  'pf_vfx_count',
  'pf_vfx_name_ptr',
  'pf_vfx_name_len',
  'pf_vfx_category_ptr',
  'pf_vfx_category_len',
  'pf_vfx_kind',
  'pf_vfx_variant',
  'pf_vfx_duration_ms',
  'pf_vfx_fps',
  'pf_vfx_loop',
  'pf_vfx_source_width',
  'pf_vfx_source_height',
  'pf_vfx_event_count',
  'pf_vfx_event_name_ptr',
  'pf_vfx_event_time_ms',
  'pf_vfx_frame',
  'pf_vfx_frame_at',
  'pf_vfx_pixels',
  'pf_vfx_display_pixels',
  'pf_vfx_indices',
  'pf_vfx_coverage',
  'pf_vfx_palette',
  'pf_vfx_materials',
  'pf_vfx_light',
  'pf_vfx_debug',
  'pf_vfx_width',
  'pf_vfx_height',
  'pf_vfx_render_lab',
  'pf_vfx_render_gallery',
  'pf_vfx_gallery_ids',
  'pf_vfx_card_pixels',
  'pf_vfx_card_size',
  'pf_vfx_card_height',
  'pf_vfx_gallery_pixels',
  'pf_vfx_gallery_size',
  'pf_vfx_gallery_height',
  'pf_vfx_set_clarity',
  'pf_render_all',
  'pf_render_showcase',
  'pf_canvas_clear',
  'pf_canvas_pixels',
  'pf_canvas_points',
  'pf_canvas_width',
  'pf_canvas_height',
  'pf_surface_new',
  'pf_surface_destroy',
  'pf_surface_pixels',
  'pf_surface_width',
  'pf_surface_height',
  'pf_sprite_new',
  'pf_sprite_destroy',
  'pf_anim_new',
  'pf_anim_destroy',
  'pf_stack_new',
  'pf_stack_destroy',
  'pf_clip_new',
  'pf_clip_destroy',
  'pf_dsl_buffer',
  'pf_dsl_buffer_cap',
  'pf_dsl_scene_count',
  'pf_dsl_load',
  'pf_dsl_load_at',
  'pf_dsl_load_with_library',
  'pf_dsl_load_at_with_library',
  'pf_dsl_load_with_libraries',
  'pf_dsl_library_load',
  'pf_dsl_library_load_with_libraries',
  'pf_dsl_library_scratch',
  'pf_dsl_library_destroy',
  'pf_dsl_render',
  'pf_dsl_destroy',
  'pf_dsl_pixels',
  'pf_dsl_indices',
  'pf_dsl_palette',
  'pf_dsl_palette_count',
  'pf_dsl_unique_colors',
  'pf_dsl_size',
  'pf_dsl_height',
  'pf_dsl_error_ptr',
  'pf_dsl_error_len',
];

function validateInstance(raw) {
  if (!(raw.memory instanceof WebAssembly.Memory)) {
    throw new Error('incompatible wasm: missing WebAssembly.Memory export "memory"');
  }
  for (const name of REQUIRED_RAW_FUNCTIONS) {
    if (typeof raw[name] !== 'function') throw new Error(`incompatible wasm: missing function export "${name}"`);
  }
  return raw.memory;
}

export async function loadPixelFoundry(source = new URL('./pixel_foundry.wasm', import.meta.url)) {
  const bytes = await fetchBytes(source);
  const { instance } = await WebAssembly.instantiate(bytes, {});
  const raw = instance.exports;
  const memory = validateInstance(raw);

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

  // ===== Static indexed-art keyframe =====
  let artPaletteLength = 16;
  const artSize = () => ({
    width: raw.pf_art_size() | 0,
    height: raw.pf_art_height() | 0,
  });
  api.art = {
    render(profile = 0, variant = 0, timeMs = 0) {
      const tier = profile | 0;
      const status = raw.pf_art_render(tier, variant | 0, Number(timeMs) || 0) | 0;
      if (status === 0) throw new RangeError('art.render profile must be 0, 1, or 2');
      artPaletteLength = 16 << tier;
      return api.art;
    },
    pixels() {
      const { width, height } = artSize();
      return new Uint8ClampedArray(memory.buffer, raw.pf_art_pixels(), width * height * 4);
    },
    indices() {
      const { width, height } = artSize();
      return new Uint8Array(memory.buffer, raw.pf_art_indices(), width * height);
    },
    palette() {
      return new Uint32Array(memory.buffer, raw.pf_art_palette(), artPaletteLength);
    },
    size: artSize,
    imageData() {
      const { width, height } = artSize();
      return new ImageData(api.art.pixels(), width, height);
    },
  };

  // ===== Creature Foundry: skeleton -> SDF -> 2.5D light -> pixel-art post =====
  // The name exports fill a scratch byte array and return its address.
  const creatureNameBytes = (pointer) => {
    const length = raw.pf_creature_name_len() | 0;
    return String.fromCharCode.apply(null, new Uint8Array(memory.buffer, pointer, length));
  };
  const creatureActionNameBytes = (pointer) => {
    const length = raw.pf_creature_action_name_len() | 0;
    return String.fromCharCode.apply(null, new Uint8Array(memory.buffer, pointer, length));
  };
  const creatureEffectNameBytes = (pointer) => {
    const length = raw.pf_creature_effect_name_len() | 0;
    return String.fromCharCode.apply(null, new Uint8Array(memory.buffer, pointer, length));
  };
  const vfxNameBytes = (pointer) => {
    const length = raw.pf_vfx_name_len() | 0;
    return String.fromCharCode.apply(null, new Uint8Array(memory.buffer, pointer, length));
  };
  const vfxCategoryBytes = (pointer) => {
    const length = raw.pf_vfx_category_len() | 0;
    return String.fromCharCode.apply(null, new Uint8Array(memory.buffer, pointer, length));
  };
  let creatureMaterials = 0;
  // The raw ABI takes the turn as integer milli-radians; callers use degrees.
  const yawMilliRadians = (degrees) => Math.round((Number(degrees) || 0) * Math.PI / 0.18);
  api.creature = {
    /** Number of creatures in the built-in roster. */
    count: () => raw.pf_creature_count() | 0,
    clipCount: (creature = 0) => raw.pf_creature_clip_count(creature | 0) | 0,
    clipMs: (creature = 0, clip = 0) => raw.pf_creature_clip_ms(creature | 0, clip | 0) | 0,
    name: (creature = 0) => creatureNameBytes(raw.pf_creature_name_ptr(creature | 0)),
    clipName: (creature = 0, clip = 0) => creatureNameBytes(raw.pf_creature_clip_name_ptr(creature | 0, clip | 0)),
    /** Render one frame into the shared scratch. `phase` is the 0..1 loop fraction and `yaw` the turn in degrees (0 faces right, 90 faces the viewer). */
    frame({ creature = 0, clip = 0, phase = 0, yaw = 0, scale = 1, style = 7, tones = 5 } = {}) {
      const status = raw.pf_creature_frame(
        creature | 0, clip | 0, Math.round((Number(phase) || 0) * 1000), yawMilliRadians(yaw),
        scale | 0, style | 0, tones | 0,
      ) | 0;
      if (status === 0) throw new RangeError('creature.frame rejected the creature, clip or size');
      creatureMaterials = raw.pf_creature_materials(creature | 0) | 0;
      return api.creature.size();
    },
    pixels: () => new Uint8ClampedArray(memory.buffer, raw.pf_creature_pixels(), api.creature.size().width * api.creature.size().height * 4),
    indices: () => new Uint8Array(memory.buffer, raw.pf_creature_indices(), api.creature.size().width * api.creature.size().height),
    /** Palette entries of the last frame as 0xAABBGGRR words; index = material * 5 + stop. */
    palette: () => new Uint32Array(memory.buffer, raw.pf_creature_palette(), creatureMaterials * 5),
    size: () => ({ width: raw.pf_creature_width() | 0, height: raw.pf_creature_height() | 0 }),
    /** Repaint the stage and pipeline lab cards for a wall-clock time in ms and a turn in degrees. */
    renderLab({ creature = 0, clip = 0, style = 5, tones = 5, yaw = 0, timeMs = 0 } = {}) {
      const status = raw.pf_creature_render_lab(creature | 0, clip | 0, style | 0, tones | 0, yawMilliRadians(yaw), Number(timeMs) || 0) | 0;
      if (status === 0) throw new RangeError('creature.renderLab rejected the creature or clip');
      return api.creature;
    },
    /** Repaint the motion and palette sheets (they depend on creature, clip and style only). */
    renderSheets({ creature = 0, clip = 0, style = 5, tones = 5 } = {}) {
      const status = raw.pf_creature_render_sheets(creature | 0, clip | 0, style | 0, tones | 0) | 0;
      if (status === 0) throw new RangeError('creature.renderSheets rejected the creature or clip');
      return api.creature;
    },
    /** Number of authored one-shot actions. */
    actionCount: () => raw.pf_creature_action_count() | 0,
    actionCreature: (action = 0) => raw.pf_creature_action_creature(action | 0) | 0,
    actionMs: (action = 0) => raw.pf_creature_action_ms(action | 0) | 0,
    actionName: (action = 0) => creatureActionNameBytes(raw.pf_creature_action_name_ptr(action | 0)),
    /** Render a deterministic fixed-tick action into the shared action scratch. */
    actionFrame({ creature = 0, action = 0, timeMs = 0, yaw = 0, scale = 1, style = 7, tones = 5, status = 0, statusIntensity = 0 } = {}) {
      const result = raw.pf_creature_action_frame(
        creature | 0, action | 0, Number(timeMs) || 0, yawMilliRadians(yaw),
        scale | 0, style | 0, tones | 0, status | 0, Math.round((Number(statusIntensity) || 0) * 1000),
      ) | 0;
      if (result === 0) throw new RangeError('creature.actionFrame rejected the creature, action or size');
      creatureMaterials = raw.pf_creature_materials(creature | 0) | 0;
      return api.creature.actionSize();
    },
    actionPixels: () => new Uint8ClampedArray(memory.buffer, raw.pf_creature_action_pixels(), api.creature.actionSize().width * api.creature.actionSize().height * 4),
    actionIndices: () => new Uint8Array(memory.buffer, raw.pf_creature_action_indices(), api.creature.actionSize().width * api.creature.actionSize().height),
    actionPalette: () => new Uint32Array(memory.buffer, raw.pf_creature_action_palette(), (raw.pf_creature_action_materials() | 0) * 5),
    actionLight: () => new Uint8Array(memory.buffer, raw.pf_creature_action_light(), api.creature.actionSize().width * api.creature.actionSize().height),
    actionDebug: () => new Int32Array(memory.buffer, raw.pf_creature_action_debug(), 18),
    actionSize: () => ({ width: raw.pf_creature_action_width() | 0, height: raw.pf_creature_action_height() | 0 }),
    actionTargetPixels: () => new Uint8ClampedArray(memory.buffer, raw.pf_creature_action_target_pixels(), api.creature.actionTargetSize().width * api.creature.actionTargetSize().height * 4),
    actionTargetIndices: () => new Uint8Array(memory.buffer, raw.pf_creature_action_target_indices(), api.creature.actionTargetSize().width * api.creature.actionTargetSize().height),
    actionTargetPalette: () => new Uint32Array(memory.buffer, raw.pf_creature_action_target_palette(), (raw.pf_creature_action_target_materials() | 0) * 5),
    actionTargetLight: () => new Uint8Array(memory.buffer, raw.pf_creature_action_target_light(), api.creature.actionTargetSize().width * api.creature.actionTargetSize().height),
    actionTargetSize: () => ({ width: raw.pf_creature_action_target_width() | 0, height: raw.pf_creature_action_target_height() | 0 }),
    /** Repaint the action card with colour, emission and timeline views. */
    renderActionLab({ creature = 0, action = 0, style = 5, tones = 5, yaw = 0, timeMs = 0, status = 0, statusIntensity = 0 } = {}) {
      const result = raw.pf_creature_action_render_lab(creature | 0, action | 0, style | 0, tones | 0, yawMilliRadians(yaw), Number(timeMs) || 0, status | 0, Math.round((Number(statusIntensity) || 0) * 1000)) | 0;
      if (result === 0) throw new RangeError('creature.renderActionLab rejected the creature or action');
      return api.creature;
    },
    /** Pure named-event effects on an independent 30 fps clock. */
    effectCount: () => raw.pf_creature_effect_count() | 0,
    effectName: (effect = 0) => creatureEffectNameBytes(raw.pf_creature_effect_name_ptr(effect | 0)),
    effectDurationMs: (effect = 0) => raw.pf_creature_effect_duration_ms(effect | 0) | 0,
    effectFps: (effect = 0) => raw.pf_creature_effect_fps(effect | 0) | 0,
    effectEventCount: (effect = 0) => raw.pf_creature_effect_event_count(effect | 0) | 0,
    effectEventName: (effect = 0, event = 0) => creatureEffectNameBytes(raw.pf_creature_effect_event_name_ptr(effect | 0, event | 0)),
    effectEventTimeMs: (effect = 0, event = 0) => raw.pf_creature_effect_event_time_ms(effect | 0, event | 0) | 0,
    /** Render a deterministic effect into the shared 160x120 scratch. */
    effectFrame({ effect = 0, timeMs = 0, seed = 17 } = {}) {
      const result = raw.pf_creature_effect_frame(effect | 0, Number(timeMs) || 0, seed | 0) | 0;
      if (result === 0) throw new RangeError('creature.effectFrame rejected the effect');
      return api.creature.effectSize();
    },
    effectPixels: () => new Uint8ClampedArray(memory.buffer, raw.pf_creature_effect_pixels(), api.creature.effectSize().width * api.creature.effectSize().height * 4),
    effectIndices: () => new Uint8Array(memory.buffer, raw.pf_creature_effect_indices(), api.creature.effectSize().width * api.creature.effectSize().height),
    effectPalette: () => new Uint32Array(memory.buffer, raw.pf_creature_effect_palette(), (raw.pf_creature_effect_materials() | 0) * 5),
    /** Independent scalar emission buffer, 0..255 per pixel. */
    effectLight: () => new Uint8Array(memory.buffer, raw.pf_creature_effect_light(), api.creature.effectSize().width * api.creature.effectSize().height),
    /** tick, fxPixels, lightSum, lightPeak, uniqueColors, seed. */
    effectDebug: () => new Int32Array(memory.buffer, raw.pf_creature_effect_debug(), 6),
    effectSize: () => ({ width: raw.pf_creature_effect_width() | 0, height: raw.pf_creature_effect_height() | 0 }),
    /** Repaint the effect card with colour, emission and named-event timeline. */
    renderEffectLab({ effect = 0, timeMs = 0, seed = 17 } = {}) {
      const result = raw.pf_creature_effect_render_lab(effect | 0, Number(timeMs) || 0, seed | 0) | 0;
      if (result === 0) throw new RangeError('creature.renderEffectLab rejected the effect');
      return api.creature;
    },
  };

  // ===== VFX Foundry: compiled Pixelfx-scale procedural registry =====
  api.vfx = {
    count: () => raw.pf_vfx_count() | 0,
    name: (effect = 0) => vfxNameBytes(raw.pf_vfx_name_ptr(effect | 0)),
    category: (effect = 0) => vfxCategoryBytes(raw.pf_vfx_category_ptr(effect | 0)),
    kind: (effect = 0) => raw.pf_vfx_kind(effect | 0) | 0,
    variant: (effect = 0) => raw.pf_vfx_variant(effect | 0) | 0,
    durationMs: (effect = 0) => raw.pf_vfx_duration_ms(effect | 0) | 0,
    fps: (effect = 0) => raw.pf_vfx_fps(effect | 0) | 0,
    loop: (effect = 0) => (raw.pf_vfx_loop(effect | 0) | 0) !== 0,
    sourceWidth: (effect = 0) => raw.pf_vfx_source_width(effect | 0) | 0,
    sourceHeight: (effect = 0) => raw.pf_vfx_source_height(effect | 0) | 0,
    eventCount: (effect = 0) => raw.pf_vfx_event_count(effect | 0) | 0,
    eventName: (effect = 0, event = 0) => vfxNameBytes(raw.pf_vfx_event_name_ptr(effect | 0, event | 0)),
    eventTimeMs: (effect = 0, event = 0) => raw.pf_vfx_event_time_ms(effect | 0, event | 0) | 0,
    frame({ effect = 0, timeMs = 0, seed = 17 } = {}) {
      const result = raw.pf_vfx_frame(effect | 0, Number(timeMs) || 0, seed | 0) | 0;
      if (result === 0) throw new RangeError('vfx.frame rejected the effect');
      return api.vfx.size();
    },
    /** Render a deterministic frame at canonical 1x or native target-aware 2x. */
    frameAt({ effect = 0, timeMs = 0, seed = 17, scale = 1 } = {}) {
      if (scale !== 1 && scale !== 2) throw new RangeError('vfx.frameAt scale must be 1 or 2');
      const result = raw.pf_vfx_frame_at(effect | 0, Number(timeMs) || 0, seed | 0, scale) | 0;
      if (result === 0) throw new RangeError('vfx.frameAt rejected the effect or scale');
      return api.vfx.size();
    },
    pixels: () => new Uint8ClampedArray(memory.buffer, raw.pf_vfx_pixels(), api.vfx.size().width * api.vfx.size().height * 4),
    displayPixels: () => new Uint8ClampedArray(memory.buffer, raw.pf_vfx_display_pixels(), api.vfx.size().width * api.vfx.size().height * 4),
    /** Raw pre-composite CreatureField.display words; stable until the next successful scratch-frame store. */
    fieldDisplay: typeof raw.pf_vfx_field_display === 'function'
      ? () => new Uint32Array(memory.buffer, raw.pf_vfx_field_display(), api.vfx.size().width * api.vfx.size().height)
      : () => { throw new Error('this VFX wasm predates pf_vfx_field_display'); },
    /** Monotonic successful scratch-frame generation; failed renders do not advance it. */
    generation: typeof raw.pf_vfx_generation === 'function'
      ? () => raw.pf_vfx_generation() | 0
      : () => { throw new Error('this VFX wasm predates pf_vfx_generation'); },
    indices: () => new Uint8Array(memory.buffer, raw.pf_vfx_indices(), api.vfx.size().width * api.vfx.size().height),
    /** Raw per-pixel display coverage, 0..255, from the current scratch frame. */
    coverage: () => new Uint8Array(memory.buffer, raw.pf_vfx_coverage(), api.vfx.size().width * api.vfx.size().height),
    palette: () => new Uint32Array(memory.buffer, raw.pf_vfx_palette(), (raw.pf_vfx_materials() | 0) * 5),
    light: () => new Uint8Array(memory.buffer, raw.pf_vfx_light(), api.vfx.size().width * api.vfx.size().height),
    /** tick, fxPixels, lightSum, lightPeak, colors, seed, kind, variant, loop, sourceWidth, sourceHeight. */
    debug: () => new Int32Array(memory.buffer, raw.pf_vfx_debug(), 11),
    size: () => ({ width: raw.pf_vfx_width() | 0, height: raw.pf_vfx_height() | 0 }),
    renderLab({ effect = 0, timeMs = 0, seed = 17 } = {}) {
      const result = raw.pf_vfx_render_lab(effect | 0, Number(timeMs) || 0, seed | 0) | 0;
      if (result === 0) throw new RangeError('vfx.renderLab rejected the effect');
      return api.vfx;
    },
    setClarity(mode = 0) {
      return raw.pf_vfx_set_clarity(mode | 0) | 0;
    },
    renderGallery({ ids = [], selected = 0, timeMs = 0, seed = 17 } = {}) {
      const view = new Int32Array(memory.buffer, raw.pf_vfx_gallery_ids(), 15);
      const count = Math.max(0, Math.min(15, ids.length));
      for (let i = 0; i < count; i++) view[i] = ids[i] | 0;
      raw.pf_vfx_render_gallery(count, selected | 0, Number(timeMs) || 0, seed | 0) | 0;
      return api.vfx;
    },
  };

  const validatePointPairs = (points, maxPoints, label) => {
    if (points.length % 2 !== 0) throw new RangeError(`${label} requires an even number of coordinates`);
    const count = Math.floor(points.length / 2);
    if (count > maxPoints) throw new RangeError(`${label} supports at most ${maxPoints} points`);
    return count;
  };

  // Convenience drawing API over the engine's 256x256 canvas (all drawing runs in wasm).
  const writeCanvasPoints = (points) => {
    const count = validatePointPairs(points, 256, 'canvas polygon');
    const view = new Int32Array(memory.buffer, raw.pf_canvas_points(), 512);
    for (let i = 0; i < count * 2; i++) view[i] = points[i] | 0;
    return count;
  };
  api.canvas = {
    size: () => api.size('canvas'),
    pixels: () => api.pixels('canvas'),
    imageData: () => api.imageData('canvas'),
    clear: (color = rgba(0, 0, 0)) => { raw.pf_canvas_clear(colorWord(color)); return api.canvas; },
    setPixel: (x, y, color) => { raw.pf_canvas_set_pixel(x, y, colorWord(color)); return api.canvas; },
    fillRect: (x, y, w, h, color) => { raw.pf_canvas_fill_rect(x, y, w, h, colorWord(color)); return api.canvas; },
    line: (x0, y0, x1, y1, color, thickness = 1) => { raw.pf_canvas_line(x0, y0, x1, y1, colorWord(color), thickness); return api.canvas; },
    strokeRect: (x, y, w, h, color, thickness = 1) => { raw.pf_canvas_stroke_rect(x, y, w, h, colorWord(color), thickness); return api.canvas; },
    circle: (cx, cy, r, color, fill = false) => { raw.pf_canvas_circle(cx, cy, r, colorWord(color), fill ? 1 : 0); return api.canvas; },
    ellipse: (cx, cy, rx, ry, color, fill = false) => { raw.pf_canvas_ellipse(cx, cy, rx, ry, colorWord(color), fill ? 1 : 0); return api.canvas; },
    ditherRect: (x, y, w, h, color, level = 0.5) => { raw.pf_canvas_dither_rect(x, y, w, h, colorWord(color), level); return api.canvas; },
    polygon: (points, color, fill = true) => {
      const count = writeCanvasPoints(points);
      raw.pf_canvas_polygon(count, colorWord(color), fill ? 1 : 0);
      return api.canvas;
    },
    floodFill: (x, y, color) => { raw.pf_canvas_flood_fill(x, y, colorWord(color)); return api.canvas; },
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
          penX = raw.pf_canvas_char(penX, penY, code, colorWord(color), sc) | 0;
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
    blend: (color, dst) => raw.pf_canvas_blend(colorWord(color), colorWord(dst)) >>> 0,
    lineAA: (x0, y0, x1, y1, color, thickness = 1) => {
      raw.pf_canvas_line_aa(x0 | 0, y0 | 0, x1 | 0, y1 | 0, colorWord(color), thickness | 0);
      return api.canvas;
    },
    polygonAA: (points, color, fill = true) => {
      raw.pf_canvas_polygon_aa(writeCanvasPoints(points), colorWord(color), fill ? 1 : 0);
      return api.canvas;
    },
    bezierAA: (points, color, thickness = 1, tolerance = 0.5) => {
      raw.pf_canvas_bezier_aa(writeCanvasPoints(points), colorWord(color), thickness | 0, tolerance);
      return api.canvas;
    },
    bezierAdaptive: (points, color, thickness = 1, tolerance = 0.5) => {
      raw.pf_canvas_bezier_adaptive(writeCanvasPoints(points), colorWord(color), thickness | 0, tolerance);
      return api.canvas;
    },
    perlinRect: (x, y, w, h, scale, octaves, seed, colorA, colorB) => {
      raw.pf_canvas_perlin_rect(x | 0, y | 0, w | 0, h | 0, scale, octaves | 0, seed | 0, colorWord(colorA), colorWord(colorB));
      return api.canvas;
    },
    simplexRect: (x, y, w, h, scale, octaves, seed, colorA, colorB) => {
      raw.pf_canvas_simplex_rect(x | 0, y | 0, w | 0, h | 0, scale, octaves | 0, seed | 0, colorWord(colorA), colorWord(colorB));
      return api.canvas;
    },
    polynomialRect: (x, y, w, h, scale, octaves, seed, colorA, colorB) => {
      raw.pf_canvas_polynomial_rect(x | 0, y | 0, w | 0, h | 0, scale, octaves | 0, seed | 0, colorWord(colorA), colorWord(colorB));
      return api.canvas;
    },
    polynomialTerrain: (x, y, w, h, scale, seed, low, mid, high, peak) => {
      raw.pf_canvas_polynomial_terrain(x | 0, y | 0, w | 0, h | 0, scale, seed | 0, colorWord(low), colorWord(mid), colorWord(high), colorWord(peak));
      return api.canvas;
    },
    marbleRect: (x, y, w, h, scale, seed, colorA, colorB) => {
      raw.pf_canvas_marble_rect(x | 0, y | 0, w | 0, h | 0, scale, seed | 0, colorWord(colorA), colorWord(colorB));
      return api.canvas;
    },
    woodRect: (x, y, w, h, scale, seed, colorA, colorB) => {
      raw.pf_canvas_wood_rect(x | 0, y | 0, w | 0, h | 0, scale, seed | 0, colorWord(colorA), colorWord(colorB));
      return api.canvas;
    },
    stoneRect: (x, y, w, h, scale, seed, colorA, colorB) => {
      raw.pf_canvas_stone_rect(x | 0, y | 0, w | 0, h | 0, scale, seed | 0, colorWord(colorA), colorWord(colorB));
      return api.canvas;
    },
    warpRect: (x, y, w, h, preset, scale, seed, colorA, colorB) => {
      raw.pf_canvas_warp_rect(x | 0, y | 0, w | 0, h | 0, preset | 0, scale, seed | 0, colorWord(colorA), colorWord(colorB));
      return api.canvas;
    },
    dashedPolyline: (points, closed, dash, gap, phase, color, thickness = 1) => {
      const count = writeCurvePoints(points);
      raw.pf_canvas_dashed_polyline(count, closed ? 1 : 0, dash, gap, phase, colorWord(color), thickness | 0);
      return api.canvas;
    },
    parabola: (a, b, c, x0, x1, color, thickness = 1) => {
      raw.pf_canvas_parabola(a, b, c, x0, x1, colorWord(color), thickness | 0);
      return api.canvas;
    },
    cardioid: (cx, cy, size, color, thickness = 1, rotation = 0) => {
      raw.pf_canvas_cardioid(cx, cy, size, rotation, colorWord(color), thickness | 0);
      return api.canvas;
    },
    rose: (cx, cy, radius, petals, color, thickness = 1, rotation = 0) => {
      raw.pf_canvas_rose(cx, cy, radius, petals | 0, rotation, colorWord(color), thickness | 0);
      return api.canvas;
    },
    bezier: (points, color, thickness = 1, steps = 128) => {
      raw.pf_canvas_bezier(writeCanvasPoints(points), colorWord(color), thickness | 0, steps | 0);
      return api.canvas;
    },
    bspline: (points, color, thickness = 1, steps = 24) => {
      raw.pf_canvas_bspline(writeCanvasPoints(points), colorWord(color), thickness | 0, steps | 0);
      return api.canvas;
    },
    fourier: (points, terms, color, thickness = 1) => {
      raw.pf_canvas_fourier(writeCanvasPoints(points), terms | 0, colorWord(color), thickness | 0);
      return api.canvas;
    },
    koch: (cx, cy, size, depth, color, thickness = 1) => {
      raw.pf_canvas_koch(cx, cy, size, depth | 0, colorWord(color), thickness | 0);
      return api.canvas;
    },
    mandelbrot: (x, y, w, h, maxIterations, insideColor, outsideColor) => {
      raw.pf_canvas_mandelbrot(x | 0, y | 0, w | 0, h | 0, maxIterations | 0, colorWord(insideColor), colorWord(outsideColor));
      return api.canvas;
    },
    lsystem: (iterations, angle, step, color, thickness = 1) => {
      raw.pf_canvas_lsystem(iterations | 0, angle, step, colorWord(color), thickness | 0);
      return api.canvas;
    },
    noiseRect: (x, y, w, h, scale, octaves, seed, colorA, colorB) => {
      raw.pf_canvas_noise_rect(x | 0, y | 0, w | 0, h | 0, scale, octaves | 0, seed | 0, colorWord(colorA), colorWord(colorB));
      return api.canvas;
    },
    cloudRect: (x, y, w, h, scale, seed, threshold, skyColor, cloudColor) => {
      raw.pf_canvas_cloud_rect(x | 0, y | 0, w | 0, h | 0, scale, seed | 0, threshold, colorWord(skyColor), colorWord(cloudColor));
      return api.canvas;
    },
    terrainRect: (x, y, w, h, scale, seed, low, mid, high, peak) => {
      raw.pf_canvas_terrain_rect(x | 0, y | 0, w | 0, h | 0, scale, seed | 0, colorWord(low), colorWord(mid), colorWord(high), colorWord(peak));
      return api.canvas;
    },
  };

  // ===== Handle-based WASM SDK =====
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
      return new ImageData(api.surface.pixels(h), width, height);
    },
    setClip(h, x, y, w, ht) { raw.pf_surface_set_clip(h | 0, x | 0, y | 0, w | 0, ht | 0); return h | 0; },
    resetClip(h) { raw.pf_surface_reset_clip(h | 0); return h | 0; },
    clear(h, color) { raw.pf_surface_clear(h | 0, colorWord(color)); return h | 0; },
    getPixel(h, x, y) { return colorWord(raw.pf_surface_get_pixel(h | 0, x | 0, y | 0)); },
    setPixel(h, x, y, color) { raw.pf_surface_set_pixel(h | 0, x | 0, y | 0, colorWord(color)); return h | 0; },
    setPixelMode(h, x, y, color, mode) { raw.pf_surface_set_pixel_mode(h | 0, x | 0, y | 0, colorWord(color), mode | 0); return h | 0; },
    fillRect(h, x, y, w, ht, color) { raw.pf_surface_fill_rect(h | 0, x | 0, y | 0, w | 0, ht | 0, colorWord(color)); return h | 0; },
    fillRectMode(h, x, y, w, ht, color, mode) { raw.pf_surface_fill_rect_mode(h | 0, x | 0, y | 0, w | 0, ht | 0, colorWord(color), mode | 0); return h | 0; },
    strokeRect(h, x, y, w, ht, color, thickness = 1) { raw.pf_surface_stroke_rect(h | 0, x | 0, y | 0, w | 0, ht | 0, colorWord(color), thickness | 0); return h | 0; },
    line(h, x0, y0, x1, y1, color, thickness = 1) { raw.pf_surface_line(h | 0, x0 | 0, y0 | 0, x1 | 0, y1 | 0, colorWord(color), thickness | 0); return h | 0; },
    circle(h, cx, cy, r, color, fill = false) { raw.pf_surface_circle(h | 0, cx | 0, cy | 0, r | 0, colorWord(color), fill ? 1 : 0); return h | 0; },
    ellipse(h, cx, cy, rx, ry, color, fill = false) { raw.pf_surface_ellipse(h | 0, cx | 0, cy | 0, rx | 0, ry | 0, colorWord(color), fill ? 1 : 0); return h | 0; },
    ditherRect(h, x, y, w, ht, color, level = 0.5) { raw.pf_surface_dither_rect(h | 0, x | 0, y | 0, w | 0, ht | 0, colorWord(color), level); return h | 0; },
    floodFill(h, x, y, color) { raw.pf_surface_flood_fill(h | 0, x | 0, y | 0, colorWord(color)); return h | 0; },
    outline(h, color) { raw.pf_surface_outline(h | 0, colorWord(color)); return h | 0; },
    blitMode(dstH, srcH, x, y, mode = 0) { raw.pf_surface_blit_mode(dstH | 0, srcH | 0, x | 0, y | 0, mode | 0); return dstH | 0; },
    polygon(h, points, color, fill = true) {
      const n = validatePointPairs(points, 256, 'surface.polygon');
      const view = new Int32Array(memory.buffer, raw.pf_surface_points(), 512);
      for (let i = 0; i < n * 2; i++) view[i] = points[i] | 0;
      raw.pf_surface_polygon(h | 0, n, colorWord(color), fill ? 1 : 0);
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
    setPixel(h, x, y, color) { raw.pf_sprite_set_pixel(h | 0, x | 0, y | 0, colorWord(color)); return h | 0; },
    getPixel(h, x, y) { return colorWord(raw.pf_sprite_get_pixel(h | 0, x | 0, y | 0)); },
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
      if (durations.length > 64) throw new RangeError('anim.create supports at most 64 frames');
      const count = durations.length | 0;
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
        frameCount: api.anim.frameCount(h),
        index: api.anim.index(h),
        frameTime: api.anim.frameTime(h),
        totalDuration: api.anim.totalDuration(h),
        playing: api.anim.playing(h),
        done: api.anim.done(h),
        loopMode: api.anim.loopMode(h),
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
    set(h, z, x, y, color) { raw.pf_stack_set(h | 0, z | 0, x | 0, y | 0, colorWord(color)); return h | 0; },
    get(h, z, x, y) { return colorWord(raw.pf_stack_get(h | 0, z | 0, x | 0, y | 0)); },
    sliceEllipse(h, z, cx, cy, rx, ry, color) { raw.pf_stack_slice_ellipse(h | 0, z | 0, cx | 0, cy | 0, rx | 0, ry | 0, colorWord(color)); return h | 0; },
    buildNormals(h) { raw.pf_stack_build_normals(h | 0); return h | 0; },
    setEmissive(h, z, x, y, strength) { raw.pf_stack_set_emissive(h | 0, z | 0, x | 0, y | 0, strength | 0); return h | 0; },
    getEmissive(h, z, x, y) { return raw.pf_stack_get_emissive(h | 0, z | 0, x | 0, y | 0) | 0; },
    getNormal(h, z, x, y) { return colorWord(raw.pf_stack_get_normal(h | 0, z | 0, x | 0, y | 0)); },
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
      raw.pf_stack_draw_outlined(surfaceH | 0, scratchH | 0, stackH | 0, a[0], a[1], a[2], a[3], a[4], a[5] | 0, a[6], a[7], colorWord(opts.outlineColor ?? rgba(26, 28, 44)));
      return stackH | 0;
    },
    drawTiltOutlined(surfaceH, scratchH, stackH, opts = {}) {
      const a = stackDrawArgs(opts);
      raw.pf_stack_draw_tilt_outlined(surfaceH | 0, scratchH | 0, stackH | 0, a[0], a[1], a[2], a[3], a[4], a[5] | 0, a[6], a[7], opts.pitch ?? 0, opts.roll ?? 0, colorWord(opts.outlineColor ?? rgba(26, 28, 44)));
      return stackH | 0;
    },
    drawPbr(surfaceH, stackH, opts = {}) {
      const a = stackDrawArgs(opts);
      raw.pf_stack_draw_pbr(
        surfaceH | 0, stackH | 0, a[0], a[1], a[2], a[3], a[4], a[5] | 0, a[6], a[7],
        opts.pitch ?? 0, opts.roll ?? 0,
        opts.lightX ?? 0.65, opts.lightY ?? 0.22, opts.lightZ ?? 0.73, opts.ambient ?? 0.6,
        opts.metallic ?? 0.0, opts.roughness ?? 0.55, opts.coat ?? 0.0, opts.coatRoughness ?? 0.12, opts.ibl ?? 0.0,
      );
      return stackH | 0;
    },
    drawPbrOutlined(surfaceH, scratchH, stackH, opts = {}) {
      const a = stackDrawArgs(opts);
      raw.pf_stack_draw_pbr_outlined(
        surfaceH | 0, scratchH | 0, stackH | 0, a[0], a[1], a[2], a[3], a[4], a[5] | 0, a[6], a[7],
        opts.pitch ?? 0, opts.roll ?? 0,
        opts.lightX ?? 0.65, opts.lightY ?? 0.22, opts.lightZ ?? 0.73, opts.ambient ?? 0.6,
        opts.metallic ?? 0.0, opts.roughness ?? 0.55, opts.coat ?? 0.0, opts.coatRoughness ?? 0.12, opts.ibl ?? 0.0,
        colorWord(opts.outlineColor ?? rgba(26, 28, 44)),
      );
      return stackH | 0;
    },
    drawTransmittance(surfaceH, stackH, opts = {}) {
      const a = stackDrawArgs(opts);
      raw.pf_stack_draw_transmittance(
        surfaceH | 0, stackH | 0, a[0], a[1], a[2], a[3], a[4], a[5] | 0, a[6], a[7],
        opts.pitch ?? 0, opts.roll ?? 0,
        opts.lightX ?? 0.65, opts.lightY ?? 0.22, opts.lightZ ?? 0.73, opts.ambient ?? 0.6,
        opts.metallic ?? 0.0, opts.roughness ?? 0.55, opts.coat ?? 0.0, opts.coatRoughness ?? 0.12, opts.ibl ?? 0.0,
        opts.atlasSize ?? 64, opts.areaSamples ?? 4, opts.areaRadius ?? 0.22, opts.absorption ?? 0.16, opts.softShadow ?? 0.0,
      );
      return stackH | 0;
    },
    drawTransmittanceOutlined(surfaceH, scratchH, stackH, opts = {}) {
      const a = stackDrawArgs(opts);
      raw.pf_stack_draw_transmittance_outlined(
        surfaceH | 0, scratchH | 0, stackH | 0, a[0], a[1], a[2], a[3], a[4], a[5] | 0, a[6], a[7],
        opts.pitch ?? 0, opts.roll ?? 0,
        opts.lightX ?? 0.65, opts.lightY ?? 0.22, opts.lightZ ?? 0.73, opts.ambient ?? 0.6,
        opts.metallic ?? 0.0, opts.roughness ?? 0.55, opts.coat ?? 0.0, opts.coatRoughness ?? 0.12, opts.ibl ?? 0.0,
        opts.atlasSize ?? 64, opts.areaSamples ?? 4, opts.areaRadius ?? 0.22, opts.absorption ?? 0.16, opts.softShadow ?? 0.0,
        colorWord(opts.outlineColor ?? rgba(26, 28, 44)),
      );
      return stackH | 0;
    },
    carveFourViews(topH, sideH, frontH, backH) {
      return raw.pf_stack_carve_four_views(topH | 0, sideH | 0, frontH | 0, backH | 0) | 0;
    },
  };

  api.clip = {
    create(stackHandles, durations, loopMode = 0) {
      if (stackHandles.length > 64) throw new RangeError('clip.create supports at most 64 frames');
      const count = stackHandles.length | 0;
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

  // ===== High-level .pxs DSL SDK =====
  const dslBytes = (source) => {
    if (typeof source === 'string') return new TextEncoder().encode(source);
    if (source instanceof ArrayBuffer) return new Uint8Array(source);
    if (ArrayBuffer.isView(source)) {
      return new Uint8Array(source.buffer, source.byteOffset, source.byteLength);
    }
    throw new TypeError('dsl source must be a string, ArrayBuffer, or ArrayBufferView');
  };
  const writeDslSource = (source) => {
    const bytes = dslBytes(source);
    const capacity = raw.pf_dsl_buffer_cap() | 0;
    if (bytes.length > capacity) throw new Error(`.pxs source too large: ${bytes.length} > ${capacity}`);
    new Uint8Array(memory.buffer, raw.pf_dsl_buffer(), bytes.length).set(bytes);
    return bytes.length;
  };
  const dslSize = (handle) => {
    const width = raw.pf_dsl_size(handle | 0) | 0;
    const height = raw.pf_dsl_height(handle | 0) | 0;
    if (width <= 0 || height <= 0) invalid('dsl scene');
    return { width, height };
  };

  const writeDslLibraryHandles = (libraries) => {
    if (libraries.length > 32) throw new RangeError('dsl library list supports at most 32 handles');
    const count = libraries.length | 0;
    const view = new Int32Array(memory.buffer, raw.pf_dsl_library_scratch(), 32);
    for (let i = 0; i < count; i++) view[i] = libraries[i] | 0;
    return count;
  };

  api.dsl = {
    loadLibrary(source, options = {}) {
      const length = writeDslSource(source);
      if (options.libraries !== undefined) {
        return raw.pf_dsl_library_load_with_libraries(length, writeDslLibraryHandles(options.libraries)) | 0;
      }
      return raw.pf_dsl_library_load(length) | 0;
    },
    destroyLibrary(handle) {
      return raw.pf_dsl_library_destroy(handle | 0) | 0;
    },
    load(source, options = {}) {
      const length = writeDslSource(source);
      const width = options.width | 0;
      const height = options.height | 0;
      const library = options.library;
      const libraries = options.libraries;
      const sceneIndex = options.sceneIndex;
      let handle;
      if (libraries !== undefined) {
        handle = raw.pf_dsl_load_with_libraries(length, writeDslLibraryHandles(libraries), sceneIndex ?? 0, width, height);
      } else if (library !== undefined) {
        handle = sceneIndex === undefined
          ? raw.pf_dsl_load_with_library(length, library | 0, width, height)
          : raw.pf_dsl_load_at_with_library(length, library | 0, sceneIndex | 0, width, height);
      } else {
        handle = sceneIndex === undefined
          ? raw.pf_dsl_load(length, width, height)
          : raw.pf_dsl_load_at(length, sceneIndex | 0, width, height);
      }
      return handle | 0;
    },
    sceneCount(source) {
      return raw.pf_dsl_scene_count(writeDslSource(source)) | 0;
    },
    render(handle, timeMs) {
      return raw.pf_dsl_render(handle | 0, timeMs) | 0;
    },
    pixels(handle) {
      const { width, height } = dslSize(handle);
      return new Uint8ClampedArray(memory.buffer, raw.pf_dsl_pixels(handle | 0), width * height * 4);
    },
    imageData(handle) {
      const { width, height } = dslSize(handle);
      return new ImageData(api.dsl.pixels(handle), width, height);
    },
    size: dslSize,
    destroy(handle) {
      return raw.pf_dsl_destroy(handle | 0) | 0;
    },
    error() {
      const pointer = raw.pf_dsl_error_ptr();
      const length = raw.pf_dsl_error_len() | 0;
      return new TextDecoder().decode(new Uint8Array(memory.buffer, pointer, length));
    },
  };

  api.warp = {
    sample(preset, x, y, seed = 0, strength = 1) {
      raw.pf_warp_sample(preset | 0, x, y, seed | 0, strength);
      const values = new Float64Array(memory.buffer, raw.pf_warp_sample_ptr(), 9);
      return {
        x: values[0],
        y: values[1],
        jacobian: [
          [values[2], values[3]],
          [values[4], values[5]],
        ],
        normal: { x: values[6], y: values[7], z: values[8] },
      };
    },
  };

  const writeCurvePoints = (points) => {
    const count = validatePointPairs(points, 256, 'curve points');
    const view = new Float64Array(memory.buffer, raw.pf_curve_in_ptr(), 512);
    for (let i = 0; i < count * 2; i++) view[i] = points[i];
    return count;
  };
  const readCurvePoints = () => {
    const count = raw.pf_curve_out_count() | 0;
    const view = new Float64Array(memory.buffer, raw.pf_curve_out_ptr(), count * 2);
    return Array.from(view);
  };

  api.curve = {
    length(points, closed = false) {
      return raw.pf_curve_length(writeCurvePoints(points), closed ? 1 : 0);
    },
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
      const countA = validatePointPairs(a, 256, 'curve.frechet a');
      const countB = validatePointPairs(b, 256, 'curve.frechet b');
      if (countA + countB > 256) throw new RangeError('curve.frechet supports at most 256 points across both inputs');
      const view = new Float64Array(memory.buffer, raw.pf_curve_in_ptr(), 512);
      for (let i = 0; i < countA * 2; i++) view[i] = a[i];
      for (let i = 0; i < countB * 2; i++) view[countA * 2 + i] = b[i];
      return raw.pf_curve_frechet(countA, countB);
    },
  };

  api.sdf = {
    bake(points, width, height, padding = 4) {
      return raw.pf_sdf_bake(writeCurvePoints(points), width | 0, height | 0, padding | 0) | 0;
    },
    destroy(handle) { raw.pf_sdf_destroy(handle | 0); },
    width(handle) { return raw.pf_sdf_width(handle | 0) | 0; },
    height(handle) { return raw.pf_sdf_height(handle | 0) | 0; },
    data(handle) {
      const width = raw.pf_sdf_width(handle | 0) | 0;
      const height = raw.pf_sdf_height(handle | 0) | 0;
      return new Int32Array(memory.buffer, raw.pf_sdf_data_ptr(handle | 0), width * height);
    },
    sample(handle, x, y) { return raw.pf_sdf_sample(handle | 0, x, y); },
    draw(surfaceHandle, handle, x, y, scale = 1, color = rgba(255, 255, 255), edge = 1, glow = 0) {
      raw.pf_sdf_draw(surfaceHandle | 0, handle | 0, x | 0, y | 0, scale | 0, colorWord(color), edge, glow);
      return surfaceHandle | 0;
    },
    atlas(handles, padding = 4, maxWidth = 256) {
      if (handles.length > 16) throw new RangeError('sdf.atlas supports at most 16 handles');
      const count = handles.length;
      const view = new Int32Array(memory.buffer, raw.pf_sdf_atlas_handles_ptr(), 16);
      for (let i = 0; i < count; i++) view[i] = handles[i] | 0;
      return raw.pf_sdf_atlas_build(count, padding | 0, maxWidth | 0) | 0;
    },
    destroyAtlas(handle) { raw.pf_sdf_atlas_destroy(handle | 0); },
    atlasWidth(handle) { return raw.pf_sdf_atlas_width(handle | 0) | 0; },
    atlasHeight(handle) { return raw.pf_sdf_atlas_height(handle | 0) | 0; },
    atlasData(handle) {
      const width = raw.pf_sdf_atlas_width(handle | 0) | 0;
      const height = raw.pf_sdf_atlas_height(handle | 0) | 0;
      return new Int32Array(memory.buffer, raw.pf_sdf_atlas_data_ptr(handle | 0), width * height);
    },
    atlasEntryCount(handle) { return raw.pf_sdf_atlas_entry_count(handle | 0) | 0; },
    atlasEntry(handle, index) {
      const values = new Int32Array(memory.buffer, raw.pf_sdf_atlas_entry_ptr(handle | 0, index | 0), 4);
      return { x: values[0], y: values[1], width: values[2], height: values[3] };
    },
    sampleAtlas(handle, entryIndex, x, y) {
      return raw.pf_sdf_atlas_sample(handle | 0, entryIndex | 0, x, y);
    },
  };

  api.pbr = {
    shade(base, normal, light, view, material, ambient = 0.3) {
      return raw.pf_pbr_shade(
        colorWord(base),
        normal.x, normal.y, normal.z,
        light.x, light.y, light.z,
        view.x, view.y, view.z,
        material.metallic ?? 0.0,
        material.roughness ?? 0.55,
        material.coat ?? 0.0,
        material.coatRoughness ?? 0.12,
        material.ibl ?? 0.0,
        ambient,
      ) >>> 0;
    },
  };

  api.fourier = {
    fft(real, imag = null) {
      const count = real.length | 0;
      if (count < 2 || count > 256 || (count & (count - 1)) !== 0) throw new Error('fourier.fft requires a power-of-two length from 2..256');
      if (imag !== null && imag.length !== count) throw new Error('fourier.fft real/imag length mismatch');
      const input = new Float64Array(memory.buffer, raw.pf_fourier_input_ptr(), count * 2);
      for (let i = 0; i < count; i++) {
        input[i * 2] = real[i];
        input[i * 2 + 1] = imag === null ? 0 : imag[i];
      }
      const transformed = raw.pf_fourier_fft(count) | 0;
      if (!transformed) throw new Error('fourier.fft failed');
      const output = new Float64Array(memory.buffer, raw.pf_fourier_output_ptr(), transformed * 2);
      const outReal = new Array(transformed), outImag = new Array(transformed);
      for (let i = 0; i < transformed; i++) {
        outReal[i] = output[i * 2];
        outImag[i] = output[i * 2 + 1];
      }
      return { real: outReal, imag: outImag };
    },
    contour(points, terms = 8, samples = 128) {
      const count = (points.length / 2) | 0;
      if (count < 3 || count > 1024 || points.length !== count * 2) throw new Error('fourier.contour requires interleaved x/y points');
      const input = new Float64Array(memory.buffer, raw.pf_fourier_input_ptr(), count * 2);
      input.set(points);
      const outputCount = raw.pf_fourier_contour(count, terms | 0, samples | 0) | 0;
      if (!outputCount) throw new Error('fourier.contour failed');
      return Array.from(new Float64Array(memory.buffer, raw.pf_fourier_output_ptr(), outputCount * 2));
    },
    morph(a, b, t, terms = 8, samples = 128) {
      const countA = (a.length / 2) | 0, countB = (b.length / 2) | 0;
      if (countA < 3 || countB < 3 || countA + countB > 1024 || a.length !== countA * 2 || b.length !== countB * 2) throw new Error('fourier.morph requires interleaved x/y points');
      const input = new Float64Array(memory.buffer, raw.pf_fourier_input_ptr(), (countA + countB) * 2);
      input.set(a);
      input.set(b, countA * 2);
      const outputCount = raw.pf_fourier_morph(countA, countB, t, terms | 0, samples | 0) | 0;
      if (!outputCount) throw new Error('fourier.morph failed');
      return Array.from(new Float64Array(memory.buffer, raw.pf_fourier_output_ptr(), outputCount * 2));
    },
  };

  api.grammar = {
    presetCount() { return raw.pf_grammar_preset_count() | 0; },
    generate(preset, derivationStep, angle = 22.5, stepLength = 1, seed = 0) {
      return raw.pf_grammar_generate(preset | 0, derivationStep | 0, angle, stepLength, seed | 0) | 0;
    },
    segmentCount(handle) { return raw.pf_grammar_segment_count(handle | 0) | 0; },
    segments(handle) {
      const count = raw.pf_grammar_segment_count(handle | 0) | 0;
      if (!count) return [];
      return Array.from(new Float64Array(memory.buffer, raw.pf_grammar_segment_ptr(handle | 0), count * 8));
    },
    leafCount(handle) { return raw.pf_grammar_leaf_count(handle | 0) | 0; },
    leaves(handle) {
      const count = raw.pf_grammar_leaf_count(handle | 0) | 0;
      if (!count) return [];
      return Array.from(new Float64Array(memory.buffer, raw.pf_grammar_leaf_ptr(handle | 0), count * 6));
    },
    destroy(handle) { raw.pf_grammar_destroy(handle | 0); },
  };

  api.grid = {
    create(width, height) { return raw.pf_grid_new(width | 0, height | 0) | 0; },
    fromPolynomial(width, height, scale = 8, seed = 0) { return raw.pf_grid_from_polynomial(width | 0, height | 0, scale, seed | 0) | 0; },
    fromSlice(stackHandle, z) { return raw.pf_grid_from_slice(stackHandle | 0, z | 0) | 0; },
    destroy(handle) { raw.pf_grid_destroy(handle | 0); },
    set(handle, x, y, value) { raw.pf_grid_set(handle | 0, x | 0, y | 0, value); },
    remove(handle, x, y) { raw.pf_grid_remove(handle | 0, x | 0, y | 0); },
    get(handle, x, y) { return raw.pf_grid_get(handle | 0, x | 0, y | 0); },
    valid(handle, x, y) { return (raw.pf_grid_valid(handle | 0, x | 0, y | 0) | 0) !== 0; },
    smooth(handle, iterations = 4, strength = 0.5) { raw.pf_grid_smooth(handle | 0, iterations | 0, strength); },
    cleanup(handle) { return raw.pf_grid_cleanup(handle | 0) | 0; },
    laplacian(handle, x, y) { return raw.pf_grid_laplacian(handle | 0, x | 0, y | 0); },
    curvature(handle, x, y) { return raw.pf_grid_curvature(handle | 0, x | 0, y | 0); },
    data(handle) {
      const width = raw.pf_grid_width(handle | 0) | 0;
      const height = raw.pf_grid_height(handle | 0) | 0;
      if (!width || !height) return [];
      return Array.from(new Float64Array(memory.buffer, raw.pf_grid_data_ptr(handle | 0), width * height));
    },
  };

  api.geometry = {
    _read(count) {
      if (!count) return null;
      return Array.from(new Float64Array(memory.buffer, raw.pf_geometry_output_ptr(), count));
    },
    planeFromPoints(a, b, c) {
      return this._read(raw.pf_geometry_plane_from_points(a[0], a[1], a[2], a[3] ?? 1, b[0], b[1], b[2], b[3] ?? 1, c[0], c[1], c[2], c[3] ?? 1) | 0);
    },
    joinPoints(a, b) {
      return this._read(raw.pf_geometry_join_points(a[0], a[1], a[2], a[3] ?? 1, b[0], b[1], b[2], b[3] ?? 1) | 0);
    },
    meetPlanes(a, b) {
      return this._read(raw.pf_geometry_meet_planes(a[0], a[1], a[2], a[3], b[0], b[1], b[2], b[3]) | 0);
    },
    pointPlaneDistance(point, plane) {
      return raw.pf_geometry_point_plane_distance(point[0], point[1], point[2], point[3] ?? 1, plane[0], plane[1], plane[2], plane[3]);
    },
    frustumContains(eye, target, up, fov, aspect, near, far, point) {
      return (raw.pf_geometry_frustum_contains(eye[0], eye[1], eye[2], target[0], target[1], target[2], up[0], up[1], up[2], fov, aspect, near, far, point[0], point[1], point[2], point[3] ?? 1) | 0) !== 0;
    },
  };

  api.flame = {
    render(width, height, seed = 1, preset = 0, samples = 50000) {
      return raw.pf_flame_render(width | 0, height | 0, seed | 0, preset | 0, samples | 0) | 0;
    },
    preview(surfaceHandle, x, y, scale, seed = 1, preset = 0, samples = 50000) {
      raw.pf_flame_preview(surfaceHandle | 0, x | 0, y | 0, scale | 0, seed | 0, preset | 0, samples | 0);
    },
  };

  api.hq = {
    scale(surfaceHandle, factor = 2) {
      return raw.pf_hq_scale(surfaceHandle | 0, factor | 0) | 0;
    },
  };

  return api;
}

export default loadPixelFoundry;
