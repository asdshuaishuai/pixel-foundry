///|
/// The ribbon eel: a long tapered spine with a travelling bend wave, raised
/// head, dorsal rays, belly bands and a forked tongue. 27 bones, 64 x 34.
fn build_serpent() -> Creature {
  let jade = 0
  let cream = 1
  let ink = 2
  let glint = 3
  let fin = 4
  let rust = 5
  let bones = FixedArray::make(27, CreatureBone::make(-1, 1.0, 1.0, 1.0, 0.0, 0))
  bones[0] = creature_bone(-1, 0.0, 0.0, 0.0, 0.0, 3.5, 0.55, 0.75, jade)
    .flat(0.55)
    .with_pattern(CREATURE_TIP, 0.7, 0.0, fin)
  for i in 1..=8 {
    let turn = if i % 2 == 0 { -0.035 } else { 0.035 }
    let radius = 0.75 + i.to_double() * 0.16
    bones[i] = creature_child(i - 1, turn, 4.2, radius, radius + 0.10, jade)
      .blend_with(0.35)
      .flat(radius * 0.95)
      .with_pattern(CREATURE_BANDS, 3.0, 0.22, ink)
  }
  bones[9] = creature_child(8, -0.02, 3.8, 2.05, 2.25, jade)
    .blend_with(0.45)
    .flat(2.2)
    .with_pattern(CREATURE_BELLY, 0.55, 0.0, cream)
  bones[10] = creature_child(9, 0.10, 3.2, 2.25, 2.45, jade)
    .blend_with(0.55)
    .flat(2.4)
    .with_pattern(CREATURE_SCALES, 1.1, 0.0, rust)
  bones[11] = creature_child(10, -0.08, 3.8, 2.45, 1.95, jade)
    .blend_with(0.55)
    .flat(2.3)
    .with_pattern(CREATURE_BELLY, 0.50, 0.0, cream)
  bones[12] = creature_child(11, 0.02, 2.6, 1.95, 0.85, jade)
    .blend_with(0.35)
    .flat(1.4)
    .with_pattern(CREATURE_TIP, 0.62, 0.0, cream)
  bones[13] = creature_bone(11, 0.02, 1.2, -1.05, -0.18, 3.1, 0.55, 0.12, cream)
    .flat(0.55)
    .with_outline(0.25)
    .with_floor(0.4)
  let eye = creature_glint_bone(11, 0.02, 2.15, 0.95, 2.1, 0.72, ink, glint)
  bones[14] = eye
  bones[15] = creature_mirror(eye, 11, -2.1)
  bones[16] = creature_child(12, 0.0, 2.2, 0.14, 0.08, rust)
    .with_outline(0.0)
    .with_floor(0.55)
  bones[17] = creature_child(16, 0.42, 1.1, 0.08, 0.03, rust)
    .with_outline(0.0)
  bones[18] = creature_child(16, -0.42, 1.1, 0.08, 0.03, rust)
    .with_outline(0.0)
  // Dorsal rays are separate flattened bones so the turn reveals their depth.
  for i in 0..<5 {
    let parent = 4 + i
    let height = 2.0 + i.to_double() * 0.28
    bones[19 + i] = creature_bone(parent, 0.0, 0.8, 1.1, 1.12 + i.to_double() * 0.05, height, 0.48, 0.05, fin)
      .lifted(0.35 + i.to_double() * 0.12)
      .splayed(0.18)
      .flat(0.22)
      .with_pattern(CREATURE_RAYS, 2.0, 0.2, jade)
      .with_outline(0.2)
  }
  // A leaf-like tail fork gives the rear silhouette a readable identity.
  bones[24] = creature_bone(0, 0.0, -0.3, 0.2, 2.55, 3.8, 1.15, 0.08, fin)
    .splayed(0.35)
    .flat(0.35)
    .with_pattern(CREATURE_RAYS, 3.0, 0.25, jade)
  bones[25] = creature_bone(0, 0.0, -0.3, -0.2, -2.55, 3.8, 1.15, 0.08, fin)
    .splayed(-0.35)
    .flat(0.35)
    .with_pattern(CREATURE_RAYS, 3.0, 0.25, jade)
  bones[26] = creature_bone(9, 0.0, 0.4, -1.4, -1.05, 2.2, 0.42, 0.06, cream)
    .flat(0.20)
    .with_outline(0.15)
  let idle_keys : Array[CreatureKey] = []
  for i in 1..<11 {
    idle_keys.push(CreatureKey::make(i, CREATURE_CHANNEL_ANGLE, 0.045 + i.to_double() * 0.004, i.to_double() * 0.075, 1.0))
  }
  idle_keys.push(CreatureKey::make(11, CREATURE_CHANNEL_ANGLE, 0.055, 0.75, 1.0))
  idle_keys.push(CreatureKey::make(16, CREATURE_CHANNEL_ANGLE, 0.220, 0.15, 3.0))
  idle_keys.push(CreatureKey::make(17, CREATURE_CHANNEL_ANGLE, 0.180, 0.35, 3.0))
  idle_keys.push(CreatureKey::make(18, CREATURE_CHANNEL_ANGLE, 0.180, 0.55, 3.0))
  let idle = CreatureClip::make("IDLE", 8, FixedArray::from_array(idle_keys))
    .with_bob(0.16, 0.0, 1.0)
    .with_blink(0.42, 0.018)
    .with_duration(2.6)
  let slither_keys : Array[CreatureKey] = []
  for i in 1..<11 {
    slither_keys.push(CreatureKey::make(i, CREATURE_CHANNEL_ANGLE, 0.10 + i.to_double() * 0.006, i.to_double() * 0.11, 2.0))
  }
  slither_keys.push(CreatureKey::make(0, CREATURE_CHANNEL_ANGLE, 0.080, 0.0, 2.0))
  slither_keys.push(CreatureKey::make(11, CREATURE_CHANNEL_ANGLE, 0.070, 0.85, 2.0))
  slither_keys.push(CreatureKey::make(19, CREATURE_CHANNEL_ANGLE, 0.080, 0.10, 2.0))
  slither_keys.push(CreatureKey::make(23, CREATURE_CHANNEL_ANGLE, 0.080, 0.60, 2.0))
  let slither = CreatureClip::make("SLITHER", 8, FixedArray::from_array(slither_keys))
    .with_sway(0.65)
    .with_bob(0.22, 0.25, 2.0)
    .with_duration(0.8)
  Creature::make(
    "SERPENT",
    64,
    34,
    6.0,
    17.0,
    bones,
    creature_ramps(FixedArray::from_array([
      rgb(64, 154, 126),
      rgb(226, 232, 196),
      rgb(24, 48, 56),
      rgb(255, 250, 226),
      rgb(96, 196, 174),
      rgb(190, 92, 62),
    ])),
    FixedArray::from_array([idle, slither]),
  )
}
