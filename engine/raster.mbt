///|
/// Integer raster primitives: lines, rectangles, circles, ellipses, polygons,
/// flood fill and ordered dithering.

///|
pub fn stroke_rect(
  surface : Surface,
  x : Int32,
  y : Int32,
  w : Int32,
  h : Int32,
  color : Int32,
  thickness : Int32,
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
  let t = if thickness < 1 { 1 } else { thickness }
  if ww <= 0 || hh <= 0 {
    return
  }
  let tw = if t < ww { t } else { ww }
  let th = if t < hh { t } else { hh }
  // Disjoint bands: top, bottom, then the middle left/right sides. Each
  // pixel of the rectangle border is blended at most once.
  surface.fill_rect(x0, y0, ww, th, color)
  let bottom_start = if hh - t > th { hh - t } else { th }
  if bottom_start < hh {
    surface.fill_rect(x0, y0 + bottom_start, ww, hh - bottom_start, color)
  }
  if bottom_start > th {
    let mid_h = bottom_start - th
    surface.fill_rect(x0, y0 + th, tw, mid_h, color)
    let right_start = if ww - t > tw { ww - t } else { tw }
    if right_start < ww {
      surface.fill_rect(
        x0 + right_start,
        y0 + th,
        ww - right_start,
        mid_h,
        color,
      )
    }
  }
}

///|
fn plot8(
  surface : Surface,
  cx : Int32,
  cy : Int32,
  x : Int32,
  y : Int32,
  color : Int32,
) -> Unit {
  // Symmetric octant points collapse onto the axes / diagonals for x == 0,
  // y == 0 or x == y; skip those duplicates so each pixel blends once.
  surface.set_pixel(cx + x, cy + y, color)
  if x != 0 {
    surface.set_pixel(cx - x, cy + y, color)
  }
  if y != 0 {
    surface.set_pixel(cx + x, cy - y, color)
  }
  if x != 0 && y != 0 {
    surface.set_pixel(cx - x, cy - y, color)
  }
  if x != y {
    surface.set_pixel(cx + y, cy + x, color)
    if y != 0 {
      surface.set_pixel(cx - y, cy + x, color)
    }
    if x != 0 {
      surface.set_pixel(cx + y, cy - x, color)
    }
    if x != 0 && y != 0 {
      surface.set_pixel(cx - y, cy - x, color)
    }
  }
}

///|
pub fn draw_circle(
  surface : Surface,
  cx : Int32,
  cy : Int32,
  r : Int32,
  color : Int32,
  fill : Bool,
) -> Unit {
  if r < 0 {
    return
  }
  if fill {
    let rr = (r * r).to_double()
    for dy in -r..<=r {
      let dx = (rr - (dy * dy).to_double()).sqrt().to_int()
      surface.fill_rect(cx - dx, cy + dy, 2 * dx + 1, 1, color)
    }
    return
  }
  let mut x = r
  let mut y = 0
  let mut err = 1 - r
  while x >= y {
    plot8(surface, cx, cy, x, y, color)
    y += 1
    if err < 0 {
      err += 2 * y + 1
    } else {
      x -= 1
      err += 2 * (y - x) + 1
    }
  }
}

///|
pub fn draw_ellipse(
  surface : Surface,
  cx : Int32,
  cy : Int32,
  rx : Int32,
  ry : Int32,
  color : Int32,
  fill : Bool,
) -> Unit {
  if rx < 0 || ry < 0 {
    return
  }
  let cx64 = cx.to_int64()
  let cy64 = cy.to_int64()
  let bounds = visible_rect_bounds(
    surface,
    cx64 - rx.to_int64(),
    cy64 - ry.to_int64(),
    cx64 + rx.to_int64() + 1L,
    cy64 + ry.to_int64() + 1L,
  )
  match bounds {
    None => return
    Some(rect) =>
      if fill {
        let mut yy = rect.y0
        while yy < rect.y1 {
          let dy = yy.to_int64() - cy64
          let t = if ry == 0 { 0.0 } else { dy.to_double() / ry.to_double() }
          let mut q = 1.0 - t * t
          if q < 0.0 {
            q = 0.0
          }
          let dx = @math.floor(rx.to_double() * q.sqrt()).to_int64()
          match
            visible_rect_bounds(
              surface,
              cx64 - dx,
              yy.to_int64(),
              cx64 + dx + 1L,
              yy.to_int64() + 1L,
            ) {
            None => ()
            Some(row) =>
              surface.fill_rect(row.x0, yy, row.x1 - row.x0, 1, color)
          }
          yy += 1
        }
        return
      }
  }
  if rx == 0 && ry == 0 {
    surface.set_pixel(cx, cy, color)
    return
  }
  if rx == 0 {
    draw_line(surface, cx, cy - ry, cx, cy + ry, color)
    return
  }
  if ry == 0 {
    draw_line(surface, cx - rx, cy, cx + rx, cy, color)
    return
  }
  let rx2 = (rx * rx).to_double()
  let ry2 = (ry * ry).to_double()
  let mut x = 0
  let mut y = ry
  let mut px = 0.0
  let mut py = 2.0 * rx2 * ry.to_double()
  let mut p = ry2 - rx2 * ry.to_double() + 0.25 * rx2
  fn plot4(x : Int32, y : Int32) -> Unit {
    surface.set_pixel(cx + x, cy + y, color)
    if x != 0 {
      surface.set_pixel(cx - x, cy + y, color)
    }
    if y != 0 {
      surface.set_pixel(cx + x, cy - y, color)
    }
    if x != 0 && y != 0 {
      surface.set_pixel(cx - x, cy - y, color)
    }
  }
  plot4(x, y)
  while px < py {
    x += 1
    px += 2.0 * ry2
    if p < 0.0 {
      p += ry2 + px
    } else {
      y -= 1
      py -= 2.0 * rx2
      p += ry2 + px - py
    }
    plot4(x, y)
  }
  let xf = x.to_double()
  let yf = y.to_double()
  p = ry2 * (xf + 0.5) * (xf + 0.5) + rx2 * (yf - 1.0) * (yf - 1.0) - rx2 * ry2
  while y > 0 {
    y -= 1
    py -= 2.0 * rx2
    if p > 0.0 {
      p += rx2 - py
    } else {
      x += 1
      px += 2.0 * ry2
      p += rx2 - py + px
    }
    plot4(x, y)
  }
}

///|
/// Scanline flood fill (explicit stack, no recursion). Respects the clip rect.
pub fn flood_fill(
  surface : Surface,
  x : Int32,
  y : Int32,
  color : Int32,
) -> Unit {
  if !surface.in_clip(x, y) {
    return
  }
  let target = surface.get_pixel(x, y)
  // If blending the fill colour onto the target leaves the target unchanged
  // (identical colour, transparent fill, or a same-RGB translucent fill over
  // an opaque target), the scanline writes would never advance and the
  // frontier would keep re-pushing the same pixels. Bail out up front.
  let effective = blend(color, target)
  if target == color || effective == target {
    return
  }
  let w = surface.width
  let cl = surface.clip_x
  let ct = surface.clip_y
  let cr = cl + surface.clip_w
  let cb = ct + surface.clip_h
  let data = surface.pixels
  let stack : Array[Int32] = []
  stack.push(x)
  stack.push(y)
  let mut sp = 2
  while sp > 0 {
    sp -= 2
    let cx = stack[sp]
    let cy = stack[sp + 1]
    if cx < cl || cx >= cr || cy < ct || cy >= cb {
      continue
    }
    if data[cy * w + cx] != target {
      continue
    }
    let mut lx = cx
    let mut rx = cx
    while lx > cl && data[cy * w + lx - 1] == target {
      lx -= 1
    }
    while rx + 1 < cr && data[cy * w + rx + 1] == target {
      rx += 1
    }
    let mut xx = lx
    while xx <= rx {
      let index = cy * w + xx
      data[index] = blend(color, data[index])
      xx += 1
    }
    let mut ny = cy - 1
    while ny <= cy + 1 {
      if ny >= ct && ny < cb && ny != cy {
        let mut sx = lx
        while sx <= rx {
          if data[ny * w + sx] == target {
            if sp >= stack.length() {
              stack.push(sx)
              stack.push(ny)
            } else {
              stack[sp] = sx
              stack[sp + 1] = ny
            }
            sp += 2
            while sx + 1 <= rx && data[ny * w + sx + 1] == target {
              sx += 1
            }
          }
          sx += 1
        }
      }
      ny += 2
    }
  }
}

///|
/// Draw a Bayer 4x4 ordered-dither pattern at coverage `level` (0..1).
pub fn dither_rect(
  surface : Surface,
  x : Int32,
  y : Int32,
  w : Int32,
  h : Int32,
  color : Int32,
  level : Double,
) -> Unit {
  let bayer : Array[Int32] = [
    0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5,
  ]
  let mut threshold = round_int(level * 16.0)
  if threshold < 0 {
    threshold = 0
  }
  if threshold > 16 {
    threshold = 16
  }
  if threshold == 0 {
    return
  }
  let x0 = if x < surface.clip_x { surface.clip_x } else { x }
  let mut y0 = if y < surface.clip_y { surface.clip_y } else { y }
  let x1 = if x + w > surface.clip_x + surface.clip_w {
    surface.clip_x + surface.clip_w
  } else {
    x + w
  }
  let y1 = if y + h > surface.clip_y + surface.clip_h {
    surface.clip_y + surface.clip_h
  } else {
    y + h
  }
  while y0 < y1 {
    let mut px = x0
    while px < x1 {
      let b = bayer[(y0 & 3) * 4 + (px & 3)]
      if b < threshold {
        surface.set_pixel(px, y0, color)
      }
      px += 1
    }
    y0 += 1
  }
}
