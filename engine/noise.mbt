///|
fn noise_hash(x : Int32, y : Int32, seed : Int32) -> Double {
  let mut h = x * 374761393 + y * 668265263 + seed * 1442695041
  h = (h ^ (h >> 13)) * 1274126177
  h = h ^ (h >> 16)
  (h & 0x7FFFFFFF).to_double() / 2147483647.0
}

///|
fn noise_smooth(t : Double) -> Double {
  t * t * (3.0 - 2.0 * t)
}

///|
fn noise_lerp(a : Double, b : Double, t : Double) -> Double {
  a + (b - a) * t
}

///|
/// Deterministic 2D value noise in [0, 1].
pub fn value_noise(x : Double, y : Double, seed : Int32) -> Double {
  let x0 = @math.floor(x).to_int()
  let y0 = @math.floor(y).to_int()
  let fx = noise_smooth(x - x0.to_double())
  let fy = noise_smooth(y - y0.to_double())
  let top = noise_lerp(
    noise_hash(x0, y0, seed),
    noise_hash(x0 + 1, y0, seed),
    fx,
  )
  let bottom = noise_lerp(
    noise_hash(x0, y0 + 1, seed),
    noise_hash(x0 + 1, y0 + 1, seed),
    fx,
  )
  noise_lerp(top, bottom, fy)
}

///|
/// Fractal Brownian motion: layered value noise with doubling frequency and
/// halving amplitude. Result remains in [0, 1].
pub fn fbm(x : Double, y : Double, octaves : Int32, seed : Int32) -> Double {
  let levels = if octaves < 1 { 1 } else if octaves > 8 { 8 } else { octaves }
  let mut frequency = 1.0
  let mut amplitude = 0.5
  let mut sum = 0.0
  let mut total = 0.0
  let mut local_seed = seed
  for _ in 0..<levels {
    sum += value_noise(x * frequency, y * frequency, local_seed) * amplitude
    total += amplitude
    frequency *= 2.0
    amplitude *= 0.5
    local_seed += 17
  }
  if total <= 0.0 {
    0.0
  } else {
    sum / total
  }
}

///|
/// Fill a rectangle with deterministic fBm noise mapped between two colours.
pub fn draw_noise_rect(
  surface : Surface,
  x : Int32,
  y : Int32,
  w : Int32,
  h : Int32,
  scale : Double,
  octaves : Int32,
  seed : Int32,
  color_a : Int32,
  color_b : Int32,
) -> Unit {
  if w <= 0 || h <= 0 || scale <= 0.0 {
    return
  }
  let x0 = if x > surface.clip_x { x } else { surface.clip_x }
  let y0 = if y > surface.clip_y { y } else { surface.clip_y }
  let x1 = if x + w < surface.clip_x + surface.clip_w {
    x + w
  } else {
    surface.clip_x + surface.clip_w
  }
  let y1 = if y + h < surface.clip_y + surface.clip_h {
    y + h
  } else {
    surface.clip_y + surface.clip_h
  }
  for py in y0..<y1 {
    for px in x0..<x1 {
      let n = fbm(px.to_double() / scale, py.to_double() / scale, octaves, seed)
      surface.pixels[py * surface.width + px] = mix(color_a, color_b, n)
    }
  }
}

///|
/// Cloud-like fBm with a smooth threshold and optional animated phase offset.
pub fn draw_cloud_rect(
  surface : Surface,
  x : Int32,
  y : Int32,
  w : Int32,
  h : Int32,
  scale : Double,
  seed : Int32,
  threshold : Double,
  sky_color : Int32,
  cloud_color : Int32,
) -> Unit {
  if w <= 0 || h <= 0 || scale <= 0.0 {
    return
  }
  let x0 = if x > surface.clip_x { x } else { surface.clip_x }
  let y0 = if y > surface.clip_y { y } else { surface.clip_y }
  let x1 = if x + w < surface.clip_x + surface.clip_w {
    x + w
  } else {
    surface.clip_x + surface.clip_w
  }
  let y1 = if y + h < surface.clip_y + surface.clip_h {
    y + h
  } else {
    surface.clip_y + surface.clip_h
  }
  for py in y0..<y1 {
    for px in x0..<x1 {
      let n = fbm(px.to_double() / scale, py.to_double() / scale, 5, seed)
      let t = (n - threshold) / 0.18
      let k = if t < 0.0 {
        0.0
      } else if t > 1.0 {
        1.0
      } else {
        noise_smooth(t)
      }
      surface.pixels[py * surface.width + px] = mix(sky_color, cloud_color, k)
    }
  }
}

///|
/// Quantized fBm terrain with four height bands.
pub fn draw_terrain_rect(
  surface : Surface,
  x : Int32,
  y : Int32,
  w : Int32,
  h : Int32,
  scale : Double,
  seed : Int32,
  low : Int32,
  mid : Int32,
  high : Int32,
  peak : Int32,
) -> Unit {
  if w <= 0 || h <= 0 || scale <= 0.0 {
    return
  }
  let x0 = if x > surface.clip_x { x } else { surface.clip_x }
  let y0 = if y > surface.clip_y { y } else { surface.clip_y }
  let x1 = if x + w < surface.clip_x + surface.clip_w {
    x + w
  } else {
    surface.clip_x + surface.clip_w
  }
  let y1 = if y + h < surface.clip_y + surface.clip_h {
    y + h
  } else {
    surface.clip_y + surface.clip_h
  }
  for py in y0..<y1 {
    for px in x0..<x1 {
      let n = fbm(px.to_double() / scale, py.to_double() / scale, 6, seed)
      let color = if n < 0.36 {
        low
      } else if n < 0.56 {
        mid
      } else if n < 0.76 {
        high
      } else {
        peak
      }
      surface.pixels[py * surface.width + px] = color
    }
  }
}
