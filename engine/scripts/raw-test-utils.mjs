// Internal raw-WASM utilities for Node contract scripts. This module is not
// exported by either npm package and intentionally exposes no rendering facade.
import { loadRawPixelFoundry } from '../wasm-pkg/index.js';

export const loadRaw = (source) => loadRawPixelFoundry(source);

export const rgba = (r, g, b, a = 255) => (
  ((a & 255) << 24) | ((b & 255) << 16) | ((g & 255) << 8) | (r & 255)
) >>> 0;

export const readUtf8 = (memory, pointer, length) => (
  new TextDecoder().decode(new Uint8Array(memory.buffer, pointer, length))
);

export const surfaceSize = (raw, memory, handle) => {
  const width = raw.pf_surface_width(handle | 0) | 0;
  const height = raw.pf_surface_height(handle | 0) | 0;
  if (width <= 0 || height <= 0) throw new Error(`invalid surface handle ${handle}`);
  return { width, height };
};

export const surfacePixels = (raw, memory, handle) => {
  const { width, height } = surfaceSize(raw, memory, handle);
  return new Uint8ClampedArray(memory.buffer, raw.pf_surface_pixels(handle | 0), width * height * 4);
};

export const NATIVE_SURFACES = {
  scene: ['pf_scene_size', 'pf_scene_height', 'pf_scene_pixels'],
  lab: ['pf_lab_size', 'pf_lab_height', 'pf_lab_pixels'],
  tokens: ['pf_tokens_size', 'pf_tokens_height', 'pf_tokens_pixels'],
  forge: ['pf_forge_size', 'pf_forge_height', 'pf_forge_pixels'],
  rig: ['pf_rig_size', 'pf_rig_height', 'pf_rig_pixels'],
  blend: ['pf_blend_size', 'pf_blend_height', 'pf_blend_pixels'],
  pattern: ['pf_pattern_size', 'pf_pattern_height', 'pf_pattern_pixels'],
  snapshot: ['pf_snapshot_size', 'pf_snapshot_height', 'pf_snapshot_pixels'],
  timeline: ['pf_timeline_size', 'pf_timeline_height', 'pf_timeline_pixels'],
  math: ['pf_math_size', 'pf_math_height', 'pf_math_pixels'],
  field: ['pf_field_size', 'pf_field_height', 'pf_field_pixels'],
  warp: ['pf_warp_size', 'pf_warp_height', 'pf_warp_pixels'],
  curve: ['pf_curve_size', 'pf_curve_height', 'pf_curve_pixels'],
  sdf: ['pf_sdf_surface_size', 'pf_sdf_surface_height', 'pf_sdf_surface_pixels'],
  pbr: ['pf_pbr_surface_size', 'pf_pbr_surface_height', 'pf_pbr_surface_pixels'],
  transmittance: ['pf_transmittance_surface_size', 'pf_transmittance_surface_height', 'pf_transmittance_surface_pixels'],
  fourier: ['pf_fourier_surface_size', 'pf_fourier_surface_height', 'pf_fourier_surface_pixels'],
  grammar: ['pf_grammar_surface_size', 'pf_grammar_surface_height', 'pf_grammar_surface_pixels'],
  grid: ['pf_grid_surface_size', 'pf_grid_surface_height', 'pf_grid_surface_pixels'],
  geometry: ['pf_geometry_surface_size', 'pf_geometry_surface_height', 'pf_geometry_surface_pixels'],
  flame: ['pf_flame_surface_size', 'pf_flame_surface_height', 'pf_flame_surface_pixels'],
  hq: ['pf_hq_surface_size', 'pf_hq_surface_height', 'pf_hq_surface_pixels'],
  studio: ['pf_studio_size', 'pf_studio_height', 'pf_studio_pixels'],
  gallery: ['pf_gallery_size', 'pf_gallery_height', 'pf_gallery_pixels'],
  orrery: ['pf_orrery_size', 'pf_orrery_height', 'pf_orrery_pixels'],
  physics: ['pf_physics_size', 'pf_physics_height', 'pf_physics_pixels'],
  atmosphere: ['pf_atmosphere_size', 'pf_atmosphere_height', 'pf_atmosphere_pixels'],
  solar: ['pf_solar_size', 'pf_solar_height', 'pf_solar_pixels'],
  city: ['pf_city_size', 'pf_city_height', 'pf_city_pixels'],
  blackhole: ['pf_blackhole_size', 'pf_blackhole_height', 'pf_blackhole_pixels'],
  creatureStage: ['pf_creature_stage_size', 'pf_creature_stage_height', 'pf_creature_stage_pixels'],
  creaturePipeline: ['pf_creature_pipeline_size', 'pf_creature_pipeline_height', 'pf_creature_pipeline_pixels'],
  creatureMotion: ['pf_creature_motion_size', 'pf_creature_motion_height', 'pf_creature_motion_pixels'],
  creaturePalette: ['pf_creature_palette_size', 'pf_creature_palette_height', 'pf_creature_palette_pixels'],
  creatureAction: ['pf_creature_action_card_size', 'pf_creature_action_card_height', 'pf_creature_action_card_pixels'],
  creatureEffect: ['pf_creature_effect_card_size', 'pf_creature_effect_card_height', 'pf_creature_effect_card_pixels'],
  vfxGallery: ['pf_vfx_gallery_size', 'pf_vfx_gallery_height', 'pf_vfx_gallery_pixels'],
  vfxStage: ['pf_vfx_card_size', 'pf_vfx_card_height', 'pf_vfx_card_pixels'],
  canvas: ['pf_canvas_width', 'pf_canvas_height', 'pf_canvas_pixels'],
};

export const nativeSurfaceSize = (raw, name) => {
  const entry = NATIVE_SURFACES[name];
  if (!entry) throw new Error(`unknown native surface: ${name}`);
  return { width: raw[entry[0]]() | 0, height: raw[entry[1]]() | 0 };
};

export const nativeSurfacePixels = (raw, memory, name) => {
  const entry = NATIVE_SURFACES[name];
  if (!entry) throw new Error(`unknown native surface: ${name}`);
  const { width, height } = nativeSurfaceSize(raw, name);
  return new Uint8ClampedArray(memory.buffer, raw[entry[2]](), width * height * 4);
};
