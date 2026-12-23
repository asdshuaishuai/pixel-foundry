///|
/// Action lab card: attacker colour, target reaction, independent emission
/// buffer and the fixed tick timeline that produced the contact freeze.
let g_creature_action : Surface = Surface::new(320, 170)

///|
fn creature_action_phase_name(phase : Int32) -> String {
  if phase == CREATURE_ACTION_PHASE_ANTICIPATION {
    "ANTICIPATION"
  } else if phase == CREATURE_ACTION_PHASE_STRIKE {
    "STRIKE"
  } else if phase == CREATURE_ACTION_PHASE_FREEZE {
    "HIT FREEZE"
  } else {
    "RECOVERY"
  }
}

///|
fn creature_action_status_name(status : Int32) -> String {
  if status == CREATURE_STATUS_BURN {
    "BURN"
  } else if status == CREATURE_STATUS_FROST {
    "FROST"
  } else if status == CREATURE_STATUS_POISON {
    "POISON"
  } else if status == CREATURE_STATUS_SHOCK {
    "SHOCK"
  } else {
    "NONE"
  }
}

///|
fn creature_action_light_view(
  surface : Surface,
  field : CreatureField,
  x : Int32,
  y : Int32,
) -> Unit {
  surface.fill_rect(x - 2, y - 2, field.width + 4, field.height + 4, rgb(18, 16, 32))
  for py in 0..<field.height {
    for px in 0..<field.width {
      let value = field.light[py * field.width + px].to_int()
      if value == 0 {
        continue
      }
      let r = creature_fx_clamp(value, 0, 255)
      let g = creature_fx_clamp(value * 4 / 5, 0, 255)
      let b = creature_fx_clamp(value * 2 / 5, 0, 255)
      surface.set_pixel(x + px, y + py, rgb(r, g, b))
    }
  }
}

///|
/// Nearest-neighbour blit with a row shear for the target's spring reaction.
fn creature_action_blit_sheared(
  surface : Surface,
  field : CreatureField,
  x : Int32,
  y : Int32,
  scale : Int32,
  angle : Double,
  shiver : Int32,
) -> Unit {
  for sy in 0..<field.height {
    let shear = (@math.tan(angle) * (field.height - 1 - sy).to_double() * 0.8).to_int() +
      shiver
    for sx in 0..<field.width {
      let color = field.rgba[sy * field.width + sx]
      if alpha_of(color) == 0 {
        continue
      }
      for dy in 0..<scale {
        for dx in 0..<scale {
          surface.set_pixel(x + sx * scale + dx + shear * scale, y + sy * scale + dy, color)
        }
      }
    }
  }
}

///|
fn creature_paint_action(
  creature : Creature,
  action : CreatureAction,
  frame : CreatureActionFrame,
  yaw_milli : Int32,
) -> Unit {
  let card = g_creature_action
  let ground = 118
  creature_lab_background(card, ground)
  let dim = rgb(142, 134, 172)
  let bright = rgb(222, 218, 240)
  let accent = rgb(246, 202, 96)
  let hot = rgb(255, 126, 92)
  let title = "05 ACTION - " + creature.name + " - " + action.name
  ignore(draw_text(card, 8, 5, title, dim, 1))
  let status = "STATUS " + creature_action_status_name(frame.status)
  ignore(draw_text(card, 312 - text_width(status, 1), 5, status, accent, 1))
  let field = frame.field
  let target = frame.target_field
  let actor_x = 72 - field.width
  let actor_y = ground - field.height * 2 + 1
  let target_x = 190 - target.width
  let target_y = ground - target.height * 2 + 1
  creature_ground_shadow(card, 72, ground + 1, field.width / 2)
  creature_ground_shadow(card, 190, ground + 1, target.width / 2)
  creature_blit(card, field, actor_x, actor_y, 2)
  creature_action_blit_sheared(
    card,
    target,
    target_x,
    target_y,
    2,
    frame.sample.target.angle,
    frame.sample.target.shiver,
  )
  ignore(draw_text_centered(card, 72, ground + 6, "ATTACKER", dim, 1))
  ignore(draw_text_centered(card, 190, ground + 6, "TARGET", dim, 1))
  creature_action_light_view(card, field, 312 - field.width, 18)
  ignore(draw_text(card, 312 - field.width, 10, "EMISSION", dim, 1))
  // Anchor cross on the attacker drawing.
  let yaw = yaw_milli.to_double() * 0.001
  let bones = creature_project(creature, frame.sample.pose, yaw, 1)
  let (anchor_x, anchor_y, _) = creature_anchor(
    bones,
    action.anchor_bone,
    action.anchor_t,
    action.anchor_side,
  )
  let cross_x = actor_x + anchor_x.to_int() * 2
  let cross_y = actor_y + anchor_y.to_int() * 2
  ignore(draw_line(card, cross_x - 4, cross_y, cross_x + 4, cross_y, hot))
  ignore(draw_line(card, cross_x, cross_y - 4, cross_x, cross_y + 4, hot))
  // Timeline: wind-up, strike, freeze and recovery share one integer clock.
  let bar_x = 8
  let bar_y = 140
  let bar_w = 304
  let contact_x = bar_x + action.contact_tick * bar_w / action.ticks
  let freeze_x = bar_x + (action.contact_tick + action.freeze_ticks + 1) * bar_w / action.ticks
  card.fill_rect(bar_x, bar_y, contact_x - bar_x, 4, rgb(66, 72, 156))
  card.fill_rect(contact_x, bar_y, freeze_x - contact_x, 4, rgb(204, 52, 56))
  card.fill_rect(freeze_x, bar_y, bar_x + bar_w - freeze_x, 4, rgb(248, 202, 88))
  let cursor_x = bar_x + frame.sample.raw_tick * bar_w / action.ticks
  card.fill_rect(cursor_x, bar_y - 2, 1, 8, bright)
  ignore(draw_text(card, bar_x, bar_y - 11, "WIND          HIT          RECOVER", dim, 1))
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
  ignore(draw_text(card, 8, 149, facts, bright, 1))
  let reaction = "TARGET AGE " +
    frame.sample.target.age.to_string() +
    "  PUSH " +
    creature_hundredths(frame.sample.target.push) +
    "  ANGLE " +
    creature_hundredths(frame.sample.target.angle) +
    "  FLASH " +
    creature_hundredths(frame.sample.target.flash)
  ignore(draw_text(card, 8, 160, reaction, accent, 1))
}
