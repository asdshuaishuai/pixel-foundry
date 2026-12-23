///|
/// The koi: a broad dome-shaped head, tapered three-part body, narrow caudal
/// peduncle, forked tail, layered dorsal fin, paired pelvic and pectoral fins,
/// gill covers, lips and barbels. 24 bones in a 48 x 26 box, facing right.
fn build_koi() -> Creature {
  let back = 3.141592653589793
  let down = -1.5707963267948966
  let cream = 0
  let rust = 1
  let glint = 3
  let fin = 4
  let bones = FixedArray::make(24, CreatureBone::make(-1, 1.0, 1.0, 1.0, 0.0, 0))
  bones[0] = creature_bone(-1, 0.0, 32.0, 13.0, back, 6.8, 3.7, 4.1, cream)
    .boxy(0.2)
    .flat(2.8)
    .with_pattern(CREATURE_PATCHES, 2.0, 0.45, rust)
  bones[1] = creature_child(0, 0.0, 6.5, 4.1, 3.6, cream)
    .blend_with(1.0)
    .flat(3.1)
    .with_pattern(CREATURE_PATCHES, 2.1, 0.58, rust)
  bones[2] = creature_child(1, 0.0, 6.0, 3.6, 2.7, cream)
    .blend_with(0.9)
    .flat(2.6)
    .with_pattern(CREATURE_PATCHES, 1.8, 0.52, rust)
  bones[3] = creature_child(2, 0.0, 4.8, 2.7, 1.5, cream)
    .blend_with(0.8)
    .flat(1.9)
    .with_pattern(CREATURE_PATCHES, 1.5, 0.45, rust)
  bones[4] = creature_child(3, 0.0, 2.2, 1.5, 0.85, rust)
    .blend_with(0.5)
    .flat(0.7)
  bones[5] = creature_child(4, 0.55, 6.4, 0.95, 0.12, fin)
    .blend_with(0.35)
    .splayed(1.6)
    .flat(0.3)
    .with_floor(0.5)
    .with_pattern(CREATURE_RAYS, 5.0, 0.7, rust)
  bones[6] = creature_child(4, -0.55, 6.4, 0.95, 0.12, fin)
    .blend_with(0.35)
    .splayed(-1.6)
    .flat(0.3)
    .with_floor(0.5)
    .with_pattern(CREATURE_RAYS, 5.0, 0.7, rust)
  // Three overlapping dorsal rays create a serrated fin silhouette.
  bones[7] = creature_bone(1, back, -0.8, 3.7, 2.78, 6.8, 1.6, 0.18, fin)
    .blend_with(0.4)
    .flat(0.55)
    .with_floor(0.5)
    .with_pattern(CREATURE_RAYS, 6.0, 0.5, rust)
  bones[8] = creature_bone(1, back, -1.8, 3.5, 2.62, 5.8, 1.1, 0.12, fin)
    .flat(0.4)
    .with_outline(0.4)
    .with_floor(0.5)
    .with_pattern(CREATURE_RAYS, 5.0, 0.5, rust)
  bones[9] = creature_bone(1, back, 0.2, 3.8, 2.94, 5.6, 1.0, 0.12, fin)
    .flat(0.4)
    .with_outline(0.4)
    .with_floor(0.5)
    .with_pattern(CREATURE_RAYS, 5.0, 0.5, rust)
  let pelvic = creature_bone(2, back, -1.0, -2.8, down - 0.70, 3.2, 0.9, 0.15, fin)
    .lifted(2.0)
    .splayed(1.8)
    .flat(0.35)
    .with_outline(0.4)
    .with_floor(0.5)
    .with_pattern(CREATURE_RAYS, 3.0, 0.6, rust)
  bones[10] = pelvic
  bones[11] = creature_mirror(pelvic, 2, -2.0)
  let pectoral = creature_bone(0, back, -1.8, -2.2, down + 0.75, 4.2, 1.2, 0.18, fin)
    .lifted(3.0)
    .splayed(3.2)
    .flat(0.45)
    .with_outline(0.4)
    .with_floor(0.5)
    .with_pattern(CREATURE_RAYS, 4.0, 0.7, rust)
  bones[12] = pectoral
  bones[13] = creature_mirror(pectoral, 0, -3.0)
  let koi_eye = creature_glint_bone(0, back, 2.8, 1.0, 3.3, 0.8, 2, glint)
  bones[14] = koi_eye
  bones[15] = creature_mirror(koi_eye, 0, -3.3)
  // Gill covers are two short curved strokes on each side of the head.
  let gill = creature_bone(0, back, -0.6, 1.6, 2.25, 2.2, 0.32, 0.22, rust)
    .lifted(2.5)
    .with_outline(0.2)
    .with_floor(0.35)
  let gill_tip = creature_child(16, -0.55, 1.8, 0.22, 0.12, rust)
    .with_outline(0.0)
    .with_floor(0.35)
  bones[16] = gill
  bones[17] = gill_tip
  bones[18] = creature_mirror(gill, 0, -2.5)
  bones[19] = creature_mirror(gill_tip, 18, 0.0)
  let mouth = creature_bone(0, back, 3.4, -0.7, 0.05, 0.55, 0.48, 0.35, 2)
    .lifted(1.25)
    .with_outline(0.0)
    .with_floor(0.2)
  bones[20] = mouth
  bones[21] = creature_mirror(mouth, 0, -1.25)
  let barbel = creature_bone(0, back, 3.6, -1.0, -0.65, 1.2, 0.18, 0.06, fin)
    .lifted(1.25)
    .with_outline(0.0)
    .with_floor(0.45)
  bones[22] = barbel
  bones[23] = creature_mirror(barbel, 0, -1.25)
  let swim = CreatureClip::make(
    "SWIM",
    8,
    FixedArray::from_array([
      CreatureKey::make(1, 0, 0.14, 0.85, 1.0),
      CreatureKey::make(2, 0, 0.22, 0.72, 1.0),
      CreatureKey::make(3, 0, 0.30, 0.60, 1.0),
      CreatureKey::make(4, 0, 0.36, 0.48, 1.0),
      CreatureKey::make(5, 0, 0.14, 0.36, 1.0),
      CreatureKey::make(6, 0, -0.14, 0.36, 1.0),
      CreatureKey::make(7, 0, 0.08, 0.2, 2.0),
      CreatureKey::make(12, 0, 0.22, 0.0, 2.0),
      CreatureKey::make(13, 0, 0.22, 0.5, 2.0),
      CreatureKey::make(10, 0, 0.10, 0.3, 1.0),
      CreatureKey::make(11, 0, 0.10, 0.7, 1.0),
    ]),
  )
    .with_bob(0.35, 0.0, 1.0)
    .with_sway(0.65).with_duration(1.1)
  let idle = CreatureClip::make(
    "IDLE",
    8,
    FixedArray::from_array([
      CreatureKey::make(1, 0, 0.04, 0.85, 1.0),
      CreatureKey::make(2, 0, 0.06, 0.72, 1.0),
      CreatureKey::make(3, 0, 0.08, 0.60, 1.0),
      CreatureKey::make(5, 0, 0.05, 0.36, 1.0),
      CreatureKey::make(6, 0, -0.05, 0.36, 1.0),
      CreatureKey::make(12, 0, 0.08, 0.0, 1.0),
      CreatureKey::make(13, 0, 0.08, 0.5, 1.0),
    ]),
  )
    .with_bob(0.2, 0.0, 1.0)
    .with_blink(0.62, 0.03)
    .with_duration(2.6)
  Creature::make(
    "KOI",
    48,
    26,
    5.0,
    0.0,
    bones,
    creature_ramps(FixedArray::from_array([
      rgb(240, 234, 222),
      rgb(210, 62, 42),
      rgb(36, 28, 50),
      rgb(255, 252, 242),
      rgb(246, 206, 196),
    ])),
    FixedArray::from_array([idle, swim]),
  )
}
