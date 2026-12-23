///|
/// Pixelfx snake: travelling humps, diamond markings, raised head, dust and tongue.
fn vfx_critter_snake(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, phase : Double, seed : Int32, variant : Int32) -> Unit {
  let duration = 2.4
  let tau = 6.283185307179586
  let scale = 1.0
  let origin_x = 80
  let origin_y = 64
  fn vfx_snake_wrap(value : Double, period : Double) -> Double {
    let r = value % period
    if r < 0.0 { r + period } else { r }
  }
  fn vfx_snake_max(a : Double, b : Double) -> Double { if a < b { b } else { a } }
  fn vfx_snake_min(a : Double, b : Double) -> Double { if a < b { a } else { b } }
  let canonical = if time >= 0.0 && time < duration { time } else { phase * duration }
  let t = vfx_snake_wrap(canonical + (seed - 1).to_double() * 0.618 * duration, duration)
  vfx_scene_backdrop(field, palette, seed, variant, origin_y)

  fn vfx_snake_clamp(value : Double, low : Double, high : Double) -> Double {
    if value < low { low } else if value > high { high } else { value }
  }
  fn vfx_snake_smooth(value : Double) -> Double {
    let x = vfx_snake_clamp(value, 0.0, 1.0)
    x * x * (3.0 - 2.0 * x)
  }
  fn vfx_snake_floor_i(value : Double) -> Int32 { value.floor().to_int() }
  fn vfx_snake_round_i(value : Double) -> Int32 { (value + 0.5).floor().to_int() }
  fn vfx_snake_random(index : Int32, channel : Int32, salt : Int32) -> Double {
    indexed_art_noise(index, channel, seed + salt)
  }
  fn vfx_snake_range(index : Int32, channel : Int32, salt : Int32, low : Double, high : Double) -> Double {
    low + (high - low) * vfx_snake_random(index, channel, salt)
  }
  fn vfx_snake_paint(x : Double, y : Double, material : Int32, stop : Int32, light : Int32) -> Unit {
    vfx_paint(field, palette, origin_x + vfx_snake_floor_i(x * scale), origin_y + vfx_snake_floor_i(y * scale), material, stop, light)
  }
  fn vfx_snake_dot(x : Double, y : Double, material : Int32, stop : Int32, alpha : Double, salt : Int32, light : Int32) -> Unit {
    vfx_paint_dither(field, palette, origin_x + vfx_snake_floor_i(x * scale), origin_y + vfx_snake_floor_i(y * scale), material, stop, vfx_snake_clamp(alpha, 0.0, 1.0), seed + salt, light)
  }
  fn vfx_snake_line(x0 : Double, y0 : Double, x1 : Double, y1 : Double, material : Int32, stop : Int32, light : Int32) -> Unit {
    vfx_line(field, palette, origin_x + vfx_snake_floor_i(x0 * scale), origin_y + vfx_snake_floor_i(y0 * scale), origin_x + vfx_snake_floor_i(x1 * scale), origin_y + vfx_snake_floor_i(y1 * scale), material, stop, light)
  }
  fn vfx_snake_glow(x : Double, y : Double, vfx_snake_radius : Double, power : Double) -> Unit {
    vfx_light(field, origin_x + vfx_snake_round_i(x * scale), origin_y + vfx_snake_round_i(y * scale), vfx_snake_round_i(vfx_snake_radius * scale), (power * 255.0).to_int())
  }
  fn vfx_snake_disc(x : Double, y : Double, vfx_snake_radius : Double, material : Int32, stop : Int32, alpha : Double, salt : Int32) -> Unit {
    if vfx_snake_radius <= 0.0 || alpha <= 0.0 { return }
    let r2 = vfx_snake_radius * vfx_snake_radius
    for py in vfx_snake_floor_i(y - vfx_snake_radius)..=vfx_snake_round_i(y + vfx_snake_radius) {
      for px in vfx_snake_floor_i(x - vfx_snake_radius)..=vfx_snake_round_i(x + vfx_snake_radius) {
        let dx = px.to_double() + 0.5 - x
        let dy = py.to_double() + 0.5 - y
        if dx * dx + dy * dy <= r2 {
          vfx_snake_dot(px.to_double(), py.to_double(), material, stop, alpha, salt + px * 31 + py * 17, 0)
        }
      }
    }
  }

  let wave_k = tau / 30.0
  let wave_w = tau * 2.0 / duration
  fn vfx_snake_lift(u : Double, at : Double) -> Double {
    let wave = vfx_snake_max(0.0, @math.sin(wave_k * u - wave_w * at))
    let hump = @math.pow(wave, 0.85)
    let env = vfx_snake_smooth((u - 8.0) / 10.0) * (1.0 - vfx_snake_smooth((u - 56.0) / 12.0))
    let neck = if u < 12.0 { 6.0 * (1.0 - u / 12.0) * (1.0 - u / 12.0) } else { 0.0 }
    7.0 * hump * env + neck
  }
  fn vfx_snake_radius(u : Double) -> Double {
    if u < 6.0 { 3.3 } else { 3.4 + (0.6 - 3.4) * @math.pow((u - 6.0) / 64.0, 1.3) }
  }
  fn vfx_snake_bob(at : Double) -> Double { 0.8 * @math.sin(wave_w * at) }
  fn vfx_snake_tongue(at : Double) -> Double {
    for start in [0.3, 1.5] {
      let k = (at - start) / 0.5
      if k >= 0.0 && k < 1.0 { return @math.pow(vfx_snake_max(0.0, @math.sin(k * 3.141592653589793 * 3.0)), 0.6) }
    }
    0.0
  }

  // Soft contact shadows are laid down before the animal, as in drawBack.
  let mut u = 4.0
  while u <= 70.0 {
    let h = vfx_snake_lift(u, t)
    let alpha = 0.5 * (1.0 - vfx_snake_clamp(h / 10.0, 0.0, 1.0)) + 0.1
    let shadow_x = origin_x + vfx_snake_round_i((30.0 - u) * scale)
    let shadow_radius = if alpha > 0.32 { 3 } else { 2 }
    vfx_scene_shadow(field, palette, shadow_x, origin_y - 1, shadow_radius)
    vfx_paint_dither(field, palette, shadow_x, origin_y - 1, 1, 0, alpha * 0.45, seed + vfx_snake_round_i(u * 13.0), 0)
    u += 8.0
  }
  vfx_scene_shadow(field, palette, origin_x + vfx_snake_round_i(32.0 * scale), origin_y - 1, 5)

  // The forked vfx_snake_tongue sits behind the head and flicks in two three-beat bursts.
  let hb = vfx_snake_bob(t)
  let extension = vfx_snake_tongue(t)
  if extension > 0.05 {
    let tx = 37.5
    let ty = -8.2 + hb
    let length = 7.0 * extension
    let wiggle = @math.sin(t * 60.0) * 0.6 * extension
    vfx_snake_line(tx, ty, tx + length, ty + wiggle, 5, 2, 35)
    if length > 3.0 {
      vfx_snake_paint(tx + length + 1.0, ty + wiggle - 1.0, 5, 4, 55)
      vfx_snake_paint(tx + length + 1.0, ty + wiggle + 1.0, 5, 4, 55)
    }
  }

  // The reference's fixed offscreen grid supplies a crisp one-pixel silhouette.
  let grid_x = -44
  let grid_y = -24
  let grid_w = 88
  let grid_h = 26
  let occupied = FixedArray::make(grid_w * grid_h, false)
  fn vfx_snake_cell(x : Int32, y : Int32) -> Int32 { (y - grid_y) * grid_w + x - grid_x }
  fn vfx_snake_valid(x : Int32, y : Int32) -> Bool { x >= grid_x && x < grid_x + grid_w && y >= grid_y && y < grid_y + grid_h }
  fn vfx_snake_mark(x : Int32, y : Int32) -> Unit {
    if vfx_snake_valid(x, y) { occupied[vfx_snake_cell(x, y)] = true }
  }
  fn vfx_snake_filled(x : Int32, y : Int32) -> Bool { vfx_snake_valid(x, y) && occupied[vfx_snake_cell(x, y)] }

  // Column-by-column body: thickness follows the slope so humps keep their mass.
  let mut body_u = 70.0
  while body_u >= 2.0 {
    let x = 30.0 - body_u
    let r0 = vfx_snake_radius(body_u)
    let hump = vfx_snake_lift(body_u, t)
    let cy = -r0 - hump + (if body_u < 12.0 { hb * (1.0 - body_u / 12.0) } else { 0.0 })
    let slope = vfx_snake_lift(body_u + 0.5, t) - vfx_snake_lift(body_u - 0.5, t)
    let r = r0 * (1.0 + slope * slope).sqrt()
    let mut y = vfx_snake_floor_i(cy - r)
    while y <= vfx_snake_round_i(cy + r) {
      let v = (y.to_double() + 0.5 - cy) / r
      if v.abs() <= 1.0 {
        let mut material = if v < -0.5 { 3 } else if v < 0.1 { 2 } else if v < 0.45 { 2 } else { 4 }
        let mut stop = if v < -0.5 { 3 } else if v < 0.1 { 3 } else if v < 0.45 { 1 } else if v < 0.8 { 1 } else { 0 }
        let diamond = ((body_u + 2.0) % 7.0 - 3.5).abs() / 3.5 + (v + 0.25).abs() / 0.55
        if diamond < 0.85 && v < 0.35 && body_u > 4.0 {
          material = if diamond < 0.5 { 1 } else { 2 }
          stop = if diamond < 0.5 { 2 } else { 0 }
        }
        if v < -0.62 && hump > 4.5 && diamond >= 0.85 {
          material = if hump > 6.0 { 4 } else { 3 }
          stop = 4
        }
        if v > 0.45 && v < 0.8 && vfx_snake_floor_i(body_u) % 3 == 0 {
          material = 4
          stop = 2
        }
        vfx_snake_paint(x, y.to_double(), material, stop, if stop == 4 { 35 } else { 0 })
        vfx_snake_mark(vfx_snake_round_i(x), y)
      }
      y += 1
    }
    body_u -= 0.5
  }

  // Blunt raised wedge, slit eye, nostril, mouth and eye glint.
  let hx = 32.0
  let hy = -9.5 + hb
  let mut y = vfx_snake_floor_i(hy - 4.0)
  while y <= vfx_snake_round_i(hy + 4.0) {
    let mut x = vfx_snake_floor_i(hx - 5.0)
    while x <= vfx_snake_round_i(hx + 6.0) {
      let px = x.to_double() + 0.5
      let py = y.to_double() + 0.5
      let dx = (px - hx) / (if px > hx { 5.6 } else { 4.6 })
      let dy = (py - hy) / (3.6 - vfx_snake_max(0.0, px - hx) * 0.18)
      if dx * dx + dy * dy <= 1.0 {
        if dy > 0.55 {
          vfx_snake_paint(px, py, 4, 1, 0)
        } else if dy < -0.3 {
          vfx_snake_paint(px, py, 3, if dx < 0.3 { 4 } else { 3 }, if dx < 0.3 { 30 } else { 0 })
        } else {
          vfx_snake_paint(px, py, 2, 3, 0)
        }
        vfx_snake_mark(x, y)
      }
      x += 1
    }
    y += 1
  }
  vfx_snake_line(hx - 1.0, hy + 1.5, hx + 5.0, hy + 1.2, 1, 1, 0)
  vfx_snake_paint(hx + 1.0, hy - 2.0, 1, 0, 0)
  vfx_snake_paint(hx + 2.0, hy - 2.0, 4, 2, 15)
  vfx_snake_paint(hx + 1.0, hy - 1.0, 4, 2, 15)
  vfx_snake_paint(hx + 2.0, hy - 1.0, 1, 0, 0)
  vfx_snake_paint(hx + 1.0, hy - 3.0, 4, 4, 70)
  vfx_snake_paint(hx + 5.0, hy - 1.0, 1, 1, 0)

  let mut oy = 0
  while oy < grid_h {
    let mut ox = 0
    while ox < grid_w {
      let x = grid_x + ox
      let y = grid_y + oy
      if !vfx_snake_filled(x, y) && (vfx_snake_filled(x - 1, y) || vfx_snake_filled(x + 1, y) || vfx_snake_filled(x, y - 1) || vfx_snake_filled(x, y + 1)) {
        vfx_snake_paint(x.to_double(), y.to_double(), 1, 0, 0)
      }
      ox += 1
    }
    oy += 1
  }

  // Low dust puffs bloom where each rolling hump presses back onto the floor.
  for i in 0..<26 {
    let life = vfx_snake_range(i, 1, 7, 0.6, 1.1)
    let born = vfx_snake_random(i, 911, 7) * duration
    let age = t - born
    let age = age - age.floor() / duration * duration
    if age > life { continue }
    let mode = (vfx_snake_random(i, 2, 7) * 3.0).floor().to_int()
    let born_u = (3.141592653589793 + wave_w * born + mode.to_double() * tau) / wave_k
    if born_u < 18.0 || born_u > 60.0 { continue }
    let x = 30.0 - born_u + vfx_snake_range(i, 3, 7, -2.0, 2.0) - vfx_snake_range(i, 4, 7, 6.0, 16.0) * age
    let y = -0.5 - age * vfx_snake_range(i, 5, 7, 3.0, 8.0)
    let size = vfx_snake_range(i, 6, 7, 1.8, 3.4)
    let k = 1.0 - age / life
    let puff_age = 1.0 - k
    let r = size * (0.65 + vfx_snake_min(1.0, puff_age * 2.5) * 0.45 + puff_age * 0.4)
    let alpha = vfx_snake_min(1.0, puff_age * 12.0) * vfx_snake_min(1.0, k * 2.4) * 0.58
    vfx_snake_disc(x, y, r, 5, 0, alpha * 0.45, i * 17)
    vfx_snake_disc(x + r * 0.05, y + r * 0.06, r * 0.74, 5, 1, alpha * 0.62, i * 17 + 1)
    if puff_age < 0.5 {
      vfx_snake_disc(x - r * 0.22, y - r * 0.3, r * 0.5, 5, 3, alpha * 0.4 * (1.0 - puff_age * 2.0), i * 17 + 2)
    }
  }
  vfx_snake_glow(33.5, -11.0 + hb, 4.0, 0.35)
}
