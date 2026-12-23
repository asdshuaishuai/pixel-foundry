///|
fn noise_core_hash(x : Int32, y : Int32, seed : Int32) -> Int32 {
  let mut h = x * 374761393 + y * 668265263 + seed * 1442695041
  h = (h ^ (h >> 13)) * 1274126177
  h = h ^ (h >> 16)
  h & 0xFF
}

///|
fn noise_core_gradient(hash : Int32) -> (Double, Double) {
  let gradients : FixedArray[(Int32, Int32)] = FixedArray::from_array([
    (1, 0),
    (-1, 0),
    (0, 1),
    (0, -1),
    (1, 1),
    (-1, 1),
    (1, -1),
    (-1, -1),
  ])
  let (x, y) = gradients[hash & 7]
  (x.to_double(), y.to_double())
}

///|
fn noise_core_fade(t : Double) -> Double {
  t * t * t * (t * (t * 6.0 - 15.0) + 10.0)
}

///|
fn noise_core_lerp(a : Double, b : Double, t : Double) -> Double {
  a + (b - a) * t
}

///|
/// Classic 2D Perlin noise with a fixed eight-direction gradient table.
pub fn perlin2(x : Double, y : Double, seed : Int32) -> Double {
  let x0 = @math.floor(x).to_int()
  let y0 = @math.floor(y).to_int()
  let fx = x - x0.to_double()
  let fy = y - y0.to_double()
  let u = noise_core_fade(fx)
  let v = noise_core_fade(fy)
  let g00 = noise_core_gradient(noise_core_hash(x0, y0, seed))
  let g10 = noise_core_gradient(noise_core_hash(x0 + 1, y0, seed))
  let g01 = noise_core_gradient(noise_core_hash(x0, y0 + 1, seed))
  let g11 = noise_core_gradient(noise_core_hash(x0 + 1, y0 + 1, seed))
  let d00 = g00.0 * fx + g00.1 * fy
  let d10 = g10.0 * (fx - 1.0) + g10.1 * fy
  let d01 = g01.0 * fx + g01.1 * (fy - 1.0)
  let d11 = g11.0 * (fx - 1.0) + g11.1 * (fy - 1.0)
  noise_core_lerp(noise_core_lerp(d00, d10, u), noise_core_lerp(d01, d11, u), v)
}

///|
/// 2D Perlin simplex noise using the standard skewed simplex grid.
pub fn simplex2(x : Double, y : Double, seed : Int32) -> Double {
  let f2 = 0.3660254037844386
  let g2 = 0.21132486540518713
  let s = (x + y) * f2
  let i = @math.floor(x + s).to_int()
  let j = @math.floor(y + s).to_int()
  let t = (i + j).to_double() * g2
  let x0 = x - (i.to_double() - t)
  let y0 = y - (j.to_double() - t)
  let (i1, j1) = if x0 > y0 { (1, 0) } else { (0, 1) }
  let x1 = x0 - i1.to_double() + g2
  let y1 = y0 - j1.to_double() + g2
  let x2 = x0 - 1.0 + 2.0 * g2
  let y2 = y0 - 1.0 + 2.0 * g2
  let ii = i & 255
  let jj = j & 255
  let g0 = noise_core_gradient(noise_core_hash(ii, jj, seed))
  let g1 = noise_core_gradient(noise_core_hash(ii + i1, jj + j1, seed))
  let g2v = noise_core_gradient(noise_core_hash(ii + 1, jj + 1, seed))
  let mut n0 = 0.5 - x0 * x0 - y0 * y0
  if n0 < 0.0 {
    n0 = 0.0
  } else {
    n0 = n0 * n0 * n0 * n0 * (g0.0 * x0 + g0.1 * y0)
  }
  let mut n1 = 0.5 - x1 * x1 - y1 * y1
  if n1 < 0.0 {
    n1 = 0.0
  } else {
    n1 = n1 * n1 * n1 * n1 * (g1.0 * x1 + g1.1 * y1)
  }
  let mut n2 = 0.5 - x2 * x2 - y2 * y2
  if n2 < 0.0 {
    n2 = 0.0
  } else {
    n2 = n2 * n2 * n2 * n2 * (g2v.0 * x2 + g2v.1 * y2)
  }
  70.0 * (n0 + n1 + n2)
}

///|
pub fn perlin_fbm(
  x : Double,
  y : Double,
  octaves : Int32,
  persistence : Double,
  lacunarity : Double,
  seed : Int32,
) -> Double {
  let levels = if octaves < 1 { 1 } else if octaves > 8 { 8 } else { octaves }
  let mut frequency = 1.0
  let mut amplitude = 1.0
  let mut sum = 0.0
  let mut total = 0.0
  let mut local_seed = seed
  for _ in 0..<levels {
    sum += perlin2(x * frequency, y * frequency, local_seed) * amplitude
    total += amplitude
    frequency *= lacunarity
    amplitude *= persistence
    local_seed += 17
  }
  if total <= 0.0 {
    0.0
  } else {
    sum / total
  }
}

///|
pub fn simplex_fbm(
  x : Double,
  y : Double,
  octaves : Int32,
  persistence : Double,
  lacunarity : Double,
  seed : Int32,
) -> Double {
  let levels = if octaves < 1 { 1 } else if octaves > 8 { 8 } else { octaves }
  let mut frequency = 1.0
  let mut amplitude = 1.0
  let mut sum = 0.0
  let mut total = 0.0
  let mut local_seed = seed
  for _ in 0..<levels {
    sum += simplex2(x * frequency, y * frequency, local_seed) * amplitude
    total += amplitude
    frequency *= lacunarity
    amplitude *= persistence
    local_seed += 17
  }
  if total <= 0.0 {
    0.0
  } else {
    sum / total
  }
}

///|
pub fn ridged_perlin(
  x : Double,
  y : Double,
  octaves : Int32,
  seed : Int32,
) -> Double {
  let levels = if octaves < 1 { 1 } else if octaves > 8 { 8 } else { octaves }
  let mut frequency = 1.0
  let mut amplitude = 0.5
  let mut sum = 0.0
  let mut total = 0.0
  let mut local_seed = seed
  for _ in 0..<levels {
    let raw = perlin2(x * frequency, y * frequency, local_seed)
    let abs_raw = if raw < 0.0 { -raw } else { raw }
    let n = 1.0 - abs_raw * 2.0
    sum += n * n * amplitude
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
fn noise_core_signed_to_unit(value : Double) -> Double {
  value * 0.5 + 0.5
}

///|
pub fn draw_perlin_rect(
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
      let n = perlin_fbm(
        px.to_double() / scale,
        py.to_double() / scale,
        octaves,
        0.5,
        2.0,
        seed,
      )
      let t = noise_core_signed_to_unit(n)
      let unit = if t < 0.0 { 0.0 } else if t > 1.0 { 1.0 } else { t }
      surface.pixels[py * surface.width + px] = mix(color_a, color_b, unit)
    }
  }
}

///|
pub fn draw_simplex_rect(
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
      let n = simplex_fbm(
        px.to_double() / scale,
        py.to_double() / scale,
        octaves,
        0.5,
        2.0,
        seed,
      )
      let t = noise_core_signed_to_unit(n)
      let unit = if t < 0.0 { 0.0 } else if t > 1.0 { 1.0 } else { t }
      surface.pixels[py * surface.width + px] = mix(color_a, color_b, unit)
    }
  }
}
