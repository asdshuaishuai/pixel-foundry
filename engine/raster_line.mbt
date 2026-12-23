///|
/// Integer raster primitives: lines, rectangles, circles, ellipses, polygons,
/// flood fill and ordered dithering.
fn iabs(x : Int32) -> Int32 {
  if x < 0 {
    -x
  } else {
    x
  }
}

///|
fn i64_abs(x : Int64) -> Int64 {
  if x < 0L {
    -x
  } else {
    x
  }
}

///|
fn stamp(
  surface : Surface,
  x : Int32,
  y : Int32,
  color : Int32,
  size : Int32,
) -> Unit {
  if size <= 1 {
    surface.set_pixel(x, y, color)
  } else {
    let half = size / 2
    surface.fill_rect(x - half, y - half, size, size, color)
  }
}

///|
pub fn draw_line(
  surface : Surface,
  x0 : Int32,
  y0 : Int32,
  x1 : Int32,
  y1 : Int32,
  color : Int32,
) -> Unit {
  draw_line_thick(surface, x0, y0, x1, y1, color, 1)
}

///|
fn line_outcode(
  x : Double,
  y : Double,
  left : Int64,
  top : Int64,
  right : Int64,
  bottom : Int64,
) -> Int32 {
  let mut code = 0
  if x < left.to_double() {
    code = code | 1
  } else if x > right.to_double() {
    code = code | 2
  }
  if y < top.to_double() {
    code = code | 4
  } else if y > bottom.to_double() {
    code = code | 8
  }
  code
}

///|
fn clipped_line_coord(value : Double, low : Int64, high : Int64) -> Int64 {
  let rounded = @math.floor(value + 0.5).to_int64()
  if rounded < low {
    low
  } else if rounded > high {
    high
  } else {
    rounded
  }
}

///|
/// Cohen-Sutherland clipping in Double, with Int64 bounds. The input endpoints
/// are Int32, so all intersection arithmetic stays exact enough for pixel
/// coordinates while avoiding Int32 subtraction overflow.
fn clip_line_to_rect(
  x0 : Int32,
  y0 : Int32,
  x1 : Int32,
  y1 : Int32,
  left : Int64,
  top : Int64,
  right : Int64,
  bottom : Int64,
) -> (Int64, Int64, Int64, Int64)? {
  if left > right || top > bottom {
    return None
  }
  let mut ax = x0.to_double()
  let mut ay = y0.to_double()
  let mut bx = x1.to_double()
  let mut by = y1.to_double()
  while true {
    let c0 = line_outcode(ax, ay, left, top, right, bottom)
    let c1 = line_outcode(bx, by, left, top, right, bottom)
    if (c0 | c1) == 0 {
      return Some(
        (
          clipped_line_coord(ax, left, right),
          clipped_line_coord(ay, top, bottom),
          clipped_line_coord(bx, left, right),
          clipped_line_coord(by, top, bottom),
        ),
      )
    }
    if (c0 & c1) != 0 {
      return None
    }
    let update_first = c0 != 0
    let code = if update_first { c0 } else { c1 }
    if (code & 1) != 0 {
      let nx = left.to_double()
      let ny = y0.to_double() +
        (nx - x0.to_double()) * (by - y0.to_double()) / (bx - x0.to_double())
      if update_first {
        ax = nx
        ay = ny
      } else {
        bx = nx
        by = ny
      }
    } else if (code & 2) != 0 {
      let nx = right.to_double()
      let ny = y0.to_double() +
        (nx - x0.to_double()) * (by - y0.to_double()) / (bx - x0.to_double())
      if update_first {
        ax = nx
        ay = ny
      } else {
        bx = nx
        by = ny
      }
    } else if (code & 4) != 0 {
      let ny = top.to_double()
      let nx = x0.to_double() +
        (ny - y0.to_double()) * (bx - x0.to_double()) / (by - y0.to_double())
      if update_first {
        ax = nx
        ay = ny
      } else {
        bx = nx
        by = ny
      }
    } else {
      let ny = bottom.to_double()
      let nx = x0.to_double() +
        (ny - y0.to_double()) * (bx - x0.to_double()) / (by - y0.to_double())
      if update_first {
        ax = nx
        ay = ny
      } else {
        bx = nx
        by = ny
      }
    }
  } nobreak {
    None
  }
}

///|
fn draw_line_bresenham(
  surface : Surface,
  x0 : Int32,
  y0 : Int32,
  x1 : Int32,
  y1 : Int32,
  color : Int32,
) -> Unit {
  let mut ax = x0
  let mut ay = y0
  let dx = iabs(x1 - x0)
  let sx = if ax < x1 { 1 } else { -1 }
  let dy = -iabs(y1 - y0)
  let sy = if ay < y1 { 1 } else { -1 }
  let mut err = dx + dy
  stamp(surface, ax, ay, color, 1)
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
    stamp(surface, ax, ay, color, 1)
  }
}

///|
/// Scanline fallback for extremely long or thick segments. It intersects the
/// continuous centre line with each row's square-brush band, so work is O(visible
/// height) rather than O(unclipped segment length).
fn draw_line_thick_scanline(
  surface : Surface,
  x0 : Int32,
  y0 : Int32,
  x1 : Int32,
  y1 : Int32,
  color : Int32,
  thickness : Int32,
) -> Unit {
  if surface.clip_w <= 0 || surface.clip_h <= 0 {
    return
  }
  let t = thickness.to_double()
  let half = (thickness / 2).to_double()
  let x0d = x0.to_double()
  let y0d = y0.to_double()
  let dx = x1.to_double() - x0d
  let dy = y1.to_double() - y0d
  let clip_right = surface.clip_x.to_int64() + surface.clip_w.to_int64() - 1L
  let clip_bottom = surface.clip_y.to_int64() + surface.clip_h.to_int64() - 1L
  let clip_bottom_i = clip_bottom.to_int()
  let mut yy = surface.clip_y
  while yy <= clip_bottom_i {
    let center_min = (yy.to_int64() -
    thickness.to_int64() +
    (thickness / 2).to_int64() +
    1L).to_double()
    let center_max = yy.to_int64().to_double() + half
    let mut start = 0.0
    let mut end = 1.0
    let mut intersects = true
    if dy == 0.0 {
      intersects = y0d >= center_min && y0d <= center_max
    } else if dy > 0.0 {
      if (center_min - y0d) / dy > start {
        start = (center_min - y0d) / dy
      }
      if (center_max - y0d) / dy < end {
        end = (center_max - y0d) / dy
      }
    } else {
      if (center_max - y0d) / dy > start {
        start = (center_max - y0d) / dy
      }
      if (center_min - y0d) / dy < end {
        end = (center_min - y0d) / dy
      }
    }
    intersects = intersects && start <= end
    if intersects {
      let xa = x0d + dx * start
      let xb = x0d + dx * end
      let xmin = if xa < xb { xa } else { xb }
      let xmax = if xa > xb { xa } else { xb }
      let mut sx = @math.ceil(xmin - half).to_int64()
      let mut ex = @math.floor(xmax - half + t - 1.0).to_int64()
      if sx < surface.clip_x.to_int64() {
        sx = surface.clip_x.to_int64()
      }
      if ex > clip_right {
        ex = clip_right
      }
      if ex >= sx {
        surface.fill_rect(sx.to_int(), yy, (ex - sx + 1L).to_int(), 1, color)
      }
    }
    yy += 1
  }
}

///|
fn draw_line_thick_spans(
  surface : Surface,
  x0 : Int32,
  y0 : Int32,
  x1 : Int32,
  y1 : Int32,
  color : Int32,
  thickness : Int32,
) -> Unit {
  if surface.height <= 0 || surface.clip_w <= 0 || surface.clip_h <= 0 {
    return
  }
  let half = (thickness / 2).to_int64()
  let min_x = FixedArray::make(surface.height, 2147483647)
  let max_x = FixedArray::make(surface.height, -1)
  let clip_left = surface.clip_x.to_int64()
  let clip_top = surface.clip_y.to_int64()
  let clip_right = clip_left + surface.clip_w.to_int64()
  let clip_bottom = clip_top + surface.clip_h.to_int64()
  let mut ax = x0
  let mut ay = y0
  let dx = iabs(x1 - x0)
  let sx = if ax < x1 { 1 } else { -1 }
  let dy = -iabs(y1 - y0)
  let sy = if ay < y1 { 1 } else { -1 }
  let mut err = dx + dy
  let mut keep_going = true
  while keep_going {
    let mut rx0 = ax.to_int64() - half
    let mut rx1 = rx0 + thickness.to_int64()
    let mut ry0 = ay.to_int64() - half
    let mut ry1 = ry0 + thickness.to_int64()
    if rx0 < clip_left {
      rx0 = clip_left
    }
    if rx1 > clip_right {
      rx1 = clip_right
    }
    if ry0 < clip_top {
      ry0 = clip_top
    }
    if ry1 > clip_bottom {
      ry1 = clip_bottom
    }
    if rx1 > rx0 {
      let yy0 = ry0.to_int()
      let yy1 = ry1.to_int()
      let mut yy = yy0
      while yy < yy1 {
        if rx0.to_int() < min_x[yy] {
          min_x[yy] = rx0.to_int()
        }
        if rx1.to_int() > max_x[yy] {
          max_x[yy] = rx1.to_int()
        }
        yy += 1
      }
    }
    if ax == x1 && ay == y1 {
      keep_going = false
    } else {
      let e2 = 2 * err
      if e2 >= dy {
        err += dy
        ax += sx
      }
      if e2 <= dx {
        err += dx
        ay += sy
      }
    }
  }
  let mut yy = surface.clip_y
  while yy < surface.clip_y + surface.clip_h {
    if max_x[yy] >= min_x[yy] {
      surface.fill_rect(min_x[yy], yy, max_x[yy] - min_x[yy], 1, color)
    }
    yy += 1
  }
}

///|
pub fn draw_line_thick(
  surface : Surface,
  x0 : Int32,
  y0 : Int32,
  x1 : Int32,
  y1 : Int32,
  color : Int32,
  thickness : Int32,
) -> Unit {
  if surface.clip_w <= 0 || surface.clip_h <= 0 {
    return
  }
  let t = if thickness < 1 { 1 } else { thickness }
  let dx_abs = i64_abs(x1.to_int64() - x0.to_int64())
  let dy_abs = i64_abs(y1.to_int64() - y0.to_int64())
  let major = if dx_abs > dy_abs { dx_abs } else { dy_abs }
  let visible_span = surface.width.to_int64() + surface.height.to_int64() + 1L
  let long_line = major > 4L * visible_span
  // Keep the established Bresenham phase for ordinary segments. Only long or
  // oversized brushes need geometric pre-clipping to bound the workload.
  if t == 1 && !long_line {
    draw_line_bresenham(surface, x0, y0, x1, y1, color)
    return
  }
  if t > 1 && !long_line && t.to_int64() <= 2L * visible_span {
    draw_line_thick_spans(surface, x0, y0, x1, y1, color, t)
    return
  }
  let half = (t / 2).to_int64()
  let left = surface.clip_x.to_int64() - (t.to_int64() - 1L - half)
  let top = surface.clip_y.to_int64() - (t.to_int64() - 1L - half)
  let right = surface.clip_x.to_int64() + surface.clip_w.to_int64() - 1L + half
  let bottom = surface.clip_y.to_int64() + surface.clip_h.to_int64() - 1L + half
  match clip_line_to_rect(x0, y0, x1, y1, left, top, right, bottom) {
    None => ()
    Some((ax0, ay0, ax1, ay1)) =>
      if t == 1 {
        draw_line_bresenham(
          surface,
          ax0.to_int(),
          ay0.to_int(),
          ax1.to_int(),
          ay1.to_int(),
          color,
        )
      } else {
        draw_line_thick_scanline(surface, x0, y0, x1, y1, color, t)
      }
  }
}
