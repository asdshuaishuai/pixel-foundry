///|
/// The beetle: a rounded abdominal tip, two glossy elytra with a dark seam,
/// separate pronotum and head, amber eyes, curved horn and mandibles, six
/// three-segment legs and clubbed antennae. 34 bones in a 52 x 32 box.
fn build_beetle() -> Creature {
  let down = -1.5707963267948966
  let shell = 0
  let dark = 1
  let ink = 2
  let glint = 3
  let amber = 4
  let bones = FixedArray::make(34, CreatureBone::make(-1, 1.0, 1.0, 1.0, 0.0, 0))
  bones[0] = creature_bone(-1, 0.0, 15.0, 14.0, 0.08, 14.0, 4.8, 3.9, shell)
    .boxy(0.5)
    .flat(4.0)
    .with_gloss(0.8)
    .with_rim(1.2)
    .with_pattern(CREATURE_SEAM, 0.22, 0.25, ink)
  bones[1] = creature_child(0, 0.05, 4.0, 3.9, 3.3, shell)
    .blend_with(0.7)
    .boxy(0.55)
    .flat(3.5)
    .with_pattern(CREATURE_BANDS, 1.0, 0.12, ink)
  bones[2] = creature_child(1, -0.12, 3.8, 2.7, 2.0, dark)
    .blend_with(0.6)
    .boxy(0.25)
    .flat(2.2)
  let beetle_eye = creature_glint_bone(2, 0.01, 3.0, 0.8, 3.4, 0.75, amber, glint)
  bones[3] = beetle_eye
  bones[4] = creature_mirror(beetle_eye, 2, -3.4)
  bones[5] = creature_bone(2, 0.01, 0.2, 1.8, 1.05, 3.8, 0.85, 0.45, dark)
    .blend_with(0.3)
    .with_rim(0.5)
  bones[6] = creature_child(5, -0.55, 2.8, 0.45, 0.12, dark).with_rim(0.5)
  let mandible = creature_bone(2, 0.01, 2.8, -0.8, -0.40, 1.8, 0.48, 0.12, ink)
    .lifted(1.1)
    .with_outline(0.25)
    .with_floor(0.25)
  bones[7] = mandible
  bones[8] = creature_mirror(mandible, 2, -1.1)
  // Front leg: femur, tibia and tarsus each rotate with a phase lag.
  let front = creature_bone(1, 0.13, 1.0, -2.2, down + 0.65, 3.2, 0.80, 0.60, dark)
    .lifted(4.2)
    .splayed(3.6)
    .with_outline(0.35)
    .with_rim(0.4)
  let front_tibia = creature_child(9, -0.45, 3.8, 0.55, 0.32, dark)
    .with_outline(0.3)
    .with_rim(0.4)
  let front_tarsus = creature_child(10, 0.55, 2.2, 0.32, 0.12, dark)
    .with_outline(0.2)
    .with_rim(0.4)
  bones[9] = front
  bones[10] = front_tibia
  bones[11] = front_tarsus
  bones[12] = creature_mirror(front, 1, -4.2)
  bones[13] = creature_mirror(front_tibia, 12, 0.0)
  bones[14] = creature_mirror(front_tarsus, 13, 0.0)
  let mid = creature_bone(0, 0.08, 0.0, -4.0, down - 0.05, 3.4, 0.85, 0.62, dark)
    .lifted(4.6)
    .splayed(4.0)
    .with_outline(0.35)
    .with_rim(0.4)
  let mid_tibia = creature_child(15, 0.25, 4.2, 0.60, 0.35, dark)
    .with_outline(0.3)
    .with_rim(0.4)
  let mid_tarsus = creature_child(16, -0.35, 2.4, 0.35, 0.12, dark)
    .with_outline(0.2)
    .with_rim(0.4)
  bones[15] = mid
  bones[16] = mid_tibia
  bones[17] = mid_tarsus
  bones[18] = creature_mirror(mid, 0, -4.6)
  bones[19] = creature_mirror(mid_tibia, 18, 0.0)
  bones[20] = creature_mirror(mid_tarsus, 19, 0.0)
  let hind = creature_bone(0, 0.08, -5.0, -3.2, down - 0.75, 3.8, 0.95, 0.70, dark)
    .lifted(4.6)
    .splayed(4.2)
    .with_outline(0.35)
    .with_rim(0.4)
  let hind_tibia = creature_child(21, 0.55, 4.6, 0.68, 0.40, dark)
    .with_outline(0.3)
    .with_rim(0.4)
  let hind_tarsus = creature_child(22, -0.45, 2.6, 0.40, 0.14, dark)
    .with_outline(0.2)
    .with_rim(0.4)
  bones[21] = hind
  bones[22] = hind_tibia
  bones[23] = hind_tarsus
  bones[24] = creature_mirror(hind, 0, -4.6)
  bones[25] = creature_mirror(hind_tibia, 24, 0.0)
  bones[26] = creature_mirror(hind_tarsus, 25, 0.0)
  // Antennae: base, curved stem and a visible club.
  let antenna = creature_bone(2, 0.01, 1.2, 1.4, 0.75, 2.2, 0.28, 0.20, dark)
    .lifted(1.4)
    .with_outline(0.0)
    .with_floor(0.4)
  let antenna_stem = creature_child(27, 0.45, 2.8, 0.20, 0.16, dark)
    .with_outline(0.0)
    .with_floor(0.4)
  let antenna_club = creature_child(28, 0.15, 0.9, 0.32, 0.22, dark)
    .boxy(0.4)
    .with_outline(0.0)
    .with_floor(0.4)
  bones[27] = antenna
  bones[28] = antenna_stem
  bones[29] = antenna_club
  bones[30] = creature_mirror(antenna, 2, -1.4)
  bones[31] = creature_mirror(antenna_stem, 30, 0.0)
  bones[32] = creature_mirror(antenna_club, 31, 0.0)
  bones[33] = creature_bone(0, 0.08, -0.5, -0.2, 3.141592653589793, 2.4, 3.6, 2.6, shell)
    .blend_with(0.4)
    .with_pattern(CREATURE_BANDS, 1.0, 0.18, ink)
  let walk = CreatureClip::make(
    "WALK",
    8,
    FixedArray::from_array([
      CreatureKey::make(9, 0, 0.34, 0.0, 1.0),
      CreatureKey::make(10, 0, 0.30, 0.10, 1.0),
      CreatureKey::make(11, 0, 0.22, 0.20, 1.0),
      CreatureKey::make(12, 0, 0.34, 0.5, 1.0),
      CreatureKey::make(13, 0, 0.30, 0.60, 1.0),
      CreatureKey::make(14, 0, 0.22, 0.70, 1.0),
      CreatureKey::make(15, 0, 0.32, 0.5, 1.0),
      CreatureKey::make(16, 0, 0.28, 0.60, 1.0),
      CreatureKey::make(17, 0, 0.20, 0.70, 1.0),
      CreatureKey::make(18, 0, 0.32, 0.0, 1.0),
      CreatureKey::make(19, 0, 0.28, 0.10, 1.0),
      CreatureKey::make(20, 0, 0.20, 0.20, 1.0),
      CreatureKey::make(21, 0, 0.30, 0.0, 1.0),
      CreatureKey::make(22, 0, 0.26, 0.10, 1.0),
      CreatureKey::make(23, 0, 0.18, 0.20, 1.0),
      CreatureKey::make(24, 0, 0.30, 0.5, 1.0),
      CreatureKey::make(25, 0, 0.26, 0.60, 1.0),
      CreatureKey::make(26, 0, 0.18, 0.70, 1.0),
      CreatureKey::make(0, 0, 0.02, 0.25, 2.0),
      CreatureKey::make(27, 0, 0.20, 0.0, 1.0),
      CreatureKey::make(28, 0, 0.24, 0.10, 1.0),
      CreatureKey::make(30, 0, 0.20, 0.5, 1.0),
      CreatureKey::make(31, 0, 0.24, 0.60, 1.0),
      CreatureKey::make(32, 0, 0.18, 0.70, 1.0),
    ]),
  )
    .with_bob(0.12, 0.25, 2.0)
    .with_duration(0.8)
  let idle = CreatureClip::make(
    "IDLE",
    8,
    FixedArray::from_array([
      CreatureKey::make(0, 1, 0.015, 0.0, 1.0),
      CreatureKey::make(2, 0, 0.04, 0.2, 1.0),
      CreatureKey::make(27, 0, 0.22, 0.0, 1.0),
      CreatureKey::make(28, 0, 0.26, 0.10, 1.0),
      CreatureKey::make(30, 0, 0.22, 0.5, 1.0),
      CreatureKey::make(31, 0, 0.26, 0.60, 1.0),
      CreatureKey::make(32, 0, 0.18, 0.70, 1.0),
    ]),
  )
    .with_duration(2.2)
  Creature::make(
    "BEETLE",
    52,
    32,
    1.0,
    1.0,
    bones,
    creature_ramps(FixedArray::from_array([
      rgb(46, 196, 170),
      rgb(38, 56, 84),
      rgb(16, 18, 34),
      rgb(255, 250, 236),
      rgb(244, 176, 64),
    ])),
    FixedArray::from_array([idle, walk]),
  )
}
