///|
/// The fox: a deep chest, tucked waist, rounded haunch, wedge-shaped head,
/// cream muzzle and cheek ruff, pointed ears, four jointed legs and a bushy
/// swept tail. 31 bones in a 44 x 30 box, facing right.
fn build_fox() -> Creature {
  let up = 1.5707963267948966
  let down = -1.5707963267948966
  let orange = 0
  let cream = 1
  let ink = 2
  let glint = 3
  let ear = 4
  let bones = FixedArray::make(31, CreatureBone::make(-1, 1.0, 1.0, 1.0, 0.0, 0))
  // Torso: rib cage, chest and neck are separate masses, not one long capsule.
  bones[0] = creature_bone(-1, 0.0, 13.0, 13.0, 0.10, 11.2, 3.5, 3.1, orange)
    .boxy(0.25)
    .flat(3.1)
    .with_pattern(CREATURE_BELLY, 0.8, 0.0, cream)
  bones[1] = creature_child(0, 0.08, 2.4, 3.1, 2.8, orange)
    .blend_with(1.0)
    .flat(2.8)
    .with_pattern(CREATURE_BELLY, 0.7, 0.0, cream)
  bones[2] = creature_child(1, 0.48, 4.0, 2.6, 2.2, orange)
    .blend_with(1.0)
    .flat(2.2)
    .with_pattern(CREATURE_BELLY, 0.45, 0.0, cream)
  bones[3] = creature_child(2, -0.28, 3.0, 2.4, 2.0, orange)
    .blend_with(0.8)
    .flat(2.0)
    .with_pattern(CREATURE_BELLY, 0.55, 0.0, cream)
  bones[4] = creature_child(3, -0.22, 3.0, 1.45, 0.62, cream)
    .blend_with(0.5)
    .flat(1.1)
  bones[5] = creature_child(4, 0.02, 0.75, 0.62, 0.42, ink)
    .blend_with(0.2)
    .flat(0.5)
  // Cream cheek ruffs break the head outline and hide the neck/head join.
  let cheek = creature_bone(3, 0.38, -0.6, -0.8, 2.45, 2.3, 1.15, 0.25, cream)
    .lifted(1.7)
    .blend_with(0.4)
    .with_outline(0.4)
    .with_floor(0.45)
  bones[6] = cheek
  bones[7] = creature_mirror(cheek, 3, -1.7)
  let ear_near = creature_bone(3, 0.38, -0.7, 1.7, 1.28, 3.7, 1.25, 0.16, orange)
    .lifted(1.2)
    .blend_with(0.4)
    .with_pattern(CREATURE_TIP, 0.72, 0.0, ink)
  bones[8] = ear_near
  bones[9] = creature_child(8, 0.0, 2.5, 0.55, 0.06, ear)
    .lifted(0.45)
    .with_outline(0.0)
    .with_floor(0.35)
  bones[10] = creature_mirror(ear_near, 3, -1.2)
  bones[11] = creature_child(10, 0.0, 2.5, 0.55, 0.06, ear)
    .lifted(-0.45)
    .with_outline(0.0)
    .with_floor(0.35)
  // Shoulder and haunch give the legs roots and the torso an animal waist.
  bones[12] = creature_bone(0, 0.10, -0.8, -0.2, 2.25, 3.4, 2.6, 1.9, orange)
    .lifted(1.8)
    .blend_with(0.9)
    .flat(2.4)
  bones[13] = creature_bone(0, 0.10, 8.8, 0.2, 1.10, 2.8, 2.2, 1.7, orange)
    .lifted(1.8)
    .blend_with(0.8)
    .flat(2.0)
  // Tail: a thick root, a rising middle and a pale brush.
  bones[14] = creature_bone(0, 0.10, -0.8, 1.2, 2.15, 3.2, 1.7, 2.2, orange)
    .blend_with(0.7)
    .flat(1.8)
  bones[15] = creature_child(14, 0.32, 3.8, 2.3, 2.7, orange)
    .blend_with(0.6)
    .flat(2.2)
  bones[16] = creature_child(15, 0.22, 3.4, 2.7, 1.2, cream)
    .blend_with(0.4)
    .flat(1.8)
    .with_floor(0.5)
  // Front legs: orange upper arm, black stocking, compact forward paw.
  let front_upper = creature_bone(0, 0.10, 9.0, -1.4, down + 0.22, 3.9, 1.25, 0.9, orange)
    .lifted(2.4)
    .blend_with(0.5)
  let front_lower = creature_child(17, -0.28, 3.9, 0.78, 0.55, ink).with_rim(0.3)
  let front_paw = creature_child(18, up + 0.05, 1.7, 0.58, 0.42, ink).with_rim(0.3)
  bones[17] = front_upper
  bones[18] = front_lower
  bones[19] = front_paw
  bones[20] = creature_mirror(front_upper, 0, -2.4)
  bones[21] = creature_mirror(front_lower, 20, 0.0)
  bones[22] = creature_mirror(front_paw, 21, 0.0)
  // Hind legs: muscular thigh, angled hock and long paw.
  let hind_upper = creature_bone(0, 0.10, -0.2, -1.0, down - 0.58, 4.3, 1.85, 1.15, orange)
    .lifted(2.4)
    .blend_with(0.7)
  let hind_lower = creature_child(23, 0.72, 4.0, 0.92, 0.62, ink).with_rim(0.3)
  let hind_paw = creature_child(24, up - 0.18, 1.9, 0.62, 0.44, ink).with_rim(0.3)
  bones[23] = hind_upper
  bones[24] = hind_lower
  bones[25] = hind_paw
  bones[26] = creature_mirror(hind_upper, 0, -2.4)
  bones[27] = creature_mirror(hind_lower, 26, 0.0)
  bones[28] = creature_mirror(hind_paw, 27, 0.0)
  let fox_eye = creature_glint_bone(3, 0.38, 2.6, 0.8, 2.8, 0.8, 2, glint)
  bones[29] = fox_eye
  bones[30] = creature_mirror(fox_eye, 3, -2.8)
  let idle = CreatureClip::make(
    "IDLE",
    8,
    FixedArray::from_array([
      CreatureKey::make(0, 1, 0.02, 0.0, 1.0),
      CreatureKey::make(2, 0, 0.04, 0.2, 1.0),
      CreatureKey::make(3, 0, 0.03, 0.3, 1.0),
      CreatureKey::make(8, 0, 0.10, 0.3, 2.0),
      CreatureKey::make(10, 0, 0.08, 0.7, 2.0),
      CreatureKey::make(14, 0, 0.10, 0.0, 1.0),
      CreatureKey::make(15, 0, 0.14, 0.12, 1.0),
      CreatureKey::make(16, 0, 0.18, 0.24, 1.0),
    ]),
  )
    .with_bob(0.1, 0.0, 1.0)
    .with_blink(0.5, 0.022).with_duration(2.4)
  let run = CreatureClip::make(
    "RUN",
    8,
    FixedArray::from_array([
      CreatureKey::make(17, 0, 0.62, 0.0, 1.0),
      CreatureKey::make(18, 0, 0.52, 0.10, 1.0),
      CreatureKey::make(19, 0, 0.30, 0.20, 1.0),
      CreatureKey::make(20, 0, 0.62, 0.5, 1.0),
      CreatureKey::make(21, 0, 0.52, 0.60, 1.0),
      CreatureKey::make(22, 0, 0.30, 0.70, 1.0),
      CreatureKey::make(23, 0, 0.58, 0.5, 1.0),
      CreatureKey::make(24, 0, 0.52, 0.62, 1.0),
      CreatureKey::make(25, 0, 0.32, 0.72, 1.0),
      CreatureKey::make(26, 0, 0.58, 0.0, 1.0),
      CreatureKey::make(27, 0, 0.52, 0.12, 1.0),
      CreatureKey::make(28, 0, 0.32, 0.22, 1.0),
      CreatureKey::make(0, 0, 0.06, 0.25, 2.0),
      CreatureKey::make(1, 0, 0.08, 0.75, 1.0),
      CreatureKey::make(2, 0, 0.05, 0.25, 1.0),
      CreatureKey::make(14, 0, 0.24, 0.0, 1.0),
      CreatureKey::make(15, 0, 0.30, 0.12, 1.0),
      CreatureKey::make(16, 0, 0.36, 0.24, 1.0),
      CreatureKey::make(8, 0, 0.08, 0.0, 2.0),
      CreatureKey::make(10, 0, 0.08, 0.5, 2.0),
    ]),
  )
    .with_bob(0.6, 0.25, 2.0).with_duration(0.5)
  Creature::make(
    "FOX",
    44,
    30,
    0.0,
    2.0,
    bones,
    creature_ramps(FixedArray::from_array([
      rgb(226, 112, 44),
      rgb(250, 232, 200),
      rgb(38, 28, 46),
      rgb(255, 250, 236),
      rgb(112, 54, 66),
    ])),
    FixedArray::from_array([idle, run]),
  )
}
