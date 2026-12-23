///|
/// Creature Foundry: a creature is a tree of tapered capsules ("bones") in the
/// sagittal plane (x forward, y up, native pixel units). Poses come from
/// harmonic keys, the view is an orthographic yaw turn, and every bone becomes
/// a 2D round cone whose depth orders overlapping limbs.
///|
/// Bone-local material patterns. Each is a pure function of the pixel's bone
/// space coordinates: `t` along the axis (0..1), `drop` below the axis, and
/// the two scalar parameters carried by the bone.
pub const CREATURE_SOLID : Int32 = 0

///|
pub const CREATURE_TIP : Int32 = 1

///|
pub const CREATURE_BELLY : Int32 = 2

///|
pub const CREATURE_BANDS : Int32 = 3

///|
pub const CREATURE_EYE : Int32 = 4

///|
pub const CREATURE_SCALES : Int32 = 5

///|
pub const CREATURE_FLECKS : Int32 = 6

///|
pub const CREATURE_FACE : Int32 = 7

///|
pub const CREATURE_HEM : Int32 = 8

///|
/// Round patches on a lattice in bone space: `pattern_a` is the radius in
/// native pixels, `pattern_b` the coverage (0..1).
pub const CREATURE_PATCHES : Int32 = 9

///|
/// Lengthwise fin rays: `pattern_a` is the ray count, `pattern_b` the slant.
pub const CREATURE_RAYS : Int32 = 10

///|
/// Overlapping feather scallops in bone space: `pattern_a` is the cell size.
pub const CREATURE_FEATHERS : Int32 = 11

///|
/// A dark centre seam with a small lengthwise wave: `pattern_a` is the
/// half-width, `pattern_b` the wave amplitude.
pub const CREATURE_SEAM : Int32 = 12

///|
/// Leaf venation: a dark midrib plus staggered lateral veins in bone space.
/// `pattern_a` is the number of vein pairs, `pattern_b` the lateral slant.
pub const CREATURE_LEAF : Int32 = 13

///|
/// Subtract an earlier bone from this one (hood openings, mouths, eye
/// sockets). The cut edge is shaded and outlined like a silhouette. The
/// opening faces its cutter: it stays open from the side and the front, and
/// closes as the viewer moves behind this bone.
pub fn CreatureBone::cut_by(self : CreatureBone, bone : Int32) -> CreatureBone {
  self.cut = bone
  self
}

///|
/// Outline ring width in pixels (0..1). Thin parts such as scarf tails keep
/// their own colour instead of collapsing into a dark line.
pub fn CreatureBone::with_outline(self : CreatureBone, outline : Double) -> CreatureBone {
  self.outline = outline
  self
}

///|
/// Pattern flag (ored with a base pattern): soft cloth-fold shading across
/// the bone, one crease every ~3 native pixels of width.
pub const CREATURE_FOLDS : Int32 = 16

///|
/// Base pattern id with the folds flag stripped.
fn creature_pattern(bone : CreatureBone) -> Int32 {
  bone.pattern & 15
}

///|
/// Pose channels driven by harmonic keys: hinge angle and radius gain.
pub const CREATURE_CHANNEL_ANGLE : Int32 = 0

///|
pub const CREATURE_CHANNEL_GAIN : Int32 = 1

///|
/// Pixel kinds produced by the post pass.
pub const CREATURE_EMPTY : Int32 = 0

///|
pub const CREATURE_BODY : Int32 = 1

///|
pub const CREATURE_OUTLINE : Int32 = 2

///|
pub const CREATURE_ANTI_ALIAS : Int32 = 3

///|
/// Silhouette pixel where the rim light replaced the outline.
pub const CREATURE_RIM : Int32 = 4

///|
/// Action/VFX pixel painted after the body palette pass.
pub const CREATURE_FX : Int32 = 5

///|
/// Stops per material ramp: outline, shadow, core, light, highlight.
pub const CREATURE_RAMP_STOPS : Int32 = 5

///|
pub const CREATURE_MAX_BONES : Int32 = 40

///|
/// One bone of a creature: a tapered capsule from its joint to the next joint.
/// `depth` is the half-thickness toward the viewer (0 mirrors the radius) and
/// `blend` is the smooth-union width with the parent (0 keeps a hard contour).
pub struct CreatureBone {
  parent : Int32
  length : Double
  radius : Double
  tip_radius : Double
  mut depth : Double
  mut lift : Double
  mut splay : Double
  mut box : Double
  mut offset_x : Double
  mut offset_y : Double
  mut attached : Bool
  angle : Double
  material : Int32
  mut blend : Double
  mut cut : Int32
  mut outline : Double
  mut pattern : Int32
  mut pattern_a : Double
  mut pattern_b : Double
  mut pattern_material : Int32
  mut rim : Double
  mut gloss : Double
  mut floor : Double
}

///|
/// Rest-pose bone. The joint sits at the parent's tip unless `at` moves it.
pub fn CreatureBone::make(
  parent : Int32,
  length : Double,
  radius : Double,
  tip_radius : Double,
  angle : Double,
  material : Int32,
) -> CreatureBone {
  {
    parent,
    length,
    radius,
    tip_radius,
    depth: 0.0,
    lift: 0.0,
    splay: 0.0,
    box: 0.0,
    offset_x: 0.0,
    offset_y: 0.0,
    attached: true,
    angle,
    material,
    blend: 0.0,
    cut: -1,
    outline: 1.0,
    pattern: CREATURE_SOLID,
    pattern_a: 0.0,
    pattern_b: 0.0,
    pattern_material: material,
    rim: 1.0,
    gloss: 0.0,
    floor: 0.0,
  }
}

///|
/// Attach the joint at `(offset_x, offset_y)` in the parent's rotated frame.
pub fn CreatureBone::at(
  self : CreatureBone,
  offset_x : Double,
  offset_y : Double,
) -> CreatureBone {
  self.attached = false
  self.offset_x = offset_x
  self.offset_y = offset_y
  self
}

///|
pub fn CreatureBone::blend_with(self : CreatureBone, blend : Double) -> CreatureBone {
  self.blend = blend
  self
}

///|
/// Shift the whole bone toward the viewer (positive) in native units.
pub fn CreatureBone::lifted(self : CreatureBone, lift : Double) -> CreatureBone {
  self.lift = lift
  self
}

///|
/// Tilt the bone toward the viewer (positive) over its whole length, in
/// native units: a leg or fin that splays out from the body instead of
/// hanging straight down. The profile is unchanged; a turn fans it out.
pub fn CreatureBone::splayed(self : CreatureBone, splay : Double) -> CreatureBone {
  self.splay = splay
  self
}

///|
/// Blend the capsule toward a rounded box: 0 keeps the capsule, 1 gives
/// flat sides with a small corner radius (cloth, armour, trunks).
pub fn CreatureBone::boxy(self : CreatureBone, box : Double) -> CreatureBone {
  self.box = box
  self
}

///|
pub fn CreatureBone::flat(self : CreatureBone, depth : Double) -> CreatureBone {
  self.depth = depth
  self
}

///|
pub fn CreatureBone::with_pattern(
  self : CreatureBone,
  pattern : Int32,
  pattern_a : Double,
  pattern_b : Double,
  pattern_material : Int32,
) -> CreatureBone {
  self.pattern = pattern | (self.pattern & CREATURE_FOLDS)
  self.pattern_a = pattern_a
  self.pattern_b = pattern_b
  self.pattern_material = pattern_material
  self
}

///|
pub fn CreatureBone::with_folds(self : CreatureBone) -> CreatureBone {
  self.pattern = self.pattern | CREATURE_FOLDS
  self
}

///|
pub fn CreatureBone::with_rim(self : CreatureBone, rim : Double) -> CreatureBone {
  self.rim = rim
  self
}

///|
/// Luminance floor. Thin or signature parts (scarves, trim) stay readable in
/// shadow instead of collapsing into their outline tone.
pub fn CreatureBone::with_floor(self : CreatureBone, floor : Double) -> CreatureBone {
  self.floor = floor
  self
}

///|
pub fn CreatureBone::with_gloss(self : CreatureBone, gloss : Double) -> CreatureBone {
  self.gloss = gloss
  self
}

///|
/// One harmonic key: `amplitude * sin(2pi * (rate * phase + phase_offset))`.
pub struct CreatureKey {
  bone : Int32
  channel : Int32
  amplitude : Double
  phase : Double
  rate : Double
}

///|
pub fn CreatureKey::make(
  bone : Int32,
  channel : Int32,
  amplitude : Double,
  phase : Double,
  rate : Double,
) -> CreatureKey {
  { bone, channel, amplitude, phase, rate, }
}

///|
/// A looping animation clip: harmonic keys plus root bob/sway and an optional
/// blink. All values are fractions of the loop.
pub struct CreatureClip {
  name : String
  frames : Int32
  keys : FixedArray[CreatureKey]
  mut bob : Double
  mut bob_phase : Double
  mut bob_rate : Double
  mut sway : Double
  mut duration : Double
  mut blink_at : Double
  mut blink_width : Double
}

///|
pub fn CreatureClip::make(
  name : String,
  frames : Int32,
  keys : FixedArray[CreatureKey],
) -> CreatureClip {
  {
    name,
    frames,
    keys,
    bob: 0.0,
    bob_phase: 0.0,
    bob_rate: 1.0,
    sway: 0.0,
    duration: 0.0,
    blink_at: -1.0,
    blink_width: 0.02,
  }
}

///|
/// Vertical root motion: `amplitude * sin(2pi * (rate * phase + phase_offset))`.
pub fn CreatureClip::with_bob(
  self : CreatureClip,
  amplitude : Double,
  phase : Double,
  rate : Double,
) -> CreatureClip {
  self.bob = amplitude
  self.bob_phase = phase
  self.bob_rate = rate
  self
}

///|
/// Loop length in seconds; zero means `frames` at 12 fps.
pub fn CreatureClip::with_duration(self : CreatureClip, seconds : Double) -> CreatureClip {
  self.duration = seconds
  self
}

///|
pub fn CreatureClip::with_sway(self : CreatureClip, amplitude : Double) -> CreatureClip {
  self.sway = amplitude
  self
}

///|
pub fn CreatureClip::with_blink(
  self : CreatureClip,
  blink_at : Double,
  blink_width : Double,
) -> CreatureClip {
  self.blink_at = blink_at
  self.blink_width = blink_width
  self
}

///|
/// Forward-kinematics result: joint positions (native units), total hinge
/// angles (radians) and radius gains per bone.
pub struct CreaturePose {
  x : FixedArray[Double]
  y : FixedArray[Double]
  z : FixedArray[Double]
  angle : FixedArray[Double]
  gain : FixedArray[Double]
}

///|
/// A creature: bone tree, per-material colour ramps and looping clips.
pub struct Creature {
  name : String
  width : Int32
  height : Int32
  ground_x : Double
  ground_y : Double
  bones : FixedArray[CreatureBone]
  ramps : FixedArray[FixedArray[Int32]]
  clips : FixedArray[CreatureClip]
}

///|
pub fn Creature::make(
  name : String,
  width : Int32,
  height : Int32,
  ground_x : Double,
  ground_y : Double,
  bones : FixedArray[CreatureBone],
  ramps : FixedArray[FixedArray[Int32]],
  clips : FixedArray[CreatureClip],
) -> Creature {
  { name, width, height, ground_x, ground_y, bones, ramps, clips, }
}
