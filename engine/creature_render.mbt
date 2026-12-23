///|
/// One rendered creature frame: the per-pixel fields plus the ramps they
/// index into. Fields come from a pool, so a frame is only valid until the
/// next render of the same size.
pub struct CreatureFrame {
  field : CreatureField
  ramps : FixedArray[FixedArray[Int32]]
}

///|
pub const CREATURE_MAX_SCALE : Int32 = 6

///|
/// Render one frame: pose, project, rasterize, shade, pixelate.
pub fn render_creature(
  creature : Creature,
  clip : Int32,
  phase : Double,
  yaw : Double,
  scale : Int32,
  style : CreatureStyle,
) -> CreatureFrame? {
  let k = if scale < 1 {
    1
  } else if scale > CREATURE_MAX_SCALE {
    CREATURE_MAX_SCALE
  } else {
    scale
  }
  if creature.width <= 0 ||
    creature.height <= 0 ||
    creature.bones.length() == 0 ||
    clip < 0 ||
    clip >= creature.clips.length() {
    return None
  }
  let field = match creature_acquire_field(creature.width * k, creature.height * k) {
    None => return None
    Some(value) => value
  }
  let pose = creature.pose(clip, phase)
  let bones = creature_project(creature, pose, yaw, k)
  creature_rasterize(field, bones)
  creature_shade(field, creature, bones, style, k.to_double())
  creature_pixelate(field, bones, creature.ramps, style)
  Some({ field, ramps: creature.ramps, })
}

///|
/// One action drawing plus the fixed-tick sample that produced it.
pub struct CreatureActionFrame {
  field : CreatureField
  ramps : FixedArray[FixedArray[Int32]]
  target_field : CreatureField
  target_ramps : FixedArray[FixedArray[Int32]]
  status : Int32
  status_intensity : Double
  sample : CreatureActionSample
  action : CreatureAction
}

///|
/// Render a one-shot action at a wall-clock time. The action sampler owns the
/// freeze clock; the body and VFX therefore replay identically after any seek.
pub fn render_creature_action(
  creature : Creature,
  action : CreatureAction,
  time_ms : Double,
  yaw : Double,
  scale : Int32,
  style : CreatureStyle,
) -> CreatureActionFrame? {
  render_creature_action_with_status(
    creature, action, time_ms, yaw, scale, style, CREATURE_STATUS_NONE, 0.0,
  )
}

///|
/// Action render with an optional body-attached status overlay.
pub fn render_creature_action_with_status(
  creature : Creature,
  action : CreatureAction,
  time_ms : Double,
  yaw : Double,
  scale : Int32,
  style : CreatureStyle,
  status : Int32,
  status_intensity : Double,
) -> CreatureActionFrame? {
  let k = if scale < 1 {
    1
  } else if scale > CREATURE_MAX_SCALE {
    CREATURE_MAX_SCALE
  } else {
    scale
  }
  if creature.width <= 0 || creature.height <= 0 || creature.bones.length() == 0 {
    return None
  }
  let field = match creature_acquire_field(creature.width * k, creature.height * k) {
    None => return None
    Some(value) => value
  }
  let milliseconds = if time_ms.is_finite() && time_ms > 0.0 { time_ms } else { 0.0 }
  let tick = (milliseconds * 12.0 / 1000.0).floor().to_int()
  let sample = creature_action_sample(creature, action, tick)
  let bones = creature_project(creature, sample.pose, yaw, k)
  creature_rasterize(field, bones)
  creature_shade(field, creature, bones, style, k.to_double())
  creature_apply_hit_flash(field, sample.flash)
  creature_pixelate(field, bones, creature.ramps, style)
  creature_vfx_render(creature, action, sample, bones, field, creature.ramps)
  creature_status_render(field, creature, status, status_intensity, sample.raw_tick)
  let target = creature_target()
  let target_field = match creature_acquire_target_field(target.width * k, target.height * k) {
    None => return None
    Some(value) => value
  }
  let target_angles = FixedArray::make(target.bones.length(), 0.0)
  let target_gains = FixedArray::make(target.bones.length(), 0.0)
  let target_pose = target.pose_with_offsets(
    0,
    0.0,
    target_angles,
    target_gains,
    sample.target.push,
    0.0,
    0.0,
  )
  let target_bones = creature_project(target, target_pose, yaw, k)
  creature_rasterize(target_field, target_bones)
  creature_shade(target_field, target, target_bones, style, k.to_double())
  creature_apply_hit_flash(target_field, sample.target.flash)
  creature_pixelate(target_field, target_bones, target.ramps, style)
  creature_target_vfx_render(target_bones, target_field, sample.target, target.ramps)
  Some({
    field,
    ramps: creature.ramps,
    target_field,
    target_ramps: target.ramps,
    status,
    status_intensity,
    sample,
    action,
  })
}

///|
/// Draw a rendered frame with alpha blending at an integer top-left position.
pub fn draw_creature(
  surface : Surface,
  frame : CreatureFrame,
  x : Int32,
  y : Int32,
) -> Unit {
  let field = frame.field
  let width = field.width
  let height = field.height
  let mut py = 0
  while py < height {
    let ty = y + py
    if ty < surface.clip_y || ty >= surface.clip_y + surface.clip_h {
      py += 1
      continue
    }
    let row = py * width
    let mut px = 0
    while px < width {
      let tx = x + px
      let color = field.rgba[row + px]
      if alpha_of(color) != 0 &&
        tx >= surface.clip_x &&
        tx < surface.clip_x + surface.clip_w {
        surface.set_pixel(tx, ty, color)
      }
      px += 1
    }
    py += 1
  }
}
