///|
/// Pixelfx jellyfish: squeezing translucent bell, scalloped rim, oral arms, trailing tentacles and bubbles.
fn vfx_critter_jellyfish(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, phase : Double, seed : Int32, variant : Int32) -> Unit {
  let duration = 3.2
  let tau = 6.283185307179586
  let scale = 1.0
  let origin_x = 80
  let origin_y = 46
  fn vfx_jelly_wrap(value : Double, period : Double) -> Double {
    let r = value % period
    if r < 0.0 { r + period } else { r }
  }
  fn vfx_jelly_max(a : Double, b : Double) -> Double { if a < b { b } else { a } }
  fn vfx_jelly_min(a : Double, b : Double) -> Double { if a < b { a } else { b } }
  let canonical = if time >= 0.0 && time < duration { time } else { phase * duration }
  let t = vfx_jelly_wrap(canonical + (seed - 1).to_double() * 0.618 * duration, duration)
  fn vfx_jelly_clamp(value : Double, low : Double, high : Double) -> Double {
    if value < low { low } else if value > high { high } else { value }
  }
  fn vfx_jelly_lerp(a : Double, b : Double, u : Double) -> Double { a + (b - a) * u }
  fn vfx_jelly_seg(value : Double, start : Double, finish : Double) -> Double {
    vfx_jelly_clamp((value - start) / (finish - start), 0.0, 1.0)
  }
  fn vfx_jelly_out_cubic(value : Double) -> Double { 1.0 - @math.pow(1.0 - value, 3.0) }
  fn vfx_jelly_in_out_sine(value : Double) -> Double { (1.0 - @math.cos(3.141592653589793 * value)) / 2.0 }
  fn vfx_jelly_floor_i(value : Double) -> Int32 { value.floor().to_int() }
  fn vfx_jelly_round_i(value : Double) -> Int32 { (value + 0.5).floor().to_int() }
  fn vfx_jelly_random(index : Int32, channel : Int32, salt : Int32) -> Double {
    indexed_art_noise(index, channel, seed + salt)
  }
  fn vfx_jelly_range(index : Int32, channel : Int32, salt : Int32, low : Double, high : Double) -> Double {
    low + (high - low) * vfx_jelly_random(index, channel, salt)
  }
  fn vfx_jelly_dot(x : Double, y : Double, material : Int32, stop : Int32, alpha : Double, salt : Int32, light : Int32) -> Unit {
    vfx_paint_dither(field, palette, origin_x + vfx_jelly_floor_i(x * scale), origin_y + vfx_jelly_floor_i(y * scale), material, stop, vfx_jelly_clamp(alpha, 0.0, 1.0), seed + salt, light)
  }
  fn vfx_jelly_line(x0 : Double, y0 : Double, x1 : Double, y1 : Double, material : Int32, stop : Int32, light : Int32) -> Unit {
    vfx_line(field, palette, origin_x + vfx_jelly_floor_i(x0 * scale), origin_y + vfx_jelly_floor_i(y0 * scale), origin_x + vfx_jelly_floor_i(x1 * scale), origin_y + vfx_jelly_floor_i(y1 * scale), material, stop, light)
  }
  fn vfx_jelly_glow(x : Double, y : Double, radius : Double, power : Double) -> Unit {
    vfx_light(field, origin_x + vfx_jelly_round_i(x * scale), origin_y + vfx_jelly_round_i(y * scale), vfx_jelly_round_i(radius * scale), (power * 255.0).to_int())
  }
  fn vfx_jelly_bubble(x : Double, y : Double, radius : Double, alpha : Double, wobble : Double, salt : Int32) -> Unit {
    let a = vfx_jelly_clamp(alpha, 0.0, 1.0)
    if a <= 0.0 { return }
    if radius < 0.9 {
      vfx_jelly_dot(x, y, if radius < 0.7 { 1 } else { 5 }, if radius < 0.7 { 1 } else { 2 }, a, salt, 0)
      return
    }
    if radius < 1.5 {
      let px = vfx_jelly_floor_i(x)
      let py = vfx_jelly_floor_i(y)
      vfx_jelly_dot(px.to_double(), py.to_double(), 5, 4, a, salt, 20)
      vfx_jelly_dot((px + 1).to_double(), py.to_double(), 5, 4, a, salt + 1, 10)
      vfx_jelly_dot(px.to_double(), (py + 1).to_double(), 5, 2, a, salt + 2, 0)
      vfx_jelly_dot((px + 1).to_double(), (py + 1).to_double(), 1, 1, a, salt + 3, 0)
      vfx_jelly_glow(x + 0.5, y + 0.5, 3.0, 0.12 * a)
      return
    }
    let rx = radius * (1.0 + wobble)
    let ry = radius * (1.0 - wobble)
    let mut py = vfx_jelly_floor_i(y - ry - 1.0)
    while py <= vfx_jelly_round_i(y + ry + 1.0) {
      let mut px = vfx_jelly_floor_i(x - rx - 1.0)
      while px <= vfx_jelly_round_i(x + rx + 1.0) {
        let dx = (px.to_double() + 0.5 - x) / rx
        let dy = (py.to_double() + 0.5 - y) / ry
        let d = (dx * dx + dy * dy).sqrt() * radius
        if d <= radius + 0.5 && d > radius - 0.6 {
          let light = (-dx - dy) / 1.4142135623730951 / vfx_jelly_max(0.01, d / radius)
          let material = if light < -0.55 { 1 } else { 5 }
          let stop = if light > 0.45 { 4 } else if light < -0.55 { 1 } else { 2 }
          vfx_jelly_dot(px.to_double(), py.to_double(), material, stop, a, salt + px * 11 + py * 7, 0)
        }
        px += 1
      }
      py += 1
    }
    let hx = vfx_jelly_round_i(x - rx * 0.45)
    let hy = vfx_jelly_round_i(y - ry * 0.45)
    vfx_jelly_dot(hx.to_double(), hy.to_double(), 5, 4, a, salt + 5, 25)
    if radius >= 2.5 { vfx_jelly_dot((hx + 1).to_double(), hy.to_double(), 5, 4, a, salt + 6, 15); vfx_jelly_dot(hx.to_double(), (hy + 1).to_double(), 5, 4, a, salt + 7, 15) }
    if radius >= 2.0 { vfx_jelly_dot((vfx_jelly_round_i(x + rx * 0.5)).to_double(), (vfx_jelly_round_i(y + ry * 0.5)).to_double(), 5, 2, a, salt + 8, 0) }
    vfx_jelly_glow(x, y, radius * 2.4 + 2.0, 0.14 * a)
  }

  let beat = duration / 2.0
  fn vfx_jelly_squeeze(u : Double) -> Double {
    if u < 0.16 { return vfx_jelly_out_cubic(u / 0.16) }
    if u < 0.22 { return 1.0 }
    if u < 0.72 { return vfx_jelly_lerp(1.0, -0.14, vfx_jelly_in_out_sine((u - 0.22) / 0.5)) }
    vfx_jelly_lerp(-0.14, 0.0, vfx_jelly_in_out_sine((u - 0.72) / 0.28))
  }
  fn vfx_jelly_lift(u : Double) -> Double {
    if u < 0.42 { return -6.0 * vfx_jelly_out_cubic(vfx_jelly_seg(u, 0.04, 0.42)) }
    -6.0 + 6.0 * vfx_jelly_in_out_sine((u - 0.42) / 0.58)
  }
  fn vfx_jelly_bell(at : Double) -> (Double, Double, Double, Double, Double) {
    let at = vfx_jelly_wrap(at, duration)
    let u = (at - (at / beat).floor() * beat) / beat
    let c = vfx_jelly_squeeze(u)
    (2.0 * @math.sin(at / duration * tau), vfx_jelly_lift(u), c, 32.0 * (1.0 - 0.3 * c), 18.0 * (1.0 + 0.24 * c))
  }
  fn vfx_jelly_half_w(h : Double, b : (Double, Double, Double, Double, Double)) -> Double {
    let (_, _, c, w, height) = b
    if h > height { return -1.0 }
    let mut hw = w / 2.0 * (vfx_jelly_max(0.0, 1.0 - (vfx_jelly_max(0.0, h) / height) * (vfx_jelly_max(0.0, h) / height))).sqrt()
    if h < height * 0.3 { hw -= c * 2.4 * (1.0 - h / (height * 0.3)) }
    hw
  }
  fn vfx_jelly_scallop(dx : Double, b : (Double, Double, Double, Double, Double)) -> Double {
    1.1 * vfx_jelly_max(0.0, @math.sin(dx / (b.3 / 2.0) * 3.141592653589793 * 4.0 + 3.141592653589793 / 2.0))
  }
  fn vfx_jelly_inside(x : Double, y : Double, b : (Double, Double, Double, Double, Double)) -> Bool {
    let dx = x - b.0
    let h = b.1 - y
    if h < -vfx_jelly_scallop(dx, b) { return false }
    let hw = vfx_jelly_half_w(vfx_jelly_max(0.0, h), b)
    hw >= 0.0 && dx.abs() <= hw
  }
  fn vfx_jelly_strand(at : Double, q : Double, len : Double, step : Double, lag : Double, sway : Double, ph : Double, pull : Double, arm : Bool) -> Array[(Double, Double)] {
    let pts : Array[(Double, Double)] = []
    let b1 = vfx_jelly_bell(at)
    let root_x = if arm { q * b1.3 * 0.5 } else { q * vfx_jelly_half_w(0.5, b1) }
    let root_y = if arm { -1.0 } else { 0.5 }
    let mut s = 0.0
    while s <= len {
      let b = vfx_jelly_bell(at - s * lag)
      let relax = 1.0 - vfx_jelly_clamp(b.2, 0.0, 1.0)
      let off_x = if arm { q * b.3 * 0.5 } else { q * vfx_jelly_half_w(0.5, b) }
      let ox = vfx_jelly_lerp(root_x, off_x, 0.4)
      let wave = (0.3 + s * sway) * (0.55 + 0.65 * relax) * @math.sin(at / duration * tau * 2.0 - s * 0.11 + ph)
      let x = b.0 + ox + wave + ox * s * (0.009 * relax - 0.005 * pull * b.2)
      let y = b.1 + root_y + s * (0.88 + 0.05 * b.2)
      pts.push((x, y))
      s += step
    }
    pts
  }
  fn vfx_jelly_tentacle(pts : Array[(Double, Double)], back : Bool, index : Int32) -> Unit {
    let n = pts.length()
    for k in 1..<n {
      let u = k.to_double() / (n - 1).to_double()
      let (x0, y0) = pts[k - 1]
      let (x1, y1) = pts[k]
      let material = if back { if u < 0.3 { 2 } else if u < 0.7 { 2 } else { 2 } } else { if u < 0.2 { 3 } else if u < 0.45 { 3 } else if u < 0.78 { 2 } else { 2 } }
      let stop = if back { if u < 0.3 { 2 } else if u < 0.7 { 0 } else { 1 } } else { if u < 0.2 { 4 } else if u < 0.45 { 2 } else if u < 0.78 { 3 } else { 0 } }
      vfx_jelly_line(x0, y0, x1, y1, material, stop, if stop == 4 { 20 } else { 0 })
    }
    if back { return }
    let mut k = 3
    while k < n {
      let tw = @math.sin(t / duration * tau * 2.0 - k.to_double() * 0.5 + index.to_double() * 1.7)
      if tw >= 0.3 {
        let (x, y) = pts[k]
        vfx_jelly_dot(x, y, 5, if tw > 0.8 { 4 } else { 2 }, 1.0, k * 61 + index, if tw > 0.8 { 35 } else { 10 })
        vfx_jelly_glow(x, y, 3.5, 0.35 * tw)
      }
      k += 4
    }
  }
  fn vfx_jelly_arms(list : Array[(Array[(Double, Double)], Bool)], back : Bool) -> Unit {
    let alpha = if back { 0.6 } else { 0.88 }
    for (pts, is_back) in list {
      if is_back != back { continue }
      let n = pts.length()
      let mut last_row = -1000000
      for k in 1..<n {
        let (x0, y0) = pts[k - 1]
        let (x1, y1) = pts[k]
        let m = vfx_jelly_max(1.0, (y1 - y0).abs() * 2.0).ceil().to_int()
        for j in 0..<m {
          let q = j.to_double() / m.to_double()
          let x = vfx_jelly_lerp(x0, x1, q)
          let y = vfx_jelly_lerp(y0, y1, q)
          let u = (k.to_double() - 1.0 + q) / (n - 1).to_double()
          let wd = vfx_jelly_lerp(2.2, 0.6, u)
          let reach = wd.ceil().to_int()
          for i in (-reach)..=reach {
            if i.to_double().abs() > wd + 0.2 { continue }
            let material = if i < 0 { if back { 3 } else { 4 } } else if i > 0 { if back { 2 } else { 3 } } else { if back { 2 } else { 3 } }
            let stop = if i < 0 { if back { 2 } else { 4 } } else if i > 0 { if back { 0 } else { 2 } } else { if back { 2 } else { 4 } }
            vfx_jelly_dot(x + i.to_double(), y, material, stop, alpha, k * 101 + j * 7 + i, if stop == 4 { 12 } else { 0 })
          }
          let row = vfx_jelly_floor_i(y)
          if row != last_row && row % 3 == 0 && u < 0.85 {
            let odd = (row / 3) % 2 != 0
            let rx = x + (if odd { -wd - 1.2 } else { wd + 1.2 })
            vfx_jelly_dot(rx, y, if back { 3 } else { 4 }, if back { 2 } else { 4 }, alpha, row * 43 + k, 0)
          }
          last_row = row
        }
      }
    }
  }

  vfx_scene_sky(field, palette, seed, variant)
  for i in 0..<16 {
    let born = vfx_jelly_random(i, 911, 5) * duration
    let age = vfx_jelly_wrap(t - born, duration)
    let x = vfx_jelly_range(i, 1, 5, -42.0, 42.0) + @math.sin(age * 0.8 + vfx_jelly_random(i, 2, 5) * 6.0) * 3.0
    let y = vfx_jelly_range(i, 3, 5, -34.0, 66.0) + age * vfx_jelly_range(i, 4, 5, 1.0, 4.0)
    let tw = @math.sin(age * 2.2 + vfx_jelly_random(i, 5, 5) * 6.0)
    let alpha = vfx_jelly_min(1.0, vfx_jelly_min(age * 2.0, (duration - age) * 2.0)) * (0.35 + 0.35 * tw)
    vfx_jelly_dot(x, y, if tw > 0.8 { 5 } else { 2 }, if tw > 0.8 { 2 } else { 3 }, alpha, i * 67, 0)
  }

  let tents : Array[(Array[(Double, Double)], Bool, Int32)] = []
  for i in 0..<9 {
    let q = -0.88 + 1.76 * i.to_double() / 8.0 + vfx_jelly_range(i, 1, 4, -0.05, 0.05)
    let pts = vfx_jelly_strand(t, q, vfx_jelly_range(i, 2, 4, 36.0, 50.0), 1.5, 0.022, 0.065, vfx_jelly_range(i, 3, 4, 0.0, tau), 1.0, false)
    tents.push((pts, i % 2 == 1, i))
  }
  let arms : Array[(Array[(Double, Double)], Bool)] = []
  let arm_q = [-0.32, -0.1, 0.12, 0.3]
  for i in 0..<4 {
    let pts = vfx_jelly_strand(t, arm_q[i], vfx_jelly_range(i, 1, 9, 20.0, 27.0), 1.0, 0.03, 0.06, vfx_jelly_range(i, 2, 9, 0.0, tau) + i.to_double(), 0.4, true)
    arms.push((pts, i == 1 || i == 2))
  }

  // Each contraction expels a swelling ring of water, plankton and margin bubbles.
  for b in 0..<2 {
    let age = vfx_jelly_wrap(t - b.to_double() * beat - 0.05, duration)
    if age > 0.9 { continue }
    let b0 = vfx_jelly_bell(b.to_double() * beat + 0.05)
    let e = vfx_jelly_out_cubic(age / 0.9)
    let k = 1.0 - age / 0.9
    let cx = b0.0
    let cy = b0.1 + 3.0 + 14.0 * e
    let rx = b0.3 * 0.32 + 9.0 * e
    let ry = 1.5 + 2.5 * e
    for j in 0..<8 {
      let a = j.to_double() / 8.0 * tau + e * 0.8
      vfx_jelly_glow(cx + @math.cos(a) * rx, cy + @math.sin(a) * ry, 5.0 + 3.0 * e, 0.14 * k)
    }
    for j in 0..<7 {
      let a = j.to_double() / 7.0 * tau + e * 2.4 + b.to_double()
      let x = cx + @math.cos(a) * rx * 1.05
      let y = cy + @math.sin(a) * ry * 1.4 - @math.cos(a * 2.0) * 0.6
      if k < 0.15 && j % 2 == 1 { continue }
      vfx_jelly_dot(x, y, 5, if @math.sin(a) > 0.0 { 4 } else { 2 }, vfx_jelly_min(1.0, k * 2.5), b * 79 + j, 15)
      vfx_jelly_glow(x, y, 3.0, 0.3 * k)
    }
    for i in 0..<4 {
      let life = vfx_jelly_range(i, 1, 13, 1.4, 2.2)
      let ag = vfx_jelly_wrap(t - b.to_double() * beat - 0.08 - i.to_double() * 0.04, duration)
      if ag > life { continue }
      let rad = vfx_jelly_range(i, 2, 13, 0.6, 1.5)
      let sign = if vfx_jelly_random(i, 3, 13) < 0.5 { -1.0 } else { 1.0 }
      let x = b0.0 + sign * (b0.3 * 0.4 + vfx_jelly_range(i, 4, 13, 0.0, 4.0) + ag * vfx_jelly_range(i, 5, 13, 4.0, 10.0))
      let y = b0.1 + 2.0 - (14.0 + 10.0 * rad) * ag + 6.0 * @math.exp(-ag * 4.0)
      if y < -33.0 { continue }
      let alpha = vfx_jelly_min(1.0, vfx_jelly_min(ag * 6.0, vfx_jelly_min((life - ag) * 3.0, (y + 33.0) / 6.0)))
      vfx_jelly_bubble(x + @math.sin(ag * 5.0 + i.to_double()) * 0.8, y, rad, alpha, 0.0, b * 101 + i * 7)
    }
  }

  for (pts, back, index) in tents { if back { vfx_jelly_tentacle(pts, true, index) } }
  vfx_jelly_arms(arms, true)

  // The bell is rasterized into the reference's small grid, depth-shaded and outlined.
  let b = vfx_jelly_bell(t)
  let bx = vfx_jelly_round_i(b.0)
  let by = vfx_jelly_round_i(b.1)
  let grid_x = -22
  let grid_y = -28
  let grid_w = 44
  let grid_h = 36
  let bell_mat = FixedArray::make(grid_w * grid_h, -1)
  let bell_stop = FixedArray::make(grid_w * grid_h, 0)
  let bell_alpha = FixedArray::make(grid_w * grid_h, 1.0)
  let depths = FixedArray::make(grid_w * grid_h, 0)
  fn vfx_jelly_cell(x : Int32, y : Int32) -> Int32 { (y - grid_y) * grid_w + x - grid_x }
  fn vfx_jelly_valid(x : Int32, y : Int32) -> Bool { x >= grid_x && x < grid_x + grid_w && y >= grid_y && y < grid_y + grid_h }
  fn vfx_jelly_solid(x : Int32, y : Int32) -> Bool { vfx_jelly_valid(x, y) && bell_mat[vfx_jelly_cell(x, y)] >= 0 }
  let mut gy = 0
  while gy < grid_h {
    let mut gx = 0
    while gx < grid_w {
      let x = grid_x + gx
      let y = grid_y + gy
      if vfx_jelly_inside(x.to_double() + bx.to_double() + 0.5, y.to_double() + by.to_double() + 0.5, b) {
        let i = gy * grid_w + gx
        bell_mat[i] = 2
        bell_stop[i] = 2
        bell_alpha[i] = 1.0
      }
      gx += 1
    }
    gy += 1
  }
  let queue : Array[Int32] = []
  gy = 0
  while gy < grid_h {
    let mut gx = 0
    while gx < grid_w {
      if vfx_jelly_solid(grid_x + gx, grid_y + gy) {
        let edge = gx == 0 || gy == 0 || gx == grid_w - 1 || gy == grid_h - 1 || !vfx_jelly_solid(grid_x + gx - 1, grid_y + gy) || !vfx_jelly_solid(grid_x + gx + 1, grid_y + gy) || !vfx_jelly_solid(grid_x + gx, grid_y + gy - 1) || !vfx_jelly_solid(grid_x + gx, grid_y + gy + 1)
        if edge { let i = gy * grid_w + gx; depths[i] = 1; queue.push(i) }
      }
      gx += 1
    }
    gy += 1
  }
  let mut qi = 0
  while qi < queue.length() {
    let i = queue[qi]
    qi += 1
    let x = i % grid_w
    let y = i / grid_w
    let d = depths[i]
    if d >= 4 { continue }
    for (dx, dy) in [(1, 0), (-1, 0), (0, 1), (0, -1)] {
      let nx = x + dx
      let ny = y + dy
      if nx < 0 || nx >= grid_w || ny < 0 || ny >= grid_h { continue }
      let n = ny * grid_w + nx
      if bell_mat[n] >= 0 && depths[n] == 0 { depths[n] = d + 1; queue.push(n) }
    }
  }
  let iw = b.3 * 0.36
  let ih = b.4 * 0.66
  let gloss_x = b.0 - b.3 * 0.22
  let gloss_y = b.1 - b.4 * 0.78
  gy = 0
  while gy < grid_h {
    let mut gx = 0
    while gx < grid_w {
      let i = gy * grid_w + gx
      if bell_mat[i] >= 0 {
        let x = (grid_x + gx + bx).to_double() + 0.5
        let y = (grid_y + gy + by).to_double() + 0.5
        let dx = x - b.0
        let h = b.1 - y
        let v = h / b.4
        let d = if depths[i] == 0 { 4 } else { depths[i] }
        let mut material = 2
        let mut stop = 2
        let mut alpha = 0.26 + 0.2 * vfx_jelly_clamp(v, 0.0, 1.0)
        let ie = (dx / iw) * (dx / iw) + (vfx_jelly_max(0.0, h) / ih) * (vfx_jelly_max(0.0, h) / ih)
        if ie > 0.8 && ie < 1.12 && h > 0.5 { material = 3; stop = 2; alpha = 0.55 }
        if h < 1.0 { material = 3; stop = 4; alpha = 0.85 }
        if d == 2 { material = 3; stop = if v > 0.5 && dx < 0.0 { 4 } else { 2 }; alpha = 0.75 }
        if d == 1 { material = if dx < 0.0 && v > 0.25 { 4 } else { 3 }; stop = 4; alpha = 0.92 }
        let gx2 = x - gloss_x
        let gy2 = y - gloss_y
        if d == 2 && dx < -1.0 && v > 0.45 && gx2 * gx2 + gy2 * gy2 < 26.0 { material = 5; stop = 3; alpha = 1.0 }
        bell_mat[i] = material
        bell_stop[i] = stop
        bell_alpha[i] = alpha
      }
      gx += 1
    }
    gy += 1
  }
  for side in [-1.0, 1.0] {
    let mut h = 2.0
    while h < b.4 - 2.0 {
      let hw = vfx_jelly_half_w(h, b)
      let x = b.0 + side * hw * 0.9
      let y = b.1 - h
      let ix = vfx_jelly_floor_i(x - bx.to_double())
      let iy = vfx_jelly_floor_i(y - by.to_double())
      if vfx_jelly_valid(ix, iy) {
        let i = vfx_jelly_cell(ix, iy)
        if depths[i] >= 3 { bell_mat[i] = 3; bell_stop[i] = 1; bell_alpha[i] = 0.5 }
      }
      h += 1.0
    }
  }
  let pulse = 0.5 + 0.5 * b.2
  let cy = b.1 - b.4 * 0.42
  let rx = b.3 * 0.2
  let ry = b.4 * 0.2
  let mut y = vfx_jelly_floor_i(cy - ry)
  while y <= vfx_jelly_round_i(cy + ry) {
    let mut x = vfx_jelly_floor_i(b.0 - rx)
    while x <= vfx_jelly_round_i(b.0 + rx) {
      let d = ((x.to_double() + 0.5 - b.0) / rx) * ((x.to_double() + 0.5 - b.0) / rx) + ((y.to_double() + 0.5 - cy) / ry) * ((y.to_double() + 0.5 - cy) / ry)
      let ix = x - bx
      let iy = y - by
      if d <= 1.0 && vfx_jelly_valid(ix, iy) {
        let i = vfx_jelly_cell(ix, iy)
        if depths[i] >= 2 {
          bell_mat[i] = if d < 0.3 { 4 } else { 3 }
          bell_stop[i] = if d < 0.3 { 4 } else if d < 0.65 { 4 } else { 2 }
          bell_alpha[i] = if d < 0.3 { 0.9 } else { 0.6 }
        }
      }
      x += 1
    }
    y += 1
  }
  let outline : Array[Int32] = []
  gy = 0
  while gy < grid_h {
    let mut gx = 0
    while gx < grid_w {
      let x = grid_x + gx
      let y = grid_y + gy
      if !vfx_jelly_solid(x, y) && (vfx_jelly_solid(x - 1, y) || vfx_jelly_solid(x + 1, y) || vfx_jelly_solid(x, y - 1) || vfx_jelly_solid(x, y + 1)) {
        let ny = (if vfx_jelly_solid(x, y - 1) { 1 } else { 0 }) - (if vfx_jelly_solid(x, y + 1) { 1 } else { 0 })
        if ny <= 0 { outline.push(gy * grid_w + gx) }
      }
      gx += 1
    }
    gy += 1
  }
  for i in outline { bell_mat[i] = 1; bell_stop[i] = 0; bell_alpha[i] = 0.9 }
  gy = 0
  while gy < grid_h {
    let mut gx = 0
    while gx < grid_w {
      let i = gy * grid_w + gx
      if bell_mat[i] >= 0 {
        vfx_jelly_dot((grid_x + gx + bx).to_double(), (grid_y + gy + by).to_double(), bell_mat[i], bell_stop[i], bell_alpha[i], i * 5, if bell_stop[i] == 4 { 22 } else { 0 })
      }
      gx += 1
    }
    gy += 1
  }
  vfx_jelly_glow(b.0, b.1 - b.4 * 0.45, 30.0 + 6.0 * b.2, 0.22 + 0.12 * pulse)
  vfx_jelly_glow(b.0, b.1 - b.4 * 0.45, 11.0, 0.14 + 0.16 * pulse)
  for side in [-1.0, 1.0] {
    for q in [0.14, 0.42, 0.78] {
      let x = b.0 + side * vfx_jelly_half_w(0.5, b) * q
      let y = b.1 + 1.0
      let tw = 0.6 + 0.4 * @math.sin(t / duration * tau * 3.0 + q * 9.0 + side)
      vfx_jelly_dot(x, y, 5, if tw > 0.85 { 4 } else { 2 }, 1.0, vfx_jelly_round_i(q * 100.0) + side.to_int() * 7, 25)
      vfx_jelly_glow(x, y, 4.0, 0.4 * tw)
    }
  }

  vfx_jelly_arms(arms, false)
  for (pts, back, index) in tents { if !back { vfx_jelly_tentacle(pts, false, index) } }

  // A second stream of larger bubbles wobbles up in front of the animal.
  for i in 0..<7 {
    let life = vfx_jelly_range(i, 1, 5, 1.8, 3.0)
    let born = vfx_jelly_random(i, 911, 5) * duration
    let age = vfx_jelly_wrap(t - born, duration)
    let radius = if vfx_jelly_random(i, 2, 5) < 0.6 { vfx_jelly_range(i, 3, 5, 0.6, 1.4) } else { vfx_jelly_range(i, 4, 5, 1.6, 2.6) }
    let x0 = vfx_jelly_range(i, 5, 5, -30.0, 30.0)
    let y0 = vfx_jelly_range(i, 6, 5, 10.0, 70.0)
    let speed = 20.0 + 13.0 * radius
    let end = vfx_jelly_min(life, (y0 + 30.0) / speed)
    if age > end { continue }
    let ph = vfx_jelly_random(i, 7, 5) * tau
    let x = x0 + @math.sin(age * (4.0 + 2.0 / radius) + ph) * (0.6 + radius * 0.8)
    let y = y0 - speed * age
    vfx_jelly_bubble(x, y, radius, vfx_jelly_min(1.0, vfx_jelly_min(age * 3.0, (end - age) * 3.0)), 0.1 * @math.sin(age * 9.0 + ph), i * 109)
  }
  vfx_jelly_glow(b.0, b.1 + 6.0, 58.0, 0.14)
}
