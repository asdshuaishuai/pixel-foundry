///|
/// The gatekeeper: a heavy original guardian with a broad chest, horned head,
/// layered armour, jointed limbs and a low armoured tail. 38 bones, 58 x 50.
fn build_brute() -> Creature {
  let armor = 0
  let leather = 1
  let ink = 2
  let glint = 3
  let horn = 4
  let rust = 5
  let bones = FixedArray::make(38, CreatureBone::make(-1, 1.0, 1.0, 1.0, 0.0, 0))
  bones[0] = creature_bone(-1, 0.0, 0.0, 0.0, 0.0, 5.5, 4.0, 4.4, leather)
    .boxy(0.35)
    .flat(3.2)
  bones[1] = creature_child(0, 0.06, 4.8, 4.4, 4.9, armor)
    .blend_with(0.8)
    .flat(3.5)
    .with_pattern(CREATURE_SEAM, 0.18, 0.25, ink)
  bones[2] = creature_child(1, 0.08, 4.8, 4.9, 4.5, armor)
    .blend_with(0.9)
    .flat(3.4)
    .with_pattern(CREATURE_SCALES, 1.4, 0.0, rust)
  bones[3] = creature_child(2, 0.34, 2.4, 3.0, 2.7, leather)
    .blend_with(0.6)
    .flat(2.2)
  bones[4] = creature_child(3, -0.18, 4.0, 2.8, 2.25, armor)
    .blend_with(0.55)
    .flat(1.7)
    .with_pattern(CREATURE_FACE, 0.3, 0.0, leather)
  bones[5] = creature_bone(4, 0.16, 1.2, -1.15, -0.15, 3.0, 1.05, 0.55, leather)
    .flat(0.9)
    .with_outline(0.3)
  let eye = creature_glint_bone(4, 0.16, 2.15, 0.92, 2.65, 0.80, ink, glint)
  bones[6] = eye
  bones[7] = creature_glint_bone(4, 0.16, 2.15, 0.42, -2.65, 0.80, ink, glint)
  let horn_near = creature_bone(4, 0.16, -0.6, 1.7, 1.10, 3.2, 0.72, 0.34, horn)
    .lifted(1.0)
    .with_pattern(CREATURE_TIP, 0.70, 0.0, glint)
    .with_outline(0.3)
  bones[8] = horn_near
  bones[9] = creature_child(8, -0.28, 2.2, 0.34, 0.04, horn)
    .with_outline(0.15)
  bones[10] = creature_mirror(horn_near, 4, -1.0)
  bones[11] = creature_child(10, -0.28, 2.2, 0.34, 0.04, horn)
    .with_outline(0.15)
  bones[12] = creature_bone(5, -0.15, 1.6, -0.45, -0.55, 1.3, 0.30, 0.03, horn)
    .lifted(0.65)
    .with_outline(0.0)
  bones[13] = creature_bone(5, -0.15, 1.6, -0.45, -0.55, 1.3, 0.30, 0.03, horn)
    .lifted(-0.65)
    .with_outline(0.0)
  // Shoulder masses and three-part arms.
  let shoulder = creature_bone(2, 0.14, 0.0, 0.8, 1.35, 2.8, 2.0, 1.55, armor)
    .lifted(1.9)
    .blend_with(0.65)
    .flat(1.7)
  bones[14] = shoulder
  bones[15] = creature_mirror(shoulder, 2, -1.9)
  let upper = creature_bone(14, 1.35, 0.0, 0.0, -1.05, 4.4, 1.55, 1.15, leather)
    .lifted(0.35)
    .flat(1.2)
  bones[16] = upper
  bones[17] = creature_mirror(upper, 15, -0.35)
  let forearm = creature_child(16, 0.48, 3.8, 1.15, 0.88, armor)
    .flat(1.0)
    .with_pattern(CREATURE_BANDS, 2.0, 0.18, rust)
  bones[18] = forearm
  bones[19] = creature_mirror(forearm, 17, 0.0)
  let fist = creature_child(18, 0.72, 2.0, 1.05, 0.72, leather)
    .boxy(0.35)
    .flat(0.85)
  bones[20] = fist
  bones[21] = creature_mirror(fist, 19, 0.0)
  // Wide stance, articulated shins and flat armoured feet.
  let thigh = creature_bone(0, 0.0, -0.8, -1.0, -1.92, 4.4, 1.95, 1.35, leather)
    .lifted(1.6)
    .flat(1.5)
  bones[22] = thigh
  bones[23] = creature_mirror(thigh, 0, -1.6)
  let shin = creature_child(22, 0.62, 3.8, 1.30, 0.86, armor)
    .flat(1.05)
    .with_pattern(CREATURE_SEAM, 0.12, 0.15, ink)
  bones[24] = shin
  bones[25] = creature_mirror(shin, 23, 0.0)
  let foot = creature_child(24, 1.05, 2.6, 1.05, 0.62, armor)
    .boxy(0.45)
    .flat(0.8)
  bones[26] = foot
  bones[27] = creature_mirror(foot, 25, 0.0)
  // Tail is a three-bone counterweight with a blunt armoured tip.
  bones[28] = creature_bone(0, 0.0, -0.8, 0.8, 2.75, 4.0, 1.15, 0.78, armor)
    .flat(0.9)
  bones[29] = creature_child(28, 0.30, 3.6, 0.78, 0.52, armor)
    .flat(0.7)
  bones[30] = creature_child(29, 0.24, 2.8, 0.52, 0.18, armor)
    .boxy(0.30)
    .flat(0.45)
  // Overlapping plates sit above the body instead of replacing its volume.
  bones[31] = creature_bone(2, 0.14, 0.8, 1.2, 0.05, 3.4, 3.4, 2.5, armor)
    .lifted(2.6)
    .flat(0.55)
    .with_pattern(CREATURE_SEAM, 0.14, 0.20, ink)
    .with_outline(0.35)
  bones[32] = creature_bone(1, 0.06, 0.0, -1.2, 0.0, 1.2, 4.3, 4.3, leather)
    .flat(0.65)
    .with_pattern(CREATURE_BANDS, 4.0, 0.30, rust)
  bones[33] = creature_bone(2, 0.14, -0.5, 2.6, 1.20, 2.0, 0.62, 0.08, horn)
    .lifted(0.8)
    .with_outline(0.2)
  bones[34] = creature_bone(14, 1.35, 0.0, 0.4, 0.15, 2.6, 1.8, 1.2, armor)
    .lifted(1.1)
    .flat(0.45)
    .with_pattern(CREATURE_SCALES, 1.0, 0.0, rust)
  bones[35] = creature_mirror(bones[34], 15, -1.1)
  bones[36] = creature_bone(1, 0.06, -0.4, 1.8, 2.90, 3.0, 2.4, 1.4, armor)
    .lifted(1.4)
    .flat(0.55)
    .with_pattern(CREATURE_RAYS, 3.0, 0.25, horn)
  bones[37] = creature_child(30, 0.0, 1.2, 0.42, 0.06, horn)
    .boxy(0.35)
    .with_outline(0.15)
  let idle = CreatureClip::make(
    "IDLE",
    8,
    FixedArray::from_array([
      CreatureKey::make(1, CREATURE_CHANNEL_GAIN, 0.018, 0.0, 1.0),
      CreatureKey::make(2, CREATURE_CHANNEL_GAIN, 0.022, 0.25, 1.0),
      CreatureKey::make(4, CREATURE_CHANNEL_ANGLE, 0.035, 0.20, 1.0),
      CreatureKey::make(16, CREATURE_CHANNEL_ANGLE, 0.045, 0.0, 1.0),
      CreatureKey::make(17, CREATURE_CHANNEL_ANGLE, 0.045, 0.5, 1.0),
      CreatureKey::make(28, CREATURE_CHANNEL_ANGLE, 0.090, 0.10, 1.0),
      CreatureKey::make(29, CREATURE_CHANNEL_ANGLE, 0.120, 0.25, 1.0),
      CreatureKey::make(30, CREATURE_CHANNEL_ANGLE, 0.150, 0.40, 1.0),
    ]),
  )
    .with_bob(0.10, 0.0, 1.0)
    .with_blink(0.56, 0.020)
    .with_duration(2.6)
  let walk = CreatureClip::make(
    "WALK",
    8,
    FixedArray::from_array([
      CreatureKey::make(22, CREATURE_CHANNEL_ANGLE, 0.360, 0.0, 1.0),
      CreatureKey::make(24, CREATURE_CHANNEL_ANGLE, 0.300, 0.12, 1.0),
      CreatureKey::make(23, CREATURE_CHANNEL_ANGLE, 0.360, 0.5, 1.0),
      CreatureKey::make(25, CREATURE_CHANNEL_ANGLE, 0.300, 0.62, 1.0),
      CreatureKey::make(16, CREATURE_CHANNEL_ANGLE, 0.180, 0.5, 1.0),
      CreatureKey::make(17, CREATURE_CHANNEL_ANGLE, 0.180, 0.0, 1.0),
      CreatureKey::make(0, CREATURE_CHANNEL_GAIN, -0.025, 0.0, 2.0),
      CreatureKey::make(28, CREATURE_CHANNEL_ANGLE, 0.140, 0.0, 1.0),
      CreatureKey::make(29, CREATURE_CHANNEL_ANGLE, 0.180, 0.18, 1.0),
    ]),
  )
    .with_bob(0.32, 0.0, 2.0)
    .with_duration(0.9)
  Creature::make(
    "GATEKEEPER",
    58,
    50,
    28.0,
    18.0,
    bones,
    creature_ramps(FixedArray::from_array([
      rgb(66, 118, 120),
      rgb(120, 82, 58),
      rgb(28, 34, 44),
      rgb(242, 232, 198),
      rgb(196, 182, 142),
      rgb(166, 88, 54),
    ])),
    FixedArray::from_array([idle, walk]),
  )
}
