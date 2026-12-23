///|
/// A tiny scene graph: entities in a shared world, a directional StackLight,
/// a camera-relative painter sort and projected shadow footprints. Rendering
/// allocates nothing per frame (order/keys/drawn scratch arrays live in Stage).
pub struct Stage {
  entities : Array[StageEntity]
  light : StackLight
  order : FixedArray[Int32]
  keys : FixedArray[Double]
  z_keys : FixedArray[Double]
  drawn : FixedArray[Bool]
}

///|
/// Directional light stored on a Stage is normalized once so shading,
/// transmittance and shadow offsets stay invariant to the vector's length.
/// A zero vector falls back to straight-on lighting (0, 0, 1).
fn stage_normalize_light(light : StackLight) -> StackLight {
  let length = (light.x * light.x + light.y * light.y + light.z * light.z).sqrt()
  if length > 0.000001 {
    {
      x: light.x / length,
      y: light.y / length,
      z: light.z / length,
      ambient: light.ambient,
    }
  } else {
    { x: 0.0, y: 0.0, z: 1.0, ambient: light.ambient, }
  }
}

///|
pub fn Stage::new(light : StackLight) -> Stage {
  {
    entities: [],
    light: stage_normalize_light(light),
    order: FixedArray::make(STAGE_CAP, 0),
    keys: FixedArray::make(STAGE_CAP, 0.0),
    z_keys: FixedArray::make(STAGE_CAP, 0.0),
    drawn: FixedArray::make(STAGE_CAP, false),
  }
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
pub fn Stage::set_material(
  self : Stage,
  idx : Int32,
  mat : StackMaterial,
) -> Unit {
  self.entities[idx].set_material(mat)
}

///|
pub fn Stage::set_pbr(
  self : Stage,
  idx : Int32,
  material : StackPbrMaterial?,
) -> Unit {
  self.entities[idx].set_pbr(material)
}

///|
pub fn Stage::set_transmittance(
  self : Stage,
  idx : Int32,
  settings : StackTransmittanceSettings?,
) -> Unit {
  self.entities[idx].set_transmittance(settings)
}

///|
pub fn Stage::set_visible(self : Stage, idx : Int32, visible : Bool) -> Unit {
  self.entities[idx].visible = visible
}

///|
pub fn Stage::set_outline_color(
  self : Stage,
  idx : Int32,
  color : Int32,
) -> Unit {
  self.entities[idx].set_outline_color(color)
}

///|
pub fn Stage::clear_outline_color(self : Stage, idx : Int32) -> Unit {
  self.entities[idx].clear_outline_color()
}

///|
/// Draw a stage: large ground slabs / plinths (negative sort_bias below -1000)
/// first, then soft projected ellipse shadows, then the remaining entities in
/// camera-depth order. Painter depth is the camera-facing world y (plus
/// sort_bias); equal primary keys tie-break by world z, so higher entities
/// paint later. Entity orientation folds in camera yaw (`e.yaw + cam.yaw`),
/// matching the sprite-stack turntable projection.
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
  let cam_cos = @math.cos(camera.yaw)
  let cam_sin = @math.sin(camera.yaw)
  // Depth keys and insertion sort (stable, tiny entity counts).
  for i in 0..<n {
    let e = stage.entities[i]
    let p = orbit_project(camera, cam_cos, cam_sin, e.x, e.y, e.z)
    stage.order[i] = i
    stage.keys[i] = p.depth + e.sort_bias
    stage.z_keys[i] = e.z
    stage.drawn[i] = false
  }
  for i in 1..<n {
    let idx = stage.order[i]
    let key = stage.keys[idx]
    let zkey = stage.z_keys[idx]
    let mut j = i
    while j > 0 {
      let prev = stage.order[j - 1]
      let prev_key = stage.keys[prev]
      if prev_key < key || (prev_key == key && stage.z_keys[prev] <= zkey) {
        break
      }
      stage.order[j] = prev
      j -= 1
    }
    stage.order[j] = idx
  }
  // Ground slabs (plinths, floors) draw before all shadows.
  for k in 0..<n {
    let idx = stage.order[k]
    let e = stage.entities[idx]
    if e.sort_bias < -1000.0 {
      stage_draw_entity(
        surface, scratch, stage, idx, camera, cam_cos, cam_sin, time, outline_color,
      )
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
      let inv_z = if stage.light.z > 0.05 { 1.0 / stage.light.z } else { 1.0 }
      let ox = -stage.light.x * inv_z * e.shadow_radius * 0.5
      let oy = -stage.light.y * inv_z * e.shadow_radius * 0.5
      let p = orbit_project(camera, cam_cos, cam_sin, e.x + ox, e.y + oy, e.z)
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
        draw_ellipse(
          surface,
          cx,
          cy,
          rx + 2,
          ry + 1,
          rgba(8, 10, 20, sa / 3),
          true,
        )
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
    stage_draw_entity(
      surface, scratch, stage, idx, camera, cam_cos, cam_sin, time, outline_color,
    )
  }
}
