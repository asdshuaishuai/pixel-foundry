///|
/// The mirehopper: a broad frog body, raised eyes, folded hind legs, webbed
/// toes and a gain-driven throat sac. 27 bones, 50 x 38.
fn build_amphibian() -> Creature {
  let down = -1.5707963267948966
  let moss = 0
  let belly = 1
  let ink = 2
  let glint = 3
  let throat = 4
  let crest = 5
  let bones = FixedArray::make(27, CreatureBone::make(-1, 1.0, 1.0, 1.0, 0.0, 0))
  bones[0] = creature_bone(-1, 0.0, 0.0, 0.0, 0.0, 7.5, 3.8, 4.2, moss)
    .boxy(0.30)
    .flat(3.0)
    .with_pattern(CREATURE_BELLY, 0.70, 0.0, belly)
  bones[1] = creature_child(0, 0.08, 4.0, 4.2, 3.7, moss)
    .blend_with(0.9)
    .flat(2.8)
    .with_pattern(CREATURE_PATCHES, 1.2, 0.35, crest)
  bones[2] = creature_child(1, 0.24, 2.6, 3.1, 2.7, moss)
    .blend_with(0.7)
    .flat(2.2)
  bones[3] = creature_child(2, -0.14, 4.0, 2.7, 2.15, moss)
    .blend_with(0.55)
    .flat(2.0)
    .with_pattern(CREATURE_FACE, 0.4, 0.1, belly)
  bones[4] = creature_bone(3, 0.18, 1.2, -1.05, -0.18, 3.2, 0.72, 0.16, belly)
    .flat(0.65)
    .with_outline(0.25)
    .with_floor(0.45)
  let eye = creature_glint_bone(3, 0.18, 2.0, 1.15, 2.35, 0.88, ink, glint)
  bones[5] = eye
  bones[6] = creature_mirror(eye, 3, -2.35)
  bones[7] = creature_bone(2, 0.32, 1.2, -1.4, -0.35, 2.2, 1.35, 0.75, throat)
    .flat(1.15)
    .with_outline(0.2)
    .with_floor(0.40)
  // Hind legs: muscular thigh, folded shin and a long webbed foot.
  let thigh = creature_bone(0, 0.0, -1.2, -1.0, -2.18, 4.2, 1.55, 1.05, moss)
    .lifted(1.8)
    .blend_with(0.55)
    .flat(1.25)
  let shin = creature_child(8, 0.92, 4.0, 0.95, 0.58, moss)
    .with_rim(0.35)
  let foot = creature_child(9, 1.55, 2.6, 0.56, 0.20, belly)
    .boxy(0.15)
    .flat(0.35)
    .with_outline(0.2)
  bones[8] = thigh
  bones[9] = shin
  bones[10] = foot
  bones[11] = creature_mirror(thigh, 0, -1.8)
  bones[12] = creature_mirror(shin, 11, 0.0)
  bones[13] = creature_mirror(foot, 12, 0.0)
  // Front arms are slender and independent from the powerful rear legs.
  let arm = creature_bone(1, 0.08, 2.0, -1.2, down + 0.18, 3.0, 0.66, 0.46, moss)
    .lifted(2.1)
    .with_outline(0.35)
  let forearm = creature_child(14, 0.58, 2.5, 0.44, 0.30, moss)
  let hand = creature_child(15, 1.15, 1.5, 0.34, 0.12, belly)
    .flat(0.22)
  bones[14] = arm
  bones[15] = forearm
  bones[16] = hand
  bones[17] = creature_mirror(arm, 1, -2.1)
  bones[18] = creature_mirror(forearm, 17, 0.0)
  bones[19] = creature_mirror(hand, 18, 0.0)
  // Four toes per side read as a webbed fan rather than a single claw.
  for side in 0..<2 {
    let parent = if side == 0 { 10 } else { 13 }
    let lift = if side == 0 { 0.25 } else { -0.25 }
    for toe in 0..<2 {
      let angle = if toe == 0 { -0.28 } else { 0.24 }
      bones[20 + side * 2 + toe] = creature_child(parent, angle, 1.25, 0.16, 0.04, belly)
        .lifted(lift)
        .flat(0.12)
        .with_outline(0.0)
    }
  }
  // A low dorsal crest breaks the back silhouette without hiding the body.
  for i in 0..<3 {
    bones[24 + i] = creature_bone(0, 0.0, -0.8 + i.to_double() * 2.2, 3.1, 1.15 + i.to_double() * 0.12, 1.2 + i.to_double() * 0.25, 0.30, 0.04, crest)
      .lifted(0.35)
      .flat(0.18)
      .with_outline(0.15)
  }
  let idle = CreatureClip::make(
    "IDLE",
    8,
    FixedArray::from_array([
      CreatureKey::make(0, CREATURE_CHANNEL_GAIN, 0.025, 0.0, 1.0),
      CreatureKey::make(7, CREATURE_CHANNEL_GAIN, 0.070, 0.15, 1.0),
      CreatureKey::make(3, CREATURE_CHANNEL_ANGLE, 0.025, 0.25, 1.0),
      CreatureKey::make(8, CREATURE_CHANNEL_ANGLE, 0.030, 0.55, 1.0),
      CreatureKey::make(11, CREATURE_CHANNEL_ANGLE, 0.030, 0.05, 1.0),
      CreatureKey::make(24, CREATURE_CHANNEL_ANGLE, 0.045, 0.35, 1.0),
    ]),
  )
    .with_bob(0.10, 0.0, 1.0)
    .with_blink(0.38, 0.016)
    .with_duration(2.2)
  let hop = CreatureClip::make(
    "HOP",
    8,
    FixedArray::from_array([
      CreatureKey::make(0, CREATURE_CHANNEL_GAIN, -0.080, 0.0, 2.0),
      CreatureKey::make(1, CREATURE_CHANNEL_GAIN, 0.060, 0.25, 2.0),
      CreatureKey::make(7, CREATURE_CHANNEL_GAIN, 0.180, 0.0, 1.0),
      CreatureKey::make(8, CREATURE_CHANNEL_ANGLE, 0.420, 0.0, 1.0),
      CreatureKey::make(9, CREATURE_CHANNEL_ANGLE, 0.360, 0.12, 1.0),
      CreatureKey::make(11, CREATURE_CHANNEL_ANGLE, 0.420, 0.5, 1.0),
      CreatureKey::make(12, CREATURE_CHANNEL_ANGLE, 0.360, 0.62, 1.0),
      CreatureKey::make(14, CREATURE_CHANNEL_ANGLE, 0.250, 0.25, 1.0),
      CreatureKey::make(17, CREATURE_CHANNEL_ANGLE, 0.250, 0.75, 1.0),
    ]),
  )
    .with_bob(0.85, 0.0, 1.0)
    .with_duration(0.7)
  Creature::make(
    "MIREHOPPER",
    50,
    38,
    22.0,
    13.0,
    bones,
    creature_ramps(FixedArray::from_array([
      rgb(92, 154, 74),
      rgb(224, 220, 160),
      rgb(28, 44, 42),
      rgb(255, 248, 214),
      rgb(226, 150, 92),
      rgb(54, 112, 78),
    ])),
    FixedArray::from_array([idle, hop]),
  )
}
