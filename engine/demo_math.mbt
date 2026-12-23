///|
let g_math : Surface = Surface::new(320, 180)

///|
fn build_math_bg() -> Surface {
  let s = Surface::new(320, 180)
  s.clear(rgb(8, 12, 24))
  draw_grid(s, 0, 0, 320, 180, 20, rgb(20, 30, 52))
  draw_line_thick(s, 160, 0, 160, 179, rgb(35, 48, 76), 1)
  draw_line_thick(s, 0, 90, 319, 90, rgb(35, 48, 76), 1)
  let label = rgb(148, 176, 194)
  ignore(draw_text(s, 6, 5, "ANALYTIC CURVES", label, 1))
  ignore(draw_text(s, 166, 5, "SPLINES / FOURIER", label, 1))
  ignore(draw_text(s, 6, 95, "FRACTAL / L-SYSTEM", label, 1))
  ignore(draw_text(s, 166, 95, "NOISE / MANDELBROT", label, 1))

  draw_koch_snowflake(s, 42.0, 139.0, 25.0, 3, c_ice, 1)
  draw_fractal_plant(s, 126.0, 174.0, 4, 22.5, 1.2, c_lime, 1)

  draw_cloud_rect(s, 166, 108, 44, 34, 9.0, 5, 0.4, rgb(20, 30, 60), c_ice)
  draw_terrain_rect(
    s,
    214,
    108,
    44,
    34,
    8.0,
    9,
    rgb(20, 60, 30),
    c_green,
    c_orange,
    c_white,
  )
  draw_perlin_rect(s, 262, 108, 44, 34, 7.0, 5, 13, c_navy, c_cyan)
  draw_mandelbrot(s, 166, 146, 140, 30, 40, rgb(5, 8, 18), c_orange)
  s
}

///|
let g_math_bg : Surface = build_math_bg()

///|
fn render_math(t : Double) -> Unit {
  copy_surface(g_math_bg, g_math)
  draw_parabola(g_math, 0.012, -1.4, 66.0, 4.0, 156.0, c_orange, 1)
  draw_cardioid(g_math, 48.0, 52.0, 13.0, c_red, 1, t * 0.18)
  draw_rose(g_math, 118.0, 52.0, 30.0, 5, c_cyan, 1, -t * 0.12)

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
  draw_bezier_aa(g_math, bezier, c_yellow, 1, 0.35)
  let spline = FixedArray::from_array([
    168, 82, 194, 30, 226, 78, 258, 28, 292, 72,
  ])
  draw_bspline(g_math, spline, c_lime, 1, 18)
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
  draw_fourier_contour(g_math, heart, 6, c_ice, 1)
}
