///|
fn dsl_creature_render_action_card(
  scene : DslScene,
  generator : DslCompiledGeneratorCreature,
  creature : Creature,
  time : Double,
) -> Unit {
  let action_name = dsl_generator_enum_name(generator.action, time, scene)
  let action = match dsl_creature_action(action_name) {
    Some(value) => value
    None => return
  }
  let style = CreatureStyle::make(
    dsl_generator_int(generator.style, time, scene),
    dsl_generator_int(generator.tones, time, scene),
  )
  let yaw_milli = @math.floor(
    dsl_generator_eval(generator.yaw, time, scene) * 17.453292519943295 + 0.5,
  ).to_int()
  let yaw = yaw_milli.to_double() * 0.001
  let status = dsl_generator_int(generator.status, time, scene)
  let status_intensity = dsl_generator_eval(
    generator.status_intensity,
    time,
    scene,
  )
  let milliseconds = dsl_generator_milliseconds(time)
  let frame = match render_creature_action_with_status(
    creature,
    action,
    milliseconds,
    yaw,
    1,
    style,
    status,
    status_intensity,
  ) {
    Some(value) => value
    None => return
  }
  let surface = scene.surface
  let ground = 118
  creature_lab_background(surface, ground)
  let dim = rgb(142, 134, 172)
  let bright = rgb(222, 218, 240)
  let accent = rgb(246, 202, 96)
  let hot = rgb(255, 126, 92)
  let title = "05 ACTION - " + creature.name + " - " + action.name
  ignore(draw_text(surface, 8, 5, title, dim, 1))
  let status_text = "STATUS " + creature_action_status_name(frame.status)
  ignore(
    draw_text(
      surface,
      312 - text_width(status_text, 1),
      5,
      status_text,
      accent,
      1,
    ),
  )
  let field = frame.field
  let target = frame.target_field
  let actor_x = 72 - field.width
  let actor_y = ground - field.height * 2 + 1
  let target_x = 190 - target.width
  let target_y = ground - target.height * 2 + 1
  creature_ground_shadow(surface, 72, ground + 1, field.width / 2)
  creature_ground_shadow(surface, 190, ground + 1, target.width / 2)
  creature_blit(surface, field, actor_x, actor_y, 2)
  creature_action_blit_sheared(
    surface,
    target,
    target_x,
    target_y,
    2,
    frame.sample.target.angle,
    frame.sample.target.shiver,
  )
  ignore(draw_text_centered(surface, 72, ground + 6, "ATTACKER", dim, 1))
  ignore(draw_text_centered(surface, 190, ground + 6, "TARGET", dim, 1))
  creature_action_light_view(surface, field, 312 - field.width, 18)
  ignore(draw_text(surface, 312 - field.width, 10, "EMISSION", dim, 1))
  let bones = creature_project(creature, frame.sample.pose, yaw, 1)
  let (anchor_x, anchor_y, _) = creature_anchor(
    bones,
    action.anchor_bone,
    action.anchor_t,
    action.anchor_side,
  )
  let cross_x = actor_x + anchor_x.to_int() * 2
  let cross_y = actor_y + anchor_y.to_int() * 2
  ignore(draw_line(surface, cross_x - 4, cross_y, cross_x + 4, cross_y, hot))
  ignore(draw_line(surface, cross_x, cross_y - 4, cross_x, cross_y + 4, hot))
  let bar_x = 8
  let bar_y = 140
  let bar_w = 304
  let contact_x = bar_x + action.contact_tick * bar_w / action.ticks
  let freeze_x = bar_x +
    (action.contact_tick + action.freeze_ticks + 1) * bar_w /
    action.ticks
  surface.fill_rect(bar_x, bar_y, contact_x - bar_x, 4, rgb(66, 72, 156))
  surface.fill_rect(contact_x, bar_y, freeze_x - contact_x, 4, rgb(204, 52, 56))
  surface.fill_rect(freeze_x, bar_y, bar_x + bar_w - freeze_x, 4, rgb(248, 202, 88))
  let cursor_x = bar_x + frame.sample.raw_tick * bar_w / action.ticks
  surface.fill_rect(cursor_x, bar_y - 2, 1, 8, bright)
  ignore(draw_text(surface, bar_x, bar_y - 11, "WIND          HIT          RECOVER", dim, 1))
  let phase = creature_action_phase_name(frame.sample.phase)
  let facts = "TICK " +
    frame.sample.raw_tick.to_string() +
    "/" +
    action.ticks.to_string() +
    "  " +
    phase +
    "  FREEZE " +
    frame.sample.freeze_remaining.to_string() +
    "  FX " +
    field.fx_pixels.to_string() +
    "  LIGHT " +
    field.light_sum.to_string()
  ignore(draw_text(surface, 8, 149, facts, bright, 1))
  let reaction = "TARGET AGE " +
    frame.sample.target.age.to_string() +
    "  PUSH " +
    creature_hundredths(frame.sample.target.push) +
    "  ANGLE " +
    creature_hundredths(frame.sample.target.angle) +
    "  FLASH " +
    creature_hundredths(frame.sample.target.flash)
  ignore(draw_text(surface, 8, 160, reaction, accent, 1))
}

///|
fn dsl_creature_render_effect_card(
  scene : DslScene,
  generator : DslCompiledGeneratorCreature,
  time : Double,
) -> Unit {
  let effect_name = dsl_generator_enum_name(generator.effect, time, scene)
  let effect = match dsl_creature_effect(effect_name) {
    Some(value) => value
    None => return
  }
  let seed = dsl_generator_int(generator.seed, time, scene)
  let milliseconds = dsl_generator_milliseconds(time)
  let frame = match render_creature_effect(effect, milliseconds, seed) {
    Some(value) => value
    None => return
  }
  let surface = scene.surface
  creature_lab_background(surface, 142)
  let dim = rgb(142, 134, 172)
  let bright = rgb(222, 218, 240)
  let accent = rgb(246, 202, 96)
  let hot = rgb(255, 126, 92)
  ignore(draw_text(surface, 8, 5, "06 EFFECT - " + effect.name, dim, 1))
  ignore(draw_text(surface, 8, 15, "COLOUR", dim, 1))
  ignore(draw_text(surface, 176, 15, "EMISSION", dim, 1))
  creature_blit(surface, frame.field, 8, 24, 1)
  creature_action_light_view(surface, frame.field, 176, 24)
  let bar_x = 8
  let bar_y = 151
  let bar_w = 304
  surface.fill_rect(bar_x, bar_y, bar_w, 1, rgb(62, 54, 96))
  for event in effect.events {
    let x = bar_x +
      (event.time_ms.to_double() * bar_w.to_double() / effect.duration_ms.to_double()).to_int()
    surface.fill_rect(x, bar_y - 3, 1, 7, accent)
  }
  let cursor = bar_x +
    (milliseconds * bar_w.to_double() / effect.duration_ms.to_double()).to_int()
  surface.fill_rect(cursor, bar_y - 5, 1, 9, hot)
  let event_name = creature_effect_event_name(
    effect,
    frame.tick.to_double() * 1000.0 / effect.fps.to_double(),
  )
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
  ignore(draw_text(surface, 8, 160, facts, bright, 1))
}
