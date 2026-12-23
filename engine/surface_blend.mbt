///|
/// Blend-mode pixel operations kept separate from the core framebuffer so the
/// hot normal-alpha path stays small and readable.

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
  let alpha = alpha_of(color)
  if alpha == 0 {
    return
  }
  let width = self.width
  if mode == BLEND_NORMAL && alpha == 255 {
    for yy in cy0..<cy1 {
      let base = yy * width
      for xx in cx0..<cx1 {
        self.pixels[base + xx] = color
      }
    }
  } else {
    for yy in cy0..<cy1 {
      let base = yy * width
      for xx in cx0..<cx1 {
        let i = base + xx
        self.pixels[i] = if mode == BLEND_NORMAL {
          blend(color, self.pixels[i])
        } else {
          blend_with_mode(color, self.pixels[i], mode)
        }
      }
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
  let sx0 = if dst.clip_x - x > 0 { dst.clip_x - x } else { 0 }
  let sy0 = if dst.clip_y - y > 0 { dst.clip_y - y } else { 0 }
  let sx1 = if dst.clip_x + dst.clip_w - x < src.width {
    dst.clip_x + dst.clip_w - x
  } else {
    src.width
  }
  let sy1 = if dst.clip_y + dst.clip_h - y < src.height {
    dst.clip_y + dst.clip_h - y
  } else {
    src.height
  }
  if sx1 <= sx0 || sy1 <= sy0 {
    return
  }
  let src_width = src.width
  let dst_width = dst.width
  for sy in sy0..<sy1 {
    let src_base = sy * src_width
    let dst_base = (y + sy) * dst_width + x
    for sx in sx0..<sx1 {
      let c = src.pixels[src_base + sx]
      if alpha_of(c) != 0 {
        let i = dst_base + sx
        dst.pixels[i] = if mode == BLEND_NORMAL {
          blend(c, dst.pixels[i])
        } else {
          blend_with_mode(c, dst.pixels[i], mode)
        }
      }
    }
  }
}
