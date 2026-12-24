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
  labs_draw_math(g_math, LabParams::default(), t, g_lab_render_context)
}
