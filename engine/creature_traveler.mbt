///|
/// The traveler: an indigo hood and shoulder cape, crimson folded robe, gold
/// scarf and belt, a readable face with nose and mouth, jointed arms and
/// hands, paneled skirt and compact boots. 37 bones in a 40 x 38 box.
fn build_traveler() -> Creature {
  let up = 1.5707963267948966
  let down = -1.5707963267948966
  let crimson = 0
  let skin = 1
  let ink = 2
  let gold = 3
  let glint = 4
  let indigo = 5
  let hair = 6
  let bones = FixedArray::make(37, CreatureBone::make(-1, 1.0, 1.0, 1.0, 0.0, 0))
  // Robe: a fitted upper body and a separately flared skirt.
  bones[0] = creature_bone(-1, 0.0, 16.0, 19.0, up, 6.0, 3.0, 2.6, crimson)
    .boxy(0.55)
    .flat(2.0)
    .with_folds()
  bones[1] = creature_child(0, 3.141592653589793, 8.5, 2.8, 4.0, crimson)
    .boxy(0.65)
    .flat(2.2)
    .with_folds()
    .with_pattern(CREATURE_HEM, 1.0, 0.25, gold)
  // Two cape panels give the shoulders width from both front and back.
  let cape = creature_child(0, 1.88, 6.5, 2.6, 3.6, indigo)
    .lifted(1.5)
    .boxy(0.45)
    .flat(2.4)
    .with_folds()
    .with_rim(0.7)
  bones[2] = cape
  bones[3] = creature_mirror(cape, 0, -1.5)
  bones[4] = creature_child(0, 0.0, 1.8, 1.1, 1.0, skin)
  bones[5] = creature_bone(4, up, 1.2, 0.0, up, 3.2, 2.0, 1.8, skin)
    .blend_with(0.45)
    .flat(1.6)
  // Hood sits behind the face and cuts a real opening around it.
  bones[6] = creature_child(4, 0.0, 3.8, 2.6, 2.4, indigo)
    .blend_with(0.7)
    .lifted(-0.6)
    .cut_by(5)
    .with_rim(0.9)
  let hood_rim = creature_bone(5, up, 0.8, 0.6, 1.45, 3.8, 0.40, 0.18, indigo)
    .lifted(1.8)
    .blend_with(0.3)
    .with_rim(0.6)
  bones[7] = hood_rim
  bones[8] = creature_mirror(hood_rim, 5, -1.8)
  bones[9] = creature_child(6, 0.63, 3.0, 1.2, 0.15, indigo)
    .blend_with(0.4)
  bones[10] = creature_child(5, 0.0, 1.4, 1.2, 0.9, hair)
    .with_pattern(CREATURE_RAYS, 2.0, 0.8, indigo)
  let hair_side = creature_bone(5, up, 0.2, -0.2, down, 4.2, 0.9, 0.40, hair)
    .lifted(2.2)
    .with_outline(0.35)
    .with_pattern(CREATURE_RAYS, 2.0, 0.8, indigo)
  bones[11] = hair_side
  bones[12] = creature_mirror(hair_side, 5, -2.2)
  let traveler_eye = creature_glint_bone(5, up, 1.3, 3.2, 2.4, 0.8, 2, glint)
  bones[13] = traveler_eye
  bones[14] = creature_mirror(traveler_eye, 5, -2.4)
  bones[15] = creature_bone(5, up, -0.1, 2.2, 0.0, 0.6, 0.35, 0.25, skin)
    .with_outline(0.35)
    .with_floor(0.35)
  bones[16] = creature_bone(5, up, 0.7, 2.1, 0.0, 0.5, 0.12, 0.08, ink)
    .with_outline(0.0)
    .with_floor(0.25)
  // Arms: shoulder, elbow and hand are separate silhouette masses.
  let upper_arm = creature_child(0, -2.69, 4.2, 1.15, 0.90, indigo)
    .lifted(1.8)
    .boxy(0.25)
    .with_folds()
  let forearm = creature_child(17, -0.35, 3.6, 0.90, 0.72, indigo)
    .with_folds()
  let hand = creature_child(18, 0.15, 1.0, 0.72, 0.58, skin)
    .boxy(0.35)
  bones[17] = upper_arm
  bones[18] = forearm
  bones[19] = hand
  bones[20] = creature_mirror(upper_arm, 0, -1.8)
  bones[21] = creature_mirror(forearm, 20, 0.0)
  bones[22] = creature_mirror(hand, 21, 0.0)
  // Belt, buckle and long robe trim make the waist readable in every view.
  bones[23] = creature_bone(0, up, 1.0, 0.0, 0.0, 5.6, 0.45, 0.45, gold)
    .lifted(2.1)
    .boxy(0.6)
  bones[24] = creature_bone(0, up, 1.0, -2.8, 0.0, 0.8, 0.60, 0.50, gold)
    .lifted(2.2)
    .boxy(0.7)
  let trim = creature_bone(1, down, -1.0, 4.0, down, 4.5, 0.18, 0.12, gold)
    .lifted(1.6)
    .with_outline(0.0)
    .with_floor(0.45)
  bones[25] = trim
  bones[26] = creature_mirror(trim, 1, -1.6)
  // Legs disappear under the robe, then resolve into shin and boot.
  let thigh = creature_child(1, 0.10, 4.2, 1.0, 0.80, ink)
    .lifted(1.0)
    .with_rim(0.25)
  let shin = creature_child(27, -0.15, 4.2, 0.75, 0.60, ink)
    .with_rim(0.25)
  let boot = creature_child(28, up + 0.10, 2.2, 0.80, 0.60, ink)
    .boxy(0.45)
    .with_rim(0.35)
  bones[27] = thigh
  bones[28] = shin
  bones[29] = boot
  bones[30] = creature_mirror(thigh, 1, -1.0)
  bones[31] = creature_mirror(shin, 30, 0.0)
  bones[32] = creature_mirror(boot, 31, 0.0)
  // Scarf collar and a three-segment trailing tail.
  bones[33] = creature_bone(4, up, 0.0, -2.0, 0.0, 4.0, 0.65, 0.55, gold)
    .lifted(2.2)
    .boxy(0.5)
  bones[34] = creature_bone(4, up, -0.3, -1.2, 2.70, 3.0, 0.90, 0.70, gold)
    .lifted(-1.4)
    .with_outline(0.0)
    .with_floor(0.5)
  bones[35] = creature_child(34, 0.20, 3.0, 0.75, 0.60, gold)
    .blend_with(0.4)
    .with_outline(0.0)
    .with_floor(0.5)
  bones[36] = creature_child(35, -0.30, 2.8, 0.60, 0.35, gold)
    .blend_with(0.3)
    .with_outline(0.0)
    .with_floor(0.5)
  let walk = CreatureClip::make(
    "WALK",
    8,
    FixedArray::from_array([
      CreatureKey::make(27, 0, 0.46, 0.0, 1.0),
      CreatureKey::make(28, 0, 0.28, 0.45, 1.0),
      CreatureKey::make(29, 0, 0.22, 0.50, 1.0),
      CreatureKey::make(30, 0, 0.46, 0.5, 1.0),
      CreatureKey::make(31, 0, 0.28, 0.95, 1.0),
      CreatureKey::make(32, 0, 0.22, 0.0, 1.0),
      CreatureKey::make(17, 0, 0.34, 0.5, 1.0),
      CreatureKey::make(18, 0, 0.20, 0.60, 1.0),
      CreatureKey::make(20, 0, 0.34, 0.0, 1.0),
      CreatureKey::make(21, 0, 0.20, 0.10, 1.0),
      CreatureKey::make(0, 0, 0.025, 0.25, 2.0),
      CreatureKey::make(2, 0, 0.08, 0.0, 1.0),
      CreatureKey::make(3, 0, 0.08, 0.5, 1.0),
      CreatureKey::make(6, 0, 0.04, 0.25, 2.0),
      CreatureKey::make(34, 0, 0.24, 0.0, 1.0),
      CreatureKey::make(35, 0, 0.30, 0.08, 1.0),
      CreatureKey::make(36, 0, 0.36, 0.16, 1.0),
    ]),
  )
    .with_bob(0.35, 0.25, 2.0).with_duration(0.7)
  let idle = CreatureClip::make(
    "IDLE",
    8,
    FixedArray::from_array([
      CreatureKey::make(0, 1, 0.025, 0.0, 1.0),
      CreatureKey::make(1, 1, 0.018, 0.0, 1.0),
      CreatureKey::make(5, 0, 0.025, 0.2, 1.0),
      CreatureKey::make(11, 0, 0.05, 0.3, 2.0),
      CreatureKey::make(12, 0, 0.05, 0.7, 2.0),
      CreatureKey::make(17, 0, 0.035, 0.0, 1.0),
      CreatureKey::make(20, 0, 0.035, 0.5, 1.0),
      CreatureKey::make(34, 0, 0.16, 0.0, 1.0),
      CreatureKey::make(35, 0, 0.20, 0.10, 1.0),
      CreatureKey::make(36, 0, 0.26, 0.20, 1.0),
    ]),
  )
    .with_bob(0.08, 0.0, 1.0)
    .with_blink(0.55, 0.025).with_duration(2.4)
  let ramps = FixedArray::from_array([
    creature_ramp(rgb(204, 52, 56)),
    creature_ramp(rgb(242, 190, 144)),
    creature_ramp(rgb(40, 30, 52)),
    creature_ramp(rgb(248, 202, 88)),
    creature_ramp(rgb(255, 250, 236)),
    creature_ramp(rgb(66, 72, 156)),
    creature_ramp(rgb(24, 22, 48)),
  ])
  Creature::make(
    "TRAVELER",
    40,
    38,
    0.0,
    2.0,
    bones,
    ramps,
    FixedArray::from_array([idle, walk]),
  )
}
