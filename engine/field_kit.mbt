///|
fn field_clip_rect(
  surface : Surface,
  x : Int32,
  y : Int32,
  w : Int32,
  h : Int32,
) -> (Int32, Int32, Int32, Int32) {
  if w <= 0 || h <= 0 {
    return (0, 0, 0, 0)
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
  (x0, y0, x1, y1)
}

///|
fn field_smooth(t : Double) -> Double {
  3.0 * t * t - 2.0 * t * t * t
}

///|
fn field_smooth_derivative(t : Double) -> Double {
  6.0 * t * (1.0 - t)
}

///|
/// Sample the D2M1N3 polynomial heightfield. Returns height and its analytic
/// partial derivatives with respect to x and y.
pub fn polynomial_sample2(
  x : Double,
  y : Double,
  seed : Int32,
) -> (Double, Double, Double) {
  let x0 = @math.floor(x).to_int()
  let y0 = @math.floor(y).to_int()
  let fx = x - x0.to_double()
  let fy = y - y0.to_double()
  let h00 = noise_hash(x0, y0, seed)
  let h10 = noise_hash(x0 + 1, y0, seed)
  let h01 = noise_hash(x0, y0 + 1, seed)
  let h11 = noise_hash(x0 + 1, y0 + 1, seed)
  let dx = h10 - h00
  let dy = h01 - h00
  let a = h11 + h00 - h10 - h01
  let sx = field_smooth(fx)
  let sy = field_smooth(fy)
  let dsx = field_smooth_derivative(fx)
  let dsy = field_smooth_derivative(fy)
  let height = h00 + sx * dx + sy * dy + a * sx * sy
  let gradient_x = dsx * (dx + a * sy)
  let gradient_y = dsy * (dy + a * sx)
  (height, gradient_x, gradient_y)
}

///|
pub fn polynomial2(x : Double, y : Double, seed : Int32) -> Double {
  polynomial_sample2(x, y, seed).0
}

///|
pub fn polynomial_fbm(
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
    sum += polynomial2(x * frequency, y * frequency, local_seed) * amplitude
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
pub fn ridged_polynomial(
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
    let h = polynomial2(x * frequency, y * frequency, local_seed)
    let centered = h - 0.5
    let abs_centered = if centered < 0.0 { -centered } else { centered }
    let ridge = 1.0 - abs_centered * 2.0
    sum += ridge * ridge * amplitude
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
/// Analytic terrain normal from the polynomial gradient. `strength` controls
/// how strongly height variations tilt the normal.
pub fn polynomial_normal2(
  x : Double,
  y : Double,
  strength : Double,
  seed : Int32,
) -> (Double, Double, Double) {
  let (_, gx, gy) = polynomial_sample2(x, y, seed)
  let nx = -gx * strength
  let ny = -gy * strength
  let nz = 1.0
  let length = (nx * nx + ny * ny + nz * nz).sqrt()
  if length <= 0.000001 {
    (0.0, 0.0, 1.0)
  } else {
    (nx / length, ny / length, nz / length)
  }
}

///|
pub fn draw_polynomial_rect(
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
  if scale <= 0.0 {
    return
  }
  let (x0, y0, x1, y1) = field_clip_rect(surface, x, y, w, h)
  for py in y0..<y1 {
    for px in x0..<x1 {
      let n = polynomial_fbm(
        px.to_double() / scale,
        py.to_double() / scale,
        octaves,
        0.5,
        2.0,
        seed,
      )
      let t = if n < 0.0 { 0.0 } else if n > 1.0 { 1.0 } else { n }
      surface.pixels[py * surface.width + px] = mix(color_a, color_b, t)
    }
  }
}

///|
pub fn draw_polynomial_terrain(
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
  if scale <= 0.0 {
    return
  }
  let (x0, y0, x1, y1) = field_clip_rect(surface, x, y, w, h)
  for py in y0..<y1 {
    for px in x0..<x1 {
      let n = polynomial_fbm(
        px.to_double() / scale,
        py.to_double() / scale,
        6,
        0.52,
        2.0,
        seed,
      )
      let color = if n < 0.34 {
        low
      } else if n < 0.52 {
        mid
      } else if n < 0.72 {
        high
      } else {
        peak
      }
      surface.pixels[py * surface.width + px] = color
    }
  }
}

///|
pub fn draw_marble_rect(
  surface : Surface,
  x : Int32,
  y : Int32,
  w : Int32,
  h : Int32,
  scale : Double,
  seed : Int32,
  color_a : Int32,
  color_b : Int32,
) -> Unit {
  if scale <= 0.0 {
    return
  }
  let (x0, y0, x1, y1) = field_clip_rect(surface, x, y, w, h)
  for py in y0..<y1 {
    for px in x0..<x1 {
      let wx = px.to_double() / scale
      let wy = py.to_double() / scale
      let warp = polynomial_fbm(wx * 0.35, wy * 0.35, 4, 0.5, 2.0, seed)
      let vein = @math.sin(wx + warp * 4.0)
      let abs_vein = if vein < 0.0 { -vein } else { vein }
      let t = 1.0 - abs_vein
      surface.pixels[py * surface.width + px] = mix(color_a, color_b, t * t)
    }
  }
}

///|
pub fn draw_wood_rect(
  surface : Surface,
  x : Int32,
  y : Int32,
  w : Int32,
  h : Int32,
  scale : Double,
  seed : Int32,
  color_a : Int32,
  color_b : Int32,
) -> Unit {
  if scale <= 0.0 {
    return
  }
  let (x0, y0, x1, y1) = field_clip_rect(surface, x, y, w, h)
  let cx = x.to_double() + w.to_double() * 0.5
  let cy = y.to_double() + h.to_double() * 0.5
  for py in y0..<y1 {
    for px in x0..<x1 {
      let dx = px.to_double() - cx
      let dy = py.to_double() - cy
      let warp = polynomial_fbm(
        px.to_double() / scale,
        py.to_double() / scale,
        4,
        0.5,
        2.0,
        seed,
      )
      let rings = @math.sin((dx * dx + dy * dy).sqrt() / scale + warp * 2.5)
      let abs_rings = if rings < 0.0 { -rings } else { rings }
      let t = 1.0 - abs_rings
      surface.pixels[py * surface.width + px] = mix(color_a, color_b, t * t)
    }
  }
}

///|
pub fn draw_stone_rect(
  surface : Surface,
  x : Int32,
  y : Int32,
  w : Int32,
  h : Int32,
  scale : Double,
  seed : Int32,
  color_a : Int32,
  color_b : Int32,
) -> Unit {
  if scale <= 0.0 {
    return
  }
  let (x0, y0, x1, y1) = field_clip_rect(surface, x, y, w, h)
  for py in y0..<y1 {
    for px in x0..<x1 {
      let n = polynomial_fbm(
        px.to_double() / scale,
        py.to_double() / scale,
        5,
        0.55,
        2.0,
        seed,
      )
      let quantized = @math.floor(n * 6.0) / 5.0
      let t = if quantized < 0.0 {
        0.0
      } else if quantized > 1.0 {
        1.0
      } else {
        quantized
      }
      surface.pixels[py * surface.width + px] = mix(color_a, color_b, t)
    }
  }
}
