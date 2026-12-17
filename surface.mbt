///|
/// A clipped, alpha-blended RGBA pixel framebuffer (0xAARRGGBB per pixel).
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
pub fn Surface::new(width : Int32, height : Int32) -> Surface {
  {
    width,
    height,
    pixels: FixedArray::make(width * height, 0),
    clip_x: 0,
    clip_y: 0,
    clip_w: width,
    clip_h: height,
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
  for y in 0..<h {
    for x in 0..<w {
      let c = src.pixels[y * src.width + x]
      if alpha_of(c) != 0 {
        dst.set_pixel(x, y, c)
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
  let spots : Array[Int32] = []
  for y in 0..<h {
    for x in 0..<w {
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
/// Set one pixel using a blend mode (normal / add / multiply / screen).
pub fn Surface::set_pixel_mode(
  self : Surface,
  x : Int32,
  y : Int32,
  color : Int32,
  mode : Int32,
) -> Unit {
  if !self.in_clip(x, y) {
    return
  }
  let i = y * self.width + x
  self.pixels[i] = blend_with_mode(color, self.pixels[i], mode)
}

///|
/// Fill a rectangle with a blend mode.
pub fn Surface::fill_rect_mode(
  self : Surface,
  x : Int32,
  y : Int32,
  w : Int32,
  h : Int32,
  color : Int32,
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
  for yy in cy0..<cy1 {
    for xx in cx0..<cx1 {
      self.set_pixel_mode(xx, yy, color, mode)
    }
  }
}

///|
/// Blit a source surface at an integer offset using a blend mode. Transparent
/// source pixels are skipped.
pub fn blit_surface_mode(
  dst : Surface,
  src : Surface,
  x : Int32,
  y : Int32,
  mode : Int32,
) -> Unit {
  for sy in 0..<src.height {
    for sx in 0..<src.width {
      let c = src.pixels[sy * src.width + sx]
      if alpha_of(c) != 0 {
        dst.set_pixel_mode(x + sx, y + sy, c, mode)
      }
    }
  }
}
