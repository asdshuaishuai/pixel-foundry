///|
/// Polygon rasterization with a shared coverage mask: even-odd scanline fill
/// and Bresenham edges collapse into one mask so translucent polygons blend
/// each pixel exactly once.

///|
fn mark_mask_pixel(
  mask : FixedArray[Bool],
  bx : Int32,
  by : Int32,
  bw : Int32,
  bh : Int32,
  x : Int32,
  y : Int32,
) -> Unit {
  let lx = x - bx
  let ly = y - by
  if lx >= 0 && ly >= 0 && lx < bw && ly < bh {
    mask[ly * bw + lx] = true
  }
}

///|
/// Bresenham line pixel marking (same stepping as `draw_line`) into a
/// polygon coverage mask.
fn mark_mask_line(
  mask : FixedArray[Bool],
  bx : Int32,
  by : Int32,
  bw : Int32,
  bh : Int32,
  x0 : Int32,
  y0 : Int32,
  x1 : Int32,
  y1 : Int32,
) -> Unit {
  let mut ax = x0
  let mut ay = y0
  let dx = iabs(x1 - x0)
  let sx = if ax < x1 { 1 } else { -1 }
  let dy = -iabs(y1 - y0)
  let sy = if ay < y1 { 1 } else { -1 }
  let mut err = dx + dy
  mark_mask_pixel(mask, bx, by, bw, bh, ax, ay)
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
    mark_mask_pixel(mask, bx, by, bw, bh, ax, ay)
  }
}

///|
/// Flat `pts` holds x,y pairs. Even-odd scanline fill + stroked edges. Both
/// fill and stroke share one coverage mask, so every pixel blends exactly
/// once; a two-point polygon strokes its single edge only once.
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
  let clip_x0 = surface.clip_x
  let clip_y0 = surface.clip_y
  let clip_x1 = surface.clip_x + surface.clip_w
  let clip_y1 = surface.clip_y + surface.clip_h
  if clip_x1 <= clip_x0 || clip_y1 <= clip_y0 {
    return
  }
  let mut vmin_x = pts[0]
  let mut vmax_x = pts[0]
  let mut vmin_y = pts[1]
  let mut vmax_y = pts[1]
  for i in 0..<n {
    let px = pts[i * 2]
    let py = pts[i * 2 + 1]
    if px < vmin_x {
      vmin_x = px
    }
    if px > vmax_x {
      vmax_x = px
    }
    if py < vmin_y {
      vmin_y = py
    }
    if py > vmax_y {
      vmax_y = py
    }
  }
  let bx0 = if vmin_x > clip_x0 { vmin_x } else { clip_x0 }
  let by0 = if vmin_y > clip_y0 { vmin_y } else { clip_y0 }
  let bx1 = if vmax_x + 1 < clip_x1 { vmax_x + 1 } else { clip_x1 }
  let by1 = if vmax_y + 1 < clip_y1 { vmax_y + 1 } else { clip_y1 }
  let bw = bx1 - bx0
  let bh = by1 - by0
  if bw <= 0 || bh <= 0 {
    return
  }
  let mask = FixedArray::make(bw * bh, false)
  if fill && n >= 3 {
    let mut y = by0
    while y < by1 {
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
          let mx0 = if sx > bx0 { sx } else { bx0 }
          let mx1 = if ex < bx1 - 1 { ex } else { bx1 - 1 }
          if mx1 >= mx0 {
            let row = (y - by0) * bw
            for xx in mx0..<=mx1 {
              mask[row + xx - bx0] = true
            }
          }
        }
        i += 2
      }
      y += 1
    }
  }
  if n == 2 {
    mark_mask_line(mask, bx0, by0, bw, bh, pts[0], pts[1], pts[2], pts[3])
  } else {
    for i in 0..<n {
      let j = if i + 1 == n { 0 } else { i + 1 }
      mark_mask_line(
        mask,
        bx0,
        by0,
        bw,
        bh,
        pts[i * 2],
        pts[i * 2 + 1],
        pts[j * 2],
        pts[j * 2 + 1],
      )
    }
  }
  for ly in 0..<bh {
    let row = ly * bw
    let yy = by0 + ly
    for lx in 0..<bw {
      if mask[row + lx] {
        surface.set_pixel(bx0 + lx, yy, color)
      }
    }
  }
}
