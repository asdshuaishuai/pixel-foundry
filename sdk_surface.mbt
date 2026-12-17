///|
/// Handle-based WASM SDK — Surface pool.
/// Handles are 1-based slot indices (0 = invalid); freed slots are reused.
const SDK_CAP : Int32 = 128

///|
let sdk_surfaces : FixedArray[Surface?] = FixedArray::make(SDK_CAP, None)

///|
fn sdk_surface_register(s : Surface) -> Int32 {
  let mut i = 0
  while i < SDK_CAP {
    match sdk_surfaces[i] {
      None => {
        sdk_surfaces[i] = Some(s)
        return i + 1
      }
      Some(_) => i += 1
    }
  }
  0
}

///|
fn sdk_surface_lookup(handle : Int32) -> Surface? {
  if handle <= 0 || handle > SDK_CAP {
    None
  } else {
    sdk_surfaces[handle - 1]
  }
}

///|
#export_name("pf_surface_new")
pub fn sdk_surface_new(width : Int32, height : Int32) -> Int32 {
  if width <= 0 || height <= 0 {
    return 0
  }
  sdk_surface_register(Surface::new(width, height))
}

///|
#export_name("pf_surface_destroy")
pub fn sdk_surface_destroy(handle : Int32) -> Unit {
  if handle > 0 && handle <= SDK_CAP {
    sdk_surfaces[handle - 1] = None
  }
}

///|
#export_name("pf_surface_width")
pub fn sdk_surface_width(handle : Int32) -> Int32 {
  match sdk_surface_lookup(handle) {
    Some(s) => s.width
    None => 0
  }
}

///|
#export_name("pf_surface_height")
pub fn sdk_surface_height(handle : Int32) -> Int32 {
  match sdk_surface_lookup(handle) {
    Some(s) => s.height
    None => 0
  }
}

///|
/// Pointer to the surface's RGBA pixel buffer (same layout as the demo surfaces).
#export_name("pf_surface_pixels")
pub fn sdk_surface_pixels(handle : Int32) -> FixedArray[Int32] {
  match sdk_surface_lookup(handle) {
    Some(s) => s.pixels
    None => FixedArray::make(0, 0)
  }
}

///|
#export_name("pf_surface_set_clip")
pub fn sdk_surface_set_clip(
  handle : Int32,
  x : Int32,
  y : Int32,
  w : Int32,
  h : Int32,
) -> Unit {
  match sdk_surface_lookup(handle) {
    Some(s) => s.set_clip(x, y, w, h)
    None => ()
  }
}

///|
#export_name("pf_surface_reset_clip")
pub fn sdk_surface_reset_clip(handle : Int32) -> Unit {
  match sdk_surface_lookup(handle) {
    Some(s) => s.reset_clip()
    None => ()
  }
}

///|
#export_name("pf_surface_clear")
pub fn sdk_surface_clear(handle : Int32, color : Int32) -> Unit {
  match sdk_surface_lookup(handle) {
    Some(s) => s.clear(color)
    None => ()
  }
}

///|
#export_name("pf_surface_get_pixel")
pub fn sdk_surface_get_pixel(handle : Int32, x : Int32, y : Int32) -> Int32 {
  match sdk_surface_lookup(handle) {
    Some(s) => s.get_pixel(x, y)
    None => 0
  }
}

///|
#export_name("pf_surface_set_pixel")
pub fn sdk_surface_set_pixel(
  handle : Int32,
  x : Int32,
  y : Int32,
  color : Int32,
) -> Unit {
  match sdk_surface_lookup(handle) {
    Some(s) => s.set_pixel(x, y, color)
    None => ()
  }
}

///|
#export_name("pf_surface_set_pixel_mode")
pub fn sdk_surface_set_pixel_mode(
  handle : Int32,
  x : Int32,
  y : Int32,
  color : Int32,
  mode : Int32,
) -> Unit {
  match sdk_surface_lookup(handle) {
    Some(s) => s.set_pixel_mode(x, y, color, mode)
    None => ()
  }
}

///|
#export_name("pf_surface_fill_rect")
pub fn sdk_surface_fill_rect(
  handle : Int32,
  x : Int32,
  y : Int32,
  w : Int32,
  h : Int32,
  color : Int32,
) -> Unit {
  match sdk_surface_lookup(handle) {
    Some(s) => s.fill_rect(x, y, w, h, color)
    None => ()
  }
}

///|
#export_name("pf_surface_fill_rect_mode")
pub fn sdk_surface_fill_rect_mode(
  handle : Int32,
  x : Int32,
  y : Int32,
  w : Int32,
  h : Int32,
  color : Int32,
  mode : Int32,
) -> Unit {
  match sdk_surface_lookup(handle) {
    Some(s) => s.fill_rect_mode(x, y, w, h, color, mode)
    None => ()
  }
}

///|
#export_name("pf_surface_stroke_rect")
pub fn sdk_surface_stroke_rect(
  handle : Int32,
  x : Int32,
  y : Int32,
  w : Int32,
  h : Int32,
  color : Int32,
  thickness : Int32,
) -> Unit {
  match sdk_surface_lookup(handle) {
    Some(s) => stroke_rect(s, x, y, w, h, color, thickness)
    None => ()
  }
}

///|
#export_name("pf_surface_line")
pub fn sdk_surface_line(
  handle : Int32,
  x0 : Int32,
  y0 : Int32,
  x1 : Int32,
  y1 : Int32,
  color : Int32,
  thickness : Int32,
) -> Unit {
  match sdk_surface_lookup(handle) {
    Some(s) => draw_line_thick(s, x0, y0, x1, y1, color, thickness)
    None => ()
  }
}

///|
#export_name("pf_surface_circle")
pub fn sdk_surface_circle(
  handle : Int32,
  cx : Int32,
  cy : Int32,
  r : Int32,
  color : Int32,
  fill : Int32,
) -> Unit {
  match sdk_surface_lookup(handle) {
    Some(s) => draw_circle(s, cx, cy, r, color, fill != 0)
    None => ()
  }
}

///|
#export_name("pf_surface_ellipse")
pub fn sdk_surface_ellipse(
  handle : Int32,
  cx : Int32,
  cy : Int32,
  rx : Int32,
  ry : Int32,
  color : Int32,
  fill : Int32,
) -> Unit {
  match sdk_surface_lookup(handle) {
    Some(s) => draw_ellipse(s, cx, cy, rx, ry, color, fill != 0)
    None => ()
  }
}

///|
#export_name("pf_surface_dither_rect")
pub fn sdk_surface_dither_rect(
  handle : Int32,
  x : Int32,
  y : Int32,
  w : Int32,
  h : Int32,
  color : Int32,
  level : Double,
) -> Unit {
  match sdk_surface_lookup(handle) {
    Some(s) => dither_rect(s, x, y, w, h, color, level)
    None => ()
  }
}

///|
#export_name("pf_surface_flood_fill")
pub fn sdk_surface_flood_fill(
  handle : Int32,
  x : Int32,
  y : Int32,
  color : Int32,
) -> Unit {
  match sdk_surface_lookup(handle) {
    Some(s) => flood_fill(s, x, y, color)
    None => ()
  }
}

///|
#export_name("pf_surface_outline")
pub fn sdk_surface_outline(handle : Int32, color : Int32) -> Unit {
  match sdk_surface_lookup(handle) {
    Some(s) => outline_surface(s, color)
    None => ()
  }
}

///|
#export_name("pf_surface_blit_mode")
pub fn sdk_surface_blit_mode(
  dst : Int32,
  src : Int32,
  x : Int32,
  y : Int32,
  mode : Int32,
) -> Unit {
  match (sdk_surface_lookup(dst), sdk_surface_lookup(src)) {
    (Some(d), Some(s)) => blit_surface_mode(d, s, x, y, mode)
    _ => ()
  }
}

///|
/// Scratch coordinate buffer for `pf_surface_polygon` (x,y Int32 pairs).
let sdk_points : FixedArray[Int32] = FixedArray::make(512, 0)

///|
#export_name("pf_surface_points")
pub fn sdk_surface_points() -> FixedArray[Int32] {
  sdk_points
}

///|
#export_name("pf_surface_polygon")
pub fn sdk_surface_polygon(
  handle : Int32,
  count : Int32,
  color : Int32,
  fill : Int32,
) -> Unit {
  match sdk_surface_lookup(handle) {
    Some(s) => {
      let n = if count < 0 { 0 } else if count > 256 { 256 } else { count }
      let pts = FixedArray::make(n * 2, 0)
      for i in 0..<(n * 2) {
        pts[i] = sdk_points[i]
      }
      draw_polygon(s, pts, color, fill != 0)
    }
    None => ()
  }
}
