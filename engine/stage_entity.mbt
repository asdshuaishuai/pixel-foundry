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
  mut outline_color : Int32?
  mut lit : Bool
  mut material : StackMaterial
  mut pbr : StackPbrMaterial?
  mut transmittance : StackTransmittanceSettings?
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
    outline_color: None,
    lit: true,
    material: StackMaterial::none(),
    pbr: None,
    transmittance: None,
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
  { ..e, rig: Some(rig), }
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
pub fn StageEntity::set_material(
  self : StageEntity,
  mat : StackMaterial,
) -> Unit {
  self.material = mat
}

///|
pub fn StageEntity::set_pbr(
  self : StageEntity,
  material : StackPbrMaterial?,
) -> Unit {
  self.pbr = material
}

///|
pub fn StageEntity::set_transmittance(
  self : StageEntity,
  settings : StackTransmittanceSettings?,
) -> Unit {
  self.transmittance = settings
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
/// Per-entity outline colour override. When unset, `render_stage`'s global
/// outline colour is used (native showcases keep passing their ink colour).
pub fn StageEntity::set_outline_color(
  self : StageEntity,
  color : Int32,
) -> Unit {
  self.outline_color = Some(color)
}

///|
pub fn StageEntity::clear_outline_color(self : StageEntity) -> Unit {
  self.outline_color = None
}

///|
/// Painter-order bias: large floor slabs / plinths use a very negative bias so
/// objects standing on them always draw afterwards regardless of their base y.
pub fn StageEntity::set_sort_bias(self : StageEntity, bias : Double) -> Unit {
  self.sort_bias = bias
}

///|
pub fn StageEntity::current_stack(
  self : StageEntity,
  time : Double,
) -> SliceStack {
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
