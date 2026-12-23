///|
/// Integer raster primitives: lines, rectangles, circles, ellipses, polygons,
/// flood fill and ordered dithering.

///|
priv struct VisibleRect {
  x0 : Int32
  y0 : Int32
  x1 : Int32
  y1 : Int32
}

///|
/// Intersect a half-open rectangle with the surface clip. All endpoint math is
/// done in Int64 so extreme DSL coordinates cannot wrap before the clamp.
fn visible_rect_bounds(
  surface : Surface,
  x0 : Int64,
  y0 : Int64,
  x1 : Int64,
  y1 : Int64,
) -> VisibleRect? {
  let width = surface.width.to_int64()
  let height = surface.height.to_int64()
  let clip_x0 = if surface.clip_x > 0 { surface.clip_x.to_int64() } else { 0L }
  let clip_y0 = if surface.clip_y > 0 { surface.clip_y.to_int64() } else { 0L }
  let clip_x1_raw = surface.clip_x.to_int64() + surface.clip_w.to_int64()
  let clip_y1_raw = surface.clip_y.to_int64() + surface.clip_h.to_int64()
  let clip_x1 = if clip_x1_raw < width { clip_x1_raw } else { width }
  let clip_y1 = if clip_y1_raw < height { clip_y1_raw } else { height }
  let ix0 = if x0 > clip_x0 { x0 } else { clip_x0 }
  let iy0 = if y0 > clip_y0 { y0 } else { clip_y0 }
  let ix1 = if x1 < clip_x1 { x1 } else { clip_x1 }
  let iy1 = if y1 < clip_y1 { y1 } else { clip_y1 }
  if ix1 <= ix0 || iy1 <= iy0 || width <= 0L || height <= 0L {
    None
  } else {
    Some({
      x0: ix0.to_int(),
      y0: iy0.to_int(),
      x1: ix1.to_int(),
      y1: iy1.to_int(),
    })
  }
}

///|
fn visible_rect(
  surface : Surface,
  x : Int32,
  y : Int32,
  w : Int32,
  h : Int32,
) -> VisibleRect? {
  if w <= 0 || h <= 0 {
    None
  } else {
    visible_rect_bounds(
      surface,
      x.to_int64(),
      y.to_int64(),
      x.to_int64() + w.to_int64(),
      y.to_int64() + h.to_int64(),
    )
  }
}
