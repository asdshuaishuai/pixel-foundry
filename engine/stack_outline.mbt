///|
/// Conservative screen-space pixel bounds of `draw_stack_pass` (and of the
/// transmittance atlas renderer, which shares the same slice centres and
/// footprints). Used by outlined composites to limit their scratch region.
fn stack_bounds(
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
) -> PixelBounds {
  let bounds = pixel_bounds_empty()
  let w = stack.width
  let h = stack.height
  let n = stack.count
  if w <= 0 || h <= 0 || n <= 0 {
    return bounds
  }
  let sq = if squash < 0.05 { 0.05 } else { squash }
  let sc = if scale < 1 { 1 } else { scale }
  let scf = sc.to_double()
  let cos = @math.cos(yaw)
  let sin = @math.sin(yaw)
  let acos = if cos < 0.0 { -cos } else { cos }
  let asin = if sin < 0.0 { -sin } else { sin }
  let half_w = (w - 1).to_double() * 0.5
  let half_h = (h - 1).to_double() * 0.5
  let ex = (acos * half_w + asin * half_h) * scf
  let ey = (asin * half_w + acos * half_h) * scf * sq
  let zc = (n - 1).to_double() * 0.5
  let sin_p = if pitch != 0.0 { @math.sin(pitch) } else { 0.0 }
  let sin_r = if roll != 0.0 { @math.sin(roll) } else { 0.0 }
  let tilt_on = sin_p != 0.0 || sin_r != 0.0
  for z in 0..<n {
    let lift = round_int(z.to_double() * spacing * scf)
    let zt = if n > 1 { z.to_double() / (n - 1).to_double() } else { 0.0 }
    let sway = if sway_x != 0.0 {
      sway_x * @math.sin(sway_phase - z.to_double() * 0.55) * zt * zt * scf
    } else {
      0.0
    }
    let mut tilt_x = 0.0
    let mut tilt_y = 0.0
    if tilt_on {
      let dz = z.to_double() - zc
      let lox = dz * sin_r
      let loy = dz * sin_p
      tilt_x = (lox * cos - loy * sin) * scf
      tilt_y = (lox * sin + loy * cos) * scf * sq
    }
    let ccx = cx + sway + tilt_x
    let ccy = cy - lift.to_double() + tilt_y
    bounds.add(
      @math.floor(ccx - ex).to_int(),
      @math.floor(ccy - ey).to_int(),
      @math.ceil(ccx + ex).to_int(),
      @math.ceil(ccy + ey).to_int(),
    )
  }
  bounds
}

///|
pub fn draw_stack_lit_outlined(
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
  light : StackLight,
  outline_color : Int32,
) -> Unit {
  if surface_alias(surface, scratch) ||
    surface.width != scratch.width ||
    surface.height != scratch.height {
    draw_stack_lit(
      surface, stack, cx, cy, yaw, squash, spacing, scale, sway_x, sway_phase, light,
    )
    return
  }
  let bounds = stack_bounds(
    stack, cx, cy, yaw, squash, spacing, scale, sway_x, sway_phase, 0.0, 0.0,
  )
  outline_composite(surface, scratch, bounds, outline_color, fn(s) {
    draw_stack_lit(
      s, stack, cx, cy, yaw, squash, spacing, scale, sway_x, sway_phase, light,
    )
  })
}

///|
/// Full material shading wrapper: combines per-slice pitch/roll tilt, normal-map
/// lighting, emissive, specular, rim and toon banding. Preview of the look:
/// `draw_stack_shaded_outlined` adds the usual one-pixel whole-stack outline.
pub fn draw_stack_shaded(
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
  mat : StackMaterial,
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
    StackShading::from_material(light, mat),
  )
}

///|
pub fn draw_stack_shaded_outlined(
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
  mat : StackMaterial,
  outline_color : Int32,
) -> Unit {
  if surface_alias(surface, scratch) ||
    surface.width != scratch.width ||
    surface.height != scratch.height {
    draw_stack_shaded(
      surface, stack, cx, cy, yaw, squash, spacing, scale, sway_x, sway_phase, pitch,
      roll, light, mat,
    )
    return
  }
  let bounds = stack_bounds(
    stack, cx, cy, yaw, squash, spacing, scale, sway_x, sway_phase, pitch, roll,
  )
  outline_composite(surface, scratch, bounds, outline_color, fn(s) {
    draw_stack_shaded(
      s, stack, cx, cy, yaw, squash, spacing, scale, sway_x, sway_phase, pitch, roll,
      light, mat,
    )
  })
}

///|
/// Draw a stack with a crisp 1px outer outline (traced once around the whole
/// rendered stack, never per slice). `scratch` must match `surface`'s size; it
/// is cleared and reused each call. Falls back to a plain draw if sizes differ.
pub fn draw_stack_outlined(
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
  outline_color : Int32,
) -> Unit {
  if surface_alias(surface, scratch) ||
    surface.width != scratch.width ||
    surface.height != scratch.height {
    draw_stack(
      surface, stack, cx, cy, yaw, squash, spacing, scale, sway_x, sway_phase,
    )
    return
  }
  let bounds = stack_bounds(
    stack, cx, cy, yaw, squash, spacing, scale, sway_x, sway_phase, 0.0, 0.0,
  )
  outline_composite(surface, scratch, bounds, outline_color, fn(s) {
    draw_stack(
      s, stack, cx, cy, yaw, squash, spacing, scale, sway_x, sway_phase,
    )
  })
}

///|
/// Outlined variant of `draw_stack_tilt` (same 1px whole-stack outline rule).
pub fn draw_stack_tilt_outlined(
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
  outline_color : Int32,
) -> Unit {
  if surface_alias(surface, scratch) ||
    surface.width != scratch.width ||
    surface.height != scratch.height {
    draw_stack_tilt(
      surface, stack, cx, cy, yaw, squash, spacing, scale, sway_x, sway_phase, pitch,
      roll,
    )
    return
  }
  let bounds = stack_bounds(
    stack, cx, cy, yaw, squash, spacing, scale, sway_x, sway_phase, pitch, roll,
  )
  outline_composite(surface, scratch, bounds, outline_color, fn(s) {
    draw_stack_tilt(
      s, stack, cx, cy, yaw, squash, spacing, scale, sway_x, sway_phase, pitch, roll,
    )
  })
}
