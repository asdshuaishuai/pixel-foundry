///|
/// A tiling pattern brush: a small `Sprite2D` tile (transparent pixels are
/// skipped) that can be tiled into a rect, stamped once at a cursor, or used
/// as the ink of a Bresenham line. Sampling is anchored in canvas coordinates
/// plus an offset, so adjacent strokes share one continuous pattern.
pub struct PatternBrush {
  tile : Sprite2D
}

///|
pub fn PatternBrush::new(tile : Sprite2D) -> PatternBrush {
  { tile, }
}

///|
pub fn PatternBrush::from_surface(surface : Surface) -> PatternBrush {
  { tile: Sprite2D::from_surface(surface), }
}

///|
fn pattern_mod(a : Int32, m : Int32) -> Int32 {
  let r = a % m
  if r < 0 {
    r + m
  } else {
    r
  }
}

///|
/// Colour of the tile at wrapped coordinates (TRANSPARENT when out/alpha 0).
pub fn PatternBrush::color_at(
  self : PatternBrush,
  x : Int32,
  y : Int32,
) -> Int32 {
  let w = self.tile.width
  let h = self.tile.height
  if w <= 0 || h <= 0 {
    return TRANSPARENT
  }
  let tx = pattern_mod(x, w)
  let ty = pattern_mod(y, h)
  let c = self.tile.get(tx, ty)
  if alpha_of(c) == 0 {
    TRANSPARENT
  } else {
    c
  }
}

///|
/// Fill a rectangle with the repeating pattern (clipped to the surface clip).
/// `offset_x` / `offset_y` shift the tile phase (in canvas pixels).
pub fn fill_pattern(
  surface : Surface,
  brush : PatternBrush,
  x : Int32,
  y : Int32,
  w : Int32,
  h : Int32,
  offset_x : Int32,
  offset_y : Int32,
  mode : Int32,
) -> Unit {
  let mut x0 = x
  let mut y0 = y
  let mut ww = w
  let mut hh = h
  if ww < 0 {
    x0 += ww
    ww = -ww
  }
  if hh < 0 {
    y0 += hh
    hh = -hh
  }
  let cx0 = if x0 > surface.clip_x { x0 } else { surface.clip_x }
  let cy0 = if y0 > surface.clip_y { y0 } else { surface.clip_y }
  let cx1 = if x0 + ww < surface.clip_x + surface.clip_w {
    x0 + ww
  } else {
    surface.clip_x + surface.clip_w
  }
  let cy1 = if y0 + hh < surface.clip_y + surface.clip_h {
    y0 + hh
  } else {
    surface.clip_y + surface.clip_h
  }
  let tw = brush.tile.width
  let th = brush.tile.height
  if tw <= 0 || th <= 0 || cx1 <= cx0 || cy1 <= cy0 {
    return
  }
  for py in cy0..<cy1 {
    let ty = pattern_mod(py + offset_y, th)
    for px in cx0..<cx1 {
      let tx = pattern_mod(px + offset_x, tw)
      let c = brush.tile.get(tx, ty)
      if alpha_of(c) != 0 {
        surface.set_pixel_mode(px, py, c, mode)
      }
    }
  }
}

///|
/// Stamp the whole tile once, centred on (cx, cy).
pub fn stamp_pattern(
  surface : Surface,
  brush : PatternBrush,
  cx : Int32,
  cy : Int32,
  mode : Int32,
) -> Unit {
  let tw = brush.tile.width
  let th = brush.tile.height
  let left = cx - tw / 2
  let top = cy - th / 2
  for ty in 0..<th {
    for tx in 0..<tw {
      let c = brush.tile.get(tx, ty)
      if alpha_of(c) != 0 {
        surface.set_pixel_mode(left + tx, top + ty, c, mode)
      }
    }
  }
}

///|
/// Pattern-ink Bresenham line of the given square brush thickness. Every output
/// pixel samples the tile at its own canvas coordinate + offset, so thickness
/// and long strokes stay part of one continuous pattern.
pub fn stroke_pattern_line(
  surface : Surface,
  brush : PatternBrush,
  x0 : Int32,
  y0 : Int32,
  x1 : Int32,
  y1 : Int32,
  offset_x : Int32,
  offset_y : Int32,
  mode : Int32,
  thickness : Int32,
) -> Unit {
  if brush.tile.width <= 0 || brush.tile.height <= 0 {
    return
  }
  let t = if thickness < 1 { 1 } else { thickness }
  let stamp = fn(px : Int32, py : Int32) -> Unit {
    if t <= 1 {
      let c = brush.color_at(px + offset_x, py + offset_y)
      if alpha_of(c) != 0 {
        surface.set_pixel_mode(px, py, c, mode)
      }
    } else {
      let half = t / 2
      for yy in (py - half)..<(py - half + t) {
        for xx in (px - half)..<(px - half + t) {
          let c = brush.color_at(xx + offset_x, yy + offset_y)
          if alpha_of(c) != 0 {
            surface.set_pixel_mode(xx, yy, c, mode)
          }
        }
      }
    }
  }
  let mut ax = x0
  let mut ay = y0
  let dx = if x1 >= x0 { x1 - x0 } else { x0 - x1 }
  let sx = if ax < x1 { 1 } else { -1 }
  let dy = if y1 >= y0 { -(y1 - y0) } else { -(y0 - y1) }
  let sy = if ay < y1 { 1 } else { -1 }
  let mut err = dx + dy
  stamp(ax, ay)
  while ax != x1 || ay != y1 {
    let e2 = 2 * err
    if e2 >= dy {
      err += dy
      ax += sx
    }
    if e2 <= dx {
      err += dx
      ay += sy
    }
    stamp(ax, ay)
  }
}
