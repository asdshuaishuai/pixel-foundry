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
  labs_draw_curve(g_curve, LabParams::default(), t, g_lab_render_context)
}
