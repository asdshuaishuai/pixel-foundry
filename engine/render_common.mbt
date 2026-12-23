///|
/// Draw a regular rectangular grid. The right and bottom bounds are exclusive,
/// matching the hand-written demo grids this helper replaces.
fn draw_grid(
  surface : Surface,
  x0 : Int32,
  y0 : Int32,
  x1 : Int32,
  y1 : Int32,
  step : Int32,
  color : Int32,
) -> Unit {
  if step <= 0 {
    return
  }
  let mut x = x0
  while x < x1 {
    draw_line(surface, x, y0, x, y1 - 1, color)
    x += step
  }
  let mut y = y0
  while y < y1 {
    draw_line(surface, x0, y, x1 - 1, y, color)
    y += step
  }
}

///|
/// Fill a rectangle with a multi-stop vertical gradient. Stop positions are
/// normalized to the rectangle height and colours are sampled per scanline.
fn fill_multistop_vgrad(
  surface : Surface,
  x : Int32,
  y : Int32,
  w : Int32,
  h : Int32,
  stops_t : FixedArray[Double],
  stops_c : FixedArray[Int32],
) -> Unit {
  if h <= 0 || stops_t.length() < 2 || stops_c.length() != stops_t.length() {
    return
  }
  for yy in 0..<h {
    let t = if h > 1 { yy.to_double() / (h - 1).to_double() } else { 0.0 }
    let mut index = 1
    while index < stops_t.length() - 1 && t > stops_t[index] {
      index += 1
    }
    let t0 = stops_t[index - 1]
    let t1 = stops_t[index]
    let k = clamp01((t - t0) / (t1 - t0))
    surface.fill_rect(
      x,
      y + yy,
      w,
      1,
      mix(stops_c[index - 1], stops_c[index], k),
    )
  }
}

///|
/// Inclusive pixel bounds of a drawn primitive. Outlined composites expand
/// this by one pixel for the ring and only clear/outline/blit that region,
/// keeping the frame buffer cost proportional to the entity, not the canvas.
priv struct PixelBounds {
  mut min_x : Int32
  mut min_y : Int32
  mut max_x : Int32
  mut max_y : Int32
}

///|
fn pixel_bounds_empty() -> PixelBounds {
  { min_x: 1, min_y: 1, max_x: 0, max_y: 0, }
}

///|
fn PixelBounds::is_empty(self : PixelBounds) -> Bool {
  self.max_x < self.min_x || self.max_y < self.min_y
}

///|
fn PixelBounds::add(
  self : PixelBounds,
  min_x : Int32,
  min_y : Int32,
  max_x : Int32,
  max_y : Int32,
) -> Unit {
  if min_x > max_x || min_y > max_y {
    return
  }
  if self.is_empty() {
    self.min_x = min_x
    self.min_y = min_y
    self.max_x = max_x
    self.max_y = max_y
  } else {
    if min_x < self.min_x {
      self.min_x = min_x
    }
    if min_y < self.min_y {
      self.min_y = min_y
    }
    if max_x > self.max_x {
      self.max_x = max_x
    }
    if max_y > self.max_y {
      self.max_y = max_y
    }
  }
}

///|
/// Rectangle covering `bounds` plus a 1px outline margin, clamped to the
/// surface. Returns (x, y, w, h); empty when nothing can be drawn.
fn outline_region(
  bounds : PixelBounds,
  width : Int32,
  height : Int32,
) -> (Int32, Int32, Int32, Int32) {
  if bounds.is_empty() || width <= 0 || height <= 0 {
    return (0, 0, 0, 0)
  }
  let mut x0 = bounds.min_x - 1
  if x0 < 0 {
    x0 = 0
  }
  let mut y0 = bounds.min_y - 1
  if y0 < 0 {
    y0 = 0
  }
  let mut x1 = bounds.max_x + 1
  if x1 >= width {
    x1 = width - 1
  }
  let mut y1 = bounds.max_y + 1
  if y1 >= height {
    y1 = height - 1
  }
  if x1 < x0 || y1 < y0 {
    return (0, 0, 0, 0)
  }
  (x0, y0, x1 - x0 + 1, y1 - y0 + 1)
}

///|
/// Conservative screen bounds of a scaled sprite billboard drawn at (dx, dy).
fn sprite_bounds(
  sprite : Sprite2D,
  dx : Int32,
  dy : Int32,
  scale : Int32,
) -> PixelBounds {
  let bounds = pixel_bounds_empty()
  let sc = if scale < 1 { 1 } else { scale }
  if sprite.width > 0 && sprite.height > 0 {
    bounds.add(dx, dy, dx + sprite.width * sc - 1, dy + sprite.height * sc - 1)
  }
  bounds
}

///|
/// True when two surfaces share the same pixel buffer. Outlined composites
/// must never clear/reuse their destination as scratch.
pub fn surface_alias(a : Surface, b : Surface) -> Bool {
  physical_equal(a.pixels, b.pixels)
}

///|
/// Shared region-limited outline composite used by stack, PBR, transmittance
/// and rig wrappers. The caller provides conservative bounds and a scratch draw.
fn outline_composite(
  surface : Surface,
  scratch : Surface,
  bounds : PixelBounds,
  outline_color : Int32,
  draw : (Surface) -> Unit,
) -> Unit {
  let (rx, ry, rw, rh) = outline_region(bounds, surface.width, surface.height)
  if rw <= 0 || rh <= 0 {
    return
  }
  scratch.reset_clip()
  scratch.clear_rect(rx, ry, rw, rh, TRANSPARENT)
  draw(scratch)
  outline_surface_rect(scratch, outline_color, rx, ry, rw, rh)
  blit_surface_rect(surface, scratch, rx, ry, rw, rh)
}
