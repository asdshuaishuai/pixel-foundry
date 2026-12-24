// Focused raw adapters for Art, Creature and VFX invariant tests. These are
// deliberately private to engine/scripts; the public package only exposes pf.dsl.
import { nativeSurfacePixels, nativeSurfaceSize, readUtf8 } from './raw-test-utils.mjs';

export function createRawArtApi({ raw, memory }) {
  let paletteLength = 16;
  const size = () => ({ width: raw.pf_art_size() | 0, height: raw.pf_art_height() | 0 });
  return {
    render(profile = 0, variant = 0, timeMs = 0) {
      const tier = profile | 0;
      if (!(raw.pf_art_render(tier, variant | 0, Number(timeMs) || 0) | 0)) {
        throw new RangeError('art.render profile must be 0, 1, or 2');
      }
      paletteLength = 16 << tier;
      return size();
    },
    size,
    pixels() {
      const { width, height } = size();
      return new Uint8ClampedArray(memory.buffer, raw.pf_art_pixels(), width * height * 4);
    },
    indices() {
      const { width, height } = size();
      return new Uint8Array(memory.buffer, raw.pf_art_indices(), width * height);
    },
    palette() {
      return new Uint32Array(memory.buffer, raw.pf_art_palette(), paletteLength);
    },
  };
}

export function createRawCreatureApi({ raw, memory }) {
  let materials = 0;
  const yawMilliRadians = (degrees) => Math.round((Number(degrees) || 0) * Math.PI / 0.18);
  const name = (pointer) => readUtf8(memory, pointer, raw.pf_creature_name_len() | 0);
  const actionName = (pointer) => readUtf8(memory, pointer, raw.pf_creature_action_name_len() | 0);
  const effectName = (pointer) => readUtf8(memory, pointer, raw.pf_creature_effect_name_len() | 0);
  const size = () => ({ width: raw.pf_creature_width() | 0, height: raw.pf_creature_height() | 0 });
  const actionSize = () => ({ width: raw.pf_creature_action_width() | 0, height: raw.pf_creature_action_height() | 0 });
  const actionTargetSize = () => ({ width: raw.pf_creature_action_target_width() | 0, height: raw.pf_creature_action_target_height() | 0 });
  const effectSize = () => ({ width: raw.pf_creature_effect_width() | 0, height: raw.pf_creature_effect_height() | 0 });
  const pixels = () => {
    const { width, height } = size();
    return new Uint8ClampedArray(memory.buffer, raw.pf_creature_pixels(), width * height * 4);
  };
  const indices = () => {
    const { width, height } = size();
    return new Uint8Array(memory.buffer, raw.pf_creature_indices(), width * height);
  };
  const actionPixels = () => {
    const { width, height } = actionSize();
    return new Uint8ClampedArray(memory.buffer, raw.pf_creature_action_pixels(), width * height * 4);
  };
  const actionIndices = () => {
    const { width, height } = actionSize();
    return new Uint8Array(memory.buffer, raw.pf_creature_action_indices(), width * height);
  };
  const actionTargetPixels = () => {
    const { width, height } = actionTargetSize();
    return new Uint8ClampedArray(memory.buffer, raw.pf_creature_action_target_pixels(), width * height * 4);
  };
  const effectPixels = () => {
    const { width, height } = effectSize();
    return new Uint8ClampedArray(memory.buffer, raw.pf_creature_effect_pixels(), width * height * 4);
  };
  const effectIndices = () => {
    const { width, height } = effectSize();
    return new Uint8Array(memory.buffer, raw.pf_creature_effect_indices(), width * height);
  };
  return {
    count: () => raw.pf_creature_count() | 0,
    clipCount: (creature = 0) => raw.pf_creature_clip_count(creature | 0) | 0,
    clipMs: (creature = 0, clip = 0) => raw.pf_creature_clip_ms(creature | 0, clip | 0) | 0,
    name: (creature = 0) => name(raw.pf_creature_name_ptr(creature | 0)),
    clipName: (creature = 0, clip = 0) => name(raw.pf_creature_clip_name_ptr(creature | 0, clip | 0)),
    frame({ creature = 0, clip = 0, phase = 0, yaw = 0, scale = 1, style = 7, tones = 5 } = {}) {
      if (!(raw.pf_creature_frame(
        creature | 0, clip | 0, Math.round((Number(phase) || 0) * 1000), yawMilliRadians(yaw),
        scale | 0, style | 0, tones | 0,
      ) | 0)) throw new RangeError('creature.frame rejected the creature, clip or size');
      materials = raw.pf_creature_materials(creature | 0) | 0;
      return size();
    },
    size,
    pixels,
    indices,
    palette: () => new Uint32Array(memory.buffer, raw.pf_creature_palette(), materials * 5),
    renderLab({ creature = 0, clip = 0, style = 5, tones = 5, yaw = 0, timeMs = 0 } = {}) {
      if (!(raw.pf_creature_render_lab(
        creature | 0, clip | 0, style | 0, tones | 0, yawMilliRadians(yaw), Number(timeMs) || 0,
      ) | 0)) throw new RangeError('creature.renderLab rejected the creature or clip');
    },
    renderSheets({ creature = 0, clip = 0, style = 5, tones = 5 } = {}) {
      if (!(raw.pf_creature_render_sheets(creature | 0, clip | 0, style | 0, tones | 0) | 0)) {
        throw new RangeError('creature.renderSheets rejected the creature or clip');
      }
    },
    actionCount: () => raw.pf_creature_action_count() | 0,
    actionCreature: (action = 0) => raw.pf_creature_action_creature(action | 0) | 0,
    actionMs: (action = 0) => raw.pf_creature_action_ms(action | 0) | 0,
    actionName: (action = 0) => actionName(raw.pf_creature_action_name_ptr(action | 0)),
    actionFrame({ creature = 0, action = 0, timeMs = 0, yaw = 0, scale = 1, style = 7, tones = 5, status = 0, statusIntensity = 0 } = {}) {
      if (!(raw.pf_creature_action_frame(
        creature | 0, action | 0, Number(timeMs) || 0, yawMilliRadians(yaw), scale | 0,
        style | 0, tones | 0, status | 0, Math.round((Number(statusIntensity) || 0) * 1000),
      ) | 0)) throw new RangeError('creature.actionFrame rejected the creature, action or size');
      materials = raw.pf_creature_materials(creature | 0) | 0;
      return actionSize();
    },
    actionSize,
    actionPixels,
    actionIndices,
    actionPalette: () => new Uint32Array(memory.buffer, raw.pf_creature_action_palette(), (raw.pf_creature_action_materials() | 0) * 5),
    actionLight: () => {
      const { width, height } = actionSize();
      return new Uint8Array(memory.buffer, raw.pf_creature_action_light(), width * height);
    },
    actionDebug: () => new Int32Array(memory.buffer, raw.pf_creature_action_debug(), 18),
    actionTargetSize,
    actionTargetPixels,
    actionTargetIndices: () => {
      const { width, height } = actionTargetSize();
      return new Uint8Array(memory.buffer, raw.pf_creature_action_target_indices(), width * height);
    },
    actionTargetPalette: () => new Uint32Array(memory.buffer, raw.pf_creature_action_target_palette(), (raw.pf_creature_action_target_materials() | 0) * 5),
    actionTargetLight: () => {
      const { width, height } = actionTargetSize();
      return new Uint8Array(memory.buffer, raw.pf_creature_action_target_light(), width * height);
    },
    renderActionLab({ creature = 0, action = 0, style = 5, tones = 5, yaw = 0, timeMs = 0, status = 0, statusIntensity = 0 } = {}) {
      if (!(raw.pf_creature_action_render_lab(
        creature | 0, action | 0, style | 0, tones | 0, yawMilliRadians(yaw), Number(timeMs) || 0,
        status | 0, Math.round((Number(statusIntensity) || 0) * 1000),
      ) | 0)) throw new RangeError('creature.renderActionLab rejected the creature or action');
    },
    effectCount: () => raw.pf_creature_effect_count() | 0,
    effectName: (effect = 0) => effectName(raw.pf_creature_effect_name_ptr(effect | 0)),
    effectDurationMs: (effect = 0) => raw.pf_creature_effect_duration_ms(effect | 0) | 0,
    effectFps: (effect = 0) => raw.pf_creature_effect_fps(effect | 0) | 0,
    effectEventCount: (effect = 0) => raw.pf_creature_effect_event_count(effect | 0) | 0,
    effectEventName: (effect = 0, event = 0) => effectName(raw.pf_creature_effect_event_name_ptr(effect | 0, event | 0)),
    effectEventTimeMs: (effect = 0, event = 0) => raw.pf_creature_effect_event_time_ms(effect | 0, event | 0) | 0,
    effectFrame({ effect = 0, timeMs = 0, seed = 17 } = {}) {
      if (!(raw.pf_creature_effect_frame(effect | 0, Number(timeMs) || 0, seed | 0) | 0)) {
        throw new RangeError('creature.effectFrame rejected the effect');
      }
      return effectSize();
    },
    effectSize,
    effectPixels,
    effectIndices,
    effectPalette: () => new Uint32Array(memory.buffer, raw.pf_creature_effect_palette(), (raw.pf_creature_effect_materials() | 0) * 5),
    effectLight: () => {
      const { width, height } = effectSize();
      return new Uint8Array(memory.buffer, raw.pf_creature_effect_light(), width * height);
    },
    effectDebug: () => new Int32Array(memory.buffer, raw.pf_creature_effect_debug(), 6),
    renderEffectLab({ effect = 0, timeMs = 0, seed = 17 } = {}) {
      if (!(raw.pf_creature_effect_render_lab(effect | 0, Number(timeMs) || 0, seed | 0) | 0)) {
        throw new RangeError('creature.renderEffectLab rejected the effect');
      }
    },
    cardPixels: (card) => nativeSurfacePixels(raw, memory, card),
    cardSize: (card) => nativeSurfaceSize(raw, card),
  };
}

export function createRawVfxApi({ raw, memory }) {
  const name = (pointer) => readUtf8(memory, pointer, raw.pf_vfx_name_len() | 0);
  const category = (pointer) => readUtf8(memory, pointer, raw.pf_vfx_category_len() | 0);
  const size = () => ({ width: raw.pf_vfx_width() | 0, height: raw.pf_vfx_height() | 0 });
  const pixels = () => {
    const { width, height } = size();
    return new Uint8ClampedArray(memory.buffer, raw.pf_vfx_pixels(), width * height * 4);
  };
  const fieldDisplay = () => {
    const { width, height } = size();
    return new Uint32Array(memory.buffer, raw.pf_vfx_field_display(), width * height);
  };
  return {
    count: () => raw.pf_vfx_count() | 0,
    name: (effect = 0) => name(raw.pf_vfx_name_ptr(effect | 0)),
    category: (effect = 0) => category(raw.pf_vfx_category_ptr(effect | 0)),
    kind: (effect = 0) => raw.pf_vfx_kind(effect | 0) | 0,
    variant: (effect = 0) => raw.pf_vfx_variant(effect | 0) | 0,
    durationMs: (effect = 0) => raw.pf_vfx_duration_ms(effect | 0) | 0,
    fps: (effect = 0) => raw.pf_vfx_fps(effect | 0) | 0,
    loop: (effect = 0) => (raw.pf_vfx_loop(effect | 0) | 0) !== 0,
    sourceWidth: (effect = 0) => raw.pf_vfx_source_width(effect | 0) | 0,
    sourceHeight: (effect = 0) => raw.pf_vfx_source_height(effect | 0) | 0,
    eventCount: (effect = 0) => raw.pf_vfx_event_count(effect | 0) | 0,
    eventName: (effect = 0, event = 0) => name(raw.pf_vfx_event_name_ptr(effect | 0, event | 0)),
    eventTimeMs: (effect = 0, event = 0) => raw.pf_vfx_event_time_ms(effect | 0, event | 0) | 0,
    frame({ effect = 0, timeMs = 0, seed = 17 } = {}) {
      if (!(raw.pf_vfx_frame(effect | 0, Number(timeMs) || 0, seed | 0) | 0)) {
        throw new RangeError('vfx.frame rejected the effect');
      }
      return size();
    },
    frameAt({ effect = 0, timeMs = 0, seed = 17, scale = 1 } = {}) {
      if (scale !== 1 && scale !== 2) throw new RangeError('vfx.frameAt scale must be 1 or 2');
      if (!(raw.pf_vfx_frame_at(effect | 0, Number(timeMs) || 0, seed | 0, scale) | 0)) {
        throw new RangeError('vfx.frameAt rejected the effect or scale');
      }
      return size();
    },
    size,
    pixels,
    displayPixels: () => {
      const { width, height } = size();
      return new Uint8ClampedArray(memory.buffer, raw.pf_vfx_display_pixels(), width * height * 4);
    },
    fieldDisplay: typeof raw.pf_vfx_field_display === 'function' ? fieldDisplay : () => { throw new Error('VFX WASM predates pf_vfx_field_display'); },
    generation: typeof raw.pf_vfx_generation === 'function' ? () => raw.pf_vfx_generation() | 0 : () => { throw new Error('VFX WASM predates pf_vfx_generation'); },
    indices: () => {
      const { width, height } = size();
      return new Uint8Array(memory.buffer, raw.pf_vfx_indices(), width * height);
    },
    coverage: () => {
      const { width, height } = size();
      return new Uint8Array(memory.buffer, raw.pf_vfx_coverage(), width * height);
    },
    palette: () => new Uint32Array(memory.buffer, raw.pf_vfx_palette(), (raw.pf_vfx_materials() | 0) * 5),
    light: () => {
      const { width, height } = size();
      return new Uint8Array(memory.buffer, raw.pf_vfx_light(), width * height);
    },
    debug: () => new Int32Array(memory.buffer, raw.pf_vfx_debug(), 11),
    renderLab({ effect = 0, timeMs = 0, seed = 17 } = {}) {
      if (!(raw.pf_vfx_render_lab(effect | 0, Number(timeMs) || 0, seed | 0) | 0)) {
        throw new RangeError('vfx.renderLab rejected the effect');
      }
    },
    setClarity: (mode = 0) => raw.pf_vfx_set_clarity(mode | 0) | 0,
    renderGallery({ ids = [], selected = 0, timeMs = 0, seed = 17 } = {}) {
      const view = new Int32Array(memory.buffer, raw.pf_vfx_gallery_ids(), 15);
      const count = Math.max(0, Math.min(15, ids.length));
      for (let index = 0; index < count; index++) view[index] = ids[index] | 0;
      if (!(raw.pf_vfx_render_gallery(count, selected | 0, Number(timeMs) || 0, seed | 0) | 0)) {
        throw new RangeError('vfx.renderGallery rejected the selection');
      }
    },
    cardPixels: (card) => nativeSurfacePixels(raw, memory, card),
    cardSize: (card) => nativeSurfaceSize(raw, card),
  };
}
