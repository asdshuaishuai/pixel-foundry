///|
/// Orthographic orbit camera for pixel-3D stages: yaw rotates the whole world
/// around the vertical axis, `elevation` is the vertical squash of the ground
/// plane (0.7 ~ 45-degree downward view), `zoom` is screen pixels per world
/// unit. Camera rotation is exactly the sprite-stack turntable yaw, so every
/// slice-stack entity stays consistently oriented with its world transform.
pub struct OrbitCamera {
  mut yaw : Double
  mut elevation : Double
  mut zoom : Double
  mut origin_x : Double
  mut origin_y : Double
  mut target_x : Double
  mut target_y : Double
}

///|
pub fn OrbitCamera::new(
  origin_x : Double,
  origin_y : Double,
  yaw : Double,
  elevation : Double,
  zoom : Double,
) -> OrbitCamera {
  {
    yaw,
    elevation: if elevation < 0.1 { 0.1 } else { elevation },
    zoom,
    origin_x,
    origin_y,
    target_x: 0.0,
    target_y: 0.0,
  }
}

///|
pub fn OrbitCamera::set_orbit(
  self : OrbitCamera,
  yaw : Double,
  elevation : Double,
) -> Unit {
  self.yaw = yaw
  self.elevation = if elevation < 0.1 { 0.1 } else { elevation }
}

///|
pub fn OrbitCamera::set_origin(
  self : OrbitCamera,
  x : Double,
  y : Double,
) -> Unit {
  self.origin_x = x
  self.origin_y = y
}

///|
pub fn OrbitCamera::set_target(self : OrbitCamera, x : Double, y : Double) -> Unit {
  self.target_x = x
  self.target_y = y
}

///|
pub fn OrbitCamera::set_zoom(self : OrbitCamera, zoom : Double) -> Unit {
  self.zoom = zoom
}

///|
pub struct ProjectedPoint {
  x : Double
  y : Double
  depth : Double
}

///|
/// World point -> screen point + painter depth. World x is screen-right,
/// world y is screen-down/into the ground plane, world z lifts up.
pub fn OrbitCamera::project(
  self : OrbitCamera,
  wx : Double,
  wy : Double,
  wz : Double,
) -> ProjectedPoint {
  let dx = wx - self.target_x
  let dy = wy - self.target_y
  let c = @math.cos(self.yaw)
  let s = @math.sin(self.yaw)
  let rx = dx * c - dy * s
  let ry = dx * s + dy * c
  {
    x: self.origin_x + rx * self.zoom,
    y: self.origin_y + ry * self.elevation * self.zoom - wz * self.zoom,
    depth: ry + wz * 0.5,
  }
}

///|
/// One placed pixel-3D object on a stage. It can be a still SliceStack or a
/// StackClip frame animation (sampled by stage time), with a world transform,
/// optional tilt/sway, shadow footprint, normal lighting and a StackMaterial.
pub struct StageEntity {
  frames : FixedArray[SliceStack]
  durations : FixedArray[Double]
  loop_mode : Int32
  mut billboard_frames : FixedArray[Sprite2D]?
  mut billboard_durations : FixedArray[Double]
  mut billboard_loop : Int32
  mut rig : Rig?
  mut x : Double
  mut y : Double
  mut z : Double
  mut yaw : Double
  mut pitch : Double
  mut roll : Double
  mut scale : Int32
  mut spacing : Double
  mut sway_x : Double
  mut sway_phase : Double
  mut outlined : Bool
  mut lit : Bool
  mut material : StackMaterial
  mut shadow_radius : Double
  mut shadow_alpha : Int32
  mut visible : Bool
  mut sort_bias : Double
}

///|
pub fn StageEntity::new(stack : SliceStack) -> StageEntity {
  {
    frames: FixedArray::from_array([stack]),
    durations: FixedArray::from_array([1.0]),
    loop_mode: LOOP_LOOP,
    billboard_frames: None,
    billboard_durations: FixedArray::from_array([1.0]),
    billboard_loop: LOOP_LOOP,
    rig: None,
    x: 0.0,
    y: 0.0,
    z: 0.0,
    yaw: 0.0,
    pitch: 0.0,
    roll: 0.0,
    scale: 1,
    spacing: 1.0,
    sway_x: 0.0,
    sway_phase: 0.0,
    outlined: true,
    lit: true,
    material: StackMaterial::none(),
    shadow_radius: 0.0,
    shadow_alpha: 80,
    visible: true,
    sort_bias: 0.0,
  }
}

///|
pub fn StageEntity::from_clip(clip : StackClip) -> StageEntity {
  let e = StageEntity::new(SliceStack::new(1, 1, 1))
  {
    ..e,
    frames: clip.frames,
    durations: clip.durations,
    loop_mode: clip.loop_mode,
  }
}

///|
/// A billboard sprite entity (Sprite2D frames) for classic 2.5D / 2D-in-3D
/// scenes. It shares the Stage transform, depth sort and shadow footprint with
/// slice-stack entities, but draws its current sprite upright, anchored at the
/// projected ground point (bottom-centre).
pub fn StageEntity::from_sprite_clip(
  frames : FixedArray[Sprite2D],
  durations : FixedArray[Double],
  loop_mode : Int32,
) -> StageEntity {
  let e = StageEntity::new(SliceStack::new(1, 1, 1))
  {
    ..e,
    billboard_frames: Some(frames),
    billboard_durations: durations,
    billboard_loop: loop_mode,
  }
}

///|
pub fn StageEntity::from_sprite(sprite : Sprite2D) -> StageEntity {
  StageEntity::from_sprite_clip(
    FixedArray::from_array([sprite]),
    FixedArray::from_array([1.0]),
    LOOP_LOOP,
  )
}

///|
/// A hierarchical slice-stack rig entity (multi-part pixel robot/crane/etc).
/// Rig parts own their StackMaterials; Stage projects the root anchor, folds
/// camera yaw into base_yaw and painter-sorts the whole rig among other stage
/// entities. Per-part yaw is animated through `Stage::set_rig_part_yaw`.
pub fn StageEntity::from_rig(rig : Rig) -> StageEntity {
  let e = StageEntity::new(SliceStack::new(1, 1, 1))
  { ..e, rig: Some(rig) }
}

///|
pub fn StageEntity::set_sprite_clip(
  self : StageEntity,
  frames : FixedArray[Sprite2D],
  durations : FixedArray[Double],
  loop_mode : Int32,
) -> Unit {
  self.billboard_frames = Some(frames)
  self.billboard_durations = durations
  self.billboard_loop = loop_mode
}

///|
pub fn StageEntity::set_pos(
  self : StageEntity,
  x : Double,
  y : Double,
  z : Double,
) -> Unit {
  self.x = x
  self.y = y
  self.z = z
}

///|
pub fn StageEntity::set_yaw(self : StageEntity, yaw : Double) -> Unit {
  self.yaw = yaw
}

///|
pub fn StageEntity::set_tilt(
  self : StageEntity,
  pitch : Double,
  roll : Double,
) -> Unit {
  self.pitch = pitch
  self.roll = roll
}

///|
pub fn StageEntity::set_scale(
  self : StageEntity,
  scale : Int32,
  spacing : Double,
) -> Unit {
  self.scale = scale
  self.spacing = spacing
}

///|
pub fn StageEntity::set_sway(
  self : StageEntity,
  sway_x : Double,
  sway_phase : Double,
) -> Unit {
  self.sway_x = sway_x
  self.sway_phase = sway_phase
}

///|
pub fn StageEntity::set_shadow(
  self : StageEntity,
  radius : Double,
  alpha : Int32,
) -> Unit {
  self.shadow_radius = radius
  self.shadow_alpha = alpha
}

///|
pub fn StageEntity::set_material(self : StageEntity, mat : StackMaterial) -> Unit {
  self.material = mat
}

///|
pub fn StageEntity::set_lit(self : StageEntity, on : Bool) -> Unit {
  self.lit = on
}

///|
pub fn StageEntity::set_outlined(self : StageEntity, on : Bool) -> Unit {
  self.outlined = on
}

///|
/// Painter-order bias: large floor slabs / plinths use a very negative bias so
/// objects standing on them always draw afterwards regardless of their base y.
pub fn StageEntity::set_sort_bias(self : StageEntity, bias : Double) -> Unit {
  self.sort_bias = bias
}

///|
pub fn StageEntity::current_stack(self : StageEntity, time : Double) -> SliceStack {
  if self.frames.length() == 0 {
    SliceStack::new(1, 1, 1)
  } else if self.frames.length() == 1 && self.durations.length() <= 1 {
    self.frames[0]
  } else {
    self.frames[frame_at(time, self.durations, self.loop_mode)]
  }
}

///|
pub const STAGE_CAP : Int32 = 256

///|
/// A tiny scene graph: entities in a shared world, a directional StackLight,
/// a camera-relative painter sort and projected shadow footprints. Rendering
/// allocates nothing per frame (order/keys/drawn scratch arrays live in Stage).
pub struct Stage {
  entities : Array[StageEntity]
  light : StackLight
  order : FixedArray[Int32]
  keys : FixedArray[Double]
  drawn : FixedArray[Bool]
}

///|
pub fn Stage::new(light : StackLight) -> Stage {
  { entities: [], light, order: FixedArray::make(STAGE_CAP, 0), keys: FixedArray::make(STAGE_CAP, 0.0), drawn: FixedArray::make(STAGE_CAP, false) }
}

///|
pub fn Stage::add(self : Stage, entity : StageEntity) -> Int32 {
  if self.entities.length() >= STAGE_CAP {
    return -1
  }
  self.entities.push(entity)
  (self.entities.length() - 1).to_int()
}

///|
pub fn Stage::count(self : Stage) -> Int32 {
  self.entities.length()
}

///|
pub fn Stage::set_pos(
  self : Stage,
  idx : Int32,
  x : Double,
  y : Double,
  z : Double,
) -> Unit {
  let e = self.entities[idx]
  e.set_pos(x, y, z)
}

///|
pub fn Stage::set_yaw(self : Stage, idx : Int32, yaw : Double) -> Unit {
  self.entities[idx].set_yaw(yaw)
}

///|
pub fn Stage::set_pitch_roll(
  self : Stage,
  idx : Int32,
  pitch : Double,
  roll : Double,
) -> Unit {
  self.entities[idx].set_tilt(pitch, roll)
}

///|
pub fn Stage::set_scale(
  self : Stage,
  idx : Int32,
  scale : Int32,
  spacing : Double,
) -> Unit {
  self.entities[idx].set_scale(scale, spacing)
}

///|
pub fn Stage::set_sway(
  self : Stage,
  idx : Int32,
  sway_x : Double,
  sway_phase : Double,
) -> Unit {
  self.entities[idx].set_sway(sway_x, sway_phase)
}

///|
pub fn Stage::set_shadow(
  self : Stage,
  idx : Int32,
  radius : Double,
  alpha : Int32,
) -> Unit {
  self.entities[idx].set_shadow(radius, alpha)
}

///|
pub fn Stage::set_rig_part_yaw(
  self : Stage,
  idx : Int32,
  part : Int32,
  yaw : Double,
) -> Unit {
  match self.entities[idx].rig {
    Some(rig) => rig.set_yaw(part, yaw)
    None => ()
  }
}

///|
pub fn Stage::set_rig(self : Stage, idx : Int32, rig : Rig) -> Unit {
  self.entities[idx].rig = Some(rig)
}

///|
pub fn Stage::set_sort_bias(self : Stage, idx : Int32, bias : Double) -> Unit {
  self.entities[idx].set_sort_bias(bias)
}

///|
pub fn Stage::set_material(self : Stage, idx : Int32, mat : StackMaterial) -> Unit {
  self.entities[idx].set_material(mat)
}

///|
pub fn Stage::set_visible(self : Stage, idx : Int32, visible : Bool) -> Unit {
  self.entities[idx].visible = visible
}

///|
fn stage_draw_entity(
  surface : Surface,
  scratch : Surface,
  stage : Stage,
  idx : Int32,
  camera : OrbitCamera,
  time : Double,
  outline_color : Int32,
) -> Unit {
  let e = stage.entities[idx]
  if !e.visible {
    return
  }
  let p = camera.project(e.x, e.y, e.z)
  match e.billboard_frames {
    Some(frames) => {
      if frames.length() == 0 {
        return
      }
      let fi = if frames.length() == 1 {
        0
      } else {
        frame_at(time, e.billboard_durations, e.billboard_loop)
      }
      let sp = frames[fi]
      let sc = if e.scale < 1 { 1 } else { e.scale }
      let sw = if e.sway_x != 0.0 {
        e.sway_x * @math.sin(e.sway_phase) * sc.to_double()
      } else {
        0.0
      }
      let dx = round_int(
        p.x - (sp.width * sc).to_double() * 0.5 + sw,
      )
      let dy = round_int(p.y - (sp.height * sc).to_double())
      if e.outlined {
        if scratch.width != surface.width || scratch.height != surface.height {
          draw_sprite(surface, sp, dx, dy, sc, false, false)
        } else {
          scratch.clear(TRANSPARENT)
          scratch.reset_clip()
          draw_sprite(scratch, sp, dx, dy, sc, false, false)
          outline_surface(scratch, outline_color)
          blit_surface(surface, scratch)
        }
      } else {
        draw_sprite(surface, sp, dx, dy, sc, false, false)
      }
      return
    }
    None => ()
  }
  match e.rig {
    Some(rig) => {
      let base_yaw = e.yaw + camera.yaw
      let sq = camera.elevation
      if e.lit {
        if e.outlined {
          draw_rig_shaded_outlined(
            surface, scratch, rig, p.x, p.y, base_yaw, sq, e.spacing, e.scale,
            stage.light, outline_color,
          )
        } else {
          draw_rig_shaded(
            surface, rig, p.x, p.y, base_yaw, sq, e.spacing, e.scale, stage.light,
          )
        }
      } else if e.outlined {
        draw_rig_outlined(
          surface, scratch, rig, p.x, p.y, base_yaw, sq, e.spacing, e.scale,
          outline_color,
        )
      } else {
        draw_rig(surface, rig, p.x, p.y, base_yaw, sq, e.spacing, e.scale)
      }
      return
    }
    None => ()
  }
  let stack = e.current_stack(time)
  let yaw = e.yaw + camera.yaw
  let sq = camera.elevation
  if e.lit {
    if e.outlined {
      draw_stack_shaded_outlined(
        surface, scratch, stack, p.x, p.y, yaw, sq, e.spacing, e.scale, e.sway_x,
        e.sway_phase, e.pitch, e.roll, stage.light, e.material, outline_color,
      )
    } else {
      draw_stack_shaded(
        surface, stack, p.x, p.y, yaw, sq, e.spacing, e.scale, e.sway_x,
        e.sway_phase, e.pitch, e.roll, stage.light, e.material,
      )
    }
  } else {
    let tilt_on = e.pitch != 0.0 || e.roll != 0.0
    if e.outlined {
      if tilt_on {
        draw_stack_tilt_outlined(
          surface, scratch, stack, p.x, p.y, yaw, sq, e.spacing, e.scale, e.sway_x,
          e.sway_phase, e.pitch, e.roll, outline_color,
        )
      } else {
        draw_stack_outlined(
          surface, scratch, stack, p.x, p.y, yaw, sq, e.spacing, e.scale, e.sway_x,
          e.sway_phase, outline_color,
        )
      }
    } else if tilt_on {
      draw_stack_tilt(
        surface, stack, p.x, p.y, yaw, sq, e.spacing, e.scale, e.sway_x,
        e.sway_phase, e.pitch, e.roll,
      )
    } else {
      draw_stack(
        surface, stack, p.x, p.y, yaw, sq, e.spacing, e.scale, e.sway_x,
        e.sway_phase,
      )
    }
  }
}

///|
/// Draw a stage: large ground slabs / plinths (negative sort_bias below -1000)
/// first, then soft projected ellipse shadows, then the remaining entities in
/// camera-depth order. Entity orientation folds in camera yaw
/// (`e.yaw + cam.yaw`), matching the sprite-stack turntable projection.
pub fn render_stage(
  surface : Surface,
  scratch : Surface,
  stage : Stage,
  camera : OrbitCamera,
  time : Double,
  outline_color : Int32,
) -> Unit {
  let n = stage.entities.length()
  if n > STAGE_CAP {
    return
  }
  // Depth keys and insertion sort (stable, tiny entity counts).
  for i in 0..<n {
    let e = stage.entities[i]
    let p = camera.project(e.x, e.y, e.z)
    stage.order[i] = i
    stage.keys[i] = p.depth + e.sort_bias
    stage.drawn[i] = false
  }
  for i in 1..<n {
    let idx = stage.order[i]
    let key = stage.keys[idx]
    let mut j = i
    while j > 0 && stage.keys[stage.order[j - 1]] > key {
      stage.order[j] = stage.order[j - 1]
      j -= 1
    }
    stage.order[j] = idx
  }
  // Ground slabs (plinths, floors) draw before all shadows.
  for k in 0..<n {
    let idx = stage.order[k]
    let e = stage.entities[idx]
    if e.sort_bias < -1000.0 {
      stage_draw_entity(surface, scratch, stage, idx, camera, time, outline_color)
      stage.drawn[idx] = true
    }
  }
  // Shadows lie on the ground/slab surface and under every object.
  for i in 0..<n {
    let e = stage.entities[i]
    if !stage.drawn[i] &&
      e.visible &&
      e.shadow_radius > 0.0 &&
      e.shadow_alpha > 0 {
      let ox = -stage.light.x * e.shadow_radius * 0.5
      let oy = -stage.light.y * e.shadow_radius * 0.5
      let p = camera.project(e.x + ox, e.y + oy, e.z)
      let rx = round_int(e.shadow_radius * camera.zoom)
      if rx > 0 {
        let mut ry = round_int(rx.to_double() * camera.elevation * 0.55)
        if ry < 1 {
          ry = 1
        }
        let sa = if e.shadow_alpha > 255 {
          255
        } else if e.shadow_alpha < 0 {
          0
        } else {
          e.shadow_alpha
        }
        let cx = round_int(p.x)
        let cy = round_int(p.y)
        draw_ellipse(surface, cx, cy, rx + 2, ry + 1, rgba(8, 10, 20, sa / 3), true)
        draw_ellipse(surface, cx, cy, rx, ry, rgba(8, 10, 20, sa * 2 / 3), true)
      }
    }
  }
  // Remaining entities in camera-depth order.
  for k in 0..<n {
    let idx = stage.order[k]
    if stage.drawn[idx] {
      continue
    }
    stage_draw_entity(surface, scratch, stage, idx, camera, time, outline_color)
  }
}
