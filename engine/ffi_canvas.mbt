///|
/// A general-purpose 256x256 drawing canvas exposed to JS for library users.
let g_canvas : Surface = Surface::new(256, 256)

///|
#export_name("pf_canvas_pixels")
pub fn pf_canvas_pixels() -> FixedArray[Int32] {
  g_canvas.pixels
}

///|
#export_name("pf_canvas_width")
pub fn pf_canvas_width() -> Int32 {
  256
}

///|
#export_name("pf_canvas_height")
pub fn pf_canvas_height() -> Int32 {
  256
}

///|
#export_name("pf_canvas_clear")
pub fn pf_canvas_clear(color : Int32) -> Unit {
  g_canvas.clear(color)
}

///|
#export_name("pf_canvas_set_pixel")
pub fn pf_canvas_set_pixel(x : Int32, y : Int32, color : Int32) -> Unit {
  g_canvas.set_pixel(x, y, color)
}

///|
#export_name("pf_canvas_fill_rect")
pub fn pf_canvas_fill_rect(
  x : Int32,
  y : Int32,
  w : Int32,
  h : Int32,
  color : Int32,
) -> Unit {
  g_canvas.fill_rect(x, y, w, h, color)
}

///|
#export_name("pf_canvas_line")
pub fn pf_canvas_line(
  x0 : Int32,
  y0 : Int32,
  x1 : Int32,
  y1 : Int32,
  color : Int32,
  thickness : Int32,
) -> Unit {
  draw_line_thick(g_canvas, x0, y0, x1, y1, color, thickness)
}

///|
#export_name("pf_canvas_stroke_rect")
pub fn pf_canvas_stroke_rect(
  x : Int32,
  y : Int32,
  w : Int32,
  h : Int32,
  color : Int32,
  thickness : Int32,
) -> Unit {
  stroke_rect(g_canvas, x, y, w, h, color, thickness)
}

///|
#export_name("pf_canvas_circle")
pub fn pf_canvas_circle(
  cx : Int32,
  cy : Int32,
  r : Int32,
  color : Int32,
  fill : Int32,
) -> Unit {
  draw_circle(g_canvas, cx, cy, r, color, fill != 0)
}

///|
#export_name("pf_canvas_ellipse")
pub fn pf_canvas_ellipse(
  cx : Int32,
  cy : Int32,
  rx : Int32,
  ry : Int32,
  color : Int32,
  fill : Int32,
) -> Unit {
  draw_ellipse(g_canvas, cx, cy, rx, ry, color, fill != 0)
}

///|
#export_name("pf_canvas_dither_rect")
pub fn pf_canvas_dither_rect(
  x : Int32,
  y : Int32,
  w : Int32,
  h : Int32,
  color : Int32,
  level : Double,
) -> Unit {
  dither_rect(g_canvas, x, y, w, h, color, level)
}

///|
#export_name("pf_canvas_blend")
pub fn pf_canvas_blend(color : Int32, dst : Int32) -> Int32 {
  blend(color, dst)
}

///|
#export_name("pf_color_rgba")
pub fn pf_color_rgba(r : Int32, g : Int32, b : Int32, a : Int32) -> Int32 {
  rgba(r, g, b, a)
}

///|
/// Scratch coordinate buffer for JS callers of `pf_canvas_polygon` (x,y Int32 pairs).
let g_pts : FixedArray[Int32] = FixedArray::make(512, 0)

///|
#export_name("pf_canvas_points")
pub fn pf_canvas_points() -> FixedArray[Int32] {
  g_pts
}

///|
#export_name("pf_canvas_polygon")
pub fn pf_canvas_polygon(count : Int32, color : Int32, fill : Int32) -> Unit {
  let n = if count < 0 { 0 } else if count > 256 { 256 } else { count }
  let pts = FixedArray::make(n * 2, 0)
  for i in 0..<(n * 2) {
    pts[i] = g_pts[i]
  }
  draw_polygon(g_canvas, pts, color, fill != 0)
}

///|
#export_name("pf_canvas_flood_fill")
pub fn pf_canvas_flood_fill(x : Int32, y : Int32, color : Int32) -> Unit {
  flood_fill(g_canvas, x, y, color)
}

///|
/// Draw a single bitmap-font glyph on the JS-accessible canvas and return its
/// advance (`6 * scale`). JS wrapper's `canvas.text` loops this per character.
#export_name("pf_canvas_char")
pub fn pf_canvas_char(
  x : Int32,
  y : Int32,
  code : Int32,
  color : Int32,
  scale : Int32,
) -> Int32 {
  draw_glyph(g_canvas, x, y, code, color, scale)
}

///|
fn canvas_points(count : Int32) -> FixedArray[Int32] {
  let n = if count < 0 { 0 } else if count > 256 { 256 } else { count }
  let points = FixedArray::make(n * 2, 0)
  for i in 0..<(n * 2) {
    points[i] = g_pts[i]
  }
  points
}
