///|
/// A compact straw training target used by creature actions. It is a real
/// bone-tree creature, so the same projection, depth and palette pipeline can
/// render its reaction without a second special-case renderer.
let g_creature_target : Array[Creature] = []

///|
fn build_creature_target() -> Creature {
  let up = 1.5707963267948966
  let down = -1.5707963267948966
  let wood = 0
  let straw = 1
  let burlap = 2
  let ink = 3
  let red = 4
  let glint = 5
  let bones = FixedArray::make(11, CreatureBone::make(-1, 1.0, 1.0, 1.0, 0.0, 0))
  bones[0] = creature_bone(-1, 0.0, 14.0, 3.0, up, 20.0, 1.6, 1.4, wood)
    .boxy(0.35)
    .with_rim(0.3)
  bones[1] = creature_bone(-1, 0.0, 5.0, 22.0, 0.0, 18.0, 1.0, 0.9, wood)
    .boxy(0.45)
    .with_rim(0.3)
  bones[2] = creature_bone(-1, 0.0, 14.0, 13.0, up, 8.0, 4.0, 3.4, burlap)
    .boxy(0.35)
    .with_folds()
  bones[3] = creature_bone(-1, 0.0, 14.0, 24.0, up, 4.0, 3.0, 2.7, straw)
    .boxy(0.25)
    .with_rim(0.5)
  let arm = creature_bone(1, 0.0, 3.0, 0.0, down, 6.0, 0.70, 0.50, straw)
    .lifted(1.4)
    .with_outline(0.4)
    .with_floor(0.45)
  bones[4] = arm
  bones[5] = creature_mirror(arm, 1, -1.4)
  bones[6] = creature_bone(-1, 0.0, 14.0, 17.0, 0.0, 8.0, 0.35, 0.35, red)
    .boxy(0.5)
    .with_outline(0.2)
  let eye = creature_glint_bone(3, up, -0.5, 2.2, 1.6, 0.45, ink, glint)
  bones[7] = eye
  bones[8] = creature_mirror(eye, 3, -1.6)
  bones[9] = creature_bone(3, up, 0.8, 1.8, 0.0, 2.0, 0.12, 0.08, ink)
    .with_outline(0.0)
    .with_floor(0.2)
  bones[10] = creature_bone(3, up, -0.2, 3.8, 1.1, 1.6, 0.45, 0.08, straw)
    .with_outline(0.2)
    .with_floor(0.45)
  let idle = CreatureClip::make(
    "IDLE",
    1,
    FixedArray::make(
      0,
      CreatureKey::make(0, CREATURE_CHANNEL_ANGLE, 0.0, 0.0, 1.0),
    ),
  )
  Creature::make(
    "TARGET",
    32,
    44,
    0.0,
    0.0,
    bones,
    creature_ramps(FixedArray::from_array([
      rgb(112, 74, 48),
      rgb(226, 188, 104),
      rgb(150, 116, 76),
      rgb(28, 24, 40),
      rgb(156, 48, 56),
      rgb(255, 250, 236),
    ])),
    FixedArray::from_array([idle]),
  )
}

///|
pub fn creature_target() -> Creature {
  if g_creature_target.length() == 0 {
    g_creature_target.push(build_creature_target())
  }
  g_creature_target[0]
}
