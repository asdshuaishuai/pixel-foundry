///|
fn dsl_generator_render_vfx_inspector(
  scene : DslScene,
  generator : DslCompiledGeneratorVfxInspector,
  time : Double,
) -> Unit {
  let effect_index = dsl_generator_int(generator.effect, time, scene)
  let seed = dsl_generator_int(generator.seed, time, scene)
  let effect = match vfx_at(effect_index) {
    Some(value) => value
    None => return
  }
  let milliseconds = dsl_generator_milliseconds(time)
  let frame = match render_vfx(effect, milliseconds, seed) {
    Some(value) => value
    None => return
  }
  let card = scene.surface
  creature_lab_background(card, 260)
  let dim = rgb(142, 134, 172)
  let bright = rgb(222, 218, 240)
  let accent = rgb(246, 202, 96)
  let hot = rgb(255, 126, 92)
  ignore(draw_text(card, 8, 5, "VFX - " + effect.name, dim, 1))
  ignore(draw_text(card, 8, 15, "COLOUR", dim, 1))
  ignore(draw_text(card, 248, 15, "EMISSION", dim, 1))
  vfx_blit_composited(
    card,
    frame.field,
    48,
    24,
    160,
    120,
    rgb(18, 16, 32),
    vfx_light_scale(effect),
    vfx_effect_glow_color(effect),
    false,
  )
  vfx_light_view_scaled(card, frame.field, 288, 24, 160, 120)
  let bar_x = 8
  let bar_y = 232
  let bar_w = 464
  card.fill_rect(bar_x, bar_y, bar_w, 1, rgb(62, 54, 96))
  for event in vfx_events(effect) {
    let x = bar_x +
      (event.time_ms.to_double() * bar_w.to_double() / effect.duration_ms.to_double()).to_int()
    card.fill_rect(x, bar_y - 3, 1, 7, accent)
  }
  let cycle_ms = if effect.looping {
    milliseconds % effect.duration_ms.to_double()
  } else {
    milliseconds
  }
  let cursor = bar_x +
    (cycle_ms * bar_w.to_double() / effect.duration_ms.to_double()).to_int()
  card.fill_rect(cursor, bar_y - 5, 1, 9, hot)
  let tick_time = (cycle_ms * effect.fps.to_double() / 1000.0).floor() *
    1000.0 /
    effect.fps.to_double()
  let event_name = vfx_event_name(effect, tick_time)
  let facts = "T" +
    frame.tick.to_string() +
    " " +
    event_name +
    " FX " +
    frame.field.fx_pixels.to_string() +
    " L " +
    frame.field.light_sum.to_string() +
    " C " +
    frame.field.unique_colors.to_string() +
    " S" +
    frame.seed.to_string()
  ignore(draw_text(card, 8, 244, facts, bright, 1))
  let metadata = effect.category +
    "  " +
    effect.duration_ms.to_string() +
    "MS  " +
    effect.fps.to_string() +
    "FPS  SOURCE " +
    effect.source_width.to_string() +
    "X" +
    effect.source_height.to_string()
  ignore(draw_text(card, 8, 266, metadata, dim, 1))
}
