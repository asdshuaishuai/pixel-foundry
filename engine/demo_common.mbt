///|
fn clamp01(t : Double) -> Double {
  if t < 0.0 {
    0.0
  } else if t > 1.0 {
    1.0
  } else {
    t
  }
}

///|
fn copy_surface(src : Surface, dst : Surface) -> Unit {
  for i in 0..<dst.pixels.length() {
    dst.pixels[i] = src.pixels[i]
  }
}

///|
fn stack_tilt_outlined(
  target : Surface,
  scratch : Surface,
  stack : SliceStack,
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
  draw_stack_tilt_outlined(
    target, scratch, stack, cx, cy, yaw, squash, spacing, scale, sway_x, sway_phase,
    pitch, roll, c_ink,
  )
}

///|
let g_scene_light : StackLight = { x: 0.65, y: 0.22, z: 0.73, ambient: 0.6, }

///|
/// Lit + outlined stack composite: normals rotate with the model, the light
/// direction is fixed in world space (sunset sun at upper right).
fn stack_lit_outlined(
  target : Surface,
  scratch : Surface,
  stack : SliceStack,
  cx : Double,
  cy : Double,
  yaw : Double,
  squash : Double,
  spacing : Double,
  scale : Int32,
  sway_x : Double,
  sway_phase : Double,
  light : StackLight,
) -> Unit {
  draw_stack_lit_outlined(
    target, scratch, stack, cx, cy, yaw, squash, spacing, scale, sway_x, sway_phase,
    light, c_ink,
  )
}

///|
