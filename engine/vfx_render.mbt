///|
/// Public canonical 1× renderer: loops wrap on their canonical tick and
/// one-shots are empty at/after their declared duration.
pub fn render_vfx(effect : VfxEffect, time_ms : Double, seed : Int32) -> VfxFrame? {
  render_vfx_at(effect, time_ms, seed, 1)
}

///|
/// Gallery-aware renderer. `scale` 2 allocates a 320×240 field for the
/// target-scaled recipe families; native pixel-art fallbacks stay canonical.
fn render_vfx_at(effect : VfxEffect, time_ms : Double, seed : Int32, scale : Int32) -> VfxFrame? {
  let s = if scale > 1 && vfx_effect_hd(effect) { scale } else { 1 }
  let field = match creature_acquire_field(VFX_WIDTH * s, VFX_HEIGHT * s) {
    None => return None
    Some(value) => value
  }
  creature_effect_clear(field)
  vfx_source_reset()
  vfx_set_canvas_scale(1)
  let milliseconds = if time_ms.is_finite() && time_ms > 0.0 { time_ms } else { 0.0 }
  let raw_tick = (milliseconds * effect.fps.to_double() / 1000.0 + 0.0000001).floor().to_int()
  if !effect.looping && milliseconds >= effect.duration_ms.to_double() {
    field.unique_colors = 0
    return Some({ field, effect, tick: raw_tick, seed })
  }
  vfx_set_target(field.width, field.height)
  let cycle_ms = if effect.looping {
    milliseconds % effect.duration_ms.to_double()
  } else {
    milliseconds
  }
  let tick = (cycle_ms * effect.fps.to_double() / 1000.0 + 0.0000001).floor().to_int()
  let time = tick.to_double() / effect.fps.to_double()
  let phase = time * 1000.0 / effect.duration_ms.to_double()
  let palette = vfx_effect_palette(effect)
  if vfx_hd_target() && (effect.kind == 6 || effect.kind == 17 || effect.kind == 18 || effect.kind == 19) {
    vfx_set_canvas_scale(2)
  }
  if effect.kind == 0 {
    vfx_fx_moves(field, palette, time, phase, seed, effect.variant)
  } else if effect.kind == 1 {
    vfx_fx_fire(field, palette, time, phase, seed, effect.variant)
  } else if effect.kind == 2 {
    vfx_fx_explosions(field, palette, time, phase, seed, effect.variant)
  } else if effect.kind == 3 {
    vfx_fx_water(field, palette, time, phase, seed, effect.variant)
  } else if effect.kind == 4 {
    vfx_fx_ice(field, palette, time, phase, seed, effect.variant)
  } else if effect.kind == 5 {
    vfx_fx_lightning(field, palette, time, phase, seed, effect.variant)
  } else if effect.kind == 6 {
    vfx_fx_scifi(field, palette, time, phase, seed, effect.variant)
  } else if effect.kind == 7 {
    vfx_fx_melee(field, palette, time, phase, seed, effect.variant)
  } else if effect.kind == 8 {
    vfx_fx_impacts(field, palette, time, phase, seed, effect.variant)
  } else if effect.kind == 9 {
    vfx_fx_projectiles(field, palette, time, phase, seed, effect.variant)
  } else if effect.kind == 10 {
    vfx_fx_spawn(field, palette, time, phase, seed, effect.variant)
  } else if effect.kind == 11 {
    vfx_fx_arcane(field, palette, time, phase, seed, effect.variant)
  } else if effect.kind == 12 {
    vfx_fx_holy(field, palette, time, phase, seed, effect.variant)
  } else if effect.kind == 13 {
    vfx_fx_shadow(field, palette, time, phase, seed, effect.variant)
  } else if effect.kind == 14 {
    vfx_fx_status(field, palette, time, phase, seed, effect.variant)
  } else if effect.kind == 15 {
    vfx_fx_nature(field, palette, time, phase, seed, effect.variant)
  } else if effect.kind == 16 {
    vfx_fx_weather(field, palette, time, phase, seed, effect.variant)
  } else if effect.kind == 17 {
    vfx_fx_ui(field, palette, time, phase, seed, effect.variant)
  } else if effect.kind == 18 {
    vfx_fx_pickups(field, palette, time, phase, seed, effect.variant)
  } else if effect.kind == 19 {
    vfx_fx_transitions(field, palette, time, phase, seed, effect.variant)
  } else {
    vfx_render_critters(field, palette, time, phase, seed, effect.variant)
  }
  field.unique_colors = creature_count_colors(field, palette.length() * CREATURE_RAMP_STOPS)
  vfx_source_reset()
  vfx_set_canvas_scale(1)
  vfx_set_target(VFX_WIDTH, VFX_HEIGHT)
  Some({ field, effect, tick: raw_tick, seed })
}
