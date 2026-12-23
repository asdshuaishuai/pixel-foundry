///|
/// The sapling: a tapered trunk, alternating branches, veined leaves, roots
/// and a closing bud. It is a base for larger plants and flowering trees.
fn build_sapling() -> Creature {
  let up = 1.5707963267948966
  let bark = 0
  let leaf = 1
  let vein = 2
  let bud = 3
  let glint = 4
  let root = 5
  let bones = FixedArray::make(32, CreatureBone::make(-1, 1.0, 1.0, 1.0, 0.0, 0))
  bones[0] = creature_bone(-1, 0.0, 0.0, 0.0, up, 7.0, 1.55, 1.15, bark)
    .flat(1.25)
    .with_pattern(CREATURE_BANDS, 5.0, 0.16, root)
  bones[1] = creature_child(0, -0.08, 6.5, 1.15, 0.85, bark)
    .blend_with(0.45)
    .flat(1.0)
  bones[2] = creature_child(1, 0.12, 5.5, 0.85, 0.48, bark)
    .blend_with(0.35)
    .flat(0.8)
  // Left branch and its forked twig.
  bones[3] = creature_child(1, 0.78, 4.6, 0.62, 0.34, bark)
    .flat(0.55)
  bones[4] = creature_child(3, -0.25, 3.1, 0.34, 0.16, bark)
    .flat(0.30)
  bones[5] = creature_leaf(4, 2.0208, 0.0, 0.0, 1.05, 5.2, 2.0, leaf, vein, 0.8, 0.35)
  bones[6] = creature_leaf(4, 2.0208, 0.2, -0.1, 2.75, 4.6, 1.8, leaf, vein, -0.6, -0.25)
  // Right branch mirrors the silhouette without mirroring the animation phase.
  bones[7] = creature_child(1, -0.82, 4.3, 0.60, 0.32, bark)
    .flat(0.55)
  bones[8] = creature_child(7, 0.28, 3.0, 0.32, 0.15, bark)
    .flat(0.30)
  bones[9] = creature_leaf(8, 0.9508, 0.0, 0.0, 0.15, 5.0, 1.9, leaf, vein, 0.7, 0.30)
  bones[10] = creature_leaf(8, 0.9508, 0.1, 0.1, 1.65, 4.4, 1.7, leaf, vein, -0.5, -0.20)
  // Crown branches carry the highest leaves and define the pointed top.
  bones[11] = creature_child(2, 0.62, 3.3, 0.42, 0.20, bark)
    .flat(0.35)
  bones[12] = creature_child(11, -0.20, 2.2, 0.22, 0.10, bark)
    .flat(0.22)
  bones[13] = creature_leaf(12, 2.0308, 0.0, 0.0, 1.25, 4.4, 1.55, leaf, vein, 0.55, 0.20)
  bones[14] = creature_leaf(12, 2.0308, 0.0, 0.0, 2.85, 3.8, 1.40, leaf, vein, -0.35, -0.15)
  bones[15] = creature_child(2, -0.55, 3.1, 0.40, 0.18, bark)
    .flat(0.35)
  bones[16] = creature_child(15, 0.18, 2.1, 0.21, 0.10, bark)
    .flat(0.22)
  bones[17] = creature_leaf(16, 1.2408, 0.0, 0.0, 0.45, 4.0, 1.45, leaf, vein, 0.45, 0.18)
  bones[18] = creature_leaf(16, 1.2408, 0.0, 0.0, 1.95, 3.6, 1.30, leaf, vein, -0.30, -0.12)
  // Three roots anchor the plant and remain readable during the turn.
  bones[19] = creature_bone(0, up, -0.3, -0.4, 3.65, 4.2, 0.62, 0.08, root)
    .flat(0.45)
    .with_outline(0.35)
  bones[20] = creature_bone(0, up, 0.3, -0.4, -2.55, 4.0, 0.58, 0.08, root)
    .flat(0.45)
    .with_outline(0.35)
  bones[21] = creature_bone(0, up, 0.0, -0.6, 3.141592653589793, 3.2, 0.45, 0.06, root)
    .splayed(0.35)
    .with_outline(0.25)
  // Terminal bud: stem, sepals and a bright core.
  bones[22] = creature_child(2, 0.10, 1.8, 0.30, 0.22, bark)
    .flat(0.25)
  bones[23] = creature_child(22, 0.0, 1.15, 0.68, 0.38, bud)
    .blend_with(0.25)
    .with_pattern(CREATURE_TIP, 0.55, 0.0, glint)
  bones[24] = creature_leaf(22, 1.7108, 0.0, 0.0, 0.65, 1.8, 0.62, leaf, vein, 0.35, 0.10)
  bones[25] = creature_leaf(22, 1.7108, 0.0, 0.0, 2.50, 1.8, 0.62, leaf, vein, -0.35, -0.10)
  // Lower leaves fill the waist instead of leaving a bare stalk.
  bones[26] = creature_leaf(1, 1.4908, 0.0, 0.0, 3.35, 3.8, 1.35, leaf, vein, 0.55, 0.20)
  bones[27] = creature_leaf(1, 1.4908, 0.0, 0.0, -0.35, 3.6, 1.30, leaf, vein, -0.45, -0.18)
  // Two curling tendrils add secondary motion and a living outline.
  bones[28] = creature_child(3, 0.95, 2.0, 0.16, 0.10, leaf)
    .flat(0.16)
    .with_outline(0.15)
  bones[29] = creature_child(28, 0.75, 1.5, 0.10, 0.05, leaf)
    .with_outline(0.0)
  bones[30] = creature_child(7, -0.95, 2.0, 0.16, 0.10, leaf)
    .flat(0.16)
    .with_outline(0.15)
  bones[31] = creature_child(30, -0.75, 1.5, 0.10, 0.05, leaf)
    .with_outline(0.0)
  let idle = CreatureClip::make(
    "IDLE",
    8,
    FixedArray::from_array([
      CreatureKey::make(0, CREATURE_CHANNEL_ANGLE, 0.025, 0.0, 1.0),
      CreatureKey::make(1, CREATURE_CHANNEL_ANGLE, 0.035, 0.12, 1.0),
      CreatureKey::make(2, CREATURE_CHANNEL_ANGLE, 0.045, 0.24, 1.0),
      CreatureKey::make(3, CREATURE_CHANNEL_ANGLE, 0.080, 0.10, 1.0),
      CreatureKey::make(7, CREATURE_CHANNEL_ANGLE, 0.075, 0.55, 1.0),
      CreatureKey::make(11, CREATURE_CHANNEL_ANGLE, 0.065, 0.30, 1.0),
      CreatureKey::make(15, CREATURE_CHANNEL_ANGLE, 0.060, 0.70, 1.0),
      CreatureKey::make(5, CREATURE_CHANNEL_ANGLE, 0.090, 0.15, 1.0),
      CreatureKey::make(9, CREATURE_CHANNEL_ANGLE, 0.085, 0.60, 1.0),
      CreatureKey::make(13, CREATURE_CHANNEL_ANGLE, 0.075, 0.35, 1.0),
      CreatureKey::make(17, CREATURE_CHANNEL_ANGLE, 0.070, 0.75, 1.0),
      CreatureKey::make(28, CREATURE_CHANNEL_ANGLE, 0.220, 0.05, 2.0),
      CreatureKey::make(29, CREATURE_CHANNEL_ANGLE, 0.260, 0.20, 2.0),
      CreatureKey::make(30, CREATURE_CHANNEL_ANGLE, 0.200, 0.55, 2.0),
      CreatureKey::make(31, CREATURE_CHANNEL_ANGLE, 0.240, 0.70, 2.0),
      CreatureKey::make(23, CREATURE_CHANNEL_GAIN, 0.035, 0.0, 1.0),
    ]),
  )
    .with_sway(0.28)
    .with_bob(0.08, 0.0, 1.0)
    .with_duration(2.8)
  let grow = CreatureClip::make(
    "GROW",
    8,
    FixedArray::from_array([
      CreatureKey::make(0, CREATURE_CHANNEL_GAIN, 0.055, 0.0, 1.0),
      CreatureKey::make(1, CREATURE_CHANNEL_GAIN, 0.045, 0.0, 1.0),
      CreatureKey::make(2, CREATURE_CHANNEL_GAIN, 0.040, 0.0, 1.0),
      CreatureKey::make(5, CREATURE_CHANNEL_GAIN, 0.180, 0.10, 1.0),
      CreatureKey::make(6, CREATURE_CHANNEL_GAIN, 0.160, 0.60, 1.0),
      CreatureKey::make(9, CREATURE_CHANNEL_GAIN, 0.175, 0.35, 1.0),
      CreatureKey::make(10, CREATURE_CHANNEL_GAIN, 0.155, 0.85, 1.0),
      CreatureKey::make(13, CREATURE_CHANNEL_GAIN, 0.190, 0.20, 1.0),
      CreatureKey::make(14, CREATURE_CHANNEL_GAIN, 0.170, 0.70, 1.0),
      CreatureKey::make(17, CREATURE_CHANNEL_GAIN, 0.180, 0.45, 1.0),
      CreatureKey::make(18, CREATURE_CHANNEL_GAIN, 0.160, 0.95, 1.0),
      CreatureKey::make(23, CREATURE_CHANNEL_GAIN, 0.240, 0.0, 1.0),
      CreatureKey::make(3, CREATURE_CHANNEL_ANGLE, 0.070, 0.0, 1.0),
      CreatureKey::make(7, CREATURE_CHANNEL_ANGLE, 0.065, 0.5, 1.0),
      CreatureKey::make(11, CREATURE_CHANNEL_ANGLE, 0.055, 0.25, 1.0),
      CreatureKey::make(15, CREATURE_CHANNEL_ANGLE, 0.050, 0.75, 1.0),
    ]),
  )
    .with_bob(0.16, 0.0, 1.0)
    .with_duration(1.2)
  Creature::make(
    "SAPLING",
    48,
    36,
    24.0,
    8.0,
    bones,
    creature_ramps(FixedArray::from_array([
      rgb(118, 78, 48),
      rgb(86, 168, 88),
      rgb(38, 92, 70),
      rgb(236, 112, 148),
      rgb(255, 238, 172),
      rgb(72, 48, 42),
    ])),
    FixedArray::from_array([idle, grow]),
  )
}
