///|
/// Creature Foundry: maths, kinematics, projection, SDF and render invariants.
fn creature_test_hash(values : FixedArray[Int32]) -> Int32 {
  let mut hash = -2128836595
  for value in values {
    hash = (hash ^ value) * 16777619
  }
  hash
}

///|
fn creature_test_ramps(colors : Int32) -> FixedArray[FixedArray[Int32]] {
  let ramps = FixedArray::make(colors, FixedArray::make(1, 0))
  for i in 0..<colors {
    ramps[i] = creature_ramp(rgb(40 + i * 40, 90, 160 - i * 20))
  }
  ramps
}

///|
/// Root at the box origin pointing +x, then up, then +x again.
fn creature_test_chain() -> Creature {
  let quarter = 1.5707963267948966
  let bones = FixedArray::make(3, CreatureBone::make(-1, 1.0, 1.0, 1.0, 0.0, 0))
  bones[0] = CreatureBone::make(-1, 10.0, 1.0, 1.0, 0.0, 0)
  bones[1] = CreatureBone::make(0, 4.0, 1.0, 1.0, quarter, 0)
  bones[2] = CreatureBone::make(1, 2.0, 1.0, 1.0, -quarter, 0)
  let clips = FixedArray::from_array([
    CreatureClip::make(
      "TURN",
      4,
      FixedArray::from_array([CreatureKey::make(0, 0, quarter, 0.0, 1.0)]),
    ),
  ])
  Creature::make("CHAIN", 32, 32, 0.0, 0.0, bones, creature_test_ramps(2), clips)
}

///|
test "creature smin is bounded by the minimum and smooth where inputs meet" {
  assert_eq(creature_smin(-2.0, 3.0, 1.0), -2.0)
  assert_eq(creature_smin(5.0, 1.0, 1.0), 1.0)
  let joined = creature_smin(1.0, 1.0, 2.0)
  assert_true(joined < 1.0 && joined > 0.4)
  assert_eq(creature_smin(-1.0, 1.0, 2.0), -1.0)
  assert_true((creature_smin(0.0, 1.0, 2.0) + 0.125).abs() < 0.000000001)
}

///|
test "creature shortest turn wraps angles onto the signed half circle" {
  let pi = 3.141592653589793
  assert_eq(creature_shortest_turn(0.2, 1.2), 1.0)
  assert_eq(creature_shortest_turn(1.2, 0.2), -1.0)
  assert_true((creature_shortest_turn(6.0, 0.2) - 0.483185307179586).abs() < 0.000000001)
  assert_true((creature_shortest_turn(0.2, 6.0) + 0.483185307179586).abs() < 0.000000001)
  assert_true(creature_shortest_turn(2.0, 5.0) < pi)
  assert_true(creature_shortest_turn(5.0, 2.0) > -pi)
}

///|
test "creature ramps rise in lightness and shift hue toward violet then sun" {
  let ramp = creature_ramp(rgb(204, 52, 56))
  assert_eq(ramp.length(), CREATURE_RAMP_STOPS)
  let mut previous = -1.0
  let (base_l, base_a, base_b) = srgb_to_oklab(rgb(204, 52, 56))
  for stop in 0..<CREATURE_RAMP_STOPS {
    let (light, a, b) = srgb_to_oklab(ramp[stop])
    assert_true(light > previous)
    previous = light
    assert_true(light >= 0.0 && light <= 1.0)
    ignore(a)
    ignore(b)
  }
  let (_, shadow_a, shadow_b) = srgb_to_oklab(ramp[0])
  let (_, light_a, light_b) = srgb_to_oklab(ramp[CREATURE_RAMP_STOPS - 1])
  let base_hue = @math.atan2(base_b, base_a)
  let shadow_hue = @math.atan2(shadow_b, shadow_a)
  let light_hue = @math.atan2(light_b, light_a)
  // A warm red sinks toward magenta in shadow and leans orange in the light.
  assert_true(shadow_hue < base_hue)
  assert_true(light_hue > base_hue)
  ignore(base_l)
  // Near-neutral greys borrow a cool violet shadow instead of staying flat.
  let grey = creature_ramp(rgb(150, 150, 150))
  let (grey_l, grey_a, grey_b) = srgb_to_oklab(grey[0])
  assert_true(grey_b < 0.0)
  assert_true(grey_a > 0.0)
  assert_true(grey_l < srgb_to_oklab(grey[4]).0)
}

///|
test "creature frame offset expresses a world offset in a rotated parent frame" {
  let quarter = 1.5707963267948966
  let (x, y) = creature_frame_offset(quarter, 2.0, 0.0)
  assert_true(x.abs() < 0.000000001)
  assert_eq(y, -2.0)
  let (straight_x, straight_y) = creature_frame_offset(0.0, 2.0, 3.0)
  assert_eq(straight_x, 2.0)
  assert_eq(straight_y, 3.0)
}

///|
test "creature forward kinematics carries children along rotated parents" {
  let chain = creature_test_chain()
  let rest = chain.pose(-1, 0.0)
  assert_eq(rest.x[0], 0.0)
  assert_eq(rest.x[1], 10.0)
  assert_eq(rest.y[1], 0.0)
  assert_eq(rest.x[2], 10.0)
  assert_eq(rest.y[2], 4.0)
  let turned = chain.pose(0, 0.25)
  assert_true((turned.x[1] - 0.0).abs() < 0.000000001)
  assert_true((turned.y[1] - 10.0).abs() < 0.000000001)
  assert_true((turned.x[2] - -4.0).abs() < 0.000000001)
  assert_true((turned.y[2] - 10.0).abs() < 0.000000001)
  // Loop phases wrap and invalid clips fall back to the rest pose.
  let wrapped = chain.pose(0, 1.25)
  assert_true((wrapped.y[1] - 10.0).abs() < 0.000000001)
  let invalid = chain.pose(7, 0.25)
  assert_eq(invalid.x[1], 10.0)
}

///|
test "creature harmonic keys drive angle and gain channels and blinks flatten eyes" {
  let bones = FixedArray::make(2, CreatureBone::make(-1, 1.0, 1.0, 1.0, 0.0, 0))
  bones[0] = CreatureBone::make(-1, 4.0, 1.0, 1.0, 0.0, 0)
  bones[1] = CreatureBone::make(0, 1.0, 1.0, 1.0, 0.0, 0)
    .with_pattern(CREATURE_EYE, 0.0, 0.0, 1)
  let clips = FixedArray::from_array([
    CreatureClip::make(
      "KEYS",
      8,
      FixedArray::from_array([
        CreatureKey::make(0, CREATURE_CHANNEL_ANGLE, 0.5, 0.0, 1.0),
        CreatureKey::make(0, CREATURE_CHANNEL_GAIN, 0.2, 0.25, 2.0),
      ]),
    )
      .with_blink(0.0, 0.1)
      .with_duration(2.0),
  ])
  let creature = Creature::make(
    "KEYS",
    16,
    16,
    0.0,
    0.0,
    bones,
    creature_test_ramps(2),
    clips,
  )
  assert_eq(creature.clips[0].loop_seconds(), 2.0)
  assert_eq(creature.clips[0].phase_at(3500.0), 0.75)
  let peak = creature.pose(0, 0.25)
  assert_true((peak.angle[0] - 0.5).abs() < 0.000000001)
  assert_true((peak.gain[0] - 0.8).abs() < 0.000000001)
  assert_eq(peak.gain[1], 1.0)
  let trough = creature.pose(0, 0.75)
  assert_true((trough.angle[0] + 0.5).abs() < 0.000000001)
  // At the blink phase the eye bone collapses to a thin line.
  let blink = creature.pose(0, 0.0)
  assert_true(blink.angle[0].abs() < 0.000000001)
  assert_true((blink.gain[0] - 1.2).abs() < 0.000000001)
  assert_eq(blink.gain[1], 0.28)
  assert_eq(creature.clip_frames(0), 8)
  assert_eq(creature.clip_frames(9), 1)
}

///|
test "creature projection keeps capsules and swaps depth into width on a front view" {
  let quarter = 1.5707963267948966
  let bones = FixedArray::make(2, CreatureBone::make(-1, 1.0, 1.0, 1.0, 0.0, 0))
  bones[0] = CreatureBone::make(-1, 8.0, 2.0, 2.0, quarter, 0).flat(4.0)
  bones[1] = CreatureBone::make(-1, 10.0, 1.0, 1.0, 0.0, 0)
    .at(0.0, 0.0)
  let creature = Creature::make(
    "PROJ",
    40,
    40,
    10.0,
    10.0,
    bones,
    creature_test_ramps(2),
    FixedArray::make(0, CreatureClip::make("", 1, FixedArray::make(0, CreatureKey::make(0, 0, 0.0, 0.0, 1.0)))),
  )
  let pose = creature.pose(-1, 0.0)
  let side = creature_project(creature, pose, 0.0, 2)
  assert_eq(side[0].r0, 4.0)
  assert_eq(side[0].g0, 8.0)
  assert_true((side[0].bax - 0.0).abs() < 0.000000001)
  assert_true((side[0].bay + 16.0).abs() < 0.000000001)
  let front = creature_project(creature, pose, quarter, 2)
  assert_eq(front[0].r0, 8.0)
  assert_eq(front[0].g0, 4.0)
  assert_true(front[1].bax.abs() < 0.000000001)
  assert_true(front[1].bay.abs() < 0.000000001)
  assert_true(front[1].zb > side[1].zb)
}

///|
/// A flat capsule pointing at the viewer collapses to its end ellipse. Depth
/// becomes screen width and the in-plane radius stays screen height; the old
/// circular-collapse fallback incorrectly squared that ratio.
test "creature collapsed flat capsule keeps depth as width and radius as height" {
  let quarter = 1.5707963267948966
  let bones = FixedArray::make(1, CreatureBone::make(-1, 8.0, 2.0, 2.0, 0.0, 0))
  bones[0] = CreatureBone::make(-1, 8.0, 2.0, 2.0, 0.0, 0).flat(1.0)
  let creature = Creature::make(
    "FLAT",
    40,
    40,
    10.0,
    10.0,
    bones,
    creature_test_ramps(2),
    FixedArray::make(0, CreatureClip::make("", 1, FixedArray::make(0, CreatureKey::make(0, 0, 0.0, 0.0, 1.0)))),
  )
  let front = creature_project(creature, creature.pose(-1, 0.0), quarter, 1)[0]
  assert_true(front.l2 < 0.000000001)
  assert_eq(front.r0, 2.0)
  assert_eq(front.c0, 1.0)
  assert_true(creature_distance(front, front.ax + 1.0, front.ay).abs() < 0.000001)
  assert_true(creature_distance(front, front.ax, front.ay + 2.0).abs() < 0.000001)
  assert_true(creature_distance(front, front.ax, front.ay + 1.0) < 0.0)
}

///|
/// Project one root bone lying on the screen line y = 40, pointing +x.
fn creature_test_probe(bone : CreatureBone) -> ProjBone {
  let bones = FixedArray::make(1, CreatureBone::make(-1, 1.0, 1.0, 1.0, 0.0, 0))
  bones[0] = bone
  let creature = Creature::make(
    "PROBE",
    40,
    40,
    0.0,
    0.0,
    bones,
    creature_test_ramps(2),
    FixedArray::make(
      0,
      CreatureClip::make("", 1, FixedArray::make(0, CreatureKey::make(0, 0, 0.0, 0.0, 1.0))),
    ),
  )
  creature_project(creature, creature.pose(-1, 0.0), 0.0, 1)[0]
}

///|
test "creature round cone distance matches capsule, taper and rounded box" {
  let capsule = creature_test_probe(CreatureBone::make(-1, 10.0, 1.0, 1.0, 0.0, 0))
  assert_true((creature_distance(capsule, 5.5, 37.5) - 1.5).abs() < 0.000000001)
  assert_true((creature_distance(capsule, 5.5, 39.5) + 0.5).abs() < 0.000000001)
  assert_true((creature_distance(capsule, 11.5, 40.0) - 0.5).abs() < 0.000000001)
  assert_eq(creature_axis_t(capsule, 11.5, 40.0), 1.0)
  assert_eq(creature_axis_t(capsule, -2.5, 40.5), 0.0)
  assert_eq(capsule.min_x, 0)
  assert_eq(capsule.max_x, 14)
  // A taper widens the far end.
  let taper = creature_test_probe(CreatureBone::make(-1, 10.0, 1.0, 3.0, 0.0, 0))
  assert_true(creature_distance(taper, 5.5, 37.5) > 0.3)
  assert_true(creature_distance(taper, 5.5, 37.5) < 0.4)
  assert_true(creature_distance(taper, 9.5, 37.5) < 0.0)
  // The narrow end stays narrow.
  assert_true(creature_distance(taper, 0.5, 37.5) > 1.0)
  assert_true(creature_distance(taper, 0.5, 37.5) < 1.6)
  // A zero-length bone is a disc.
  let disc = creature_test_probe(CreatureBone::make(-1, 0.0, 1.0, 1.0, 0.0, 0))
  assert_true((creature_distance(disc, 3.0, 40.0) - 2.0).abs() < 0.000000001)
  // Rounded box: flat sides, squared shoulders.
  let square = creature_test_probe(CreatureBone::make(-1, 10.0, 2.0, 2.0, 0.0, 0).boxy(1.0))
  assert_true((creature_distance(square, 5.5, 38.5) + 0.5).abs() < 0.000000001)
  assert_true((creature_distance(square, 5.5, 37.5) - 0.5).abs() < 0.000000001)
  assert_true((creature_distance(square, 11.5, 38.5) - 1.3).abs() < 0.000000001)
  // The capsule rounds the same shoulder the box squares off.
  assert_true(creature_distance(capsule, 10.5, 38.5) > creature_distance(capsule, 5.5, 38.5))
}

///|
test "creature frames are palette-exact, bounded and deterministic" {
  let roster = creature_library()
  assert_eq(roster.length(), 10)
  let style = CreatureStyle::make(CREATURE_STYLE_OUTLINE | CREATURE_STYLE_CLEANUP, 5)
  let traveler = roster[CREATURE_TRAVELER]
  assert_eq(traveler.bone_count(), 37)
  assert_eq(roster[CREATURE_FOX].bone_count(), 31)
  assert_eq(roster[CREATURE_BIRD].bone_count(), 31)
  assert_eq(roster[CREATURE_KOI].bone_count(), 24)
  assert_eq(roster[CREATURE_BEETLE].bone_count(), 34)
  assert_eq(roster[CREATURE_SAPLING].bone_count(), 32)
  assert_eq(roster[CREATURE_SERPENT].bone_count(), 27)
  assert_eq(roster[CREATURE_AMPHIBIAN].bone_count(), 27)
  assert_eq(roster[CREATURE_MOTH].bone_count(), 28)
  assert_eq(roster[CREATURE_BRUTE].bone_count(), 38)
  assert_eq(roster[CREATURE_FOX].ramps.length(), 5)
  assert_eq(roster[CREATURE_BIRD].ramps.length(), 7)
  assert_eq(roster[CREATURE_KOI].ramps.length(), 5)
  assert_eq(roster[CREATURE_BEETLE].ramps.length(), 5)
  assert_eq(traveler.ramps.length(), 7)
  assert_eq(traveler.clip_count(), 2)
  let frame = render_creature(traveler, 1, 0.0, 0.0, 1, style).unwrap()
  let field = frame.field
  assert_eq(field.width, 40)
  assert_eq(field.height, 38)
  assert_true(field.body_pixels > 120)
  assert_true(field.outline_pixels > 40)
  assert_eq(field.alias_pixels, 0)
  assert_true(field.min_x >= 0 && field.max_x < field.width)
  assert_true(field.min_y >= 0 && field.max_y < field.height)
  let palette = creature_palette(frame.ramps)
  assert_eq(palette.length(), traveler.ramps.length() * CREATURE_RAMP_STOPS)
  let mut solid = 0
  for offset in 0..<field.index.length() {
    let color = field.rgba[offset]
    if field.kind[offset].to_int() == CREATURE_EMPTY {
      assert_eq(color, 0)
      assert_eq(field.index[offset].to_int(), 255)
      continue
    }
    assert_eq(alpha_of(color), 255)
    let index = field.index[offset].to_int()
    assert_true(index >= 0 && index < palette.length())
    assert_eq(color, palette[index])
    solid += 1
  }
  assert_eq(solid, field.body_pixels)
  assert_true(field.unique_colors <= palette.length())
  let first = creature_test_hash(field.rgba)
  let first_index = creature_test_hash_i8(field.index)
  let first_counts = field.body_pixels + field.outline_pixels * 1000
  // Rendering something else, then coming back, must reproduce the frame.
  ignore(render_creature(roster[CREATURE_KOI], 1, 0.3, 0.0, 3, style))
  ignore(render_creature(traveler, 1, 0.0, 0.0, 3, style))
  let again = render_creature(traveler, 1, 0.0, 0.0, 1, style).unwrap()
  assert_eq(creature_test_hash(again.field.rgba), first)
  assert_eq(creature_test_hash_i8(again.field.index), first_index)
  assert_eq(again.field.body_pixels + again.field.outline_pixels * 1000, first_counts)
  assert_true(render_creature(traveler, 9, 0.0, 0.0, 1, style) is None)
}

///|
fn creature_test_hash_i8(values : FixedArray[Byte]) -> Int32 {
  let mut hash = -2128836595
  for value in values {
    hash = (hash ^ value.to_int()) * 16777619
  }
  hash
}

///|
test "creature style switches change the image and tones bound the colour count" {
  let traveler = creature_library()[CREATURE_TRAVELER]
  let full = CreatureStyle::make(7, 5)
  let plain = CreatureStyle::make(CREATURE_STYLE_CLEANUP, 5)
  let low = CreatureStyle::make(7, 3)
  // Frames share pooled fields, so read each frame before rendering the next.
  let base = render_creature(traveler, 1, 0.0, 0.0, 1, full).unwrap()
  let base_hash = creature_test_hash(base.field.rgba)
  let base_colors = base.field.unique_colors
  let without = render_creature(traveler, 1, 0.0, 0.0, 1, plain).unwrap()
  let without_hash = creature_test_hash(without.field.rgba)
  assert_eq(without.field.outline_pixels, 0)
  let toned = render_creature(traveler, 1, 0.0, 0.0, 1, low).unwrap()
  let toned_colors = toned.field.unique_colors
  assert_true(without_hash != base_hash)
  assert_true(toned_colors < base_colors)
  assert_true(toned_colors <= 3 * traveler.ramps.length())
    // Anti-aliasing adds partial-alpha ring pixels around the same silhouette.
  let smooth = render_creature(traveler, 1, 0.0, 0.0, 2, full).unwrap()
  assert_true(smooth.field.alias_pixels > 0)
  let mut partial = 0
  for offset in 0..<smooth.field.rgba.length() {
    let alpha = alpha_of(smooth.field.rgba[offset])
    if smooth.field.kind[offset].to_int() == CREATURE_ANTI_ALIAS {
      assert_true(alpha > 0 && alpha < 255)
      partial += 1
    } else {
      assert_true(alpha == 0 || alpha == 255)
    }
  }
  assert_eq(partial, smooth.field.alias_pixels)
  assert_eq(smooth.field.width, 80)
  assert_eq(smooth.field.height, 76)
  assert_true(smooth.field.body_pixels > base.field.body_pixels * 7 / 2)
}

///|
test "creature cuts open the hood around the face and every yaw stays in frame" {
  let traveler = creature_library()[CREATURE_TRAVELER]
  let style = CreatureStyle::make(5, 5)
  let frame = render_creature(traveler, 0, 0.0, 0.0, 2, style).unwrap()
  let mut face = 0
  for offset in 0..<frame.field.owner.length() {
    if frame.field.owner[offset] == 5 && frame.field.mat[offset].to_int() == 1 {
      face += 1
    }
  }
  assert_true(face >= 12)
  assert_true(frame.field.orphan_pixels >= 0)
  for step in 0..<8 {
    let yaw = step.to_double() * 0.7853981633974483
    let turned = render_creature(traveler, 1, 0.4, yaw, 1, style).unwrap()
    assert_true(turned.field.body_pixels > 80)
    assert_true(turned.field.max_x - turned.field.min_x < 32)
  }
  // Legs alternate: two half-cycle phases put ink in different places.
  let left = creature_test_hash_i8(
    render_creature(traveler, 1, 0.0, 0.0, 1, style).unwrap().field.index,
  )
  let right = creature_test_hash_i8(
    render_creature(traveler, 1, 0.5, 0.0, 1, style).unwrap().field.index,
  )
  assert_true(left != right)
  // Every creature renders its clips at native and HD scale.
  for creature in creature_library() {
    for clip in 0..<creature.clip_count() {
      let native = render_creature(creature, clip, 0.2, 0.0, 1, style).unwrap()
      let hd = render_creature(creature, clip, 0.2, 0.0, 3, CreatureStyle::make(7, 5)).unwrap()
      assert_true(native.field.body_pixels > 60)
      assert_eq(hd.field.width, creature.width * 3)
      assert_eq(hd.field.height, creature.height * 3)
      assert_true(hd.field.body_pixels > native.field.body_pixels * 3)
    }
  }
}

///|
test "creature stage views repaint one frame and the lab rejects bad indices" {
  let traveler = creature_library()[CREATURE_TRAVELER]
  let frame = render_creature(traveler, 1, 0.25, 0.0, 1, CreatureStyle::make(5, 5)).unwrap()
  let card = Surface::new(64, 64)
  let mut center = -1
  for offset in 0..<frame.field.owner.length() {
    if frame.field.owner[offset] >= 0 && alpha_of(frame.field.rgba[offset]) == 255 {
      center = offset
      break
    }
  }
  assert_true(center >= 0)
  let x = center % frame.field.width
  let y = center / frame.field.width
  for view in 0..<CREATURE_VIEW_COUNT {
    card.clear(0)
    creature_paint_view(frame.field, frame.ramps, view, card, 4, 4)
    assert_true(card.get_pixel(4 + x, 4 + y) != 0)
    if view == CREATURE_VIEW_FINAL {
      assert_eq(card.get_pixel(4 + x, 4 + y), frame.field.rgba[center])
    }
  }
  assert_eq(g_creature_view_names.length(), CREATURE_VIEW_COUNT)
  assert_eq(pf_creature_render_lab(CREATURE_TRAVELER, 1, 5, 5, 900, 350.0), 1)
  assert_eq(pf_creature_render_lab(99, 1, 5, 5, 0, 350.0), 0)
  assert_eq(pf_creature_render_lab(CREATURE_TRAVELER, 9, 5, 5, 0, 350.0), 0)
  assert_eq(pf_creature_render_sheets(CREATURE_BEETLE, 0, 7, 4), 1)
  assert_eq(pf_creature_render_sheets(-1, 0, 7, 4), 0)
  assert_eq(pf_creature_count(), 10)
  assert_eq(pf_creature_clip_count(CREATURE_KOI), 2)
  assert_eq(pf_creature_clip_count(42), 0)
  assert_eq(pf_creature_materials(CREATURE_BIRD), 7)
  assert_eq(pf_creature_frame(CREATURE_FOX, 1, 250, 45000, 3, 5, 5), 1)
  assert_eq(pf_creature_width(), 132)
  assert_eq(pf_creature_height(), 90)
  assert_eq(pf_creature_frame(CREATURE_FOX, 7, 250, 0, 3, 5, 5), 0)
  assert_true(pf_creature_clip_ms(CREATURE_BIRD, 1) < pf_creature_clip_ms(CREATURE_BIRD, 0))
  assert_eq(pf_creature_stage_size(), 320)
  assert_eq(pf_creature_stage_height(), 160)
  for surface in [g_creature_stage, g_creature_pipeline, g_creature_motion, g_creature_palette] {
    assert_eq(surface.pixels.length(), surface.width * surface.height)
  }
}
