///|
/// Fixed area-light disk taps. Keeping them constant makes soft shadows
/// reproducible across native and WASM builds.
let g_area_offsets_4 : FixedArray[Double] = FixedArray::from_array([
  -0.65, -0.65, 0.65, -0.65, -0.65, 0.65, 0.65, 0.65,
])

///|
let g_area_offsets_8 : FixedArray[Double] = FixedArray::from_array([
  -0.75, -0.75, 0.75, -0.75, -0.75, 0.75, 0.75, 0.75, 0.0, -1.0, 1.0, 0.0, 0.0, 1.0,
  -1.0, 0.0,
])

///|
fn trans_area_direction(
  basis : SliceLightBasis,
  index : Int32,
  samples : Int32,
  radius : Double,
) -> (Double, Double, Double) {
  let offsets = if samples >= 8 { g_area_offsets_8 } else { g_area_offsets_4 }
  let ox = offsets[index * 2]
  let oy = offsets[index * 2 + 1]
  trans_normalize(
    basis.dx + radius * (basis.rx * ox + basis.ux * oy),
    basis.dy + radius * (basis.ry * ox + basis.uy * oy),
    basis.dz + radius * (basis.rz * ox + basis.uz * oy),
  )
}

///|
fn trans_shade_rgb(
  base : Int32,
  nx : Double,
  ny : Double,
  nz : Double,
  z : Int32,
  x : Int32,
  y : Int32,
  atlas : SliceTransmittanceAtlas,
  soft_shadow : SliceSoftShadow?,
  light : StackLight,
  material : StackPbrMaterial,
  settings : StackTransmittanceSettings,
  area_directions : FixedArray[Double],
) -> (Int32, Int32, Int32) {
  let ambient = trans_clamp01(light.ambient)
  let base_r = red_of(base).to_double()
  let base_g = green_of(base).to_double()
  let base_b = blue_of(base).to_double()
  let ambient_r = base_r * ambient
  let ambient_g = base_g * ambient
  let ambient_b = base_b * ambient
  let samples = settings.area_samples
  let mut soft_factor = 1.0
  match soft_shadow {
    Some(shadow) => {
      let half_w = (atlas.art_width - 1).to_double() * 0.5
      let half_h = (atlas.art_height - 1).to_double() * 0.5
      let half_z = (atlas.count - 1).to_double() * 0.5
      let (u, v) = atlas_project(
        atlas.basis,
        x.to_double() - half_w,
        y.to_double() - half_h,
        z.to_double() - half_z,
      )
      let alpha = sample_slice_soft_shadow(shadow, u, v)
      soft_factor = 1.0 - alpha.to_double() / 255.0 * settings.soft_shadow
    }
    None => ()
  }
  let mut visibility_sum = 0.0
  for i in 0..<samples {
    let lx = area_directions[i * 3]
    let ly = area_directions[i * 3 + 1]
    let lz = area_directions[i * 3 + 2]
    visibility_sum += slice_transmittance_visibility(
        atlas,
        z,
        x,
        y,
        lx,
        ly,
        lz,
        settings.absorption,
      ) *
      soft_factor
  }
  let (r, g, b) = pbr_shade_rgb(
    base,
    nx,
    ny,
    nz,
    atlas.basis.dx,
    atlas.basis.dy,
    atlas.basis.dz,
    0.0,
    0.0,
    1.0,
    material,
    ambient,
  )
  let visibility = visibility_sum / samples.to_double()
  (
    round_int(
      trans_clamp01(
        (ambient_r + (r.to_double() - ambient_r) * visibility) / 255.0,
      ) *
      255.0,
    ),
    round_int(
      trans_clamp01(
        (ambient_g + (g.to_double() - ambient_g) * visibility) / 255.0,
      ) *
      255.0,
    ),
    round_int(
      trans_clamp01(
        (ambient_b + (b.to_double() - ambient_b) * visibility) / 255.0,
      ) *
      255.0,
    ),
  )
}

///|
fn trans_composite_premultiplied(
  dst : Int32,
  acc_r : Double,
  acc_g : Double,
  acc_b : Double,
  transmittance : Double,
) -> Int32 {
  let t = trans_clamp01(transmittance)
  let dst_a = alpha_of(dst).to_double() / 255.0
  let out_a = 1.0 - t * (1.0 - dst_a)
  if out_a <= 0.000001 {
    return TRANSPARENT
  }
  let r = (acc_r + red_of(dst).to_double() / 255.0 * dst_a * t) / out_a
  let g = (acc_g + green_of(dst).to_double() / 255.0 * dst_a * t) / out_a
  let b = (acc_b + blue_of(dst).to_double() / 255.0 * dst_a * t) / out_a
  rgba(
    round_int(trans_clamp01(r) * 255.0),
    round_int(trans_clamp01(g) * 255.0),
    round_int(trans_clamp01(b) * 255.0),
    round_int(out_a * 255.0),
  )
}

///|
priv struct TransPrelude {
  centers_x : FixedArray[Double]
  centers_y : FixedArray[Double]
  active : FixedArray[Bool]
  min_x : Int32
  min_y : Int32
  max_x : Int32
  max_y : Int32
  cos : Double
  sin : Double
  inv_sq : Double
  inv_sc : Double
  half_w : Double
  half_h : Double
}

///|
fn trans_prelude(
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
) -> TransPrelude? {
  let w = stack.width
  let h = stack.height
  let n = stack.count
  if w <= 0 || h <= 0 || n <= 0 || surface.clip_w <= 0 || surface.clip_h <= 0 {
    return None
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
  let inv_sq = 1.0 / sq
  let inv_sc = 1.0 / scf
  let zc = (n - 1).to_double() * 0.5
  let sin_p = if pitch != 0.0 { @math.sin(pitch) } else { 0.0 }
  let sin_r = if roll != 0.0 { @math.sin(roll) } else { 0.0 }
  let tilt_on = sin_p != 0.0 || sin_r != 0.0
  let centers_x = FixedArray::make(n, 0.0)
  let centers_y = FixedArray::make(n, 0.0)
  let active = FixedArray::make(n, false)
  let clip_x0 = surface.clip_x
  let clip_y0 = surface.clip_y
  let clip_x1 = surface.clip_x + surface.clip_w
  let clip_y1 = surface.clip_y + surface.clip_h
  let mut min_x = clip_x1
  let mut min_y = clip_y1
  let mut max_x = clip_x0 - 1
  let mut max_y = clip_y0 - 1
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
    centers_x[z] = ccx
    centers_y[z] = ccy
    let mut x0 = @math.floor(ccx - ex).to_int()
    let mut x1 = @math.ceil(ccx + ex).to_int()
    let mut y0 = @math.floor(ccy - ey).to_int()
    let mut y1 = @math.ceil(ccy + ey).to_int()
    if x0 < clip_x0 {
      x0 = clip_x0
    }
    if y0 < clip_y0 {
      y0 = clip_y0
    }
    if x1 >= clip_x1 {
      x1 = clip_x1 - 1
    }
    if y1 >= clip_y1 {
      y1 = clip_y1 - 1
    }
    if x0 > x1 || y0 > y1 {
      continue
    }
    active[z] = true
    if x0 < min_x {
      min_x = x0
    }
    if y0 < min_y {
      min_y = y0
    }
    if x1 > max_x {
      max_x = x1
    }
    if y1 > max_y {
      max_y = y1
    }
  }
  if max_x < min_x || max_y < min_y {
    return None
  }
  Some({
    centers_x,
    centers_y,
    active,
    min_x,
    min_y,
    max_x,
    max_y,
    cos,
    sin,
    inv_sq,
    inv_sc,
    half_w,
    half_h,
  })
}

///|
/// Render a slice stack front-to-back with premultiplied alpha, light-side
/// transmittance and a deterministic four/eight-tap area light.
pub fn draw_stack_transmittance(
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
  settings : StackTransmittanceSettings,
) -> Unit {
  let prelude = trans_prelude(
    surface, stack, cx, cy, yaw, squash, spacing, scale, sway_x, sway_phase, pitch,
    roll,
  )
  match prelude {
    None => return
    Some(bounds) => {
      let atlas = build_slice_transmittance_atlas(
        stack,
        light,
        settings.atlas_size,
      )
      draw_stack_transmittance_atlas(
        surface, stack, atlas, bounds, light, material, settings,
      )
    }
  }
}

///|
pub fn draw_stack_transmittance_outlined(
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
  settings : StackTransmittanceSettings,
  outline_color : Int32,
) -> Unit {
  if surface_alias(surface, scratch) ||
    surface.width != scratch.width ||
    surface.height != scratch.height {
    draw_stack_transmittance(
      surface, stack, cx, cy, yaw, squash, spacing, scale, sway_x, sway_phase, pitch,
      roll, light, material, settings,
    )
    return
  }
  let bounds = stack_bounds(
    stack, cx, cy, yaw, squash, spacing, scale, sway_x, sway_phase, pitch, roll,
  )
  outline_composite(surface, scratch, bounds, outline_color, fn(s) {
    draw_stack_transmittance(
      s, stack, cx, cy, yaw, squash, spacing, scale, sway_x, sway_phase, pitch, roll,
      light, material, settings,
    )
  })
}
