///|
#export_name("pf_canvas_parabola")
pub fn pf_canvas_parabola(
  a : Double,
  b : Double,
  c : Double,
  x0 : Double,
  x1 : Double,
  color : Int32,
  thickness : Int32,
) -> Unit {
  draw_parabola(g_canvas, a, b, c, x0, x1, color, thickness)
}

///|
#export_name("pf_canvas_cardioid")
pub fn pf_canvas_cardioid(
  cx : Double,
  cy : Double,
  size : Double,
  rotation : Double,
  color : Int32,
  thickness : Int32,
) -> Unit {
  draw_cardioid(g_canvas, cx, cy, size, color, thickness, rotation)
}

///|
#export_name("pf_canvas_rose")
pub fn pf_canvas_rose(
  cx : Double,
  cy : Double,
  radius : Double,
  petals : Int32,
  rotation : Double,
  color : Int32,
  thickness : Int32,
) -> Unit {
  draw_rose(g_canvas, cx, cy, radius, petals, color, thickness, rotation)
}

///|
#export_name("pf_canvas_bezier")
pub fn pf_canvas_bezier(
  count : Int32,
  color : Int32,
  thickness : Int32,
  steps : Int32,
) -> Unit {
  draw_bezier(g_canvas, canvas_points(count), color, thickness, steps)
}

///|
#export_name("pf_canvas_bspline")
pub fn pf_canvas_bspline(
  count : Int32,
  color : Int32,
  thickness : Int32,
  steps : Int32,
) -> Unit {
  draw_bspline(g_canvas, canvas_points(count), color, thickness, steps)
}

///|
#export_name("pf_canvas_fourier")
pub fn pf_canvas_fourier(
  count : Int32,
  terms : Int32,
  color : Int32,
  thickness : Int32,
) -> Unit {
  draw_fourier_contour(g_canvas, canvas_points(count), terms, color, thickness)
}

///|
#export_name("pf_canvas_koch")
pub fn pf_canvas_koch(
  cx : Double,
  cy : Double,
  size : Double,
  depth : Int32,
  color : Int32,
  thickness : Int32,
) -> Unit {
  draw_koch_snowflake(g_canvas, cx, cy, size, depth, color, thickness)
}

///|
#export_name("pf_canvas_mandelbrot")
pub fn pf_canvas_mandelbrot(
  x : Int32,
  y : Int32,
  w : Int32,
  h : Int32,
  max_iterations : Int32,
  inside_color : Int32,
  outside_color : Int32,
) -> Unit {
  draw_mandelbrot(
    g_canvas, x, y, w, h, max_iterations, inside_color, outside_color,
  )
}

///|
#export_name("pf_canvas_lsystem")
pub fn pf_canvas_lsystem(
  iterations : Int32,
  angle : Double,
  step : Double,
  color : Int32,
  thickness : Int32,
) -> Unit {
  draw_fractal_plant(
    g_canvas, 128.0, 244.0, iterations, angle, step, color, thickness,
  )
}

///|
#export_name("pf_canvas_noise_rect")
pub fn pf_canvas_noise_rect(
  x : Int32,
  y : Int32,
  w : Int32,
  h : Int32,
  scale : Double,
  octaves : Int32,
  seed : Int32,
  color_a : Int32,
  color_b : Int32,
) -> Unit {
  draw_noise_rect(g_canvas, x, y, w, h, scale, octaves, seed, color_a, color_b)
}

///|
#export_name("pf_canvas_cloud_rect")
pub fn pf_canvas_cloud_rect(
  x : Int32,
  y : Int32,
  w : Int32,
  h : Int32,
  scale : Double,
  seed : Int32,
  threshold : Double,
  sky_color : Int32,
  cloud_color : Int32,
) -> Unit {
  draw_cloud_rect(
    g_canvas, x, y, w, h, scale, seed, threshold, sky_color, cloud_color,
  )
}

///|
#export_name("pf_canvas_terrain_rect")
pub fn pf_canvas_terrain_rect(
  x : Int32,
  y : Int32,
  w : Int32,
  h : Int32,
  scale : Double,
  seed : Int32,
  low : Int32,
  mid : Int32,
  high : Int32,
  peak : Int32,
) -> Unit {
  draw_terrain_rect(g_canvas, x, y, w, h, scale, seed, low, mid, high, peak)
}
