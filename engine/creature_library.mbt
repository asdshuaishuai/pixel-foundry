///|
/// The built-in creature roster. Indices are stable ABI ids.
pub const CREATURE_TRAVELER : Int32 = 0

///|
pub const CREATURE_FOX : Int32 = 1

///|
pub const CREATURE_BIRD : Int32 = 2

///|
pub const CREATURE_KOI : Int32 = 3

///|
pub const CREATURE_BEETLE : Int32 = 4

///|
pub const CREATURE_SAPLING : Int32 = 5

///|
pub const CREATURE_SERPENT : Int32 = 6

///|
pub const CREATURE_AMPHIBIAN : Int32 = 7

///|
pub const CREATURE_MOTH : Int32 = 8

///|
pub const CREATURE_BRUTE : Int32 = 9

///|
/// Build every material ramp from one base colour each.
fn creature_ramps(colors : FixedArray[Int32]) -> FixedArray[FixedArray[Int32]] {
  let ramps = FixedArray::make(colors.length(), FixedArray::make(1, 0))
  for i in 0..<colors.length() {
    ramps[i] = creature_ramp(colors[i])
  }
  ramps
}

///|
/// An eye: a round bead in `material` with a single glint pixel from `glint`,
/// centred on `(dx, dy)` from the parent's joint. The projection snaps it to
/// the native pixel grid, where a radius of 0.8 is exactly a two-by-two bead:
/// three body pixels and the glint at the top left.
fn creature_glint_bone(
  parent : Int32,
  parent_angle : Double,
  dx : Double,
  dy : Double,
  lift : Double,
  radius : Double,
  material : Int32,
  glint : Int32,
) -> CreatureBone {
  creature_bone(parent, parent_angle, dx - radius * 0.6, dy, 0.0, radius * 1.2, radius, radius, material)
    .lifted(lift)
    .with_outline(0.0)
    .with_pattern(CREATURE_EYE, 0.0, 0.0, glint)
    .with_rim(0.0)
}

///|
/// A flattened, veined leaf authored in the same rest-pose world frame as
/// `creature_bone`. The midrib and lateral veins stay attached through FK.
fn creature_leaf(
  parent : Int32,
  parent_angle : Double,
  dx : Double,
  dy : Double,
  world_angle : Double,
  length : Double,
  width : Double,
  material : Int32,
  vein : Int32,
  lift : Double,
  splay : Double,
) -> CreatureBone {
  creature_bone(parent, parent_angle, dx, dy, world_angle, length, width, width * 0.12, material)
    .flat(width * 0.32)
    .boxy(0.12)
    .with_pattern(CREATURE_LEAF, 5.0, 0.45, vein)
    .with_outline(0.35)
    .with_rim(0.45)
    .lifted(lift)
    .splayed(splay)
}

///|
/// Authoring helper: a joint offset written in the rest-pose world frame (x
/// forward, y up) of a parent whose rest angle is `parent_angle`.
fn creature_frame_offset(
  parent_angle : Double,
  dx : Double,
  dy : Double,
) -> (Double, Double) {
  let c = @math.cos(parent_angle)
  let s = @math.sin(parent_angle)
  (dx * c + dy * s, -dx * s + dy * c, )
}

///|
/// Authoring helper: a bone whose joint sits `(dx, dy)` from its parent's
/// joint in the rest-pose world frame and whose rest angle is a world angle.
fn creature_bone(
  parent : Int32,
  parent_angle : Double,
  dx : Double,
  dy : Double,
  world_angle : Double,
  length : Double,
  radius : Double,
  tip_radius : Double,
  material : Int32,
) -> CreatureBone {
  let (ox, oy) = creature_frame_offset(parent_angle, dx, dy)
  CreatureBone::make(
    parent,
    length,
    radius,
    tip_radius,
    world_angle - parent_angle,
    material,
  )
  .at(ox, oy)
}

///|
/// Authoring helper: a bone that continues from its parent's tip, turned by
/// `turn` radians (counter-clockwise) relative to the parent.
fn creature_child(
  parent : Int32,
  turn : Double,
  length : Double,
  radius : Double,
  tip_radius : Double,
  material : Int32,
) -> CreatureBone {
  CreatureBone::make(parent, length, radius, tip_radius, turn, material)
}

///|
/// Deep-copy a bone so mirrored limbs share one definition.
fn creature_mirror(source : CreatureBone, parent : Int32, lift : Double) -> CreatureBone {
  let copy = CreatureBone::make(
    parent,
    source.length,
    source.radius,
    source.tip_radius,
    source.angle,
    source.material,
  )
  copy.attached = source.attached
  copy.offset_x = source.offset_x
  copy.offset_y = source.offset_y
  copy.depth = source.depth
  copy.box = source.box
  copy.lift = lift
  copy.splay = -source.splay
  copy.blend = source.blend
  copy.cut = source.cut
  copy.outline = source.outline
  copy.pattern = source.pattern
  copy.pattern_a = source.pattern_a
  copy.pattern_b = source.pattern_b
  copy.pattern_material = source.pattern_material
  copy.rim = source.rim
  copy.gloss = source.gloss
  copy.floor = source.floor
  copy
}

///|
let g_creature_library : Array[Creature] = []

///|
/// Build the roster once; later calls return the same creatures.
pub fn creature_library() -> FixedArray[Creature] {
  if g_creature_library.length() == 0 {
    g_creature_library.push(build_traveler())
    g_creature_library.push(build_fox())
    g_creature_library.push(build_bird())
    g_creature_library.push(build_koi())
    g_creature_library.push(build_beetle())
    g_creature_library.push(build_sapling())
    g_creature_library.push(build_serpent())
    g_creature_library.push(build_amphibian())
    g_creature_library.push(build_moth())
    g_creature_library.push(build_brute())
  }
  FixedArray::from_array(g_creature_library)
}
