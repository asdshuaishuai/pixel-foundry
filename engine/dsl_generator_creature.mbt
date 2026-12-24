///|
fn dsl_creature_index(name : String) -> Int32 {
  if name == "traveler" {
    CREATURE_TRAVELER
  } else if name == "fox" {
    CREATURE_FOX
  } else if name == "bird" {
    CREATURE_BIRD
  } else if name == "koi" {
    CREATURE_KOI
  } else if name == "beetle" {
    CREATURE_BEETLE
  } else if name == "sapling" {
    CREATURE_SAPLING
  } else if name == "serpent" {
    CREATURE_SERPENT
  } else if name == "mirehopper" {
    CREATURE_AMPHIBIAN
  } else if name == "veilwing" {
    CREATURE_MOTH
  } else if name == "gatekeeper" {
    CREATURE_BRUTE
  } else {
    -1
  }
}

///|
fn dsl_creature_clip_index(
  creature : Creature,
  value : DslCompiledEnumExpr,
  time : Double,
  scene : DslScene,
) -> Int32 {
  let name = dsl_generator_enum_name(value, time, scene)
  let native_name = if name == "idle" { "IDLE" } else { "WALK" }
  for i in 0..<creature.clips.length() {
    if creature.clips[i].name == native_name {
      return i
    }
  }
  // Some roster entries name their travelling clip fly/run instead of walk.
  if name == "walk" && creature.clips.length() > 1 {
    return creature.clips.length() - 1
  }
  0
}

///|
fn dsl_creature_action(name : String) -> CreatureAction? {
  let index = if name == "strike" {
    0
  } else if name == "pounce" {
    1
  } else if name == "dive" {
    2
  } else if name == "dash" {
    3
  } else if name == "charge" {
    4
  } else if name == "seed_shot" {
    5
  } else if name == "serpent_strike" {
    6
  } else if name == "croak" {
    7
  } else if name == "wing_slash" {
    8
  } else if name == "ground_slam" {
    9
  } else {
    -1
  }
  let actions = creature_action_library()
  if index < 0 || index >= actions.length() {
    None
  } else {
    Some(actions[index])
  }
}

///|
fn dsl_creature_effect(name : String) -> CreatureEffect? {
  let index = if name == "hit_spark" {
    0
  } else if name == "sword_slash" {
    1
  } else if name == "shield_block" {
    2
  } else if name == "frost_nova" {
    3
  } else if name == "lightning" {
    4
  } else if name == "fire_pillar" {
    5
  } else {
    -1
  }
  let effects = creature_effect_library()
  if index < 0 || index >= effects.length() {
    None
  } else {
    Some(effects[index])
  }
}

///|
fn dsl_creature_paint_stage(
  surface : Surface,
  creature : Creature,
  clip_index : Int32,
  native : CreatureFrame,
  hd : CreatureFrame,
  phase : Double,
  yaw_milli : Int32,
) -> Unit {
  let ground = 124
  creature_lab_background(surface, ground)
  let bright = rgb(222, 218, 240)
  let dim = rgb(142, 134, 172)
  let accent = rgb(246, 202, 96)
  ignore(draw_text(surface, 8, 6, "01 CREATURE STAGE", dim, 1))
  ignore(draw_text(surface, 8, 17, creature.name, accent, 2))
  let motion = creature.clips[clip_index]
  let line1 = "CLIP " + motion.name + "  PHASE " + creature_hundredths(phase)
  let line2 = "YAW " +
    creature_degrees(yaw_milli) +
    " DEG  LOOP " +
    creature_hundredths(motion.loop_seconds()) +
    " S"
  ignore(draw_text(surface, 312 - text_width(line1, 1), 17, line1, bright, 1))
  ignore(draw_text(surface, 312 - text_width(line2, 1), 27, line2, dim, 1))
  let native_w = native.field.width * 2
  let hd_w = hd.field.width
  let native_x = 72 - native_w / 2
  let hd_x = 208 - hd_w / 2
  creature_ground_shadow(surface, 72, ground + 1, native_w / 3)
  creature_ground_shadow(surface, 208, ground + 1, hd_w / 3)
  creature_blit(
    surface,
    native.field,
    native_x,
    ground - native.field.height * 2 + 1,
    2,
  )
  creature_blit(surface, hd.field, hd_x, ground - hd.field.height + 1, 1)
  ignore(draw_text_centered(surface, 72, ground + 7, "1x NATIVE (2x NEAREST)", dim, 1))
  ignore(draw_text_centered(surface, 208, ground + 7, "3x HD RERENDER + AA", dim, 1))
  let field = native.field
  let metrics = "BODY " +
    field.body_pixels.to_string() +
    "  OUTLINE " +
    field.outline_pixels.to_string() +
    "  AA " +
    field.alias_pixels.to_string() +
    "  ORPHANS " +
    field.orphan_pixels.to_string() +
    "  COLORS " +
    field.unique_colors.to_string()
  let bounds = "BOX " +
    field.width.to_string() +
    "x" +
    field.height.to_string() +
    "  INK " +
    (field.max_x - field.min_x + 1).to_string() +
    "x" +
    (field.max_y - field.min_y + 1).to_string()
  ignore(draw_text(surface, 8, 141, metrics, bright, 1))
  ignore(draw_text(surface, 8, 150, bounds, dim, 1))
  ignore(
    draw_text(
      surface,
      312 - text_width("BONES " + creature.bone_count().to_string(), 1),
      150,
      "BONES " + creature.bone_count().to_string(),
      dim,
      1,
    ),
  )
}

///|
fn dsl_creature_paint_pipeline(
  surface : Surface,
  creature : Creature,
  frame : CreatureFrame,
  phase : Double,
) -> Unit {
  creature_lab_background(surface, surface.height)
  let dim = rgb(142, 134, 172)
  let bright = rgb(222, 218, 240)
  let title = "02 PIPELINE - " +
    creature.name +
    " - P" +
    creature_hundredths(phase) +
    " - 10 STAGES"
  ignore(draw_text(surface, 8, 5, title, dim, 1))
  for view in 0..<CREATURE_VIEW_COUNT {
    let column = view % 5
    let row = view / 5
    let tile_x = 5 + column * 63
    let tile_y = 17 + row * 66
    surface.fill_rect(tile_x, tile_y, 61, 51, rgb(20, 18, 36))
    let field = frame.field
    creature_paint_view(
      field,
      frame.ramps,
      view,
      surface,
      tile_x + 30 - field.width / 2,
      tile_y + 50 - field.height,
    )
    ignore(
      draw_text_centered(
        surface,
        tile_x + 30,
        tile_y + 53,
        g_creature_view_names[view],
        bright,
        1,
      ),
    )
  }
}

///|
fn dsl_generator_render_creature(
  scene : DslScene,
  generator : DslCompiledGeneratorCreature,
  time : Double,
) -> Unit {
  let roster = creature_library()
  let creature_index = dsl_creature_index(
    dsl_generator_enum_name(generator.creature, time, scene),
  )
  if creature_index < 0 || creature_index >= roster.length() {
    return
  }
  let creature = roster[creature_index]
  let clip_index = dsl_creature_clip_index(creature, generator.clip, time, scene)
  let style_bits = dsl_generator_int(generator.style, time, scene)
  let tones = dsl_generator_int(generator.tones, time, scene)
  let style = CreatureStyle::make(style_bits, tones)
  let milliseconds = dsl_generator_milliseconds(time)
  if generator.view == 0 {
    let motion = creature.clips[clip_index]
    let phase = motion.phase_at(milliseconds)
    let yaw_milli = @math.floor(
      dsl_generator_eval(generator.yaw, time, scene) * 17.453292519943295 + 0.5,
    ).to_int()
    let yaw = yaw_milli.to_double() * 0.001
    let hd_style = CreatureStyle::make(
      style_bits | CREATURE_STYLE_ANTI_ALIAS,
      tones,
    )
    match render_creature(creature, clip_index, phase, yaw, 1, style) {
      None => ()
      Some(native) =>
        match render_creature(creature, clip_index, phase, yaw, 3, hd_style) {
          None => ()
          Some(hd) =>
            dsl_creature_paint_stage(
              scene.surface,
              creature,
              clip_index,
              native,
              hd,
              phase,
              yaw_milli,
            )
        }
    }
  } else if generator.view == 1 {
    let motion = creature.clips[clip_index]
    let phase = motion.phase_at(milliseconds)
    let yaw_milli = @math.floor(
      dsl_generator_eval(generator.yaw, time, scene) * 17.453292519943295 + 0.5,
    ).to_int()
    let yaw = yaw_milli.to_double() * 0.001
    match render_creature(creature, clip_index, phase, yaw, 1, style) {
      None => ()
      Some(frame) =>
        dsl_creature_paint_pipeline(scene.surface, creature, frame, phase)
    }
  } else if generator.view == 2 {
    dsl_creature_render_motion_sheet(scene.surface, creature, clip_index, style)
  } else if generator.view == 3 {
    dsl_creature_render_palette_sheet(scene.surface, creature, clip_index, style)
  } else if generator.view == 4 {
    dsl_creature_render_action_card(scene, generator, creature, time)
  } else {
    dsl_creature_render_effect_card(scene, generator, time)
  }
}
