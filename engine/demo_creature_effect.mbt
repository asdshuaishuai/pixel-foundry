///|
/// Effect lab card: indexed colour, independent emission and named-event
/// timeline for the pure 30 fps effect library.
let g_creature_effect : Surface = Surface::new(320, 170)

///|
fn creature_effect_event_name(effect : CreatureEffect, time_ms : Double) -> String {
  let mut name = "CHARGE"
  for event in effect.events {
    if event.time_ms.to_double() <= time_ms {
      name = event.name
    }
  }
  name
}

///|
fn creature_paint_effect(
  effect : CreatureEffect,
  frame : CreatureEffectFrame,
  time_ms : Double,
) -> Unit {
  let card = g_creature_effect
  creature_lab_background(card, 142)
  let dim = rgb(142, 134, 172)
  let bright = rgb(222, 218, 240)
  let accent = rgb(246, 202, 96)
  let hot = rgb(255, 126, 92)
  let title = "06 EFFECT - " + effect.name
  ignore(draw_text(card, 8, 5, title, dim, 1))
  ignore(draw_text(card, 8, 15, "COLOUR", dim, 1))
  ignore(draw_text(card, 176, 15, "EMISSION", dim, 1))
  creature_blit(card, frame.field, 8, 24, 1)
  creature_action_light_view(card, frame.field, 176, 24)
  let bar_x = 8
  let bar_y = 151
  let bar_w = 304
  card.fill_rect(bar_x, bar_y, bar_w, 1, rgb(62, 54, 96))
  for event in effect.events {
    let x = bar_x + (event.time_ms.to_double() * bar_w.to_double() / effect.duration_ms.to_double()).to_int()
    card.fill_rect(x, bar_y - 3, 1, 7, accent)
  }
  let cursor = bar_x + (time_ms * bar_w.to_double() / effect.duration_ms.to_double()).to_int()
  card.fill_rect(cursor, bar_y - 5, 1, 9, hot)
  let event_name = creature_effect_event_name(effect, frame.tick.to_double() * 1000.0 / effect.fps.to_double())
  let facts = "TICK " +
    frame.tick.to_string() +
    "  " +
    event_name +
    "  FX " +
    frame.field.fx_pixels.to_string() +
    "  LIGHT " +
    frame.field.light_sum.to_string() +
    "  SEED " +
    frame.seed.to_string()
  ignore(draw_text(card, 8, 160, facts, bright, 1))
}
