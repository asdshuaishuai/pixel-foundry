///|
let g_curve : Surface = Surface::new(320, 132)

///|
fn demo_curve_points() -> Polyline2 {
  let points : Array[Point2] = []
  for i in 0..<80 {
    let x = 12.0 + i.to_double() * 1.7
    let y = 62.0 +
      @math.sin(i.to_double() * 0.31) * 24.0 +
      @math.sin(i.to_double() * 0.11) * 8.0
    points.push(Point2::new(x, y))
  }
  Polyline2::new(points, false)
}

///|
fn build_curve_bg() -> Surface {
  let s = Surface::new(320, 132)
  s.clear(rgb(8, 12, 24))
  draw_grid(s, 0, 0, 320, 132, 16, rgb(20, 30, 52))
  ignore(draw_text(s, 8, 6, "LOCAL-FRECHET SIMPLIFY", c_steel, 1))
  ignore(draw_text(s, 168, 6, "ARC LENGTH / OFFSET / DASH", c_steel, 1))
  s
}

///|
let g_curve_bg : Surface = build_curve_bg()

///|
fn render_curve(t : Double) -> Unit {
  copy_surface(g_curve_bg, g_curve)
  let source = demo_curve_points()
  let simplified = simplify_polyline(source, 1.5)
  let original_values = source.to_int_interleaved()
  let simplified_values = simplified.to_int_interleaved()
  draw_polyline(g_curve, original_values, rgb(45, 62, 92), 1, false)
  draw_polyline(g_curve, simplified_values, c_cyan, 1, false)
  for point in simplified.points {
    g_curve.set_pixel(round_int(point.x), round_int(point.y), c_yellow)
  }

  let sampled = resample_polyline(source, 6.0)
  let sampled_values = sampled.to_int_interleaved()
  draw_polyline(g_curve, sampled_values, c_ice, 1, false)
  for point in sampled.points {
    g_curve.set_pixel(round_int(point.x), round_int(point.y), c_white)
  }
  let offset = offset_polyline(source, 10.0)
  draw_polyline_dashed(g_curve, offset, 5.0, 4.0, t * 8.0, c_orange, 1)
}
