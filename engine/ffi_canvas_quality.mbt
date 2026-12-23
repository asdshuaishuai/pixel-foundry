///|
#export_name("pf_canvas_line_aa")
pub fn pf_canvas_line_aa(
  x0 : Int32,
  y0 : Int32,
  x1 : Int32,
  y1 : Int32,
  color : Int32,
  thickness : Int32,
) -> Unit {
  draw_line_aa(g_canvas, x0, y0, x1, y1, color, thickness)
}

///|
#export_name("pf_canvas_polygon_aa")
pub fn pf_canvas_polygon_aa(count : Int32, color : Int32, fill : Int32) -> Unit {
  draw_polygon_aa(g_canvas, canvas_points(count), color, fill != 0)
}

///|
#export_name("pf_canvas_bezier_aa")
pub fn pf_canvas_bezier_aa(
  count : Int32,
  color : Int32,
  thickness : Int32,
  tolerance : Double,
) -> Unit {
  draw_bezier_aa(g_canvas, canvas_points(count), color, thickness, tolerance)
}

///|
#export_name("pf_canvas_bezier_adaptive")
pub fn pf_canvas_bezier_adaptive(
  count : Int32,
  color : Int32,
  thickness : Int32,
  tolerance : Double,
) -> Unit {
  draw_bezier_adaptive(
    g_canvas,
    canvas_points(count),
    color,
    thickness,
    tolerance,
  )
}

///|
#export_name("pf_canvas_perlin_rect")
pub fn pf_canvas_perlin_rect(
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
  draw_perlin_rect(g_canvas, x, y, w, h, scale, octaves, seed, color_a, color_b)
}

///|
#export_name("pf_canvas_simplex_rect")
pub fn pf_canvas_simplex_rect(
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
  draw_simplex_rect(
    g_canvas, x, y, w, h, scale, octaves, seed, color_a, color_b,
  )
}
