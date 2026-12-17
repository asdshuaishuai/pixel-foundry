///|
/// Render all demo workbench canvases for a timestamp in milliseconds.
#export_name("pf_render_all")
pub fn pf_render_all(time_ms : Double) -> Unit {
  let t = time_ms / 1000.0
  render_scene(t)
  render_lab(t)
  render_tokens(t)
  render_forge(t)
  render_rig(t)
  render_blend(t)
  render_pattern(t)
  render_snapshot(t)
  render_timeline(t)
}

///|
/// Pixel buffers are returned by pointer; pixels are 0xAABBGGRR, so in the
/// exported little-endian linear memory their bytes are [R,G,B,A] per pixel.
#export_name("pf_scene_pixels")
pub fn pf_scene_pixels() -> FixedArray[Int32] {
  g_scene.pixels
}

///|
#export_name("pf_lab_pixels")
pub fn pf_lab_pixels() -> FixedArray[Int32] {
  g_lab.pixels
}

///|
#export_name("pf_tokens_pixels")
pub fn pf_tokens_pixels() -> FixedArray[Int32] {
  g_tokens.pixels
}

///|
#export_name("pf_scene_size")
pub fn pf_scene_size() -> Int32 {
  320
}

///|
#export_name("pf_lab_size")
pub fn pf_lab_size() -> Int32 {
  240
}

///|
#export_name("pf_tokens_size")
pub fn pf_tokens_size() -> Int32 {
  240
}

///|
#export_name("pf_scene_height")
pub fn pf_scene_height() -> Int32 {
  180
}

///|
#export_name("pf_lab_height")
pub fn pf_lab_height() -> Int32 {
  144
}

///|
#export_name("pf_tokens_height")
pub fn pf_tokens_height() -> Int32 {
  72
}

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
#export_name("pf_forge_pixels")
pub fn pf_forge_pixels() -> FixedArray[Int32] {
  g_forge.pixels
}

///|
#export_name("pf_forge_size")
pub fn pf_forge_size() -> Int32 {
  320
}

///|
#export_name("pf_forge_height")
pub fn pf_forge_height() -> Int32 {
  132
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
#export_name("pf_rig_pixels")
pub fn pf_rig_pixels() -> FixedArray[Int32] {
  g_rig.pixels
}

///|
#export_name("pf_rig_size")
pub fn pf_rig_size() -> Int32 {
  320
}

///|
#export_name("pf_rig_height")
pub fn pf_rig_height() -> Int32 {
  132
}

///|
#export_name("pf_blend_pixels")
pub fn pf_blend_pixels() -> FixedArray[Int32] {
  g_blend.pixels
}

///|
#export_name("pf_blend_size")
pub fn pf_blend_size() -> Int32 {
  320
}

///|
#export_name("pf_blend_height")
pub fn pf_blend_height() -> Int32 {
  132
}

///|
#export_name("pf_pattern_pixels")
pub fn pf_pattern_pixels() -> FixedArray[Int32] {
  g_pattern.pixels
}

///|
#export_name("pf_pattern_size")
pub fn pf_pattern_size() -> Int32 {
  320
}

///|
#export_name("pf_pattern_height")
pub fn pf_pattern_height() -> Int32 {
  132
}

///|
#export_name("pf_snapshot_pixels")
pub fn pf_snapshot_pixels() -> FixedArray[Int32] {
  g_snapshot.pixels
}

///|
#export_name("pf_snapshot_size")
pub fn pf_snapshot_size() -> Int32 {
  320
}

///|
#export_name("pf_snapshot_height")
pub fn pf_snapshot_height() -> Int32 {
  132
}

///|
#export_name("pf_timeline_pixels")
pub fn pf_timeline_pixels() -> FixedArray[Int32] {
  g_timeline.pixels
}

///|
#export_name("pf_timeline_size")
pub fn pf_timeline_size() -> Int32 {
  320
}

///|
#export_name("pf_timeline_height")
pub fn pf_timeline_height() -> Int32 {
  132
}

///|
#export_name("pf_render_showcase")
pub fn pf_render_showcase(time_ms : Double) -> Unit {
  let t = time_ms / 1000.0
  render_showcase_studio(t)
  render_showcase_gallery(t)
  render_showcase_orrery(t)
  render_showcase_physics(t)
  render_showcase_atmosphere(t)
  render_showcase_solar(t)
  render_showcase_city(t)
  render_showcase_blackhole(t)
}

///|
#export_name("pf_studio_pixels")
pub fn pf_studio_pixels() -> FixedArray[Int32] {
  g_studio_surface.pixels
}

///|
#export_name("pf_studio_size")
pub fn pf_studio_size() -> Int32 {
  320
}

///|
#export_name("pf_studio_height")
pub fn pf_studio_height() -> Int32 {
  180
}

///|
#export_name("pf_gallery_pixels")
pub fn pf_gallery_pixels() -> FixedArray[Int32] {
  g_gallery_surface.pixels
}

///|
#export_name("pf_gallery_size")
pub fn pf_gallery_size() -> Int32 {
  320
}

///|
#export_name("pf_gallery_height")
pub fn pf_gallery_height() -> Int32 {
  180
}

///|
#export_name("pf_orrery_pixels")
pub fn pf_orrery_pixels() -> FixedArray[Int32] {
  g_orrery_surface.pixels
}

///|
#export_name("pf_orrery_size")
pub fn pf_orrery_size() -> Int32 {
  320
}

///|
#export_name("pf_orrery_height")
pub fn pf_orrery_height() -> Int32 {
  180
}

///|
#export_name("pf_physics_pixels")
pub fn pf_physics_pixels() -> FixedArray[Int32] {
  g_physics_surface.pixels
}

///|
#export_name("pf_physics_size")
pub fn pf_physics_size() -> Int32 {
  320
}

///|
#export_name("pf_physics_height")
pub fn pf_physics_height() -> Int32 {
  180
}

///|
#export_name("pf_atmosphere_pixels")
pub fn pf_atmosphere_pixels() -> FixedArray[Int32] {
  g_atmosphere_surface.pixels
}

///|
#export_name("pf_atmosphere_size")
pub fn pf_atmosphere_size() -> Int32 {
  320
}

///|
#export_name("pf_atmosphere_height")
pub fn pf_atmosphere_height() -> Int32 {
  180
}

///|
#export_name("pf_solar_pixels")
pub fn pf_solar_pixels() -> FixedArray[Int32] {
  g_solar_surface.pixels
}

///|
#export_name("pf_solar_size")
pub fn pf_solar_size() -> Int32 {
  320
}

///|
#export_name("pf_solar_height")
pub fn pf_solar_height() -> Int32 {
  180
}

///|
#export_name("pf_city_pixels")
pub fn pf_city_pixels() -> FixedArray[Int32] {
  g_city_surface.pixels
}

///|
#export_name("pf_city_size")
pub fn pf_city_size() -> Int32 {
  320
}

///|
#export_name("pf_city_height")
pub fn pf_city_height() -> Int32 {
  180
}

///|
#export_name("pf_blackhole_pixels")
pub fn pf_blackhole_pixels() -> FixedArray[Int32] {
  g_blackhole_surface.pixels
}

///|
#export_name("pf_blackhole_size")
pub fn pf_blackhole_size() -> Int32 {
  320
}

///|
#export_name("pf_blackhole_height")
pub fn pf_blackhole_height() -> Int32 {
  180
}
