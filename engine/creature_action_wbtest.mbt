///|
/// Action ids are stable and each authored performance belongs to one roster slot.
test "creature action registry matches the roster" {
  let actions = creature_action_library()
  assert_eq(actions.length(), 10)
  for i in 0..<actions.length() {
    assert_eq(actions[i].creature, i)
    assert_true(actions[i].ticks > actions[i].contact_tick + actions[i].freeze_ticks)
  }
}

///|
/// Contact is part of the freeze; recovery starts on the following tick.
test "creature action clock separates anticipation contact freeze and recovery" {
  let roster = creature_library()
  for action in creature_action_library() {
    let creature = roster[action.creature]
    let wind = creature_action_sample(creature, action, action.contact_tick - 1)
    assert_eq(wind.phase, CREATURE_ACTION_PHASE_STRIKE)
    let hit = creature_action_sample(creature, action, action.contact_tick)
    assert_eq(hit.phase, CREATURE_ACTION_PHASE_FREEZE)
    assert_eq(hit.pose_tick, action.contact_tick)
    assert_eq(hit.fx_tick, action.contact_tick)
    assert_eq(hit.freeze_remaining, action.freeze_ticks + 1)
    assert_eq(hit.target.age, 0)
    assert_eq(hit.target.flash, 1.0)
    assert_true(hit.target.push > 0.0)
    let last = creature_action_sample(
      creature, action, action.contact_tick + action.freeze_ticks,
    )
    assert_eq(last.phase, CREATURE_ACTION_PHASE_FREEZE)
    assert_eq(last.pose_tick, action.contact_tick)
    assert_eq(last.freeze_remaining, 1)
    assert_eq(last.target.age, hit.target.age)
    assert_eq(last.target.push, hit.target.push)
    assert_eq(last.target.angle, hit.target.angle)
    assert_eq(last.target.flash, hit.target.flash)
    let recover = creature_action_sample(
      creature, action, action.contact_tick + action.freeze_ticks + 1,
    )
    assert_eq(recover.phase, CREATURE_ACTION_PHASE_RECOVERY)
    assert_eq(recover.pose_tick, action.contact_tick + 1)
    assert_eq(recover.freeze_remaining, 0)
  }
}

///|
/// Every action emits palette-local colour and independent light at contact.
test "creature action contact emits colour and light with exact palette indices" {
  let roster = creature_library()
  let style = CreatureStyle::make(5, 5)
  for action in creature_action_library() {
    let creature = roster[action.creature]
    let before = render_creature_action(
      creature, action, (action.contact_tick - 1).to_double() * 1000.0 / 12.0,
      0.0, 1, style,
    ).unwrap()
    assert_eq(before.field.fx_pixels, 0)
    assert_eq(before.field.light_sum, 0)
    let hit = render_creature_action(
      creature, action, action.contact_tick.to_double() * 1000.0 / 12.0,
      0.0, 1, style,
    ).unwrap()
    assert_true(hit.field.fx_pixels > 0)
    assert_true(hit.field.light_sum > 0)
    assert_true(hit.field.light_peak > 0)
    let palette = creature_palette(hit.ramps)
    for offset in 0..<hit.field.index.length() {
      let index = hit.field.index[offset].to_int()
      let color = hit.field.rgba[offset]
      if hit.field.kind[offset].to_int() == CREATURE_EMPTY {
        assert_eq(index, 255)
        assert_eq(color, 0)
      } else if alpha_of(color) == 255 {
        assert_true(index >= 0 && index < palette.length())
        assert_eq(color, palette[index])
      }
    }
  }
}

///|
/// The target is a real independently pooled creature and reacts after contact.
test "creature target reacts without overwriting the attacker field" {
  let roster = creature_library()
  let style = CreatureStyle::make(5, 5)
  for action in creature_action_library() {
    let creature = roster[action.creature]
    let hit = render_creature_action(
      creature, action, action.contact_tick.to_double() * 1000.0 / 12.0,
      0.0, 1, style,
    ).unwrap()
    assert_eq(hit.target_field.width, 32)
    assert_eq(hit.target_field.height, 44)
    assert_true(hit.target_field.body_pixels > 80)
    assert_eq(hit.sample.target.age, 0)
    assert_eq(hit.sample.target.flash, 1.0)
    let attacker = creature_test_hash(hit.field.rgba)
    let target = creature_test_hash(hit.target_field.rgba)
    let recovery = render_creature_action(
      creature, action, (action.contact_tick + action.freeze_ticks + 2).to_double() * 1000.0 / 12.0,
      0.0, 1, style,
    ).unwrap()
    assert_eq(recovery.sample.target.age, 2)
    assert_true(recovery.sample.target.push < hit.sample.target.push)
    assert_true(recovery.target_field.fx_pixels > 0)
    // Rendering the target used its own pool; the attacker hash was captured
    // before the next same-sized action render and remains a valid snapshot.
    assert_true(attacker != target)
  }
}

///|
/// Status colours live in reserved ramps after the body palette and only
/// appear on the posed creature, preserving exact indexed output.
test "creature status effects attach to the body and stay palette exact" {
  let traveler = creature_library()[CREATURE_TRAVELER]
  let action = creature_action_library()[CREATURE_TRAVELER]
  let style = CreatureStyle::make(5, 5)
  let time = action.contact_tick.to_double() * 1000.0 / 12.0
  let plain = render_creature_action_with_status(
    traveler, action, time, 0.0, 1, style, CREATURE_STATUS_NONE, 1.0,
  ).unwrap()
  let body_colors = traveler.ramps.length() * CREATURE_RAMP_STOPS
  let mut plain_status = 0
  for index in plain.field.index {
    if index.to_int() >= body_colors && index.to_int() != 255 {
      plain_status += 1
    }
  }
  assert_eq(plain_status, 0)
  for kind in 1..=4 {
    let frame = render_creature_action_with_status(
      traveler, action, time, 0.0, 1, style, kind, 0.9,
    ).unwrap()
    let palette = creature_status_palette(traveler.ramps)
    assert_eq(palette.length(), body_colors + 4 * CREATURE_RAMP_STOPS)
    let mut status_pixels = 0
    for offset in 0..<frame.field.index.length() {
      let index = frame.field.index[offset].to_int()
      if index >= body_colors && index != 255 {
        status_pixels += 1
      }
      let color = frame.field.rgba[offset]
      if frame.field.kind[offset].to_int() == CREATURE_EMPTY {
        assert_eq(index, 255)
        assert_eq(color, 0)
      } else if alpha_of(color) == 255 {
        assert_true(index >= 0 && index < palette.length())
        assert_eq(color, palette[index])
      }
    }
    assert_true(status_pixels >= 4)
  }
}

///|
/// Fixed-tick sampling is seek-invariant, and emission does not depend on tones.
test "creature action replay is deterministic and light is tone independent" {
  let roster = creature_library()
  let style = CreatureStyle::make(5, 5)
  for action in creature_action_library() {
    let creature = roster[action.creature]
    let time = action.contact_tick.to_double() * 1000.0 / 12.0
    let first = render_creature_action(creature, action, time, 0.0, 1, style).unwrap()
    let rgba = creature_test_hash(first.field.rgba)
    let indices = creature_test_hash_i8(first.field.index)
    let light = creature_test_hash_i8(first.field.light)
    ignore(render_creature_action(
      roster[(action.creature + 1) % roster.length()],
      creature_action_library()[(action.creature + 1) % creature_action_library().length()],
      0.0,
      1.5707963267948966,
      3,
      style,
    ))
    let again = render_creature_action(creature, action, time, 0.0, 1, style).unwrap()
    assert_eq(creature_test_hash(again.field.rgba), rgba)
    assert_eq(creature_test_hash_i8(again.field.index), indices)
    assert_eq(creature_test_hash_i8(again.field.light), light)
    let low = render_creature_action(
      creature, action, time, 0.0, 1, CreatureStyle::make(5, 3),
    ).unwrap()
    assert_eq(creature_test_hash_i8(low.field.light), light)
  }
}

///|
/// Anchors land on joints/tips and side offsets stay perpendicular to the bone.
test "creature anchors follow projected joints tips and side normals" {
  let roster = creature_library()
  for creature in roster {
    let pose = creature.pose(0, 0.0)
    for yaw in [0.0, 1.5707963267948966, 3.141592653589793] {
      let bones = creature_project(creature, pose, yaw, 1)
      for bone in 0..<bones.length() {
        let b = bones[bone]
        let (x0, y0, _) = creature_anchor(bones, bone, 0.0, 0.0)
        let (x1, y1, _) = creature_anchor(bones, bone, 1.0, 0.0)
        assert_true((x0 - b.ax).abs() < 0.000001)
        assert_true((y0 - b.ay).abs() < 0.000001)
        assert_true((x1 - b.ax - b.bax).abs() < 0.000001)
        assert_true((y1 - b.ay - b.bay).abs() < 0.000001)
        let (sx, sy, _) = creature_anchor(bones, bone, 0.5, 1.0)
        let (cx, cy, _) = creature_anchor(bones, bone, 0.5, 0.0)
        let dx = sx - cx
        let dy = sy - cy
        let length = (b.bax * b.bax + b.bay * b.bay).sqrt()
        if length > 0.000001 {
          let dot = (dx * b.bax + dy * b.bay) / length
          assert_true(dot.abs() < 0.000001)
        }
      }
    }
  }
}
