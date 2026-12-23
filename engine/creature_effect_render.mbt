///|
/// Pure effect renderer. A frame is a function of effect id, seed and 30 fps
/// tick only; no mutable particle state is advanced between calls.
pub fn render_creature_effect(
  effect : CreatureEffect,
  time_ms : Double,
  seed : Int32,
) -> CreatureEffectFrame? {
  let field = match creature_acquire_field(CREATURE_EFFECT_WIDTH, CREATURE_EFFECT_HEIGHT) {
    None => return None
    Some(value) => value
  }
  creature_effect_clear(field)
  let milliseconds = if time_ms.is_finite() && time_ms > 0.0 { time_ms } else { 0.0 }
  let tick = (milliseconds * effect.fps.to_double() / 1000.0).floor().to_int()
  if milliseconds < effect.duration_ms.to_double() {
    let time = tick.to_double() / effect.fps.to_double()
    let palette = creature_effect_palette()
    if effect.kind == 0 {
      creature_effect_hit_spark(field, palette, time, seed)
    } else if effect.kind == 1 {
      creature_effect_sword_slash(field, palette, time, seed)
    } else if effect.kind == 2 {
      creature_effect_shield_block(field, palette, time, seed)
    } else if effect.kind == 3 {
      creature_effect_frost_nova(field, palette, time, seed)
    } else if effect.kind == 4 {
      creature_effect_lightning(field, palette, time, seed)
    } else if effect.kind == 5 {
      creature_effect_fire_pillar(field, palette, time, seed)
    }
  }
  field.unique_colors = creature_count_colors(field, creature_effect_palette().length() * CREATURE_RAMP_STOPS)
  Some({ field, effect, tick, seed })
}
