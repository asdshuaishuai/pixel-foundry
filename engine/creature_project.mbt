///|
/// A posed bone projected to screen pixels (y down) for one yaw and scale.
/// Under an orthographic turn a capsule (in-plane radius `r`, half-depth `d`,
/// round cap of length `r`) projects to an ellipse-swept capsule: its end
/// shape is an ellipse with semi-axes `r` across and `c` along the projected
/// axis, both solved here once per bone instead of per pixel.
pub struct ProjBone {
  parent : Int32
  bone : Int32
  ax : Double
  ay : Double
  bax : Double
  bay : Double
  /// Semi-axis across the projected axis at the start and end joints (px).
  r0 : Double
  r1 : Double
  /// Cap semi-axis along the projected axis at the start and end joints (px).
  c0 : Double
  c1 : Double
  g0 : Double
  g1 : Double
  za : Double
  zb : Double
  l2 : Double
  rr : Double
  a2 : Double
  il2 : Double
  blend : Double
  box : Double
  cut : Int32
  /// How far the cutter's reach shrinks (px): zero while the viewer is on
  /// the opening's side, the cutter's radius once behind the bone.
  cut_shrink : Double
  outline : Double
  ux : Double
  uy : Double
  /// Cap / across ratio: one axis scaling turns the ellipse sweep into a
  /// round cone, and `relax` (1 / sqrt) keeps its distances close to true.
  sq : Double
  /// Loop-invariant cone constants: `sq` squared and the signed `rr` squared.
  sq2 : Double
  rrs : Double
  relax : Double
  /// Box mode: how far the end faces reach past the joints along the axis.
  reach : Double
  hl_x : Int32
  hl_y : Int32
  min_x : Int32
  min_y : Int32
  max_x : Int32
  max_y : Int32
}

///|
/// Smooth minimum (polynomial): the organic joint between blended bones.
pub fn creature_smin(a : Double, b : Double, k : Double) -> Double {
  let mut h = 0.5 + 0.5 * (b - a) / k
  if h < 0.0 {
    h = 0.0
  } else if h > 1.0 {
    h = 1.0
  }
  b + (a - b) * h - k * h * (1.0 - h)
}

///|
fn creature_clamp_i(value : Int32, low : Int32, high : Int32) -> Int32 {
  if value < low {
    low
  } else if value > high {
    high
  } else {
    value
  }
}

///|
fn creature_blank_bone() -> ProjBone {
  {
    parent: -1,
    bone: -1,
    ax: 0.0,
    ay: 0.0,
    bax: 0.0,
    bay: 0.0,
    r0: 0.0,
    r1: 0.0,
    c0: 0.0,
    c1: 0.0,
    g0: 0.0,
    g1: 0.0,
    za: 0.0,
    zb: 0.0,
    l2: 0.0,
    rr: 0.0,
    a2: 0.0,
    il2: 0.0,
    blend: 0.0,
    box: 0.0,
    cut: -1,
    cut_shrink: 0.0,
    outline: 1.0,
    ux: 1.0,
    uy: 0.0,
    sq: 1.0,
    sq2: 1.0,
    rrs: 0.0,
    relax: 1.0,
    reach: 0.0,
    hl_x: -1,
    hl_y: -1,
    min_x: 0,
    min_y: 0,
    max_x: -1,
    max_y: -1,
  }
}

///|
/// Semi-axes of the projected end shape of a bone: `(across, along, face)` in
/// native units. The bone axis is `(cos_t, sin_t)` in the sagittal plane with
/// an in-plane share `m` and a depth share `n` (a splayed bone), turned by the
/// yaw trigonometry `(c, s)`. The cross-section is an ellipse of `radius`
/// along its in-plane upright and `depth` along its depth axis, which tilts
/// to stay square to the axis. `across` is measured across the projected
/// axis and `along` on it (the round cap); `face` is the part of `along` that
/// comes from the cross-section alone, which is what a boxy bone shows.
fn creature_end_shape(
  radius : Double,
  depth : Double,
  cos_t : Double,
  sin_t : Double,
  m : Double,
  n : Double,
  c : Double,
  s : Double,
) -> (Double, Double, Double) {
  let upright_x = -sin_t * c
  let upright_y = cos_t
  let deep_x = -n * cos_t * c - m * s
  let deep_y = -n * sin_t
  let axis_x = cos_t * m * c - n * s
  let axis_y = sin_t * m
  // Squared length of the projected axis: a bone pointing at the viewer has none.
  let den = axis_x * axis_x + axis_y * axis_y
  if den > 1.0e-21 {
    let root = den.sqrt()
    let along_x = axis_x / root
    let along_y = axis_y / root
    let side = (radius * (-upright_x * along_y + upright_y * along_x)) *
        (radius * (-upright_x * along_y + upright_y * along_x)) +
      (depth * (-deep_x * along_y + deep_y * along_x)) *
        (depth * (-deep_x * along_y + deep_y * along_x))
    let face = (radius * (upright_x * along_x + upright_y * along_y)) *
        (radius * (upright_x * along_x + upright_y * along_y)) +
      (depth * (deep_x * along_x + deep_y * along_y)) *
        (depth * (deep_x * along_x + deep_y * along_y))
    (
      side.sqrt(),
      (radius * radius * den + face).sqrt(),
      face.sqrt(),
    )
  } else {
    // Pointing straight at the viewer, the bone is its own cross-section.
    (radius, depth, depth)
  }
}

///|
/// The yaw turn pivots on the vertical axis through the centre of the rest
/// silhouette, so a turned creature stays inside its box instead of swinging
/// around its root joint.
fn creature_turn_pivot(creature : Creature) -> Double {
  let rest = creature.pose(-1, 0.0)
  let mut low = 1.0 / 0.0
  let mut high = -1.0 / 0.0
  for i in 0..<creature.bones.length() {
    let bone = creature.bones[i]
    let reach = (if bone.radius > bone.tip_radius { bone.radius } else { bone.tip_radius }) *
      rest.gain[i]
    let head = rest.x[i]
    let tail = head + bone.length * @math.cos(rest.angle[i])
    if head - reach < low {
      low = head - reach
    }
    if head + reach > high {
      high = head + reach
    }
    if tail - reach < low {
      low = tail - reach
    }
    if tail + reach > high {
      high = tail + reach
    }
  }
  if low.is_finite() && high.is_finite() {
    (low + high) * 0.5
  } else {
    0.0
  }
}

///|
/// Project every bone of a pose. `yaw` turns the creature about the vertical
/// axis (0 = side view facing right, pi/2 = front view); `scale` is output
/// pixels per native unit.
pub fn creature_project(
  creature : Creature,
  pose : CreaturePose,
  yaw : Double,
  scale : Int32,
) -> FixedArray[ProjBone] {
  let count = creature.bones.length()
  let k = (if scale < 1 { 1 } else { scale }).to_double()
  let safe_yaw = if yaw.is_finite() { yaw } else { 0.0 }
  let c = @math.cos(safe_yaw)
  let s = @math.sin(safe_yaw)
  let top = creature.height.to_double()
  let pivot_x = creature_turn_pivot(creature)
  let limit_x = creature.width * (if scale < 1 { 1 } else { scale }) - 1
  let limit_y = creature.height * (if scale < 1 { 1 } else { scale }) - 1
  let out = FixedArray::make(count, creature_blank_bone())
  for i in 0..<count {
    let bone = creature.bones[i]
    let theta = pose.angle[i]
    let cos_t = @math.cos(theta)
    let sin_t = @math.sin(theta)
    let x0 = pose.x[i]
    let y0 = pose.y[i]
    let z0 = pose.z[i]
    let x1 = x0 + bone.length * cos_t
    let y1 = y0 + bone.length * sin_t
    // Share of the bone axis that lies in the sagittal plane and toward the viewer.
    let span = (bone.length * bone.length + bone.splay * bone.splay).sqrt()
    let m = if span > 0.000000001 { bone.length / span } else { 1.0 }
    let n = if span > 0.000000001 { bone.splay / span } else { 0.0 }
    let z1 = z0 + bone.splay
    let gain = pose.gain[i]
    let r0 = bone.radius * gain
    let r1 = bone.tip_radius * gain
    // A cross-section keeps its proportions along a bone: an explicit
    // half-thickness follows the pose gain and tapers with the radius.
    let taper = if bone.radius > 0.000000001 {
      bone.tip_radius / bone.radius
    } else {
      1.0
    }
    let (d0, d1) = if bone.depth > 0.0 {
      (bone.depth * gain, bone.depth * gain * taper)
    } else {
      (r0, r1)
    }
    let (across0, cap0, face0) = creature_end_shape(
      r0, d0, cos_t, sin_t, m, n, c, s,
    )
    let (across1, cap1, face1) = creature_end_shape(
      r1, d1, cos_t, sin_t, m, n, c, s,
    )
    let eye = creature_pattern(bone) == CREATURE_EYE
    // Bulge toward the viewer: the support of the end shape along the view
    // direction, so a round capsule keeps a constant bulge through a turn.
    // An eye keeps its open-surface depth while blinking, otherwise the thin
    // eyelid line sinks into the head and disappears.
    let br0 = if eye { bone.radius } else { r0 }
    let br1 = if eye { bone.tip_radius } else { r1 }
    let bd0 = if eye {
      if bone.depth > 0.0 { bone.depth } else { bone.radius }
    } else {
      d0
    }
    let bd1 = if eye {
      (if bone.depth > 0.0 { bone.depth } else { bone.radius }) * taper
    } else {
      d1
    }
    let bulge0 = ((br0 * s) * (br0 * s) + (bd0 * c) * (bd0 * c)).sqrt()
    let bulge1 = ((br1 * s) * (br1 * s) + (bd1 * c) * (bd1 * c)).sqrt()
    let mut ax = (pivot_x + (x0 - pivot_x) * c - z0 * s) * k
    let mut ay = (top - y0) * k
    let mut bx = (pivot_x + (x1 - pivot_x) * c - z1 * s) * k
    let mut by = (top - y1) * k
    let eye_open = eye && gain > 0.6
    let mut corner_x = 0
    let mut corner_y = 0
    if eye {
      // An open eye snaps to a native grid corner, giving a stable 2x2 bead.
      // A closed eye snaps to the pixel centre instead: its flattened radius
      // then covers one row and reads as a blink line rather than vanishing.
      let centre_x = (ax + bx) * 0.5
      let centre_y = (ay + by) * 0.5
      corner_x = if eye_open {
        @math.floor(centre_x / k + 0.5).to_int()
      } else {
        @math.floor(centre_x / k).to_int()
      }
      corner_y = if eye_open {
        @math.floor(centre_y / k + 0.5).to_int()
      } else {
        @math.floor(centre_y / k).to_int()
      }
      let target_x = corner_x.to_double() * k + (if eye_open { 0.0 } else { k * 0.5 })
      let target_y = corner_y.to_double() * k + (if eye_open { 0.0 } else { k * 0.5 })
      let snap_x = target_x - centre_x
      let snap_y = target_y - centre_y
      ax = ax + snap_x
      bx = bx + snap_x
      ay = ay + snap_y
      by = by + snap_y
    }
    let bax = bx - ax
    let bay = by - ay
    let l2 = bax * bax + bay * bay
    // Quilez's round cone expects `radius at the start - radius at the end`.
    let rr = (cap0 - cap1) * k
    // A box's corner rounding already reaches past its joints, so a turn
    // extends it only by the end face beyond that rounding.
    let corner = (if across0 < across1 { across0 } else { across1 }) *
      (1.0 - bone.box * 0.9)
    let length = l2.sqrt()
    let nx = if length > 0.000000001 { bax / length } else { 1.0 }
    let ny = if length > 0.000000001 { bay / length } else { 0.0 }
    // Bounds of the swept shape: each joint's ellipse projected on x and y
    // (isotropic for a box), plus a margin for the blend fillet and the
    // outline, anti-alias and SDF rings around the silhouette.
    let along0 = cap0 * k
    let side0 = across0 * k
    let along1 = cap1 * k
    let side1 = across1 * k
    let (span0, rise0, span1, rise1) = if bone.box > 0.0 {
      let round0 = (if along0 > side0 { along0 } else { side0 })
      let round1 = (if along1 > side1 { along1 } else { side1 })
      (round0, round0, round1, round1)
    } else {
      (
        ((along0 * nx) * (along0 * nx) + (side0 * ny) * (side0 * ny)).sqrt(),
        ((along0 * ny) * (along0 * ny) + (side0 * nx) * (side0 * nx)).sqrt(),
        ((along1 * nx) * (along1 * nx) + (side1 * ny) * (side1 * ny)).sqrt(),
        ((along1 * ny) * (along1 * ny) + (side1 * nx) * (side1 * nx)).sqrt(),
      )
    }
    let margin = bone.blend * k + 2.5
    let reach = (if span0 > span1 { span0 } else { span1 }) + margin
    let rise = (if rise0 > rise1 { rise0 } else { rise1 }) + margin
    let low_x = (if ax < bx { ax } else { bx }) - reach
    let high_x = (if ax > bx { ax } else { bx }) + reach
    let low_y = (if ay < by { ay } else { by }) - rise
    let high_y = (if ay > by { ay } else { by }) + rise
    // Eye glint: the bead's top-left pixel, on the key light's side. A
    // blinking eye is a bare bead and has no glint pixel.
    let open = eye_open
    let hl_x = if open { (corner_x.to_double() * k).to_int() - 1 } else { -1 }
    let hl_y = if open { (corner_y.to_double() * k).to_int() - 1 } else { -1 }
    let ratio = if across0 > 0.000001 { cap0 / across0 } else { 1.0 }
    // A cut is an opening that faces its cutter: forward when the cutter sits
    // in front of the joint, else toward the viewer's side when it is lifted.
    // As the viewer moves round behind that face the cutter's reach shrinks
    // to nothing over a quarter turn, so a hood swallows the face from behind.
    let cut_shrink = if bone.cut >= 0 && bone.cut < i {
      let dx = pose.x[bone.cut] - x0
      let dz = pose.z[bone.cut] - z0
      let facing = if dx.abs() > 0.25 { dx * s / dx.abs() } else if dz.abs() >
        0.05 {
        dz * c / dz.abs()
      } else {
        1.0
      }
      (1.0 - creature_clamp_unit(1.0 + facing)) * out[bone.cut].r0
    } else {
      0.0
    }
    out[i] = {
      parent: bone.parent,
      bone: i,
      ax,
      ay,
      bax,
      bay,
      r0: across0 * k,
      r1: across1 * k,
      c0: cap0 * k,
      c1: cap1 * k,
      g0: bulge0 * k,
      g1: bulge1 * k,
      za: ((x0 - pivot_x) * s + z0 * c) * k,
      zb: ((x1 - pivot_x) * s + z1 * c) * k,
      l2,
      rr,
      // A cap difference wider than the projected axis leaves no flank.
      a2: if l2 > rr * rr { l2 - rr * rr } else { 0.0 },
      il2: if l2 < 0.000000001 { 0.0 } else { 1.0 / l2 },
      blend: bone.blend * k,
      box: bone.box,
      cut: bone.cut,
      cut_shrink,
      outline: bone.outline,
      ux: nx,
      uy: ny,
      sq: ratio,
      sq2: ratio * ratio,
      rrs: (if rr < 0.0 { -1.0 } else { 1.0 }) * rr * rr,
      relax: if cap0 > 0.000001 && across0 > 0.000001 {
        (across0 / cap0).sqrt()
      } else {
        1.0
      },
      reach: (if face0 + face1 > corner * 2.0 {
        (face0 + face1) * 0.5 - corner
      } else {
        0.0
      }) *
      k,
      hl_x,
      hl_y,
      min_x: creature_clamp_i(@math.floor(low_x).to_int(), 0, limit_x),
      min_y: creature_clamp_i(@math.floor(low_y).to_int(), 0, limit_y),
      max_x: creature_clamp_i(@math.ceil(high_x).to_int(), 0, limit_x),
      max_y: creature_clamp_i(@math.ceil(high_y).to_int(), 0, limit_y),
    }
  }
  out
}
