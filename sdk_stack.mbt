///|
/// Handle-based WASM SDK — SliceStack and StackClip pools.
let sdk_stacks : FixedArray[SliceStack?] = FixedArray::make(SDK_CAP, None)

///|
let sdk_clips : FixedArray[StackClip?] = FixedArray::make(SDK_CAP, None)

///|
/// Scratch buffer (up to 64 Int32 stack handles) for `pf_clip_new`.
let sdk_clip_stacks : FixedArray[Int32] = FixedArray::make(64, 0)

///|
fn sdk_stack_register(s : SliceStack) -> Int32 {
  let mut i = 0
  while i < SDK_CAP {
    match sdk_stacks[i] {
      None => {
        sdk_stacks[i] = Some(s)
        return i + 1
      }
      Some(_) => i += 1
    }
  }
  0
}

///|
fn sdk_stack_lookup(handle : Int32) -> SliceStack? {
  if handle <= 0 || handle > SDK_CAP {
    None
  } else {
    sdk_stacks[handle - 1]
  }
}

///|
fn sdk_clip_register(c : StackClip) -> Int32 {
  let mut i = 0
  while i < SDK_CAP {
    match sdk_clips[i] {
      None => {
        sdk_clips[i] = Some(c)
        return i + 1
      }
      Some(_) => i += 1
    }
  }
  0
}

///|
fn sdk_clip_lookup(handle : Int32) -> StackClip? {
  if handle <= 0 || handle > SDK_CAP {
    None
  } else {
    sdk_clips[handle - 1]
  }
}

///|
#export_name("pf_stack_new")
pub fn sdk_stack_new(width : Int32, height : Int32, count : Int32) -> Int32 {
  if width <= 0 || height <= 0 || count <= 0 {
    return 0
  }
  sdk_stack_register(SliceStack::new(width, height, count))
}

///|
#export_name("pf_stack_destroy")
pub fn sdk_stack_destroy(handle : Int32) -> Unit {
  if handle > 0 && handle <= SDK_CAP {
    sdk_stacks[handle - 1] = None
  }
}

///|
#export_name("pf_stack_width")
pub fn sdk_stack_width(handle : Int32) -> Int32 {
  match sdk_stack_lookup(handle) {
    Some(s) => s.width
    None => 0
  }
}

///|
#export_name("pf_stack_height")
pub fn sdk_stack_height(handle : Int32) -> Int32 {
  match sdk_stack_lookup(handle) {
    Some(s) => s.height
    None => 0
  }
}

///|
#export_name("pf_stack_count")
pub fn sdk_stack_count(handle : Int32) -> Int32 {
  match sdk_stack_lookup(handle) {
    Some(s) => s.count
    None => 0
  }
}

///|
/// Pointer to the flat slice buffer ((z * height + y) * width + x words, 0xAABBGGRR).
#export_name("pf_stack_pixels")
pub fn sdk_stack_pixels(handle : Int32) -> FixedArray[Int32] {
  match sdk_stack_lookup(handle) {
    Some(s) => s.data
    None => FixedArray::make(0, 0)
  }
}

///|
#export_name("pf_stack_set")
pub fn sdk_stack_set(
  handle : Int32,
  z : Int32,
  x : Int32,
  y : Int32,
  color : Int32,
) -> Unit {
  match sdk_stack_lookup(handle) {
    Some(s) => s.set(z, x, y, color)
    None => ()
  }
}

///|
#export_name("pf_stack_get")
pub fn sdk_stack_get(handle : Int32, z : Int32, x : Int32, y : Int32) -> Int32 {
  match sdk_stack_lookup(handle) {
    Some(s) => s.get(z, x, y)
    None => 0
  }
}

///|
#export_name("pf_stack_slice_ellipse")
pub fn sdk_stack_slice_ellipse(
  handle : Int32,
  z : Int32,
  cx : Int32,
  cy : Int32,
  rx : Int32,
  ry : Int32,
  color : Int32,
) -> Unit {
  match sdk_stack_lookup(handle) {
    Some(s) => s.slice_ellipse(z, cx, cy, rx, ry, color)
    None => ()
  }
}

///|
#export_name("pf_stack_build_normals")
pub fn sdk_stack_build_normals(handle : Int32) -> Unit {
  match sdk_stack_lookup(handle) {
    Some(s) => s.build_normals()
    None => ()
  }
}

///|
#export_name("pf_stack_set_emissive")
pub fn sdk_stack_set_emissive(
  handle : Int32,
  z : Int32,
  x : Int32,
  y : Int32,
  strength : Int32,
) -> Unit {
  match sdk_stack_lookup(handle) {
    Some(s) => s.set_emissive(z, x, y, strength)
    None => ()
  }
}

///|
#export_name("pf_stack_get_emissive")
pub fn sdk_stack_get_emissive(
  handle : Int32,
  z : Int32,
  x : Int32,
  y : Int32,
) -> Int32 {
  match sdk_stack_lookup(handle) {
    Some(s) => s.get_emissive(z, x, y)
    None => 0
  }
}

///|
#export_name("pf_stack_get_normal")
pub fn sdk_stack_get_normal(
  handle : Int32,
  z : Int32,
  x : Int32,
  y : Int32,
) -> Int32 {
  match sdk_stack_lookup(handle) {
    Some(s) => s.get_normal(z, x, y)
    None => 0
  }
}

///|
#export_name("pf_stack_draw")
pub fn sdk_stack_draw(
  surface_handle : Int32,
  stack_handle : Int32,
  cx : Double,
  cy : Double,
  yaw : Double,
  squash : Double,
  spacing : Double,
  scale : Int32,
  sway_x : Double,
  sway_phase : Double,
) -> Unit {
  match (sdk_surface_lookup(surface_handle), sdk_stack_lookup(stack_handle)) {
    (Some(surf), Some(st)) =>
      draw_stack(
        surf, st, cx, cy, yaw, squash, spacing, scale, sway_x, sway_phase,
      )
    _ => ()
  }
}

///|
#export_name("pf_stack_draw_tilt")
pub fn sdk_stack_draw_tilt(
  surface_handle : Int32,
  stack_handle : Int32,
  cx : Double,
  cy : Double,
  yaw : Double,
  squash : Double,
  spacing : Double,
  scale : Int32,
  sway_x : Double,
  sway_phase : Double,
  pitch : Double,
  roll : Double,
) -> Unit {
  match (sdk_surface_lookup(surface_handle), sdk_stack_lookup(stack_handle)) {
    (Some(surf), Some(st)) =>
      draw_stack_tilt(
        surf, st, cx, cy, yaw, squash, spacing, scale, sway_x, sway_phase, pitch,
        roll,
      )
    _ => ()
  }
}

///|
#export_name("pf_stack_draw_reveal")
pub fn sdk_stack_draw_reveal(
  surface_handle : Int32,
  stack_handle : Int32,
  cx : Double,
  cy : Double,
  yaw : Double,
  squash : Double,
  spacing : Double,
  scale : Int32,
  sway_x : Double,
  sway_phase : Double,
  reveal : Double,
  blend : Double,
) -> Unit {
  match (sdk_surface_lookup(surface_handle), sdk_stack_lookup(stack_handle)) {
    (Some(surf), Some(st)) =>
      draw_stack_reveal(
        surf, st, cx, cy, yaw, squash, spacing, scale, sway_x, sway_phase, reveal,
        blend,
      )
    _ => ()
  }
}

///|
#export_name("pf_stack_draw_lit")
pub fn sdk_stack_draw_lit(
  surface_handle : Int32,
  stack_handle : Int32,
  cx : Double,
  cy : Double,
  yaw : Double,
  squash : Double,
  spacing : Double,
  scale : Int32,
  sway_x : Double,
  sway_phase : Double,
  light_x : Double,
  light_y : Double,
  light_z : Double,
  ambient : Double,
) -> Unit {
  match (sdk_surface_lookup(surface_handle), sdk_stack_lookup(stack_handle)) {
    (Some(surf), Some(st)) => {
      let light : StackLight = { x: light_x, y: light_y, z: light_z, ambient, }
      draw_stack_lit(
        surf, st, cx, cy, yaw, squash, spacing, scale, sway_x, sway_phase, light,
      )
    }
    _ => ()
  }
}

///|
#export_name("pf_stack_draw_outlined")
pub fn sdk_stack_draw_outlined(
  surface_handle : Int32,
  scratch_handle : Int32,
  stack_handle : Int32,
  cx : Double,
  cy : Double,
  yaw : Double,
  squash : Double,
  spacing : Double,
  scale : Int32,
  sway_x : Double,
  sway_phase : Double,
  outline_color : Int32,
) -> Unit {
  match
    (
      sdk_surface_lookup(surface_handle),
      sdk_surface_lookup(scratch_handle),
      sdk_stack_lookup(stack_handle),
    ) {
    (Some(dst), Some(scratch), Some(st)) =>
      draw_stack_outlined(
        dst, scratch, st, cx, cy, yaw, squash, spacing, scale, sway_x, sway_phase,
        outline_color,
      )
    _ => ()
  }
}

///|
#export_name("pf_stack_draw_tilt_outlined")
pub fn sdk_stack_draw_tilt_outlined(
  surface_handle : Int32,
  scratch_handle : Int32,
  stack_handle : Int32,
  cx : Double,
  cy : Double,
  yaw : Double,
  squash : Double,
  spacing : Double,
  scale : Int32,
  sway_x : Double,
  sway_phase : Double,
  pitch : Double,
  roll : Double,
  outline_color : Int32,
) -> Unit {
  match
    (
      sdk_surface_lookup(surface_handle),
      sdk_surface_lookup(scratch_handle),
      sdk_stack_lookup(stack_handle),
    ) {
    (Some(dst), Some(scratch), Some(st)) =>
      draw_stack_tilt_outlined(
        dst, scratch, st, cx, cy, yaw, squash, spacing, scale, sway_x, sway_phase,
        pitch, roll, outline_color,
      )
    _ => ()
  }
}

///|
/// Carve a SliceStack from four Sprite2D handles (top, side, front, back).
#export_name("pf_stack_carve_four_views")
pub fn sdk_stack_carve_four_views(
  top_handle : Int32,
  side_handle : Int32,
  front_handle : Int32,
  back_handle : Int32,
) -> Int32 {
  match
    (
      sdk_sprite_lookup(top_handle),
      sdk_sprite_lookup(side_handle),
      sdk_sprite_lookup(front_handle),
      sdk_sprite_lookup(back_handle),
    ) {
    (Some(top), Some(side), Some(front), Some(back)) => {
      let views : FourViews = { top, side, front, back, }
      sdk_stack_register(carve_four_views(views))
    }
    _ => 0
  }
}

///|
/// Scratch buffer (up to 64 Int32 stack handles) for `pf_clip_new`; frame
/// durations are read from `pf_anim_durations`.
#export_name("pf_clip_scratch")
pub fn sdk_clip_scratch() -> FixedArray[Int32] {
  sdk_clip_stacks
}

///|
/// Create a StackClip from `count` stack handles in `pf_clip_scratch` and
/// durations in `pf_anim_durations`.
#export_name("pf_clip_new")
pub fn sdk_clip_new(count : Int32, loop_mode : Int32) -> Int32 {
  if count <= 0 || count > 64 {
    return 0
  }
  let frames = FixedArray::make(count, SliceStack::new(0, 0, 0))
  let durs = FixedArray::make(count, 0.1)
  for i in 0..<count {
    match sdk_stack_lookup(sdk_clip_stacks[i]) {
      Some(st) => frames[i] = st
      None => return 0
    }
    let d = sdk_durations[i]
    if d <= 0.0 {
      return 0
    }
    durs[i] = d
  }
  sdk_clip_register(StackClip::new(frames, durs, loop_mode))
}

///|
#export_name("pf_clip_destroy")
pub fn sdk_clip_destroy(handle : Int32) -> Unit {
  if handle > 0 && handle <= SDK_CAP {
    sdk_clips[handle - 1] = None
  }
}

///|
#export_name("pf_clip_frame_count")
pub fn sdk_clip_frame_count(handle : Int32) -> Int32 {
  match sdk_clip_lookup(handle) {
    Some(c) => c.frame_count()
    None => 0
  }
}

///|
#export_name("pf_clip_index_at")
pub fn sdk_clip_index_at(handle : Int32, time : Double) -> Int32 {
  match sdk_clip_lookup(handle) {
    Some(c) => c.index_at(time)
    None => 0
  }
}

///|
/// Draw the active StackClip frame at `time` (tilt-capable).
#export_name("pf_clip_draw")
pub fn sdk_clip_draw(
  surface_handle : Int32,
  clip_handle : Int32,
  time : Double,
  cx : Double,
  cy : Double,
  yaw : Double,
  squash : Double,
  spacing : Double,
  scale : Int32,
  sway_x : Double,
  sway_phase : Double,
  pitch : Double,
  roll : Double,
) -> Unit {
  match (sdk_surface_lookup(surface_handle), sdk_clip_lookup(clip_handle)) {
    (Some(surf), Some(clip)) => {
      let _ = clip_handle
      let st = clip.frame_at(time)
      draw_stack_tilt(
        surf, st, cx, cy, yaw, squash, spacing, scale, sway_x, sway_phase, pitch,
        roll,
      )
    }
    _ => ()
  }
}
