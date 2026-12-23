///|
#export_name("pf_canvas_polynomial_rect")
pub fn pf_canvas_polynomial_rect(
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
  draw_polynomial_rect(
    g_canvas, x, y, w, h, scale, octaves, seed, color_a, color_b,
  )
}

///|
#export_name("pf_canvas_polynomial_terrain")
pub fn pf_canvas_polynomial_terrain(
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
  draw_polynomial_terrain(
    g_canvas, x, y, w, h, scale, seed, low, mid, high, peak,
  )
}

///|
#export_name("pf_canvas_marble_rect")
pub fn pf_canvas_marble_rect(
  x : Int32,
  y : Int32,
  w : Int32,
  h : Int32,
  scale : Double,
  seed : Int32,
  color_a : Int32,
  color_b : Int32,
) -> Unit {
  draw_marble_rect(g_canvas, x, y, w, h, scale, seed, color_a, color_b)
}

///|
#export_name("pf_canvas_wood_rect")
pub fn pf_canvas_wood_rect(
  x : Int32,
  y : Int32,
  w : Int32,
  h : Int32,
  scale : Double,
  seed : Int32,
  color_a : Int32,
  color_b : Int32,
) -> Unit {
  draw_wood_rect(g_canvas, x, y, w, h, scale, seed, color_a, color_b)
}

///|
#export_name("pf_canvas_stone_rect")
pub fn pf_canvas_stone_rect(
  x : Int32,
  y : Int32,
  w : Int32,
  h : Int32,
  scale : Double,
  seed : Int32,
  color_a : Int32,
  color_b : Int32,
) -> Unit {
  draw_stone_rect(g_canvas, x, y, w, h, scale, seed, color_a, color_b)
}
