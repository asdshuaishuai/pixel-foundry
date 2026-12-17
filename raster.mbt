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
pub fn draw_line_thick(
  surface : Surface,
  x0 : Int32,
  y0 : Int32,
  x1 : Int32,
  y1 : Int32,
  color : Int32,
  thickness : Int32,
) -> Unit {
  let mut ax = x0
  let mut ay = y0
  let dx = iabs(x1 - x0)
  let sx = if ax < x1 { 1 } else { -1 }
  let dy = -iabs(y1 - y0)
  let sy = if ay < y1 { 1 } else { -1 }
  let t = if thickness < 1 { 1 } else { thickness }
  let mut err = dx + dy
  stamp(surface, ax, ay, color, t)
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
    stamp(surface, ax, ay, color, t)
  }
}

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
  surface.fill_rect(x0, y0, ww, t, color)
  surface.fill_rect(x0, y0 + hh - t, ww, t, color)
  surface.fill_rect(x0, y0, t, hh, color)
  surface.fill_rect(x0 + ww - t, y0, t, hh, color)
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
  surface.set_pixel(cx + x, cy + y, color)
  surface.set_pixel(cx - x, cy + y, color)
  surface.set_pixel(cx + x, cy - y, color)
  surface.set_pixel(cx - x, cy - y, color)
  surface.set_pixel(cx + y, cy + x, color)
  surface.set_pixel(cx - y, cy + x, color)
  surface.set_pixel(cx + y, cy - x, color)
  surface.set_pixel(cx - y, cy - x, color)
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
  if fill {
    for dy in -ry..<=ry {
      let t = if ry == 0 { 0.0 } else { dy.to_double() / ry.to_double() }
      let dx = @math.floor(rx.to_double() * (1.0 - t * t).sqrt()).to_int()
      surface.fill_rect(cx - dx, cy + dy, 2 * dx + 1, 1, color)
    }
    return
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
    surface.set_pixel(cx - x, cy + y, color)
    surface.set_pixel(cx + x, cy - y, color)
    surface.set_pixel(cx - x, cy - y, color)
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
/// Flat `pts` holds x,y pairs. Even-odd scanline fill + stroked edges.
pub fn draw_polygon(
  surface : Surface,
  pts : FixedArray[Int32],
  color : Int32,
  fill : Bool,
) -> Unit {
  let n = pts.length() / 2
  if n < 2 {
    return
  }
  if fill && n >= 3 {
    let mut min_y = pts[1]
    let mut max_y = pts[1]
    for i in 0..<n {
      let py = pts[i * 2 + 1]
      if py < min_y {
        min_y = py
      }
      if py > max_y {
        max_y = py
      }
    }
    let mut y = min_y
    while y < max_y {
      let yc = y.to_double() + 0.5
      let xs : Array[Double] = []
      for i in 0..<n {
        let j = if i + 1 == n { 0 } else { i + 1 }
        let x1 = pts[i * 2].to_double()
        let y1 = pts[i * 2 + 1].to_double()
        let x2 = pts[j * 2].to_double()
        let y2 = pts[j * 2 + 1].to_double()
        if (y1 <= yc && y2 > yc) || (y2 <= yc && y1 > yc) {
          let t = (yc - y1) / (y2 - y1)
          xs.push(x1 + (x2 - x1) * t)
        }
      }
      let m = xs.length()
      for i in 1..<m {
        let v = xs[i]
        let mut j = i - 1
        while j >= 0 && xs[j] > v {
          xs[j + 1] = xs[j]
          j -= 1
        }
        xs[j + 1] = v
      }
      let mut i = 0
      while i + 1 < m {
        let sx = @math.ceil(xs[i] - 0.5).to_int()
        let ex = @math.floor(xs[i + 1] - 0.5).to_int()
        if ex >= sx {
          surface.fill_rect(sx, y, ex - sx + 1, 1, color)
        }
        i += 2
      }
      y += 1
    }
  }
  for i in 0..<n {
    let j = if i + 1 == n { 0 } else { i + 1 }
    draw_line(
      surface,
      pts[i * 2],
      pts[i * 2 + 1],
      pts[j * 2],
      pts[j * 2 + 1],
      color,
    )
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
  if target == color {
    return
  }
  let w = surface.width
  let cl = surface.clip_x
  let ct = surface.clip_y
  let cr = cl + surface.clip_w
  let cb = ct + surface.clip_h
  let data = surface.pixels
  let stack = FixedArray::make(w * surface.height * 2 + 8, 0)
  let mut sp = 0
  stack[sp] = x
  stack[sp + 1] = y
  sp += 2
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
      surface.set_pixel(xx, cy, color)
      xx += 1
    }
    let mut ny = cy - 1
    while ny <= cy + 1 {
      if ny >= ct && ny < cb && ny != cy {
        let mut sx = lx
        while sx <= rx {
          if data[ny * w + sx] == target {
            stack[sp] = sx
            stack[sp + 1] = ny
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
