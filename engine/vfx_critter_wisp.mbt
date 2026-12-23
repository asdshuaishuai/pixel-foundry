///|
/// Pixelfx wisp: a cold soul-flame on a figure-eight, layered tongues, puffs and embers.
fn vfx_critter_wisp(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, phase : Double, seed : Int32, variant : Int32) -> Unit {
  let duration = 3.2
  let tau = 6.283185307179586
  let scale = 1.0
  let origin_x = 80
  let origin_y = 96
  fn vfx_wisp_wrap(value : Double, period : Double) -> Double {
    let r = value % period
    if r < 0.0 { r + period } else { r }
  }
  fn vfx_wisp_max(a : Double, b : Double) -> Double { if a < b { b } else { a } }
  fn vfx_wisp_min(a : Double, b : Double) -> Double { if a < b { a } else { b } }
  fn vfx_wisp_max_i(a : Int32, b : Int32) -> Int32 { if a < b { b } else { a } }
  let canonical = if time >= 0.0 && time < duration { time } else { phase * duration }
  let t = vfx_wisp_wrap(canonical + (seed - 1).to_double() * 0.618 * duration, duration)
  fn vfx_wisp_wrap_i(value : Int32, period : Int32) -> Int32 {
    let p = if period < 1 { 1 } else { period }
    let r = value % p
    if r < 0 { r + p } else { r }
  }
  fn vfx_wisp_clamp(value : Double, low : Double, high : Double) -> Double {
    if value < low { low } else if value > high { high } else { value }
  }
  fn vfx_wisp_floor_i(value : Double) -> Int32 { value.floor().to_int() }
  fn vfx_wisp_round_i(value : Double) -> Int32 { (value + 0.5).floor().to_int() }
  fn vfx_wisp_random(index : Int32, channel : Int32, salt : Int32) -> Double {
    indexed_art_noise(index, channel, seed + salt)
  }
  fn vfx_wisp_range(index : Int32, channel : Int32, salt : Int32, low : Double, high : Double) -> Double {
    low + (high - low) * vfx_wisp_random(index, channel, salt)
  }
  fn vfx_wisp_lnoise(at : Double, frequency : Int32, offset : Double, salt : Int32) -> Double {
    let x = at / duration * frequency.to_double() + offset
    let i = vfx_wisp_floor_i(x)
    let f = x - i.to_double()
    let u = f * f * (3.0 - 2.0 * f)
    let x0 = vfx_wisp_wrap_i(i, frequency)
    let x1 = vfx_wisp_wrap_i(i + 1, frequency)
    let a = indexed_art_noise(x0, 0, salt)
    let b = indexed_art_noise(x1, 0, salt)
    let c = indexed_art_noise(x0, 1, salt)
    let d = indexed_art_noise(x1, 1, salt)
    let top = a + (b - a) * u
    let bottom = c + (d - c) * u
    top + bottom - 1.0
  }
  fn vfx_wisp_paint(x : Double, y : Double, material : Int32, stop : Int32, light : Int32) -> Unit {
    vfx_paint(field, palette, origin_x + vfx_wisp_floor_i(x * scale), origin_y + vfx_wisp_floor_i(y * scale), material, stop, light)
  }
  fn vfx_wisp_dot(x : Double, y : Double, material : Int32, stop : Int32, alpha : Double, salt : Int32, light : Int32) -> Unit {
    vfx_paint_dither(field, palette, origin_x + vfx_wisp_floor_i(x * scale), origin_y + vfx_wisp_floor_i(y * scale), material, stop, vfx_wisp_clamp(alpha, 0.0, 1.0), seed + salt, light)
  }
  fn vfx_wisp_glow(x : Double, y : Double, radius : Double, power : Double) -> Unit {
    vfx_light(field, origin_x + vfx_wisp_round_i(x * scale), origin_y + vfx_wisp_round_i(y * scale), vfx_wisp_round_i(radius * scale), (power * 255.0).to_int())
  }
  fn vfx_wisp_disc(x : Double, y : Double, radius : Double, material : Int32, stop : Int32, alpha : Double, salt : Int32) -> Unit {
    if radius <= 0.0 || alpha <= 0.0 { return }
    let r2 = radius * radius
    for py in vfx_wisp_floor_i(y - radius)..=vfx_wisp_round_i(y + radius) {
      for px in vfx_wisp_floor_i(x - radius)..=vfx_wisp_round_i(x + radius) {
        let dx = px.to_double() + 0.5 - x
        let dy = py.to_double() + 0.5 - y
        if dx * dx + dy * dy <= r2 {
          vfx_wisp_dot(px.to_double(), py.to_double(), material, stop, alpha, salt + px * 31 + py * 17, 0)
        }
      }
    }
  }
  fn vfx_wisp_at(at : Double) -> (Double, Double, Double, Double) {
    let a = at / duration * tau
    let x = 34.0 * @math.sin(a)
    let y = -36.0 - 10.0 * @math.sin(2.0 * a)
    let vx = 34.0 * tau / duration * @math.cos(a)
    let vy = -20.0 * tau / duration * @math.cos(2.0 * a)
    (x, y, vx, vy)
  }
  fn vfx_wisp_fly(x : Double, y : Double, vx : Double, vy : Double, age : Double, gravity : Double, drag : Double) -> (Double, Double) {
    if drag <= 0.0 { return (x + vx * age, y + vy * age + 0.5 * gravity * age * age) }
    let f = (1.0 - @math.exp(-drag * age)) / drag
    let vt = gravity / drag
    (x + vx * f, y + vt * age + (vy - vt) * f)
  }
  fn vfx_wisp_heat(index : Int32) -> (Int32, Int32) {
    if index <= 1 { (4, 4) } else if index <= 3 { (4, 2) } else if index <= 5 { (3, 2) } else { (2, 2) }
  }
  fn vfx_wisp_fire_puff(x : Double, y : Double, k : Double, size : Double, particle_seed : Double) -> Unit {
    let age = 1.0 - k
    let hot = vfx_wisp_min(0.999, @math.pow(age, 0.62) + (particle_seed - particle_seed.floor()) * 0.1)
    let index = vfx_wisp_min(7.0, (hot * 8.0).floor()).to_int()
    let r = size * (0.55 + 0.45 * vfx_wisp_min(1.0, age * 7.0)) * (1.0 - age * 0.55)
    let (material, stop) = vfx_wisp_heat(index)
    if index >= 7 {
      vfx_wisp_disc(x, y, r, material, stop, vfx_wisp_min(1.0, k * 3.0) * 0.85, index * 37)
      return
    }
    let (outer_material, outer_stop) = vfx_wisp_heat(index + 2)
    vfx_wisp_disc(x, y, r, outer_material, outer_stop, 1.0, index * 37)
    vfx_wisp_disc(x - r * 0.16, y - r * 0.22, r * 0.78, material, stop, 1.0, index * 37 + 1)
    if r > 1.6 {
      vfx_wisp_disc(x, y - r * 0.9, r * 0.42, material, stop, 1.0, index * 37 + 2)
    }
    if index <= 3 && r > 1.8 {
      let (core_material, core_stop) = vfx_wisp_heat(vfx_wisp_max_i(0, index - 1))
      vfx_wisp_disc(x - r * 0.28, y - r * 0.34, r * 0.36, core_material, core_stop, 1.0, index * 37 + 3)
    }
    if index < 6 { vfx_wisp_glow(x, y, r * 2.4 + 2.0, 0.18 * k) }
  }
  fn vfx_wisp_tongue(x : Double, y : Double, height : Double, width : Double, sway : Double, noise_seed : Int32, only : Int32) -> Unit {
    if height < 1.0 { return }
    let layers = [(1.0, 1.0, 6), (0.76, 0.86, 4), (0.54, 0.68, 2), (0.30, 0.42, 0)]
    let (layer_width, layer_height, heat_index) = layers[only]
    let h = height * layer_height
    let (material, stop) = vfx_wisp_heat(heat_index)
    let mut row = 0
    while row <= h.floor().to_int() {
      let u = row.to_double() / vfx_wisp_max(1.0, h)
      let half = width * layer_width * @math.pow(1.0 - u, 0.85) * vfx_wisp_min(1.0, (row.to_double() + 1.5) / 3.5) + vfx_wisp_lnoise(t, vfx_wisp_max_i(1, vfx_wisp_round_i(9.0 * duration)), row.to_double() * 0.45, noise_seed) * 0.5
      let cx = x + sway * u * u * layer_height + vfx_wisp_lnoise(t, vfx_wisp_max_i(1, vfx_wisp_round_i(4.0 * duration)), row.to_double() * 0.2, noise_seed + 7) * u * 1.1
      if half >= 0.3 {
        let mut px = vfx_wisp_round_i(cx - half)
        while px <= vfx_wisp_round_i(cx + half) {
          vfx_wisp_paint(px.to_double(), y - row.to_double(), material, stop, if stop == 4 { 25 } else { 0 })
          px += 1
        }
      }
      row += 1
    }
  }

  vfx_scene_backdrop(field, palette, seed, variant, origin_y)
  let (path_x, path_y, velocity_x, velocity_y) = vfx_wisp_at(t)
  let near = vfx_wisp_clamp(1.0 - (-path_y - 24.0) / 30.0, 0.0, 1.0)
  vfx_scene_shadow(field, palette, origin_x + vfx_wisp_round_i(path_x * scale), origin_y, 8)
  let mut patch = -24.0
  while patch <= 24.0 {
    vfx_wisp_glow(path_x + patch, -1.0, 16.0, (0.08 + 0.1 * near) * (1.0 - patch.abs() / 32.0))
    patch += 6.0
  }

  // Cooling flame puffs are born along the same closed-form figure-eight.
  for i in 0..<30 {
    let life = vfx_wisp_range(i, 1, 7, 0.3, 0.6)
    let born = vfx_wisp_random(i, 911, 7) * duration
    let age = vfx_wisp_wrap(t - born, duration)
    if age > life { continue }
    let (x0, y0, _, _) = vfx_wisp_at(vfx_wisp_wrap(t - age, duration))
    let (x, y) = vfx_wisp_fly(x0 + vfx_wisp_range(i, 2, 7, -3.0, 3.0), y0 - vfx_wisp_range(i, 3, 7, 0.0, 4.0), vfx_wisp_range(i, 4, 7, -8.0, 8.0), -vfx_wisp_range(i, 5, 7, 6.0, 16.0), age, -40.0, 2.5)
    vfx_wisp_fire_puff(x, y, 1.0 - age / life, vfx_wisp_range(i, 6, 7, 1.2, 2.6), vfx_wisp_random(i, 7, 7) * 100.0)
  }

  let lean = vfx_wisp_clamp(-velocity_x / 80.0, -0.9, 0.9)
  let stretch = vfx_wisp_clamp(velocity_y / 120.0, -0.3, 0.4)
  let x = path_x
  let y = path_y
  let tails = [(-3.5, 13.0, 2.5, 3), (3.5, 14.0, 2.5, 7), (0.0, 20.0, 3.2, 11)]
  for layer in 0..<4 {
    for (dx, height, width, noise_seed) in tails {
      let hh = (height + 0.25 * height * vfx_wisp_lnoise(t, 9, noise_seed.to_double(), 5)) * (1.0 + stretch)
      let sway = vfx_wisp_lnoise(t, 6, noise_seed.to_double(), 40) * 1.5 + lean * hh * 0.9
      vfx_wisp_tongue(x + dx, y - 2.0, hh, width, sway, noise_seed, layer)
    }
  }

  // Flickering rim and concentric cold-fire heart.
  let head_radius = 7.5
  let mut py = vfx_wisp_floor_i(y - head_radius - 2.0)
  while py <= vfx_wisp_round_i(y + head_radius + 2.0) {
    let mut px = vfx_wisp_floor_i(x - head_radius - 2.0)
    while px <= vfx_wisp_round_i(x + head_radius + 2.0) {
      let cx = px.to_double() + 0.5
      let cy = py.to_double() + 0.5
      let dx = cx - x
      let dy = cy - y
      let angle = @math.atan2(dy, dx)
      let rim = head_radius + 0.7 * vfx_wisp_lnoise(t, 16, angle * 1.6 + 10.0, 3) + (if dy > 0.0 { -0.6 } else { 0.0 })
      let d = (dx * dx + dy * dy).sqrt() / rim
      if d <= 1.0 {
        if d < 0.42 {
          vfx_wisp_dot(px.to_double(), py.to_double(), 4, 4, 1.0, px * 13 + py * 7, 45)
        } else if d < 0.68 {
          vfx_wisp_dot(px.to_double(), py.to_double(), 4, 2, 1.0, px * 13 + py * 7, 20)
        } else if d < 0.88 {
          vfx_wisp_dot(px.to_double(), py.to_double(), 3, 2, 1.0, px * 13 + py * 7, 0)
        } else {
          vfx_wisp_dot(px.to_double(), py.to_double(), 2, 2, 1.0, px * 13 + py * 7, 0)
        }
      }
      px += 1
    }
    py += 1
  }

  // Eyes track the flight; the blink is a short two-pixel shutter.
  let look = vfx_wisp_round_i(vfx_wisp_clamp(velocity_x / 60.0, -1.0, 1.0))
  let blink = t > 2.2 && t < 2.28
  for side in [-1, 1] {
    let ex = vfx_wisp_round_i(x) + side * 2 - (if side > 0 { 0 } else { 1 }) + look
    let ey = vfx_wisp_round_i(y) - 1
    if blink {
      vfx_wisp_paint(ex.to_double(), (ey + 1).to_double(), 1, 0, 0)
      vfx_wisp_paint((ex + 1).to_double(), (ey + 1).to_double(), 1, 0, 0)
    } else {
      for k in 0..<3 {
        vfx_wisp_paint(ex.to_double(), (ey + k).to_double(), 1, 0, 0)
        vfx_wisp_paint((ex + 1).to_double(), (ey + k).to_double(), 1, 0, 0)
      }
      vfx_wisp_paint((ex + (if look > 0 { 1 } else { 0 })).to_double(), ey.to_double(), 4, 4, 55)
    }
  }
  vfx_wisp_paint((vfx_wisp_round_i(x) + look).to_double(), (vfx_wisp_round_i(y) + 3).to_double(), 2, 0, 0)
  vfx_wisp_paint((vfx_wisp_round_i(x) - 1 + look).to_double(), (vfx_wisp_round_i(y) + 3).to_double(), 2, 0, 0)

  // Wander-up embers use the reference's four-colour spark ramp and twinkle.
  for i in 0..<26 {
    let life = vfx_wisp_range(i, 1, 7, 0.8, 1.6)
    let born = vfx_wisp_random(i, 911, 7) * duration
    let age = vfx_wisp_wrap(t - born, duration)
    if age > life { continue }
    let (x0, y0, _, _) = vfx_wisp_at(vfx_wisp_wrap(t - age, duration))
    let particle_seed = vfx_wisp_random(i, 2, 7) * 100.0
    let (fx, fy) = vfx_wisp_fly(x0 + vfx_wisp_range(i, 3, 7, -5.0, 5.0), y0 - vfx_wisp_range(i, 4, 7, 4.0, 12.0), vfx_wisp_range(i, 5, 7, -20.0, 20.0), -vfx_wisp_range(i, 6, 7, 20.0, 45.0), age, -15.0, 1.6)
    let x = fx + @math.sin(age * 2.3 + particle_seed) * 3.0 * vfx_wisp_min(1.0, age)
    let k = 1.0 - age / life
    if k < 0.25 && @math.sin(t * 40.0 + particle_seed) < 0.0 { continue }
    let (material, stop) = if k > 0.6 { (4, 4) } else if k > 0.3 { (4, 2) } else { (3, 2) }
    let size = if vfx_wisp_random(i, 7, 7) < 0.3 { 2 } else { 1 }
    vfx_wisp_dot(x, fy, material, stop, 1.0, i * 19, if stop == 4 { 45 } else { 15 })
    if size > 1 { vfx_wisp_dot(x, fy + 1.0, 3, 1, 1.0, i * 19 + 1, 0) }
    vfx_wisp_glow(x, fy, 3.0 + size.to_double(), 0.35 * k)
  }

  let flicker = 0.85 + 0.15 * vfx_wisp_lnoise(t, 22, 0.0, 9)
  vfx_wisp_glow(x + lean * 3.0, y - 6.0, 46.0 * flicker, 0.38)
  vfx_wisp_glow(x, y - 1.0, 13.0, 0.35 * flicker)
}
