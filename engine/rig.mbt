///|
/// One part of a hierarchical slice-stack rig.
/// Local frame: origin at the part's stack centre (art pixels, x across /
/// y depth); `pivot` is the hinge point inside this frame; `yaw` rotates the
/// part around the vertical axis through that pivot. The pivot is attached to
/// the parent frame at `(offset_x, offset_y)`; `offset_z` adds height in slice
/// units. Parent parts must appear before their children in `Rig.parts`.
pub struct RigPart {
  stack : SliceStack
  parent : Int32
  offset_x : Double
  offset_y : Double
  offset_z : Double
  pivot_x : Double
  pivot_y : Double
  mut yaw : Double
  mut material : StackMaterial
}

///|
pub fn RigPart::new(
  stack : SliceStack,
  parent : Int32,
  offset_x : Double,
  offset_y : Double,
  offset_z : Double,
  pivot_x : Double,
  pivot_y : Double,
  yaw : Double,
) -> RigPart {
  {
    stack,
    parent,
    offset_x,
    offset_y,
    offset_z,
    pivot_x,
    pivot_y,
    yaw,
    material: StackMaterial::none(),
  }
}

///|
pub fn RigPart::set_material(self : RigPart, mat : StackMaterial) -> Unit {
  self.material = mat
}

///|
pub fn RigPart::get_material(self : RigPart) -> StackMaterial {
  self.material
}

///|
pub fn RigPart::set_yaw(self : RigPart, yaw : Double) -> Unit {
  self.yaw = yaw
}

///|
pub struct Rig {
  parts : FixedArray[RigPart]
}

///|
pub fn Rig::new(parts : FixedArray[RigPart]) -> Rig {
  { parts, }
}

///|
/// Deep-copy a rig (parts keep shared SliceStack data but get independent
/// mutable yaw/material slots) so multiple DSL entities can animate separately.
pub fn Rig::clone(self : Rig) -> Rig {
  let n = self.parts.length()
  let parts = FixedArray::make(
    n,
    RigPart::new(SliceStack::new(1, 1, 1), -1, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0),
  )
  for i in 0..<n {
    let p = self.parts[i]
    let np = RigPart::new(
      p.stack,
      p.parent,
      p.offset_x,
      p.offset_y,
      p.offset_z,
      p.pivot_x,
      p.pivot_y,
      p.yaw,
    )
    np.set_material(p.material)
    parts[i] = np
  }
  Rig::new(parts)
}

///|
pub fn Rig::part_count(self : Rig) -> Int32 {
  self.parts.length()
}

///|
pub fn Rig::set_yaw(self : Rig, index : Int32, yaw : Double) -> Unit {
  if index >= 0 && index < self.parts.length() {
    self.parts[index].set_yaw(yaw)
  }
}

///|
/// Stable painter-order comparison for rig parts: world depth `wy` is the
/// primary key, height `wz` breaks ties so higher parts paint on top.
fn rig_precedes(ay : Double, az : Double, by : Double, bz : Double) -> Bool {
  ay < by || (ay == by && az < bz)
}

///|
priv struct RigPose {
  wx : FixedArray[Double]
  wy : FixedArray[Double]
  wz : FixedArray[Double]
  wyaw : FixedArray[Double]
  order : FixedArray[Int32]
}

///|
fn rig_pose(rig : Rig, base_yaw : Double) -> RigPose? {
  let n = rig.parts.length()
  if n <= 0 {
    return None
  }
  let wx = FixedArray::make(n, 0.0)
  let wy = FixedArray::make(n, 0.0)
  let wz = FixedArray::make(n, 0.0)
  let wyaw = FixedArray::make(n, 0.0)
  for i in 0..<n {
    let p = rig.parts[i]
    let has_parent = p.parent >= 0 && p.parent < i
    let parent_x = if has_parent { wx[p.parent] } else { 0.0 }
    let parent_y = if has_parent { wy[p.parent] } else { 0.0 }
    let parent_z = if has_parent { wz[p.parent] } else { 0.0 }
    let parent_yaw = if has_parent { wyaw[p.parent] } else { base_yaw }
    let total_yaw = parent_yaw + p.yaw
    let cpy = @math.cos(parent_yaw)
    let spy = @math.sin(parent_yaw)
    let attach_x = parent_x + cpy * p.offset_x - spy * p.offset_y
    let attach_y = parent_y + spy * p.offset_x + cpy * p.offset_y
    let cyw = @math.cos(total_yaw)
    let syw = @math.sin(total_yaw)
    wx[i] = attach_x - (cyw * p.pivot_x - syw * p.pivot_y)
    wy[i] = attach_y - (syw * p.pivot_x + cyw * p.pivot_y)
    wz[i] = parent_z + p.offset_z
    wyaw[i] = total_yaw
  }
  let order = FixedArray::make(n, 0)
  for i in 0..<n {
    order[i] = i
  }
  for i in 1..<n {
    let oi = order[i]
    let mut j = i - 1
    while j >= 0 && rig_precedes(wy[oi], wz[oi], wy[order[j]], wz[order[j]]) {
      order[j + 1] = order[j]
      j -= 1
    }
    order[j + 1] = oi
  }
  Some({ wx, wy, wz, wyaw, order, })
}

///|
fn draw_rig_posed(
  surface : Surface,
  rig : Rig,
  pose : RigPose,
  cx : Double,
  cy : Double,
  squash : Double,
  spacing : Double,
  scale : Int32,
) -> Unit {
  let n = rig.parts.length()
  let sc = if scale < 1 { 1 } else { scale }
  let scf = sc.to_double()
  let sq = if squash < 0.05 { 0.05 } else { squash }
  for oi in 0..<n {
    let i = pose.order[oi]
    let p = rig.parts[i]
    let screen_x = cx + pose.wx[i] * scf
    let screen_y = cy + pose.wy[i] * scf * sq - pose.wz[i] * spacing * scf
    draw_stack(
      surface,
      p.stack,
      screen_x,
      screen_y,
      pose.wyaw[i],
      sq,
      spacing,
      sc,
      0.0,
      0.0,
    )
  }
}

///|
fn draw_rig_shaded_posed(
  surface : Surface,
  rig : Rig,
  pose : RigPose,
  cx : Double,
  cy : Double,
  squash : Double,
  spacing : Double,
  scale : Int32,
  light : StackLight,
) -> Unit {
  let n = rig.parts.length()
  let sc = if scale < 1 { 1 } else { scale }
  let scf = sc.to_double()
  let sq = if squash < 0.05 { 0.05 } else { squash }
  for oi in 0..<n {
    let i = pose.order[oi]
    let p = rig.parts[i]
    let screen_x = cx + pose.wx[i] * scf
    let screen_y = cy + pose.wy[i] * scf * sq - pose.wz[i] * spacing * scf
    draw_stack_shaded(
      surface,
      p.stack,
      screen_x,
      screen_y,
      pose.wyaw[i],
      sq,
      spacing,
      sc,
      0.0,
      0.0,
      0.0,
      0.0,
      light,
      p.material,
    )
  }
}

///|
/// Conservative screen-space bounds of every part in a posed rig, used to
/// keep outlined composites limited to the rig's own region.
fn rig_bounds_with_pose(
  rig : Rig,
  pose : RigPose,
  cx : Double,
  cy : Double,
  squash : Double,
  spacing : Double,
  scale : Int32,
) -> PixelBounds {
  let bounds = pixel_bounds_empty()
  let n = rig.parts.length()
  let sc = if scale < 1 { 1 } else { scale }
  let scf = sc.to_double()
  let sq = if squash < 0.05 { 0.05 } else { squash }
  for i in 0..<n {
    let p = rig.parts[i]
    let screen_x = cx + pose.wx[i] * scf
    let screen_y = cy + pose.wy[i] * scf * sq - pose.wz[i] * spacing * scf
    let pb = stack_bounds(
      p.stack,
      screen_x,
      screen_y,
      pose.wyaw[i],
      sq,
      spacing,
      sc,
      0.0,
      0.0,
      0.0,
      0.0,
    )
    if !pb.is_empty() {
      bounds.add(pb.min_x, pb.min_y, pb.max_x, pb.max_y)
    }
  }
  bounds
}

///|
/// Render a hierarchical rig: every part is itself a `SliceStack`; joints
/// rotate around per-part vertical pivots (doors, turrets, wheels, tails...);
/// child offsets inherit and rotate with the parent frame. Parts are painted
/// far-to-near by world `wy`, with `wz` tie-breaking equal depths. `base_yaw`
/// turns the whole rig.
pub fn draw_rig(
  surface : Surface,
  rig : Rig,
  cx : Double,
  cy : Double,
  base_yaw : Double,
  squash : Double,
  spacing : Double,
  scale : Int32,
) -> Unit {
  match rig_pose(rig, base_yaw) {
    None => ()
    Some(pose) =>
      draw_rig_posed(surface, rig, pose, cx, cy, squash, spacing, scale)
  }
}

///|
/// Outlined rig render: the whole composite is drawn into a reusable scratch
/// surface, one 1px outline is traced around the finished rig (never per part),
/// then it is composited onto `surface`.
pub fn draw_rig_outlined(
  surface : Surface,
  scratch : Surface,
  rig : Rig,
  cx : Double,
  cy : Double,
  base_yaw : Double,
  squash : Double,
  spacing : Double,
  scale : Int32,
  outline_color : Int32,
) -> Unit {
  if surface_alias(surface, scratch) ||
    surface.width != scratch.width ||
    surface.height != scratch.height {
    draw_rig(surface, rig, cx, cy, base_yaw, squash, spacing, scale)
    return
  }
  let pose = rig_pose(rig, base_yaw)
  match pose {
    None => return
    Some(value) => {
      let bounds = rig_bounds_with_pose(
        rig, value, cx, cy, squash, spacing, scale,
      )
      outline_composite(surface, scratch, bounds, outline_color, fn(s) {
        draw_rig_posed(s, rig, value, cx, cy, squash, spacing, scale)
      })
    }
  }
}

///|
/// Lit variant of `draw_rig`: same hierarchical transforms/painter order, but
/// each part uses `draw_stack_shaded` with its own `StackMaterial` and the
/// shared `StackLight` (so DSL rigs support normal-map lighting / emissive too).
pub fn draw_rig_shaded(
  surface : Surface,
  rig : Rig,
  cx : Double,
  cy : Double,
  base_yaw : Double,
  squash : Double,
  spacing : Double,
  scale : Int32,
  light : StackLight,
) -> Unit {
  match rig_pose(rig, base_yaw) {
    None => ()
    Some(pose) =>
      draw_rig_shaded_posed(
        surface, rig, pose, cx, cy, squash, spacing, scale, light,
      )
  }
}

///|
pub fn draw_rig_shaded_outlined(
  surface : Surface,
  scratch : Surface,
  rig : Rig,
  cx : Double,
  cy : Double,
  base_yaw : Double,
  squash : Double,
  spacing : Double,
  scale : Int32,
  light : StackLight,
  outline_color : Int32,
) -> Unit {
  if surface_alias(surface, scratch) ||
    surface.width != scratch.width ||
    surface.height != scratch.height {
    draw_rig_shaded(
      surface, rig, cx, cy, base_yaw, squash, spacing, scale, light,
    )
    return
  }
  let pose = rig_pose(rig, base_yaw)
  match pose {
    None => return
    Some(value) => {
      let bounds = rig_bounds_with_pose(
        rig, value, cx, cy, squash, spacing, scale,
      )
      outline_composite(surface, scratch, bounds, outline_color, fn(s) {
        draw_rig_shaded_posed(
          s, rig, value, cx, cy, squash, spacing, scale, light,
        )
      })
    }
  }
}
