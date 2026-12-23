///|
/// The veilwing: a narrow moth with separate fore/hind lobes, venation,
/// eyespots, clubbed antennae and a burst-and-glide wingbeat. 28 bones, 60 x 42.
fn build_moth() -> Creature {
  let back = 3.141592653589793
  let down = -1.5707963267948966
  let velvet = 0
  let cream = 1
  let ink = 2
  let glint = 3
  let wing = 4
  let rust = 5
  let bones = FixedArray::make(28, CreatureBone::make(-1, 1.0, 1.0, 1.0, 0.0, 0))
  bones[0] = creature_bone(-1, 0.0, 0.0, 0.0, 0.0, 4.2, 2.2, 2.0, velvet)
    .flat(1.6)
    .with_pattern(CREATURE_FLECKS, 0.18, 0.0, cream)
  bones[1] = creature_child(0, back, 5.2, 2.0, 1.55, velvet)
    .blend_with(0.45)
    .flat(1.35)
    .with_pattern(CREATURE_BANDS, 3.0, 0.20, rust)
  bones[2] = creature_child(1, 0.05, 3.8, 1.55, 1.05, velvet)
    .flat(1.05)
    .with_pattern(CREATURE_BANDS, 2.5, 0.18, cream)
  bones[3] = creature_child(2, -0.04, 2.6, 1.05, 0.45, velvet)
    .flat(0.70)
    .with_pattern(CREATURE_TIP, 0.65, 0.0, cream)
  bones[4] = creature_bone(0, 0.0, 3.4, 0.55, 0.0, 2.6, 1.75, 1.25, velvet)
    .blend_with(0.35)
    .flat(1.25)
  let eye = creature_glint_bone(4, 0.0, 1.75, 0.88, 2.60, 0.80, ink, glint)
  bones[5] = eye
  bones[6] = creature_mirror(eye, 4, -1.55)
  bones[7] = creature_bone(4, 0.0, 0.8, 1.15, 1.02, 2.4, 0.24, 0.16, cream)
    .lifted(0.55)
    .with_outline(0.1)
  bones[8] = creature_child(7, 0.18, 1.8, 0.16, 0.08, cream)
    .with_outline(0.0)
  bones[9] = creature_mirror(bones[7], 4, -0.55)
  bones[10] = creature_child(9, 0.18, 1.8, 0.16, 0.08, cream)
    .with_outline(0.0)
  // Near wings: a broad fore lobe, layered covert and a rounded hind lobe.
  let fore = creature_bone(0, 0.0, 0.2, 0.8, 2.18, 10.8, 3.1, 1.1, wing)
    .lifted(2.4)
    .splayed(0.45)
    .flat(0.48)
    .boxy(0.18)
    .with_pattern(CREATURE_FEATHERS, 1.2, 0.0, velvet)
    .with_outline(0.45)
  let covert = creature_child(11, -0.16, 7.2, 1.9, 0.55, velvet)
    .lifted(0.35)
    .flat(0.32)
    .with_pattern(CREATURE_RAYS, 4.0, 0.35, cream)
    .with_outline(0.2)
  let hind = creature_bone(0, 0.0, -0.6, -0.4, -2.02, 7.8, 2.7, 0.75, wing)
    .lifted(2.0)
    .splayed(0.30)
    .flat(0.42)
    .with_pattern(CREATURE_PATCHES, 1.0, 0.50, ink)
    .with_outline(0.40)
  bones[11] = fore
  bones[12] = covert
  bones[13] = hind
  bones[14] = creature_mirror(fore, 0, -2.4)
  bones[15] = creature_mirror(covert, 14, -0.35)
  bones[16] = creature_mirror(hind, 0, -2.0)
  // Six thin legs keep the body readable beneath the wing mass.
  let leg = creature_bone(0, 0.0, 1.2, -1.2, down + 0.28, 2.4, 0.20, 0.12, cream)
    .lifted(1.0)
    .with_outline(0.0)
  let shin = creature_child(17, 0.55, 1.8, 0.14, 0.07, cream)
    .with_outline(0.0)
  let foot = creature_child(18, 0.75, 1.2, 0.10, 0.03, cream)
    .with_outline(0.0)
  bones[17] = leg
  bones[18] = shin
  bones[19] = foot
  bones[20] = creature_mirror(leg, 0, -1.0)
  bones[21] = creature_mirror(shin, 20, 0.0)
  bones[22] = creature_mirror(foot, 21, 0.0)
  // Abdomen side tufts and a forked tail tip add small secondary silhouettes.
  bones[23] = creature_bone(1, back, 1.0, 1.0, 1.10, 1.8, 0.42, 0.06, cream)
    .flat(0.25)
    .with_outline(0.1)
  bones[24] = creature_bone(1, back, 2.2, -0.8, -1.05, 1.6, 0.36, 0.05, cream)
    .flat(0.22)
    .with_outline(0.1)
  bones[25] = creature_child(3, 0.38, 1.5, 0.24, 0.04, rust)
    .with_outline(0.0)
  bones[26] = creature_child(3, -0.38, 1.5, 0.24, 0.04, rust)
    .with_outline(0.0)
  bones[27] = creature_child(2, 0.0, 1.2, 0.38, 0.08, cream)
    .flat(0.25)
    .with_outline(0.1)
  let idle = CreatureClip::make(
    "IDLE",
    8,
    FixedArray::from_array([
      CreatureKey::make(0, CREATURE_CHANNEL_GAIN, 0.025, 0.0, 1.0),
      CreatureKey::make(11, CREATURE_CHANNEL_ANGLE, 0.080, 0.0, 1.0),
      CreatureKey::make(14, CREATURE_CHANNEL_ANGLE, 0.080, 0.5, 1.0),
      CreatureKey::make(13, CREATURE_CHANNEL_ANGLE, 0.060, 0.25, 1.0),
      CreatureKey::make(16, CREATURE_CHANNEL_ANGLE, 0.060, 0.75, 1.0),
      CreatureKey::make(7, CREATURE_CHANNEL_ANGLE, 0.120, 0.10, 2.0),
      CreatureKey::make(9, CREATURE_CHANNEL_ANGLE, 0.120, 0.60, 2.0),
      CreatureKey::make(23, CREATURE_CHANNEL_ANGLE, 0.140, 0.35, 2.0),
      CreatureKey::make(24, CREATURE_CHANNEL_ANGLE, 0.140, 0.85, 2.0),
    ]),
  )
    .with_bob(0.18, 0.0, 1.0)
    .with_blink(0.46, 0.014)
    .with_duration(2.4)
  let flutter = CreatureClip::make(
    "FLUTTER",
    8,
    FixedArray::from_array([
      CreatureKey::make(11, CREATURE_CHANNEL_ANGLE, 0.720, 0.0, 2.0),
      CreatureKey::make(14, CREATURE_CHANNEL_ANGLE, 0.720, 0.0, 2.0),
      CreatureKey::make(12, CREATURE_CHANNEL_ANGLE, 0.360, 0.08, 2.0),
      CreatureKey::make(15, CREATURE_CHANNEL_ANGLE, 0.360, 0.08, 2.0),
      CreatureKey::make(13, CREATURE_CHANNEL_ANGLE, 0.300, 0.16, 2.0),
      CreatureKey::make(16, CREATURE_CHANNEL_ANGLE, 0.300, 0.16, 2.0),
      CreatureKey::make(0, CREATURE_CHANNEL_GAIN, -0.045, 0.0, 2.0),
      CreatureKey::make(7, CREATURE_CHANNEL_ANGLE, 0.180, 0.0, 3.0),
      CreatureKey::make(9, CREATURE_CHANNEL_ANGLE, 0.180, 0.5, 3.0),
    ]),
  )
    .with_bob(0.70, 0.25, 2.0)
    .with_duration(0.35)
  Creature::make(
    "VEILWING",
    60,
    42,
    28.0,
    20.0,
    bones,
    creature_ramps(FixedArray::from_array([
      rgb(92, 64, 132),
      rgb(238, 220, 184),
      rgb(32, 24, 48),
      rgb(255, 246, 218),
      rgb(154, 104, 188),
      rgb(210, 112, 72),
    ])),
    FixedArray::from_array([idle, flutter]),
  )
}
