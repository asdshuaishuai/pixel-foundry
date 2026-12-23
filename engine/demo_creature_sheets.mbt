///|
/// Repaint the motion sheet: the clip's eight loop frames in two rows and an
/// eight-step turnaround underneath, all at native scale.
fn creature_paint_motion(creature : Creature, clip_index : Int32, style : CreatureStyle) -> Unit {
  let card = g_creature_motion
  creature_lab_background(card, card.height)
  let dim = rgb(142, 134, 172)
  let motion = creature.clips[clip_index]
  let title = "03 MOTION - " +
    motion.name +
    " - 8F - " +
    creature_hundredths(motion.loop_seconds()) +
    "S - TURN 0..315"
  ignore(draw_text(card, 8, 4, title, dim, 1))
  let frames = if motion.frames < 1 { 1 } else { motion.frames }
  for index in 0..<8 {
    let phase = index.to_double() / frames.to_double()
    match render_creature(creature, clip_index, phase, 0.0, 1, style) {
      None => ()
      Some(frame) => {
        let column = index % 4
        let row = index / 4
        let base_y = 54 + row * 45
        card.fill_rect(column * 80 + 2, base_y + 1, 76, 1, rgb(62, 54, 96))
        creature_blit(
          card,
          frame.field,
          36 + column * 80 - frame.field.width / 2,
          base_y - frame.field.height + 1,
          1,
        )
        ignore(draw_text(card, column * 80 + 68, base_y - 8, index.to_string(), dim, 1))
      }
    }
  }
  for step in 0..<8 {
    let yaw = step.to_double() * 0.7853981633974483
    match render_creature(creature, clip_index, 0.0, yaw, 1, style) {
      None => ()
      Some(frame) => {
        card.fill_rect(step * 40 + 1, 143, 39, 1, rgb(62, 54, 96))
        // Each turnaround is a 40px cell. A wide turned creature (the beetle
        // and its feelers need 48px at rest) must not bleed into its neighbours.
        card.set_clip(step * 40, 96, 40, 47)
        creature_blit(
          card,
          frame.field,
          step * 40 + 20 - frame.field.width / 2,
          143 - frame.field.height,
          1,
        )
        card.reset_clip()
      }
    }
  }
}

///|
/// Repaint the palette card: one column per material ramp and sprite facts.
fn creature_paint_palette(creature : Creature, clip_index : Int32, style : CreatureStyle) -> Unit {
  let card = g_creature_palette
  creature_lab_background(card, card.height)
  let dim = rgb(142, 134, 172)
  let bright = rgb(222, 218, 240)
  let materials = creature.ramps.length()
  let title = "04 PALETTE - " +
    materials.to_string() +
    " OKLAB RAMPS - " +
    CREATURE_RAMP_STOPS.to_string() +
    " STOPS"
  ignore(draw_text(card, 8, 5, title, dim, 1))
  for material in 0..<materials {
    let x = 10 + material * 22
    for stop in 0..<CREATURE_RAMP_STOPS {
      card.fill_rect(x, 19 + stop * 10, 16, 10, creature.ramps[material][stop])
    }
    ignore(draw_text_centered(card, x + 8, 70, material.to_string(), bright, 1))
  }
  let text_x = 10 + materials * 22 + 12
  let facts : Array[String] = [
    "SHADOW>VIOLET LIGHT>SUN",
    "BONES " + creature.bone_count().to_string() + "  CLIPS " + creature.clip_count().to_string(),
    "CLIP " + creature.clips[clip_index].name +
    "  " + creature.clips[clip_index].frames.to_string() + " FRAMES",
  ]
  match render_creature(creature, clip_index, 0.0, 0.0, 1, style) {
    None => ()
    Some(frame) => {
      let field = frame.field
      facts.push(
        "SPRITE " +
        field.width.to_string() +
        "x" +
        field.height.to_string() +
        "  INK " +
        (field.max_x - field.min_x + 1).to_string() +
        "x" +
        (field.max_y - field.min_y + 1).to_string(),
      )
      facts.push("COLORS " + field.unique_colors.to_string() + " OF " + (materials * CREATURE_RAMP_STOPS).to_string())
    }
  }
  for i in 0..<facts.length() {
    ignore(draw_text(card, text_x, 21 + i * 12, facts[i], bright, 1))
  }
}
