///|
/// A clipped, alpha-blended RGBA pixel framebuffer (0xAABBGGRR per pixel).
pub struct Surface {
  width : Int32
  height : Int32
  pixels : FixedArray[Int32]
  mut clip_x : Int32
  mut clip_y : Int32
  mut clip_w : Int32
  mut clip_h : Int32
}

///|
fn Surface::empty() -> Surface {
  {
    width: 0,
    height: 0,
    pixels: FixedArray::make(0, 0),
    clip_x: 0,
    clip_y: 0,
    clip_w: 0,
    clip_h: 0,
  }
}

///|
/// Construct a surface only when its checked pixel area is within budget.
pub fn Surface::try_new(width : Int32, height : Int32) -> Surface? {
  match pixel_area(width, height) {
    Some(pixel_count) =>
      Some({
        width,
        height,
        pixels: FixedArray::make(pixel_count, 0),
        clip_x: 0,
        clip_y: 0,
        clip_w: width,
        clip_h: height,
      })
    None => None
  }
}

///|
/// Compatibility constructor. Invalid or over-budget dimensions produce an
/// empty 0 x 0 surface instead of allocating a wrapped or excessive buffer.
pub fn Surface::new(width : Int32, height : Int32) -> Surface {
  match Surface::try_new(width, height) {
    Some(surface) => surface
    None => Surface::empty()
  }
}

///|
pub fn Surface::set_clip(
  self : Surface,
  x : Int32,
  y : Int32,
  w : Int32,
  h : Int32,
) -> Unit {
  let x0 = if x < 0 { 0 } else { x }
  let y0 = if y < 0 { 0 } else { y }
  let x1 = if x + w > self.width { self.width } else { x + w }
  let y1 = if y + h > self.height { self.height } else { y + h }
  self.clip_x = x0
  self.clip_y = y0
  self.clip_w = if x1 > x0 { x1 - x0 } else { 0 }
  self.clip_h = if y1 > y0 { y1 - y0 } else { 0 }
}

///|
pub fn Surface::reset_clip(self : Surface) -> Unit {
  self.clip_x = 0
  self.clip_y = 0
  self.clip_w = self.width
  self.clip_h = self.height
}

///|
pub fn Surface::in_clip(self : Surface, x : Int32, y : Int32) -> Bool {
  x >= self.clip_x &&
  y >= self.clip_y &&
  x < self.clip_x + self.clip_w &&
  y < self.clip_y + self.clip_h
}

///|
pub fn Surface::clear(self : Surface, color : Int32) -> Unit {
  for i in 0..<self.pixels.length() {
    self.pixels[i] = color
  }
}

///|
/// Clear only the requested rectangle (clamped to the surface bounds). Used
/// by outlined composites to reuse scratch buffers without wiping the frame.
pub fn Surface::clear_rect(
  self : Surface,
  x : Int32,
  y : Int32,
  w : Int32,
  h : Int32,
  color : Int32,
) -> Unit {
  if w <= 0 || h <= 0 {
    return
  }
  let x0 = if x < 0 { 0 } else { x }
  let y0 = if y < 0 { 0 } else { y }
  let x1 = if x + w > self.width { self.width } else { x + w }
  let y1 = if y + h > self.height { self.height } else { y + h }
  for yy in y0..<y1 {
    let row = yy * self.width
    for xx in x0..<x1 {
      self.pixels[row + xx] = color
    }
  }
}

///|
pub fn Surface::get_pixel(self : Surface, x : Int32, y : Int32) -> Int32 {
  if x < 0 || y < 0 || x >= self.width || y >= self.height {
    return TRANSPARENT
  }
  self.pixels[y * self.width + x]
}

///|
pub fn Surface::set_pixel(
  self : Surface,
  x : Int32,
  y : Int32,
  color : Int32,
) -> Unit {
  if !self.in_clip(x, y) {
    return
  }
  let i = y * self.width + x
  self.pixels[i] = blend(color, self.pixels[i])
}

///|
/// Set a pixel with a known-opaque colour (skips the blend completely).
pub fn Surface::set_opaque(
  self : Surface,
  x : Int32,
  y : Int32,
  color : Int32,
) -> Unit {
  if !self.in_clip(x, y) {
    return
  }
  self.pixels[y * self.width + x] = color
}

///|
pub fn Surface::fill_rect(
  self : Surface,
  x : Int32,
  y : Int32,
  w : Int32,
  h : Int32,
  color : Int32,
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
  let cx0 = if x0 > self.clip_x { x0 } else { self.clip_x }
  let cy0 = if y0 > self.clip_y { y0 } else { self.clip_y }
  let cx1 = if x0 + ww < self.clip_x + self.clip_w {
    x0 + ww
  } else {
    self.clip_x + self.clip_w
  }
  let cy1 = if y0 + hh < self.clip_y + self.clip_h {
    y0 + hh
  } else {
    self.clip_y + self.clip_h
  }
  if cx1 <= cx0 || cy1 <= cy0 {
    return
  }
  if alpha_of(color) == 255 {
    for yy in cy0..<cy1 {
      for xx in cx0..<cx1 {
        self.pixels[yy * self.width + xx] = color
      }
    }
  } else if alpha_of(color) != 0 {
    for yy in cy0..<cy1 {
      for xx in cx0..<cx1 {
        let i = yy * self.width + xx
        self.pixels[i] = blend(color, self.pixels[i])
      }
    }
  }
}

///|
/// Alpha-blit a whole surface onto another (same top-left origin, clipped to
/// the smaller intersection). Transparent source pixels are skipped.
pub fn blit_surface(dst : Surface, src : Surface) -> Unit {
  let w = if dst.width < src.width { dst.width } else { src.width }
  let h = if dst.height < src.height { dst.height } else { src.height }
  let x0 = if dst.clip_x > 0 { dst.clip_x } else { 0 }
  let y0 = if dst.clip_y > 0 { dst.clip_y } else { 0 }
  let x1 = if dst.clip_x + dst.clip_w < w { dst.clip_x + dst.clip_w } else { w }
  let y1 = if dst.clip_y + dst.clip_h < h { dst.clip_y + dst.clip_h } else { h }
  for y in y0..<y1 {
    let src_row = y * src.width
    let dst_row = y * dst.width
    for x in x0..<x1 {
      let c = src.pixels[src_row + x]
      if alpha_of(c) != 0 {
        let index = dst_row + x
        dst.pixels[index] = blend(c, dst.pixels[index])
      }
    }
  }
}

///|
/// Rect-limited alpha-blit: identical to `blit_surface` inside
/// `[x, x+w) x [y, y+h)` (clamped to the surface intersection and dst clip)
/// without visiting the rest of the frame.
pub fn blit_surface_rect(
  dst : Surface,
  src : Surface,
  x : Int32,
  y : Int32,
  w : Int32,
  h : Int32,
) -> Unit {
  if w <= 0 || h <= 0 {
    return
  }
  let wmax = if dst.width < src.width { dst.width } else { src.width }
  let hmax = if dst.height < src.height { dst.height } else { src.height }
  let clip_x0 = if dst.clip_x > 0 { dst.clip_x } else { 0 }
  let clip_y0 = if dst.clip_y > 0 { dst.clip_y } else { 0 }
  let clip_x1 = if dst.clip_x + dst.clip_w < wmax {
    dst.clip_x + dst.clip_w
  } else {
    wmax
  }
  let clip_y1 = if dst.clip_y + dst.clip_h < hmax {
    dst.clip_y + dst.clip_h
  } else {
    hmax
  }
  let rx0 = if x < 0 { 0 } else { x }
  let ry0 = if y < 0 { 0 } else { y }
  let rx1 = if x + w > wmax { wmax } else { x + w }
  let ry1 = if y + h > hmax { hmax } else { y + h }
  let x0 = if rx0 > clip_x0 { rx0 } else { clip_x0 }
  let y0 = if ry0 > clip_y0 { ry0 } else { clip_y0 }
  let x1 = if rx1 < clip_x1 { rx1 } else { clip_x1 }
  let y1 = if ry1 < clip_y1 { ry1 } else { clip_y1 }
  if x1 <= x0 || y1 <= y0 {
    return
  }
  for yy in y0..<y1 {
    let src_row = yy * src.width
    let dst_row = yy * dst.width
    for xx in x0..<x1 {
      let c = src.pixels[src_row + xx]
      if alpha_of(c) != 0 {
        let index = dst_row + xx
        dst.pixels[index] = blend(c, dst.pixels[index])
      }
    }
  }
}

///|
/// Trace a 1-pixel outline around every non-transparent pixel, in place.
/// Outline candidates are collected before painting, so the ring never
/// cascades into a second pixel of thickness.
pub fn outline_surface(src : Surface, color : Int32) -> Unit {
  let w = src.width
  let h = src.height
  let pixels = src.pixels
  let mut min_x = w
  let mut min_y = h
  let mut max_x = -1
  let mut max_y = -1
  for y in 0..<h {
    let row = y * w
    for x in 0..<w {
      if alpha_of(pixels[row + x]) != 0 {
        if x < min_x {
          min_x = x
        }
        if x > max_x {
          max_x = x
        }
        if y < min_y {
          min_y = y
        }
        if y > max_y {
          max_y = y
        }
      }
    }
  }
  if max_x < 0 {
    return
  }
  let x0 = if min_x > 0 { min_x - 1 } else { 0 }
  let y0 = if min_y > 0 { min_y - 1 } else { 0 }
  let x1 = if max_x + 1 < w { max_x + 2 } else { w }
  let y1 = if max_y + 1 < h { max_y + 2 } else { h }
  let spots : Array[Int32] = []
  for y in y0..<y1 {
    for x in x0..<x1 {
      if alpha_of(pixels[y * w + x]) != 0 {
        continue
      }
      let up = y > 0 && alpha_of(pixels[(y - 1) * w + x]) != 0
      let down = y + 1 < h && alpha_of(pixels[(y + 1) * w + x]) != 0
      let left = x > 0 && alpha_of(pixels[y * w + x - 1]) != 0
      let right = x + 1 < w && alpha_of(pixels[y * w + x + 1]) != 0
      if up || down || left || right {
        spots.push(x | (y << 16))
      }
    }
  }
  let mut i = 0
  while i < spots.length() {
    let p = spots[i]
    src.set_opaque(p & 0xFFFF, p >> 16, color)
    i += 1
  }
}

///|
/// Region-limited outline: identical to `outline_surface` when every
/// non-transparent pixel lies inside the given rectangle (scan clamped to the
/// surface bounds), but never scans outside that rectangle. The traced ring
/// still uses the same 1px 4-neighbour rule over the tight bounding box.
pub fn outline_surface_rect(
  src : Surface,
  color : Int32,
  x : Int32,
  y : Int32,
  w : Int32,
  h : Int32,
) -> Unit {
  let wsrc = src.width
  let hsrc = src.height
  if w <= 0 || h <= 0 || wsrc <= 0 || hsrc <= 0 {
    return
  }
  let scan_x0 = if x < 0 { 0 } else { x }
  let scan_y0 = if y < 0 { 0 } else { y }
  let scan_x1 = if x + w > wsrc { wsrc } else { x + w }
  let scan_y1 = if y + h > hsrc { hsrc } else { y + h }
  if scan_x1 <= scan_x0 || scan_y1 <= scan_y0 {
    return
  }
  let pixels = src.pixels
  let mut min_x = wsrc
  let mut min_y = hsrc
  let mut max_x = -1
  let mut max_y = -1
  for yy in scan_y0..<scan_y1 {
    let row = yy * wsrc
    for xx in scan_x0..<scan_x1 {
      if alpha_of(pixels[row + xx]) != 0 {
        if xx < min_x {
          min_x = xx
        }
        if xx > max_x {
          max_x = xx
        }
        if yy < min_y {
          min_y = yy
        }
        if yy > max_y {
          max_y = yy
        }
      }
    }
  }
  if max_x < 0 {
    return
  }
  // Pixels outside the scanned rectangle are treated as transparent: callers
  // only clear this region, so stale scratch pixels beyond it must never
  // become outline neighbours or the frame would depend on prior draws.
  let x0 = if min_x - 1 > scan_x0 { min_x - 1 } else { scan_x0 }
  let y0 = if min_y - 1 > scan_y0 { min_y - 1 } else { scan_y0 }
  let x1 = if max_x + 2 < scan_x1 { max_x + 2 } else { scan_x1 }
  let y1 = if max_y + 2 < scan_y1 { max_y + 2 } else { scan_y1 }
  let spots : Array[Int32] = []
  for yy in y0..<y1 {
    for xx in x0..<x1 {
      if alpha_of(pixels[yy * wsrc + xx]) != 0 {
        continue
      }
      let up = yy > scan_y0 && alpha_of(pixels[(yy - 1) * wsrc + xx]) != 0
      let down = yy + 1 < scan_y1 && alpha_of(pixels[(yy + 1) * wsrc + xx]) != 0
      let left = xx > scan_x0 && alpha_of(pixels[yy * wsrc + xx - 1]) != 0
      let right = xx + 1 < scan_x1 && alpha_of(pixels[yy * wsrc + xx + 1]) != 0
      if up || down || left || right {
        spots.push(xx | (yy << 16))
      }
    }
  }
  let mut i = 0
  while i < spots.length() {
    let p = spots[i]
    src.set_opaque(p & 0xFFFF, p >> 16, color)
    i += 1
  }
}
