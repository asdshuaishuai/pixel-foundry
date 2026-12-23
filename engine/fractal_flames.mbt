///|
/// Deterministic xorshift32 PRNG for fixed-sample flame inference.
priv struct FlameRng {
  mut state : Int32
}

///|
fn FlameRng::new(seed : Int32) -> FlameRng {
  let mut state = seed
  if state == 0 {
    state = 0x6d2b79f5
  }
  { state, }
}

///|
fn FlameRng::next_u32(self : FlameRng) -> Int32 {
  let x = self.state
  let x = x ^ (x << 13)
  let x = x ^ (x >> 17)
  let x = x ^ (x << 5)
  self.state = x
  x
}

///|
fn FlameRng::next_f32(self : FlameRng) -> Double {
  (self.next_u32() & 0x00FFFFFF).to_double() / 16777216.0
}

///|
fn FlameRng::signed(self : FlameRng) -> Double {
  self.next_f32() * 2.0 - 1.0
}

///|
priv struct FlameTransform {
  a : Double
  b : Double
  c : Double
  d : Double
  e : Double
  f : Double
  weight : Double
  variation : Int32
  red : Double
  green : Double
  blue : Double
}

///|
fn flame_variation(
  x : Double,
  y : Double,
  variation : Int32,
) -> (Double, Double) {
  if variation == 1 {
    (@math.sin(x), @math.sin(y))
  } else if variation == 2 {
    let radius = (x * x + y * y + 0.000001).sqrt()
    ((x - y) * (x + y) / radius, 2.0 * x * y / radius)
  } else if variation == 3 {
    let radius = (x * x + y * y + 0.000001).sqrt()
    let angle = @math.atan2(y, x)
    let next = angle + @math.sin(angle) * 0.5
    (radius * @math.cos(next), radius * @math.sin(next))
  } else if variation == 4 {
    let radius_squared = x * x + y * y
    let sin_a = @math.sin(radius_squared)
    let cos_a = @math.cos(radius_squared)
    (sin_a * x - cos_a * y, cos_a * x + sin_a * y)
  } else {
    let radius = (x * x + y * y + 0.000001).sqrt()
    (x / radius, y / radius)
  }
}

///|
fn flame_apply(
  transform : FlameTransform,
  x : Double,
  y : Double,
) -> (Double, Double) {
  let ax = transform.a * x + transform.b * y + transform.c
  let ay = transform.d * x + transform.e * y + transform.f
  let (vx, vy) = flame_variation(ax, ay, transform.variation)
  (vx + transform.c * 0.15, vy + transform.f * 0.15)
}

///|
fn flame_preset(preset : Int32) -> FixedArray[FlameTransform] {
  if preset == 1 {
    FixedArray::from_array([
      {
        a: 0.75,
        b: -0.35,
        c: 0.2,
        d: 0.35,
        e: 0.75,
        f: -0.1,
        weight: 0.45,
        variation: 1,
        red: 1.0,
        green: 0.28,
        blue: 0.45,
      },
      {
        a: -0.55,
        b: 0.45,
        c: -0.2,
        d: -0.45,
        e: -0.55,
        f: 0.15,
        weight: 0.35,
        variation: 2,
        red: 0.25,
        green: 0.85,
        blue: 1.0,
      },
      {
        a: 0.6,
        b: 0.2,
        c: 0.0,
        d: -0.2,
        e: 0.6,
        f: 0.0,
        weight: 0.2,
        variation: 4,
        red: 1.0,
        green: 0.85,
        blue: 0.25,
      },
    ])
  } else if preset == 2 {
    FixedArray::from_array([
      {
        a: 0.85,
        b: 0.0,
        c: 0.0,
        d: 0.0,
        e: 0.85,
        f: 0.0,
        weight: 0.5,
        variation: 3,
        red: 0.35,
        green: 0.55,
        blue: 1.0,
      },
      {
        a: -0.4,
        b: 0.6,
        c: 0.1,
        d: -0.6,
        e: -0.4,
        f: -0.1,
        weight: 0.3,
        variation: 0,
        red: 0.9,
        green: 0.3,
        blue: 0.8,
      },
      {
        a: 0.5,
        b: -0.5,
        c: -0.1,
        d: 0.5,
        e: 0.5,
        f: 0.1,
        weight: 0.2,
        variation: 4,
        red: 0.2,
        green: 1.0,
        blue: 0.75,
      },
    ])
  } else {
    FixedArray::from_array([
      {
        a: 0.8,
        b: -0.25,
        c: 0.15,
        d: 0.25,
        e: 0.8,
        f: -0.15,
        weight: 0.45,
        variation: 0,
        red: 1.0,
        green: 0.35,
        blue: 0.08,
      },
      {
        a: -0.65,
        b: 0.3,
        c: -0.1,
        d: 0.3,
        e: -0.65,
        f: 0.1,
        weight: 0.35,
        variation: 1,
        red: 0.15,
        green: 0.75,
        blue: 1.0,
      },
      {
        a: 0.55,
        b: 0.45,
        c: 0.0,
        d: -0.45,
        e: 0.55,
        f: 0.0,
        weight: 0.2,
        variation: 2,
        red: 1.0,
        green: 0.2,
        blue: 0.65,
      },
    ])
  }
}

///|
fn flame_choose(
  transforms : FixedArray[FlameTransform],
  value : Double,
) -> FlameTransform {
  let mut cumulative = 0.0
  for transform in transforms {
    cumulative += transform.weight
    if value <= cumulative {
      return transform
    }
  }
  transforms[transforms.length() - 1]
}

///|
fn flame_ln(value : Double) -> Double {
  if value <= 0.0 {
    return 0.0
  }
  let mut reduced = value
  let mut exponent = 0
  while reduced > 2.0 {
    reduced *= 0.5
    exponent += 1
  }
  while reduced < 1.0 {
    reduced *= 2.0
    exponent -= 1
  }
  let z = (reduced - 1.0) / (reduced + 1.0)
  let z2 = z * z
  let mut term = z
  let mut sum = z
  for i in 1..<10 {
    term *= z2
    sum += term / (i * 2 + 1).to_double()
  }
  2.0 * sum + exponent.to_double() * 0.6931471805599453
}

///|
/// Fixed-sample fractal flame inference with log-density tone mapping. The
/// result is a normal Surface, so existing sprite/blit APIs can preview it.
pub fn render_fractal_flame(
  width : Int32,
  height : Int32,
  seed : Int32,
  preset : Int32,
  samples : Int32,
) -> Surface {
  let w = if width < 16 { 16 } else if width > 256 { 256 } else { width }
  let h = if height < 16 { 16 } else if height > 256 { 256 } else { height }
  let sample_count = if samples < 1000 {
    1000
  } else if samples > 250000 {
    250000
  } else {
    samples
  }
  let surface = Surface::new(w, h)
  surface.clear(rgb(5, 7, 16))
  let density = FixedArray::make(w * h, 0)
  let red = FixedArray::make(w * h, 0.0)
  let green = FixedArray::make(w * h, 0.0)
  let blue = FixedArray::make(w * h, 0.0)
  let transforms = flame_preset(preset)
  let rng = FlameRng::new(seed)
  let mut x = rng.signed()
  let mut y = rng.signed()
  for i in 0..<(sample_count + 24) {
    if i >= 24 {
      let transform = flame_choose(transforms, rng.next_f32())
      let (next_x, next_y) = flame_apply(transform, x, y)
      x = next_x
      y = next_y
      let px = ((x * 0.42 + 0.5) * w.to_double()).to_int()
      let py = ((y * 0.42 + 0.5) * h.to_double()).to_int()
      if px >= 0 && py >= 0 && px < w && py < h {
        let index = py * w + px
        density[index] += 1
        red[index] += transform.red
        green[index] += transform.green
        blue[index] += transform.blue
      }
    } else {
      let transform = flame_choose(transforms, rng.next_f32())
      let (next_x, next_y) = flame_apply(transform, x, y)
      x = next_x
      y = next_y
    }
    if i % 512 == 0 {
      x = rng.signed()
      y = rng.signed()
    }
  }
  let mut max_density = 1
  for count in density {
    if count > max_density {
      max_density = count
    }
  }
  let max_log = flame_ln(1.0 + max_density.to_double())
  let tones = FixedArray::make(max_density + 1, 0.0)
  for count in 1..<(max_density + 1) {
    tones[count] = flame_ln(1.0 + count.to_double()) / max_log
  }
  for index in 0..<(w * h) {
    let count = density[index]
    if count == 0 {
      continue
    }
    let tone = tones[count]
    let inv = 1.0 / count.to_double()
    let cr = red[index] * inv
    let cg = green[index] * inv
    let cb = blue[index] * inv
    let bg_r = 5.0
    let bg_g = 7.0
    let bg_b = 16.0
    surface.pixels[index] = rgba(
      round_int(bg_r + (cr * 255.0 - bg_r) * tone),
      round_int(bg_g + (cg * 255.0 - bg_g) * tone),
      round_int(bg_b + (cb * 255.0 - bg_b) * tone),
      255,
    )
  }
  surface
}

///|
pub fn draw_fractal_flame_preview(
  surface : Surface,
  x : Int32,
  y : Int32,
  scale : Int32,
  seed : Int32,
  preset : Int32,
  samples : Int32,
) -> Unit {
  let image = render_fractal_flame(96, 64, seed, preset, samples)
  let sprite = Sprite2D::from_surface(image)
  draw_sprite(surface, sprite, x, y, scale, false, false)
}
