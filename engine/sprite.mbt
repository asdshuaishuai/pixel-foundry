///|
/// A 2D RGBA sprite (0xAABBGGRR pixels) with alpha, flips and integer-scaled blitting.
pub struct Sprite2D {
  width : Int32
  height : Int32
  pixels : FixedArray[Int32]
}

///|
fn Sprite2D::empty() -> Sprite2D {
  { width: 0, height: 0, pixels: FixedArray::make(0, 0), }
}

///|
fn Sprite2D::try_new(width : Int32, height : Int32) -> Sprite2D? {
  match pixel_area(width, height) {
    Some(pixel_count) =>
      Some({ width, height, pixels: FixedArray::make(pixel_count, 0), })
    None => None
  }
}

///|
/// Compatibility constructor. Invalid or over-budget dimensions produce an
/// empty 0 x 0 sprite instead of allocating a wrapped or excessive buffer.
pub fn Sprite2D::new(width : Int32, height : Int32) -> Sprite2D {
  match Sprite2D::try_new(width, height) {
    Some(sprite) => sprite
    None => Sprite2D::empty()
  }
}

///|
pub fn Sprite2D::from_surface(surface : Surface) -> Sprite2D {
  match Sprite2D::try_new(surface.width, surface.height) {
    Some(sp) => {
      for i in 0..<surface.pixels.length() {
        sp.pixels[i] = surface.pixels[i]
      }
      sp
    }
    None => Sprite2D::empty()
  }
}

///|
pub fn Sprite2D::get(self : Sprite2D, x : Int32, y : Int32) -> Int32 {
  if x < 0 || y < 0 || x >= self.width || y >= self.height {
    return TRANSPARENT
  }
  self.pixels[y * self.width + x]
}

///|
pub fn Sprite2D::set(
  self : Sprite2D,
  x : Int32,
  y : Int32,
  color : Int32,
) -> Unit {
  if x >= 0 && y >= 0 && x < self.width && y < self.height {
    self.pixels[y * self.width + x] = color
  }
}

///|
/// Blit a sprite at integer top-left (x,y), nearest-neighbour integer scale, optional flips.
pub fn draw_sprite(
  surface : Surface,
  sprite : Sprite2D,
  x : Int32,
  y : Int32,
  scale : Int32,
  flip_x : Bool,
  flip_y : Bool,
) -> Unit {
  let s = if scale < 1 { 1 } else { scale }
  let w = sprite.width
  let h = sprite.height
  let x0 = if x > surface.clip_x { x } else { surface.clip_x }
  let y0 = if y > surface.clip_y { y } else { surface.clip_y }
  let x1 = if x + w * s < surface.clip_x + surface.clip_w {
    x + w * s
  } else {
    surface.clip_x + surface.clip_w
  }
  let y1 = if y + h * s < surface.clip_y + surface.clip_h {
    y + h * s
  } else {
    surface.clip_y + surface.clip_h
  }
  let mut py = y0
  while py < y1 {
    let mut sy = (py - y) / s
    if flip_y {
      sy = h - 1 - sy
    }
    let mut px = x0
    while px < x1 {
      let mut sx = (px - x) / s
      if flip_x {
        sx = w - 1 - sx
      }
      let c = sprite.pixels[sy * w + sx]
      if alpha_of(c) != 0 {
        surface.set_pixel(px, py, c)
      }
      px += 1
    }
    py += 1
  }
}

///|
/// Animation loop modes.
pub const LOOP_LOOP : Int32 = 0

///|
pub const LOOP_ONCE : Int32 = 1

///|
pub const LOOP_PINGPONG : Int32 = 2

///|
/// Frame-based animation clock: explicit frame durations, loop/once/pingpong,
/// variable speed and manual frame stepping. Deterministic `advance(dt)`.
pub struct Animation {
  durations : FixedArray[Double]
  mut loop_mode : Int32
  mut index : Int32
  mut frame_time : Double
  mut direction : Int32
  mut playing : Bool
  mut done : Bool
  mut speed : Double
}

///|
pub fn Animation::new(
  durations : FixedArray[Double],
  loop_mode : Int32,
) -> Animation {
  {
    durations,
    loop_mode,
    index: 0,
    frame_time: 0.0,
    direction: 1,
    playing: true,
    done: false,
    speed: 1.0,
  }
}

///|
pub fn Animation::frame_count(self : Animation) -> Int32 {
  self.durations.length()
}

///|
pub fn Animation::total_duration(self : Animation) -> Double {
  let mut total = 0.0
  for i in 0..<self.durations.length() {
    total += self.durations[i]
  }
  total
}

///|
pub fn Animation::play(self : Animation) -> Unit {
  if self.done {
    self.reset()
  }
  self.playing = true
}

///|
pub fn Animation::pause(self : Animation) -> Unit {
  self.playing = false
}

///|
pub fn Animation::reset(self : Animation) -> Unit {
  self.index = 0
  self.frame_time = 0.0
  self.direction = 1
  self.done = false
}

///|
pub fn Animation::advance(self : Animation, dt : Double) -> Unit {
  if !self.playing || dt <= 0.0 {
    return
  }
  let n = self.durations.length()
  if n == 0 {
    return
  }
  let mut remaining = dt * self.speed
  if remaining <= 0.0 {
    return
  }
  let eps = 0.000000001
  let mut steps = 0
  while remaining > 0.0 && steps < 100000 {
    steps += 1
    let cur = self.durations[self.index]
    let left = cur - self.frame_time
    if remaining < left - eps {
      self.frame_time += remaining
      return
    }
    remaining = remaining - left
    if remaining < 0.0 {
      remaining = 0.0
    }
    self.frame_time = 0.0
    if self.loop_mode == LOOP_ONCE {
      if self.index < n - 1 {
        self.index += 1
      } else {
        self.frame_time = cur
        self.playing = false
        self.done = true
        return
      }
    } else if self.loop_mode == LOOP_PINGPONG {
      if n == 1 {
        return
      }
      let mut next = self.index + self.direction
      if next < 0 || next >= n {
        self.direction = -self.direction
        next = self.index + self.direction
      }
      self.index = next
    } else {
      let next = if self.index + 1 >= n { 0 } else { self.index + 1 }
      self.index = next
      if n == 1 {
        return
      }
    }
  }
}

///|
/// Manual frame step (pauses playback, walks one frame, wraps per loop mode).
pub fn Animation::step(self : Animation, delta : Int32) -> Unit {
  self.playing = false
  let n = self.durations.length()
  if n == 0 {
    return
  }
  let dir = if delta < 0 { -1 } else { 1 }
  let mut next = self.index + dir
  if next >= n {
    next = if self.loop_mode == LOOP_ONCE { n - 1 } else { 0 }
  }
  if next < 0 {
    next = if self.loop_mode == LOOP_ONCE { 0 } else { n - 1 }
  }
  self.index = next
  self.frame_time = 0.0
  self.direction = 1
  self.done = self.loop_mode == LOOP_ONCE && next == n - 1 && delta > 0
}

///|
/// Stateless helper: which frame is showing at global time `time`?
pub fn frame_at(
  time : Double,
  durations : FixedArray[Double],
  loop_mode : Int32,
) -> Int32 {
  let n = durations.length()
  if n == 0 {
    return 0
  }
  let mut total = 0.0
  for i in 0..<n {
    total += durations[i]
  }
  if total <= 0.0 {
    return 0
  }
  let mut t = time
  if t < 0.0 {
    t = 0.0
  }
  if loop_mode == LOOP_ONCE {
    // clamp to the last frame after the end
  } else if loop_mode == LOOP_PINGPONG {
    let cycle = total * 2.0
    t = t % cycle
    if t >= total {
      t = cycle - t
    }
  } else {
    t = t % total
  }
  let mut acc = 0.0
  for i in 0..<n {
    acc += durations[i]
    if t < acc {
      return i
    }
  }
  n - 1
}

///|
pub fn Animation::set_speed(self : Animation, speed : Double) -> Unit {
  self.speed = speed
}

///|
pub fn Animation::set_loop_mode(self : Animation, mode : Int32) -> Unit {
  self.loop_mode = mode
}

///|
/// Cut a sprite sheet into a row-major array of frame sprites.
/// Returns an empty array when the sheet is not an exact multiple of the frame size.
pub fn slice_sheet(
  sheet : Sprite2D,
  frame_width : Int32,
  frame_height : Int32,
) -> FixedArray[Sprite2D] {
  if frame_width <= 0 ||
    frame_height <= 0 ||
    sheet.width % frame_width != 0 ||
    sheet.height % frame_height != 0 {
    return FixedArray::make(0, Sprite2D::new(1, 1))
  }
  let cols = sheet.width / frame_width
  let rows = sheet.height / frame_height
  let out = FixedArray::make(cols * rows, Sprite2D::new(1, 1))
  for ry in 0..<rows {
    for cx in 0..<cols {
      let f = Sprite2D::new(frame_width, frame_height)
      for y in 0..<frame_height {
        for x in 0..<frame_width {
          f.set(x, y, sheet.get(cx * frame_width + x, ry * frame_height + y))
        }
      }
      out[ry * cols + cx] = f
    }
  }
  out
}
