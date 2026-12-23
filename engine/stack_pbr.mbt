///|
/// Metallic-roughness slice-stack rendering with optional dielectric coat.
/// Normals, emissive and alpha follow the same pipeline as the legacy shader.
pub fn draw_stack_pbr(
  surface : Surface,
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
  light : StackLight,
  material : StackPbrMaterial,
) -> Unit {
  draw_stack_pass(
    surface,
    stack,
    cx,
    cy,
    yaw,
    squash,
    spacing,
    scale,
    sway_x,
    sway_phase,
    pitch,
    roll,
    0.0,
    1.0,
    false,
    StackShading::pbr(light, material),
  )
}

///|
pub fn draw_stack_pbr_outlined(
  surface : Surface,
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
  light : StackLight,
  material : StackPbrMaterial,
  outline_color : Int32,
) -> Unit {
  if surface_alias(surface, scratch) ||
    surface.width != scratch.width ||
    surface.height != scratch.height {
    draw_stack_pbr(
      surface, stack, cx, cy, yaw, squash, spacing, scale, sway_x, sway_phase, pitch,
      roll, light, material,
    )
    return
  }
  let bounds = stack_bounds(
    stack, cx, cy, yaw, squash, spacing, scale, sway_x, sway_phase, pitch, roll,
  )
  outline_composite(surface, scratch, bounds, outline_color, fn(s) {
    draw_stack_pbr(
      s, stack, cx, cy, yaw, squash, spacing, scale, sway_x, sway_phase, pitch, roll,
      light, material,
    )
  })
}
