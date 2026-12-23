///|
/// `tones` is a contract: no material may spend more palette entries than the
/// tone count, whatever the pose, clip or creature. Outline and rim stops have
/// to stay on the tone grid for this to hold.
test "creature tones are an exact per-material colour budget for the whole roster" {
  for creature in creature_library() {
    let materials = creature.ramps.length()
    for clip in 0..<creature.clip_count() {
      for tones in 2..=CREATURE_RAMP_STOPS {
        let style = CreatureStyle::make(7, tones)
        let frame = render_creature(creature, clip, 0.37, 0.0, 1, style).unwrap()
        let used = FixedArray::make(materials * CREATURE_RAMP_STOPS, false)
        for index in frame.field.index {
          if index.to_int() != 255 {
            used[index.to_int()] = true
          }
        }
        let mut total = 0
        for material in 0..<materials {
          let mut count = 0
          for stop in 0..<CREATURE_RAMP_STOPS {
            if used[material * CREATURE_RAMP_STOPS + stop] {
              count += 1
            }
          }
          assert_true(count <= tones)
          total += count
        }
        assert_eq(frame.field.unique_colors, total)
        assert_true(total <= tones * materials)
      }
    }
  }
}

///|
/// The lab prints the numbers the raw ABI carries: loop seconds as fixed
/// point and the turn as milli-radians rendered back to degrees.
test "creature lab formatters print loop seconds and yaw degrees" {
  assert_eq(creature_hundredths(0.0), "0.00")
  assert_eq(creature_hundredths(0.25), "0.25")
  assert_eq(creature_hundredths(0.705), "0.71")
  assert_eq(creature_hundredths(2.4), "2.40")
  assert_eq(creature_hundredths(0.667), "0.67")
  assert_eq(creature_degrees(0), "0.0")
  assert_eq(creature_degrees(785), "45.0")
  assert_eq(creature_degrees(1571), "90.0")
  assert_eq(creature_degrees(3142), "180.0")
  assert_eq(creature_degrees(6283), "360.0")
}

///|
/// A quarter turn puts bone depth across the screen instead of bone length,
/// so every roster creature is narrower facing the viewer than in profile,
/// and a full turn lands back on the profile silhouette.
test "creature quarter turn narrows every roster silhouette" {
  let style = CreatureStyle::make(5, 5)
  for creature in creature_library() {
    let profile = render_creature(creature, 0, 0.0, 0.0, 1, style).unwrap()
    let profile_w = profile.field.max_x - profile.field.min_x + 1
    let profile_ink = profile.field.body_pixels
    let front = render_creature(creature, 0, 0.0, 1.5707963267948966, 1, style).unwrap()
    let front_w = front.field.max_x - front.field.min_x + 1
    assert_true(front_w <= profile_w - 3)
    assert_true(front.field.body_pixels > 24)
    let full = render_creature(creature, 0, 0.0, 6.283185307179586, 1, style).unwrap()
    assert_eq(full.field.body_pixels, profile_ink)
    assert_eq(full.field.min_x, profile.field.min_x)
    assert_eq(full.field.max_x, profile.field.max_x)
  }
}

///|
/// Count the visible pixels of one bone of the traveler at a yaw.
fn creature_face_pixels(creature : Creature, yaw : Double) -> Int32 {
  let style = CreatureStyle::make(5, 5)
  let frame = render_creature(creature, 0, 0.0, yaw, 2, style).unwrap()
  let mut face = 0
  for offset in 0..<frame.field.owner.length() {
    if frame.field.owner[offset] == 5 {
      face += 1
    }
  }
  face
}

///|
/// Mean column of the pixels one bone owns, or -1 when it owns none.
fn creature_bone_column(frame : CreatureFrame, bone : Int32) -> Double {
  let mut sum = 0.0
  let mut count = 0
  for offset in 0..<frame.field.owner.length() {
    if frame.field.owner[offset] == bone {
      sum += (offset % frame.field.width).to_double() + 0.5
      count += 1
    }
  }
  if count == 0 {
    -1.0
  } else {
    sum / count.to_double()
  }
}

///|
/// A splayed limb hangs where it did in profile, fans out to its own side of
/// the body from the front and to the other side from behind, and its child
/// lands on the tilted tip.
test "creature splayed limb fans out to one side from front and back" {
  let quarter = 1.5707963267948966
  let bones = FixedArray::make(3, CreatureBone::make(-1, 1.0, 1.0, 1.0, 0.0, 0))
  bones[0] = creature_bone(-1, 0.0, 10.0, 16.0, 0.0, 8.0, 3.0, 3.0, 0)
  bones[1] = creature_bone(0, 0.0, 2.0, -2.0, -quarter, 5.0, 0.8, 0.8, 1)
    .lifted(2.5)
    .splayed(2.5)
  bones[2] = creature_child(1, 0.0, 1.0, 0.8, 0.8, 1)
  let creature = Creature::make(
    "SPLAY",
    28,
    24,
    0.0,
    0.0,
    bones,
    creature_test_ramps(2),
    FixedArray::from_array([
      CreatureClip::make(
        "",
        1,
        FixedArray::make(0, CreatureKey::make(0, 0, 0.0, 0.0, 1.0)),
      ),
    ]),
  )
  let pose = creature.pose(-1, 0.0)
  assert_true((pose.z[1] - 2.5).abs() < 0.000000001)
  assert_true((pose.z[2] - 5.0).abs() < 0.000000001)
  let style = CreatureStyle::make(0, 5)
  let side = render_creature(creature, 0, 0.0, 0.0, 1, style).unwrap()
  let side_leg = creature_bone_column(side, 1)
  let side_foot = creature_bone_column(side, 2)
  let front = render_creature(creature, 0, 0.0, quarter, 1, style).unwrap()
  let front_body = creature_bone_column(front, 0)
  let front_leg = creature_bone_column(front, 1)
  let front_foot = creature_bone_column(front, 2)
  let back = render_creature(creature, 0, 0.0, 3.0 * quarter, 1, style).unwrap()
  let back_leg = creature_bone_column(back, 1)
  let back_foot = creature_bone_column(back, 2)
  // Profile: the limb is one two-pixel column and the foot hangs under it.
  assert_true((side_leg - 12.0).abs() < 0.000000001)
  assert_true((side_foot - 12.0).abs() < 0.000000001)
  // Front: the limb leaves the body toward the left of the screen, the foot
  // farther out than the limb's middle. Behind: toward the right.
  assert_true(front_body - front_leg > 2.5)
  assert_true(front_leg - front_foot > 0.5)
  assert_true(back_leg - front_body > 2.5)
  assert_true(back_foot - back_leg > 0.5)
}

///|
/// Count pixels where a bone's pattern switched away from its base material.
fn creature_pattern_pixels(
  creature : Creature,
  frame : CreatureFrame,
  pattern : Int32,
) -> Int32 {
  let mut count = 0
  for offset in 0..<frame.field.owner.length() {
    let owner = frame.field.owner[offset]
    if owner < 0 {
      continue
    }
    let bone = creature.bones[owner]
    if creature_pattern(bone) == pattern &&
      frame.field.mat[offset].to_int() != bone.material {
      count += 1
    }
  }
  count
}

///|
/// The redesigned roster exposes its anatomy through real pixel patterns:
/// layered bird feathers, koi fin rays, the beetle's split-shell seam and the
/// traveler's hair strands.
test "creature anatomy patterns produce visible material detail" {
  let style = CreatureStyle::make(5, 5)
  let roster = creature_library()
  let bird = render_creature(roster[CREATURE_BIRD], 0, 0.0, 0.0, 2, style).unwrap()
  assert_true(creature_pattern_pixels(roster[CREATURE_BIRD], bird, CREATURE_FEATHERS) >= 12)
  let koi = render_creature(roster[CREATURE_KOI], 1, 0.0, 0.0, 2, style).unwrap()
  assert_true(creature_pattern_pixels(roster[CREATURE_KOI], koi, CREATURE_RAYS) >= 12)
  let beetle = render_creature(roster[CREATURE_BEETLE], 0, 0.0, 0.0, 2, style).unwrap()
  assert_true(creature_pattern_pixels(roster[CREATURE_BEETLE], beetle, CREATURE_SEAM) >= 8)
  let traveler = render_creature(roster[CREATURE_TRAVELER], 0, 0.0, 0.0, 2, style).unwrap()
  assert_true(creature_pattern_pixels(roster[CREATURE_TRAVELER], traveler, CREATURE_RAYS) >= 6)
  let sapling = render_creature(roster[CREATURE_SAPLING], 0, 0.0, 0.0, 2, style).unwrap()
  assert_true(creature_pattern_pixels(roster[CREATURE_SAPLING], sapling, CREATURE_LEAF) >= 12)
  let serpent = render_creature(roster[CREATURE_SERPENT], 0, 0.0, 0.0, 2, style).unwrap()
  assert_true(creature_pattern_pixels(roster[CREATURE_SERPENT], serpent, CREATURE_BANDS) >= 12)
  let moth = render_creature(roster[CREATURE_MOTH], 0, 0.0, 0.0, 2, style).unwrap()
  assert_true(creature_pattern_pixels(roster[CREATURE_MOTH], moth, CREATURE_FEATHERS) >= 12)
  let brute = render_creature(roster[CREATURE_BRUTE], 0, 0.0, 0.0, 2, style).unwrap()
  assert_true(creature_pattern_pixels(roster[CREATURE_BRUTE], brute, CREATURE_SEAM) >= 8)
}

///|
/// Visible bead, glint and invalid-glint pixels of one eye bone.
fn creature_eye_pixels(
  creature : Creature,
  frame : CreatureFrame,
  bone : Int32,
) -> (Int32, Int32, Int32) {
  let mut bead = 0
  let mut glint = 0
  let mut invalid = 0
  for offset in 0..<frame.field.owner.length() {
    if frame.field.owner[offset] != bone {
      continue
    }
    bead += 1
    if frame.field.mat[offset].to_int() == creature.bones[bone].pattern_material {
      glint += 1
      if frame.field.stop[offset].to_int() != CREATURE_RAMP_STOPS - 1 ||
        frame.field.kind[offset].to_int() == CREATURE_OUTLINE {
        invalid += 1
      }
    }
  }
  (bead, glint, invalid)
}

///|
/// Every roster creature keeps a readable eye in both profiles and two eyes
/// from the front. Koi and beetles keep both side eyes visible from behind
/// too; the traveler's hood and the fox's head correctly hide them there.
test "creature eyes stay visible in both profiles and from the front" {
  let quarter = 1.5707963267948966
  let pi = 3.141592653589793
  let style = CreatureStyle::make(5, 5)
  for creature in creature_library() {
    let eyes : Array[Int32] = []
    for i in 0..<creature.bones.length() {
      if creature_pattern(creature.bones[i]) == CREATURE_EYE {
        eyes.push(i)
      }
    }
    assert_true(eyes.length() == 0 || eyes.length() == 2)
    if eyes.length() == 0 {
      continue
    }
    for yaw in [0.0, pi] {
      let frame = render_creature(creature, 1, 0.0, yaw, 1, style).unwrap()
      let mut bead = 0
      let mut glint = 0
      for eye in FixedArray::from_array(eyes) {
        let (b, g, bad) = creature_eye_pixels(creature, frame, eye)
        bead += b
        glint += g
        assert_eq(bad, 0)
      }
      assert_true(bead >= 2)
      assert_eq(glint, 1)
    }
    let front = render_creature(creature, 1, 0.0, quarter, 1, style).unwrap()
    for eye in FixedArray::from_array(eyes) {
      let (bead, glint, bad) = creature_eye_pixels(creature, front, eye)
      assert_true(bead >= 2)
      assert_eq(glint, 1)
      assert_eq(bad, 0)
    }
    // The glint is one output pixel, so its coordinate must follow the
    // native-grid snap through an HD re-render instead of staying at 1x.
    let hd = render_creature(creature, 1, 0.0, quarter, 3, style).unwrap()
    for eye in FixedArray::from_array(eyes) {
      let (bead, glint, bad) = creature_eye_pixels(creature, hd, eye)
      assert_true(bead >= 8)
      assert_eq(glint, 1)
      assert_eq(bad, 0)
    }
    if creature.name == "KOI" || creature.name == "BEETLE" {
      let back = render_creature(creature, 1, 0.0, 3.0 * quarter, 1, style).unwrap()
      let mut back_glint = 0
      for eye in FixedArray::from_array(eyes) {
        let (bead, glint, bad) = creature_eye_pixels(creature, back, eye)
        assert_true(bead >= 2)
        back_glint += glint
        assert_eq(bad, 0)
      }
      assert_true(back_glint >= 1)
    }
  }
}

///|
/// A blink is a readable one-row bead, not a disappeared eye: the closed eye
/// snaps to the pixel centre while the open eye uses the grid corner.
test "creature blink keeps a visible eye line and removes the glint" {
  let style = CreatureStyle::make(5, 5)
  for creature in creature_library() {
    let clip = creature.clips[0]
    if clip.blink_at < 0.0 {
      continue
    }
    let frame = render_creature(creature, 0, clip.blink_at, 0.0, 1, style).unwrap()
    let mut visible = 0
    for i in 0..<creature.bones.length() {
      if creature_pattern(creature.bones[i]) != CREATURE_EYE {
        continue
      }
      let (bead, glint, bad) = creature_eye_pixels(creature, frame, i)
      visible += bead
      assert_true(bead <= 4)
      assert_eq(glint, 0)
      assert_eq(bad, 0)
    }
    assert_true(visible >= 1)
  }
}

///|
/// The koi's pectoral fins and the beetle's three leg pairs occupy opposite
/// sides of the body from both the front and the back, not a single column.
test "creature koi fins and beetle legs spread to both sides" {
  let quarter = 1.5707963267948966
  let style = CreatureStyle::make(5, 5)
  let roster = creature_library()
  for yaw in [quarter, 3.0 * quarter] {
    let koi = render_creature(roster[CREATURE_KOI], 1, 0.0, yaw, 1, style).unwrap()
    let koi_body = creature_bone_column(koi, 0)
    let koi_left = creature_bone_column(koi, 12)
    let koi_right = creature_bone_column(koi, 13)
    assert_true((koi_left - koi_body) * (koi_right - koi_body) < 0.0)
    assert_true((koi_left - koi_body).abs() > 1.0)
    assert_true((koi_right - koi_body).abs() > 1.0)
    let beetle = render_creature(roster[CREATURE_BEETLE], 1, 0.0, yaw, 1, style).unwrap()
    let body = creature_bone_column(beetle, 0)
    for pair in [(9, 12), (15, 18), (21, 24)] {
      let (left, right) = pair
      let a = creature_bone_column(beetle, left)
      let b = creature_bone_column(beetle, right)
      assert_true((a - body) * (b - body) < 0.0)
      assert_true((a - body).abs() > 1.0)
      assert_true((b - body).abs() > 1.0)
    }
  }
}

///|
/// The turn box is part of the art direction: even the AA ring keeps a
/// one-pixel margin at every eighth of a turn, so no nose, feeler or foot is
/// clipped by the native frame.
test "creature turn frames keep a one-pixel margin at every yaw" {
  let style = CreatureStyle::make(5, 5)
  for creature in creature_library() {
    for clip in 0..<creature.clip_count() {
      for step in 0..<16 {
        let yaw = step.to_double() * 0.39269908169872414
        let frame = render_creature(creature, clip, 0.25, yaw, 1, style).unwrap()
        assert_true(frame.field.min_x >= 1)
        assert_true(frame.field.min_y >= 1)
        assert_true(frame.field.max_x < frame.field.width - 1)
        assert_true(frame.field.max_y < frame.field.height - 1)
      }
    }
  }
}

///|
/// Card labels are drawn at native scale inside a 320-pixel surface; the
/// longest roster name and the six-material palette must still fit.
test "creature lab card labels fit their surfaces" {
  let style = CreatureStyle::make(5, 5)
  for creature in creature_library() {
    let pipeline = "02 PIPELINE - " + creature.name + " - P0.00 - 10 STAGES"
    assert_true(text_width(pipeline, 1) <= 304)
    for clip in 0..<creature.clip_count() {
      let motion = creature.clips[clip]
      let title = "03 MOTION - " + motion.name + " - 8F - " +
        creature_hundredths(motion.loop_seconds()) + "S - TURN 0..315"
      assert_true(text_width(title, 1) <= 304)
    }
    let frame = render_creature(creature, 1, 0.0, 0.0, 1, style).unwrap()
    let field = frame.field
    let materials = creature.ramps.length()
    let available = 320 - (10 + materials * 22 + 12)
    let facts = [
      "SHADOW>VIOLET LIGHT>SUN",
      "BONES " + creature.bone_count().to_string() + "  CLIPS " + creature.clip_count().to_string(),
      "CLIP " + creature.clips[1].name + "  " + creature.clips[1].frames.to_string() + " FRAMES",
      "SPRITE " + field.width.to_string() + "x" + field.height.to_string() +
        "  INK " + (field.max_x - field.min_x + 1).to_string() + "x" +
        (field.max_y - field.min_y + 1).to_string(),
      "COLORS " + field.unique_colors.to_string() + " OF " +
        (materials * CREATURE_RAMP_STOPS).to_string(),
    ]
    for fact in facts {
      assert_true(text_width(fact, 1) <= available)
    }
  }
}

///|
/// The hood opening faces the face: it is open in both profiles and from the
/// front, and has closed once the viewer is behind the traveler.
test "creature hood opening faces its cutter and closes from behind" {
  let traveler = creature_library()[CREATURE_TRAVELER]
  let quarter = 1.5707963267948966
  assert_true(creature_face_pixels(traveler, 0.0) >= 12)
  assert_true(creature_face_pixels(traveler, quarter) >= 40)
  assert_true(creature_face_pixels(traveler, 3.141592653589793) >= 12)
  assert_eq(creature_face_pixels(traveler, 3.0 * quarter), 0)
}
