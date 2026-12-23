///|
/// The bird: a rounded abdomen and chest, short neck, distinct head, two-part
/// beak, layered wing coverts and primaries, fanned tail and jointed feet.
/// 31 bones in a 40 x 34 box, facing right.
fn build_bird() -> Creature {
  let up = 1.5707963267948966
  let down = -1.5707963267948966
  let blue = 0
  let cream = 1
  let beak = 3
  let glint = 4
  let navy = 5
  let lower_beak = 6
  let bones = FixedArray::make(31, CreatureBone::make(-1, 1.0, 1.0, 1.0, 0.0, 0))
  bones[0] = creature_bone(-1, 0.0, 14.0, 15.0, 0.18, 5.2, 3.5, 3.9, blue)
    .boxy(0.22)
    .flat(2.6)
    .with_pattern(CREATURE_BELLY, 0.25, 0.0, cream)
  bones[1] = creature_child(0, 0.08, 4.2, 3.9, 3.2, blue)
    .blend_with(1.0)
    .flat(2.5)
    .with_pattern(CREATURE_BELLY, 0.35, 0.0, cream)
  bones[2] = creature_child(1, 0.50, 2.8, 2.6, 2.2, blue)
    .blend_with(0.9)
    .flat(2.0)
    .with_pattern(CREATURE_BELLY, 0.30, 0.0, cream)
  bones[3] = creature_child(2, -0.38, 2.6, 2.3, 2.0, blue)
    .blend_with(0.7)
    .flat(1.9)
  bones[4] = creature_child(3, -0.25, 2.8, 1.0, 0.12, beak)
    .blend_with(0.25)
    .boxy(0.2)
    .flat(0.65)
    .with_floor(0.45)
  bones[5] = creature_bone(3, 0.38, 1.5, -0.55, -0.12, 2.3, 0.42, 0.08, lower_beak)
    .blend_with(0.2)
    .flat(0.35)
    .with_outline(0.2)
    .with_floor(0.35)
  let bird_eye = creature_glint_bone(3, 0.38, 2.0, 0.75, 2.2, 0.75, 2, glint)
  bones[6] = bird_eye
  bones[7] = creature_mirror(bird_eye, 3, -2.2)
  // Two crown feathers give the jay a pointed silhouette instead of a ball.
  let crest = creature_bone(3, 0.38, -0.6, 1.8, 1.15, 1.8, 0.55, 0.08, navy)
    .lifted(0.5)
    .with_outline(0.2)
  bones[8] = crest
  bones[9] = creature_child(8, 0.28, 1.4, 0.32, 0.05, navy)
    .with_outline(0.0)
  bones[10] = creature_mirror(crest, 3, -0.5)
  bones[11] = creature_child(10, 0.28, 1.4, 0.32, 0.05, navy)
    .with_outline(0.0)
  // Folded wing: a dark upper plane, lighter coverts and three primaries.
  let wing = creature_bone(1, 0.26, 0.2, 0.8, 2.85, 5.8, 2.0, 1.3, navy)
    .lifted(3.0)
    .splayed(1.8)
    .boxy(0.3)
    .flat(0.7)
    .with_pattern(CREATURE_FEATHERS, 1.4, 0.0, blue)
  let covert = creature_bone(1, 0.26, 0.8, 1.4, 3.02, 4.6, 1.5, 0.65, blue)
    .lifted(3.5)
    .splayed(1.2)
    .flat(0.45)
    .with_pattern(CREATURE_FEATHERS, 1.1, 0.0, navy)
  let primary_a = creature_child(12, -0.18, 4.8, 0.62, 0.10, navy)
    .flat(0.25)
    .with_pattern(CREATURE_BANDS, 2.0, 0.25, blue)
  let primary_b = creature_child(12, 0.05, 5.6, 0.68, 0.10, navy)
    .flat(0.25)
    .with_pattern(CREATURE_BANDS, 2.4, 0.25, blue)
  let primary_c = creature_child(12, 0.28, 4.6, 0.58, 0.10, navy)
    .flat(0.25)
    .with_pattern(CREATURE_BANDS, 2.0, 0.25, blue)
  bones[12] = wing
  bones[13] = covert
  bones[14] = primary_a
  bones[15] = primary_b
  bones[16] = primary_c
  bones[17] = creature_mirror(wing, 1, -3.0)
  bones[18] = creature_mirror(covert, 1, -3.5)
  bones[19] = creature_mirror(primary_a, 17, 0.0)
  bones[20] = creature_mirror(primary_b, 17, 0.0)
  bones[21] = creature_mirror(primary_c, 17, 0.0)
  // Three tail feathers fan in both the sagittal plane and depth.
  let tail_a = creature_bone(0, 0.18, -0.4, 0.45, 3.141592653589793 + 0.22, 5.8, 0.75, 0.12, navy)
    .splayed(0.6)
    .flat(0.35)
    .with_pattern(CREATURE_BANDS, 3.0, 0.22, blue)
  let tail_b = creature_bone(0, 0.18, -0.4, 0.0, 3.141592653589793, 6.6, 0.78, 0.12, navy)
    .flat(0.35)
    .with_pattern(CREATURE_BANDS, 3.0, 0.22, blue)
  let tail_c = creature_bone(0, 0.18, -0.4, -0.45, 3.141592653589793 - 0.22, 5.8, 0.75, 0.12, navy)
    .splayed(-0.6)
    .flat(0.35)
    .with_pattern(CREATURE_BANDS, 3.0, 0.22, blue)
  bones[22] = tail_a
  bones[23] = tail_b
  bones[24] = tail_c
  // Jointed legs and compact forward feet.
  let leg = creature_bone(0, 0.18, 1.2, -3.0, down, 2.3, 0.35, 0.30, beak)
    .lifted(1.8)
    .with_outline(0.25)
    .with_floor(0.4)
  let shin = creature_child(25, 0.15, 1.8, 0.30, 0.22, beak)
    .with_outline(0.25)
    .with_floor(0.4)
  let foot = creature_child(26, up + 0.10, 1.8, 0.28, 0.16, beak)
    .boxy(0.25)
    .with_outline(0.2)
    .with_floor(0.4)
  bones[25] = leg
  bones[26] = shin
  bones[27] = foot
  bones[28] = creature_mirror(leg, 0, -1.8)
  bones[29] = creature_mirror(shin, 28, 0.0)
  bones[30] = creature_mirror(foot, 29, 0.0)
  let idle = CreatureClip::make(
    "IDLE",
    8,
    FixedArray::from_array([
      CreatureKey::make(0, 1, 0.025, 0.0, 1.0),
      CreatureKey::make(2, 0, 0.08, 0.1, 1.0),
      CreatureKey::make(3, 0, 0.10, 0.25, 1.0),
      CreatureKey::make(8, 0, 0.08, 0.3, 2.0),
      CreatureKey::make(10, 0, 0.08, 0.7, 2.0),
      CreatureKey::make(22, 0, 0.06, 0.0, 1.0),
      CreatureKey::make(24, 0, 0.06, 0.5, 1.0),
    ]),
  )
    .with_bob(0.25, 0.0, 2.0)
    .with_blink(0.4, 0.02).with_duration(2.0)
  let fly = CreatureClip::make(
    "FLY",
    8,
    FixedArray::from_array([
      CreatureKey::make(12, 0, 0.95, 0.0, 1.0),
      CreatureKey::make(17, 0, 0.95, 0.0, 1.0),
      CreatureKey::make(13, 0, 0.55, 0.08, 1.0),
      CreatureKey::make(18, 0, 0.55, 0.08, 1.0),
      CreatureKey::make(14, 0, 0.42, 0.16, 1.0),
      CreatureKey::make(15, 0, 0.48, 0.20, 1.0),
      CreatureKey::make(16, 0, 0.40, 0.24, 1.0),
      CreatureKey::make(19, 0, 0.42, 0.16, 1.0),
      CreatureKey::make(20, 0, 0.48, 0.20, 1.0),
      CreatureKey::make(21, 0, 0.40, 0.24, 1.0),
      CreatureKey::make(22, 0, 0.12, 0.2, 1.0),
      CreatureKey::make(23, 0, 0.10, 0.2, 1.0),
      CreatureKey::make(24, 0, 0.12, 0.2, 1.0),
      CreatureKey::make(2, 0, 0.08, 0.3, 1.0),
      CreatureKey::make(25, 0, 0.50, 0.5, 1.0),
      CreatureKey::make(28, 0, 0.50, 0.5, 1.0),
      CreatureKey::make(0, 1, -0.08, 0.25, 1.0),
    ]),
  )
    .with_bob(0.9, 0.5, 1.0).with_duration(0.4)
  Creature::make(
    "BIRD",
    40,
    34,
    0.0,
    1.0,
    bones,
    creature_ramps(FixedArray::from_array([
      rgb(64, 132, 224),
      rgb(246, 238, 214),
      rgb(30, 26, 44),
      rgb(246, 188, 64),
      rgb(255, 250, 236),
      rgb(30, 58, 140),
      rgb(122, 72, 32),
    ])),
    FixedArray::from_array([idle, fly]),
  )
}
