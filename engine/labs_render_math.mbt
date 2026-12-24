///|
/// 10 Math Lab: analytic curves, splines, Fourier contour and fractal panels.
pub fn labs_draw_math(
  surface : Surface,
  params : LabParams,
  time : Double,
  _context : LabRenderContext,
) -> Unit {
  let t = params.time(time)
  copy_surface(g_math_bg, surface)
  draw_parabola(surface, 0.012, -1.4, 66.0, 4.0, 156.0, c_orange, 1)
  draw_cardioid(surface, 48.0, 52.0, 13.0, c_red, 1, t * 0.18)
  draw_rose(surface, 118.0, 52.0, 30.0, 5, c_cyan, 1, -t * 0.12)

  let wobble = @math.sin(t * 0.9) * 8.0
  let bezier = FixedArray::from_array([
    168,
    76,
    196,
    (24.0 + wobble).to_int(),
    236,
    (84.0 - wobble).to_int(),
    282,
    38,
  ])
  draw_bezier_aa(surface, bezier, c_yellow, 1, 0.35)
  let spline = FixedArray::from_array([
    168, 82, 194, 30, 226, 78, 258, 28, 292, 72,
  ])
  draw_bspline(surface, spline, c_lime, 1, 18)
  let heart = FixedArray::make(24 * 2, 0)
  for i in 0..<24 {
    let theta = 6.283185307179586 * i.to_double() / 24.0
    let x = 16.0 * @math.sin(theta) * @math.sin(theta) * @math.sin(theta)
    let y = 13.0 * @math.cos(theta) -
      5.0 * @math.cos(2.0 * theta) -
      2.0 * @math.cos(3.0 * theta) -
      @math.cos(4.0 * theta)
    heart[i * 2] = round_int(226.0 + x * 1.1)
    heart[i * 2 + 1] = round_int(56.0 - y * 1.1)
  }
  draw_fourier_contour(surface, heart, 6, c_ice, 1)
}

///|
/// 11 Field Lab: animated polynomial-normal vectors over procedural terrain.
pub fn labs_draw_field(
  surface : Surface,
  params : LabParams,
  time : Double,
  _context : LabRenderContext,
) -> Unit {
  let t = params.time(time)
  copy_surface(g_field_bg, surface)
  let phase = t * 0.12
  for gy in 0..<5 {
    for gx in 0..<6 {
      let world_x = gx.to_double() * 0.42 + phase
      let world_y = gy.to_double() * 0.38 - phase * 0.3
      let (nx, ny, _) = polynomial_normal2(world_x, world_y, 3.0, 17)
      let sx = 16 + gx * 23
      let sy = 30 + gy * 18
      let ex = sx.to_double() + nx * 10.0
      let ey = sy.to_double() + ny * 10.0
      draw_line_aa(surface, sx, sy, round_int(ex), round_int(ey), c_ice, 1)
      surface.set_pixel(sx, sy, c_yellow)
    }
  }
}

///|
/// 12 Warp Lab: animated warp-normal probe over the procedural swatch field.
pub fn labs_draw_warp(
  surface : Surface,
  params : LabParams,
  time : Double,
  _context : LabRenderContext,
) -> Unit {
  let t = params.time(time)
  copy_surface(g_warp_bg, surface)
  let x = 0.45 + @math.sin(t * 0.7) * 0.22
  let y = 0.35 + @math.cos(t * 0.9) * 0.18
  let (px, py) = warp_eval(warp_preset(3), x, y)
  let sx = 200 + round_int((px.value - x) * 70.0)
  let sy = 66 + round_int((py.value - y) * 70.0)
  let (nx, ny, _) = warp_normal(warp_preset(3), x, y, 52, 2.0)
  draw_line_aa(
    surface,
    sx,
    sy,
    sx + round_int(nx * 14.0),
    sy + round_int(ny * 14.0),
    c_yellow,
    1,
  )
  surface.set_pixel(sx, sy, c_white)
}

///|
/// 13 Curve Lab: simplification, resampling, offset and dashed polylines.
pub fn labs_draw_curve(
  surface : Surface,
  params : LabParams,
  time : Double,
  _context : LabRenderContext,
) -> Unit {
  let t = params.time(time)
  copy_surface(g_curve_bg, surface)
  let source = demo_curve_points()
  let simplified = simplify_polyline(source, 1.5)
  let original_values = source.to_int_interleaved()
  let simplified_values = simplified.to_int_interleaved()
  draw_polyline(surface, original_values, rgb(45, 62, 92), 1, false)
  draw_polyline(surface, simplified_values, c_cyan, 1, false)
  for point in simplified.points {
    surface.set_pixel(round_int(point.x), round_int(point.y), c_yellow)
  }

  let sampled = resample_polyline(source, 6.0)
  let sampled_values = sampled.to_int_interleaved()
  draw_polyline(surface, sampled_values, c_ice, 1, false)
  for point in sampled.points {
    surface.set_pixel(round_int(point.x), round_int(point.y), c_white)
  }
  let offset = offset_polyline(source, 10.0)
  draw_polyline_dashed(surface, offset, 5.0, 4.0, t * 8.0, c_orange, 1)
}

///|
/// 14 SDF Lab: baked heart field with an animated outline glow.
pub fn labs_draw_sdf(
  surface : Surface,
  params : LabParams,
  time : Double,
  _context : LabRenderContext,
) -> Unit {
  let t = params.time(time)
  copy_surface(g_sdf_bg, surface)
  let pulse = 3.0 + @math.sin(t * 2.0) * 1.5
  let heart = bake_sdf(demo_heart_contour(), 40, 40, 4)
  draw_sdf(surface, heart, 116, 22, 1, c_red, 1.0, pulse)
}
