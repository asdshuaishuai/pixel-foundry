///|
/// Pixelfx slime: squash-and-hop jelly, expressive face, puddle, bubbles and returning droplets.
fn vfx_critter_slime(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, phase : Double, seed : Int32, variant : Int32) -> Unit {
  let duration = 1.8
  let tau = 6.283185307179586
  let scale = 1.0
  let origin_x = 80
  let origin_y = 96
  fn vfx_slime_wrap(value : Double, period : Double) -> Double {
    let r = value % period
    if r < 0.0 { r + period } else { r }
  }
  fn vfx_slime_max(a : Double, b : Double) -> Double { if a < b { b } else { a } }
  fn vfx_slime_min(a : Double, b : Double) -> Double { if a < b { a } else { b } }
  fn vfx_slime_max_i(a : Int32, b : Int32) -> Int32 { if a < b { b } else { a } }
  let canonical = if time >= 0.0 && time < duration { time } else { phase * duration }
  let t = vfx_slime_wrap(canonical + (seed - 1).to_double() * 0.618 * duration, duration)
  fn vfx_slime_clamp(value : Double, low : Double, high : Double) -> Double {
    if value < low { low } else if value > high { high } else { value }
  }
  fn vfx_slime_seg(value : Double, start : Double, finish : Double) -> Double {
    vfx_slime_clamp((value - start) / (finish - start), 0.0, 1.0)
  }
  fn vfx_slime_smooth(start : Double, finish : Double, value : Double) -> Double {
    let x = vfx_slime_seg(value, start, finish)
    x * x * (3.0 - 2.0 * x)
  }
  fn vfx_slime_floor_i(value : Double) -> Int32 { value.floor().to_int() }
  fn vfx_slime_round_i(value : Double) -> Int32 { (value + 0.5).floor().to_int() }
  fn vfx_slime_random(index : Int32, channel : Int32, salt : Int32) -> Double {
    indexed_art_noise(index, channel, seed + salt)
  }
  fn vfx_slime_range(index : Int32, channel : Int32, salt : Int32, low : Double, high : Double) -> Double {
    low + (high - low) * vfx_slime_random(index, channel, salt)
  }
  fn vfx_slime_paint(x : Double, y : Double, material : Int32, stop : Int32, light : Int32) -> Unit {
    vfx_paint(field, palette, origin_x + vfx_slime_floor_i(x * scale), origin_y + vfx_slime_floor_i(y * scale), material, stop, light)
  }
  fn vfx_slime_dot(x : Double, y : Double, material : Int32, stop : Int32, alpha : Double, salt : Int32, light : Int32) -> Unit {
    vfx_paint_dither(field, palette, origin_x + vfx_slime_floor_i(x * scale), origin_y + vfx_slime_floor_i(y * scale), material, stop, vfx_slime_clamp(alpha, 0.0, 1.0), seed + salt, light)
  }
  fn vfx_slime_line(x0 : Double, y0 : Double, x1 : Double, y1 : Double, material : Int32, stop : Int32, light : Int32) -> Unit {
    vfx_line(field, palette, origin_x + vfx_slime_floor_i(x0 * scale), origin_y + vfx_slime_floor_i(y0 * scale), origin_x + vfx_slime_floor_i(x1 * scale), origin_y + vfx_slime_floor_i(y1 * scale), material, stop, light)
  }
  fn vfx_slime_glow(x : Double, y : Double, radius : Double, power : Double) -> Unit {
    vfx_light(field, origin_x + vfx_slime_round_i(x * scale), origin_y + vfx_slime_round_i(y * scale), vfx_slime_round_i(radius * scale), (power * 255.0).to_int())
  }
  fn vfx_slime_curve(value : Double, keys : Array[(Double, Double)]) -> Double {
    if value <= keys[0].0 { return keys[0].1 }
    for i in 1..<keys.length() {
      let (x0, v0) = keys[i - 1]
      let (x1, v1) = keys[i]
      if value <= x1 {
        let u = (value - x0) / (if x1 == x0 { 1.0 } else { x1 - x0 })
        return v0 + (v1 - v0) * u * u * (3.0 - 2.0 * u)
      }
    }
    keys[keys.length() - 1].1
  }
  fn vfx_slime_spring(age : Double, hz : Double, damp : Double) -> Double {
    if age < 0.0 { 0.0 } else { @math.exp(-age * damp) * @math.cos(age * hz * tau) }
  }
  fn vfx_slime_pose(at : Double) -> (Double, Double, Double, Double, Double, Double, Double, Double) {
    let age = vfx_slime_wrap(at - 1.44, duration)
    let mut s = 0.0
    let mut by = 0.0
    let mut lean = 0.0
    let mut round = 0.1
    let mut q = -1.0
    if at >= 0.9 && at < 1.44 {
      q = (at - 0.9) / 0.54
      by = -24.0 * 4.0 * q * (1.0 - q)
      s = vfx_slime_curve(q, [(0.0, 0.36), (0.4, 0.02), (0.55, -0.05), (0.85, 0.08), (1.0, 0.16)])
      round = 0.1 + 0.8 * vfx_slime_smooth(0.0, 0.16, q) * (1.0 - vfx_slime_smooth(0.86, 1.0, q))
    } else if at >= 0.84 && at < 0.9 {
      let u = vfx_slime_seg(at, 0.84, 0.9)
      s = -0.3 + 0.66 * (1.0 - @math.pow(1.0 - u, 3.0))
    } else if at >= 0.5 && at < 0.84 {
      let u = vfx_slime_seg(at, 0.5, 0.84)
      s = -0.3 * (1.0 - @math.cos(3.141592653589793 * u)) / 2.0 + 0.018 * @math.sin(at * tau * 16.0) * vfx_slime_smooth(0.55, 1.0, u)
    } else {
      s = if age < 0.06 { -0.46 } else { -0.46 * vfx_slime_spring(age - 0.06, 2.1, 4.6) }
      lean = 0.07 * @math.exp(-age * 4.0) * @math.sin(age * tau * 1.9)
      if at < 0.5 { s += 0.02 * @math.sin(at / 0.5 * tau) }
    }
    let w = 36.0 / (1.0 + s).sqrt()
    let h = 26.0 * (1.0 + s)
    (s, by, lean, round, q, age, w, h)
  }
  fn vfx_slime_half_w(v : Double, pose : (Double, Double, Double, Double, Double, Double, Double, Double)) -> Double {
    if v < 0.0 || v > 1.0 { return -1.0 }
    let (_, _, _, round, _, _, w, h) = pose
    if v >= 0.4 {
      let q = (v - 0.4) / 0.6
      return w / 2.0 * (1.0 - q * q).sqrt()
    }
    let q = (0.4 - v) / 0.4
    let hb = v * h
    let mut hw = w / 2.0 * (vfx_slime_max(0.0, 1.0 - round * q * q)).sqrt()
    if hb < 3.0 { hw -= 3.0 - (vfx_slime_max(0.0, 9.0 - (3.0 - hb) * (3.0 - hb))).sqrt() }
    hw
  }
  fn vfx_slime_inside(pose : (Double, Double, Double, Double, Double, Double, Double, Double), x : Double, y : Double) -> Bool {
    let (_, by, lean, _, _, _, _, h) = pose
    let v = (by - 1.0 - y) / h
    let hw = vfx_slime_half_w(v, pose)
    hw >= 0.0 && (x - lean * v * h).abs() <= hw
  }
  fn vfx_slime_toss(x : Double, y : Double, vx : Double, vy : Double, age : Double, gravity : Double, floor : Double) -> (Double, Double, Double, Double, Bool, Double, Double) {
    let land = (-vy + (vfx_slime_max(0.0, vy * vy + 2.0 * gravity * (floor - y))).sqrt()) / gravity
    if age < land {
      (x + vx * age, y + vy * age + 0.5 * gravity * age * age, vx, vy + gravity * age, false, land, x + vx * land)
    } else {
      (x + vx * land, floor, 0.0, 0.0, true, land, x + vx * land)
    }
  }
  fn vfx_slime_droplet(i : Int32, age : Double) -> (Double, Double, Double, Double, Bool, Double, Double, Int32, Double, Double, Bool) {
    let a = -3.141592653589793 / 2.0 + vfx_slime_range(i, 1, 7, -1.2, 1.2)
    let speed = vfx_slime_range(i, 2, 7, 60.0, 118.0)
    let size = if vfx_slime_random(i, 3, 7) < 0.35 { 1 } else if vfx_slime_random(i, 4, 7) < 0.7 { 2 } else { 3 }
    let fa = a + 3.141592653589793 / 2.0
    let x0 = @math.sin(fa) * 21.0
    let y0 = -1.0 - @math.cos(fa) * 12.5
    let (tx, ty, vx, vy, landed, at, lx) = vfx_slime_toss(x0, y0, @math.cos(a) * speed * 0.75, @math.sin(a) * speed, age, 640.0, -1.0)
    let mut x = tx
    let y = ty
    let mut splat = 0.0
    let mut k = 1.0
    let mut gone = false
    if landed {
      let home = (if lx < 0.0 { -1.0 } else { 1.0 }) * 13.0
      let dur = vfx_slime_min(0.55, 0.22 + (lx - home).abs() / 60.0)
      let u = vfx_slime_seg(age - at - 0.14, 0.0, dur)
      let e = (1.0 - @math.cos(3.141592653589793 * u)) / 2.0
      x = lx + (home - lx) * e
      k = 1.0 - u
      gone = u >= 1.0
      splat = vfx_slime_clamp(1.0 - (age - at) / 0.14, 0.0, 1.0)
    }
    (x, y, vx, vy, landed, at, lx, size, splat, k, gone)
  }
  fn vfx_slime_puddle_r(at : Double, pose : (Double, Double, Double, Double, Double, Double, Double, Double)) -> Double {
    let (_, _, _, _, q, age, w, _) = pose
    if q >= 0.0 { return (36.0 / (1.36).sqrt() / 2.0 + 3.0) * (1.0 - 0.22 * q) }
    let splash = if at >= 1.44 || at < 0.5 { 1.0 } else { 0.0 }
    w / 2.0 + 3.0 + 9.0 * @math.exp(-age * 5.0) * (1.0 - @math.exp(-age * 40.0)) * splash
  }

  let pose = vfx_slime_pose(t)
  let (_, by, lean, _, q, age, _, _) = pose
  let yb = by - 1.0
  vfx_scene_backdrop(field, palette, seed, variant, origin_y)
  let puddle_r = vfx_slime_puddle_r(t, pose)
  vfx_scene_shadow(field, palette, origin_x, origin_y, vfx_slime_round_i(puddle_r * scale))

  // drawBack: wet puddle, its bubbles, landed droplets and the snapping goo string.
  let hp = vfx_slime_min(2.4, 0.9 + puddle_r * 0.06)
  let mut x = vfx_slime_floor_i(-puddle_r)
  while x <= vfx_slime_round_i(puddle_r) {
    let d = (x.to_double() + 0.5).abs() / puddle_r
    if d <= 1.0 {
      let top = -1 - vfx_slime_round_i((1.0 - d * d).sqrt() * hp)
      let mut y = top
      while y <= 0 {
        let mut material = if y == top { 3 } else if y == 0 { 2 } else { 3 }
        let mut stop = if y == top { 4 } else if y == 0 { 0 } else { 2 }
        if d > 0.88 { material = if y == top { 3 } else { 2 }; stop = if y == top { 2 } else { 2 } }
        if y == top && d < 0.88 {
          let n = vfx_slime_random(x, 1, 31) * 0.7 + vfx_slime_random(x, 2, 47) * 0.3
          if n > 0.55 { material = 4; stop = 4 }
        } else if y == top + 1 && d < 0.8 && vfx_slime_random(x, 3, 59) > 0.3 {
          material = 3; stop = 4
        }
        vfx_slime_paint(x.to_double(), y.to_double(), material, stop, if stop == 4 { 20 } else { 0 })
        y += 1
      }
      if d > 0.96 { vfx_slime_paint(x.to_double(), (top - 1).to_double(), 1, 0, 0) }
    }
    x += 1
  }
  for i in 0..<4 {
    let life = vfx_slime_range(i, 1, 17, 0.45, 0.75)
    let born = vfx_slime_random(i, 911, 17) * duration
    let ag = vfx_slime_wrap(t - born, duration)
    if ag > life { continue }
    let x = vfx_slime_range(i, 2, 17, -0.85, 0.85) * puddle_r
    let k = ag / life
    let rb = vfx_slime_range(i, 3, 17, 1.4, 2.6) * (0.3 + 0.7 * (1.0 - @math.pow(1.0 - vfx_slime_min(1.0, k * 1.25), 3.0)))
    if x.abs() < pose.6 / 2.0 + 1.0 && q < 0.0 { continue }
    let sy = -1.0 - vfx_slime_round_i((vfx_slime_max(0.0, 1.0 - (x / puddle_r) * (x / puddle_r))).sqrt() * hp).to_double()
    if k < 0.85 {
      let mut y = vfx_slime_floor_i(sy - rb)
      while y <= vfx_slime_floor_i(sy) {
        let mut xx = vfx_slime_floor_i(x - rb - 1.0)
        while xx <= vfx_slime_round_i(x + rb + 1.0) {
          let dx = xx.to_double() + 0.5 - x
          let dy = y.to_double() + 0.5 - sy
          let dd = (dx * dx + dy * dy).sqrt()
          if dd <= rb + 0.5 {
            if dd > rb - 0.7 {
              vfx_slime_dot(xx.to_double(), y.to_double(), if dx < 0.0 && dy < -rb * 0.3 { 4 } else { 3 }, if dx < 0.0 && dy < -rb * 0.3 { 4 } else { 2 }, 1.0, i * 41 + xx * 7 + y, 0)
            } else {
              vfx_slime_dot(xx.to_double(), y.to_double(), 3, 4, 0.3, i * 41 + xx * 7 + y, 0)
            }
          }
          xx += 1
        }
        y += 1
      }
      vfx_slime_glow(x, sy - rb * 0.5, rb * 2.0 + 3.0, 0.2)
    } else {
      let pop = (k - 0.85) / 0.15
      for (dx, dy) in [(1.0, 0.0), (-1.0, 0.0), (0.6, -0.7), (-0.6, -0.7), (0.0, -1.0)] {
        vfx_slime_dot(x + dx * (2.0 + 3.0 * pop), sy + dy * (2.0 + 3.0 * pop), 4, 4, 1.2 - pop, i * 43, 15)
      }
    }
  }
  for i in 0..<12 {
    let (x, _, _, _, landed, _, lx, size, splat, k, gone) = vfx_slime_droplet(i, age)
    if !landed || gone { continue }
    let x = vfx_slime_round_i(x)
    let w = size + (if splat > 0.0 { 1 } else { 0 })
    for j in 0..<w { vfx_slime_paint((x - (w >> 1) + j).to_double(), -1.0, if j == 0 { 3 } else { 3 }, if j == 0 { 4 } else { 2 }, 0) }
    if size >= 2 && splat <= 0.0 { vfx_slime_paint(x.to_double(), -2.0, 3, 4, 10); vfx_slime_paint((x - 1).to_double(), -2.0, 3, 2, 0) }
    vfx_slime_paint(x.to_double(), 0.0, 2, 1, 0)
    let dir = if lx - x.to_double() < 0.0 { -1 } else { 1 }
    for j in 1..<(vfx_slime_min(8.0, (lx - x.to_double()).abs()).to_int()) {
      vfx_slime_dot((x + dir * j).to_double(), 0.0, 2, 0, 0.7 - j.to_double() * 0.08, i * 47 + j, 0)
    }
    vfx_slime_glow(x.to_double(), -1.0, 5.0, 0.25 * k + 0.1)
  }
  if t >= 0.9 && t < 0.965 {
    let bot = yb
    let u = (t - 0.9) / 0.065
    let mut y = vfx_slime_floor_i(bot)
    while y < 0 {
      let m = @math.sin((y.to_double() - bot) / -bot * 3.141592653589793)
      vfx_slime_paint(-1.0, y.to_double(), 3, 2, 0)
      if m * u < 0.45 { vfx_slime_paint(0.0, y.to_double(), 2, 2, 0) }
      y += 1
    }
  } else if t >= 0.965 && t < 1.265 {
    let a2 = t - 0.965
    let snap = vfx_slime_pose(0.965)
    let ys = snap.1 - 1.0
    let (_, fy, _, _, landed, _, _) = vfx_slime_toss(-1.0, ys * 0.45, 0.0, 0.0, a2, 640.0 * 1.3, -2.0)
    if !landed { vfx_slime_paint(-1.0, fy, 3, 4, 15); vfx_slime_paint(-1.0, fy - 1.0, 2, 2, 0) }
    let nub = 3.0 * (1.0 - a2 / 0.12)
    for j in 0..<3 { if j.to_double() < nub { vfx_slime_paint(-1.0, by + j.to_double(), 2, if j == 0 { 1 } else { 2 }, 0) } }
  }

  // The body is assembled in the reference's local grid so its outline follows every squash.
  let grid_x = -30
  let grid_y = -64
  let grid_w = 60
  let grid_h = 66
  let body_mat = FixedArray::make(grid_w * grid_h, -1)
  let body_stop = FixedArray::make(grid_w * grid_h, 0)
  let body_alpha = FixedArray::make(grid_w * grid_h, 1.0)
  fn vfx_slime_cell(x : Int32, y : Int32) -> Int32 { (y - grid_y) * grid_w + x - grid_x }
  fn vfx_slime_valid(x : Int32, y : Int32) -> Bool { x >= grid_x && x < grid_x + grid_w && y >= grid_y && y < grid_y + grid_h }
  fn vfx_slime_set(x : Int32, y : Int32, material : Int32, stop : Int32, alpha : Double) -> Unit {
    if !vfx_slime_valid(x, y) { return }
    let i = vfx_slime_cell(x, y)
    body_mat[i] = material
    body_stop[i] = stop
    body_alpha[i] = alpha
  }
  let w = pose.6
  let h = pose.7
  let cx = lean * 0.45 * h
  let cy = yb - h * 0.5
  let lx = cx - w * 0.24
  let ly = cy - h * 0.36
  fn vfx_slime_lit(x : Double, y : Double, k : Double) -> Bool {
    vfx_slime_inside(pose, lx + (x - lx) / k, ly + (y - ly) / k)
  }
  let half = w / 2.0 + 3.0
  let mut y = vfx_slime_floor_i(yb - h - 1.0)
  while y <= vfx_slime_floor_i(yb) {
    let mut x = vfx_slime_floor_i(-half)
    while x <= vfx_slime_round_i(half) {
      let px = x.to_double() + 0.5
      let py = y.to_double() + 0.5
      if vfx_slime_inside(pose, px, py) {
        let mut material = if vfx_slime_lit(px, py, 0.42) || vfx_slime_lit(px, py, 0.7) { 3 } else { 2 }
        let mut stop = if vfx_slime_lit(px, py, 0.42) { 4 } else if vfx_slime_lit(px, py, 0.7) { 2 } else { 2 }
        let mut alpha = 0.92
        let v = (yb - py) / h
        if v < 0.3 && vfx_slime_inside(pose, px, py + 1.4) {
          if !vfx_slime_inside(pose, px, py + 2.4) { material = 3; stop = 4 } else if v < 0.2 { material = 3; stop = 2 }
        }
        if !vfx_slime_inside(pose, px + 2.0, py + 2.4) { material = 2; stop = 0; alpha = 1.0 }
        let angle = @math.atan2(py - cy, (px - cx) * (h / w))
        if !vfx_slime_inside(pose, px - 1.6, py - 1.6) && vfx_slime_inside(pose, px - 0.7, py - 0.7) && angle > -2.75 && angle < -1.55 {
          material = if angle > -2.45 && angle < -1.8 { 4 } else { 3 }
          stop = 4; alpha = 1.0
        }
        if material == 2 && stop == 0 && vfx_slime_inside(pose, px + 1.0, py + 1.2) && !vfx_slime_inside(pose, px + 2.0, py + 2.4) && angle > 0.3 && angle < 1.5 {
          material = 3; stop = 2
        }
        vfx_slime_set(x, y, material, stop, alpha)
      }
      x += 1
    }
    y += 1
  }
  let hx = vfx_slime_round_i(cx - w * 0.27)
  let hy = vfx_slime_round_i(cy - h * 0.14)
  if vfx_slime_inside(pose, hx.to_double() - 1.0, hy.to_double()) && vfx_slime_inside(pose, hx.to_double() + 1.0, hy.to_double() + 1.0) {
    vfx_slime_set(hx, hy, 4, 4, 1.0)
    vfx_slime_set(hx, hy + 1, 3, 4, 1.0)
  }

  // Face: wind-up squint, wide air eyes, splat shut-eye and resting blink.
  let ev = 0.47
  let ey = vfx_slime_round_i(yb - h * ev)
  let ex = vfx_slime_max_i(3, vfx_slime_round_i(w * 0.16))
  let xc = vfx_slime_round_i(lean * ev * h)
  let air = q >= 0.0
  let shut = age < 0.16 && !air
  let blink = t > 0.22 && t < 0.29
  let wind = if t >= 0.5 && t < 0.9 { vfx_slime_seg(t, 0.5, 0.84) } else { 0.0 }
  let look = if air { if q < 0.45 { -1 } else if q > 0.7 { 1 } else { 0 } } else { 0 }
  let eh = vfx_slime_round_i(vfx_slime_clamp(4.0 * (1.0 + pose.0 * 0.8) - wind * 2.0 + (if air && q < 0.6 { 1.0 } else { 0.0 }), 1.0, 5.0))
  for side in [-1, 1] {
    let x = xc + side * ex - (if side > 0 { 1 } else { 0 })
    if shut {
      let a = if side < 0 { 0 } else { 1 }
      let b = 1 - a
      vfx_slime_set(x + a, ey - 1, 1, 0, 1.0)
      vfx_slime_set(x + b, ey, 1, 0, 1.0)
      vfx_slime_set(x + a, ey + 1, 1, 0, 1.0)
    } else if blink {
      vfx_slime_set(x, ey + 1, 1, 0, 1.0)
      vfx_slime_set(x + 1, ey + 1, 1, 0, 1.0)
    } else {
      let top = ey + 2 - eh + look
      for k in 0..<eh { vfx_slime_set(x, top + k, 1, 0, 1.0); vfx_slime_set(x + 1, top + k, 1, 0, 1.0) }
      vfx_slime_set(x + (if look > 0 { 1 } else { 0 }), top + (if look > 0 { 1 } else { 0 }), 4, 4, 1.0)
      if eh >= 4 { vfx_slime_set(x + 1, top + eh - 1, 2, 0, 1.0) }
    }
  }
  let my = vfx_slime_round_i(yb - h * 0.31)
  if air && q < 0.75 {
    vfx_slime_set(xc, my, 1, 0, 1.0); vfx_slime_set(xc - 1, my, 1, 0, 1.0)
    vfx_slime_set(xc, my + 1, 1, 1, 1.0); vfx_slime_set(xc - 1, my + 1, 1, 1, 1.0)
  } else if !shut {
    vfx_slime_set(xc, my, 1, 1, 1.0); vfx_slime_set(xc - 1, my, 1, 1, 1.0)
  }
  if t <= 0.4 {
    let v = 0.18 + 0.68 * (t / 0.4) * (t / 0.4)
    let hw = vfx_slime_half_w(v, pose)
    let x = vfx_slime_round_i(lean * v * h - hw * (0.35 - 0.3 * t / 0.4))
    let y = vfx_slime_round_i(by - 1.0 - v * h)
    vfx_slime_set(x, y, 4, 4, 1.0); vfx_slime_set(x + 1, y, 3, 4, 1.0)
    vfx_slime_set(x, y + 1, 3, 4, 1.0); vfx_slime_set(x + 1, y + 1, 3, 2, 1.0)
  }
  let edge_source = FixedArray::make(grid_w * grid_h, -1)
  for i in 0..<edge_source.length() { edge_source[i] = body_mat[i] }
  let mut gy = 0
  while gy < grid_h {
    let mut gx = 0
    while gx < grid_w {
      let i = gy * grid_w + gx
      let edge = (gx > 0 && edge_source[i - 1] >= 0) || (gx + 1 < grid_w && edge_source[i + 1] >= 0) || (gy > 0 && edge_source[i - grid_w] >= 0) || (gy + 1 < grid_h && edge_source[i + grid_w] >= 0)
      if body_mat[i] < 0 && edge {
        let x = grid_x + gx
        let y = grid_y + gy
        let upper_left = y.to_double() < yb - h * 0.5 && x <= vfx_slime_round_i(cx)
        body_mat[i] = 1
        body_stop[i] = if upper_left { 2 } else { 0 }
        body_alpha[i] = 1.0
      }
      gx += 1
    }
    gy += 1
  }
  gy = 0
  while gy < grid_h {
    let mut gx = 0
    while gx < grid_w {
      let i = gy * grid_w + gx
      if body_mat[i] >= 0 {
        vfx_slime_dot((grid_x + gx).to_double(), (grid_y + gy).to_double(), body_mat[i], body_stop[i], body_alpha[i], i * 3, if body_stop[i] == 4 { 18 } else { 0 })
      }
      gx += 1
    }
    gy += 1
  }

  // The escaping bubble pops into a ring, two flecks and a small light bloom.
  if t >= 0.4 && t < 0.56 {
    let k = (t - 0.4) / 0.16
    let x = lean * h - vfx_slime_half_w(0.86, pose) * 0.05
    let y = yb - h - 0.5
    let mut a = 0.0
    while a < tau {
      vfx_slime_dot(x + @math.cos(a) * (1.0 + k * 3.0), y + @math.sin(a) * (1.0 + k * 3.0) * 0.7, 4, 4, 1.2 - k, vfx_slime_round_i(a * 100.0), 20)
      a += 0.6
    }
    for side in [-1, 1] { vfx_slime_dot(x + side.to_double() * (1.0 + k * 4.0), y - 1.0 - k * 6.0 + k * k * 4.0, 3, 4, 1.3 - k, side * 13, 15) }
    vfx_slime_glow(x, y, 6.0, 0.4 * (1.0 - k))
  }

  // Droplets in flight, with velocity streaks and three sizes of goo highlight.
  for i in 0..<12 {
    let (x, y, vx, vy, landed, _, _, size, _, _, _) = vfx_slime_droplet(i, age)
    if landed || vfx_slime_inside(pose, x, y) { continue }
    let speed = (vx * vx + vy * vy).sqrt()
    let sv = if speed == 0.0 { 1.0 } else { speed }
    let ux = vx / sv
    let uy = vy / sv
    let length = vfx_slime_min(2.5, sv / 50.0)
    vfx_slime_line(x - ux * length, y - uy * length, x, y, 2, 2, 0)
    if size >= 2 {
      vfx_slime_paint(x - 1.0, y, 3, 2, 0); vfx_slime_paint(x - 1.0, y + 1.0, 2, 1, 0); vfx_slime_paint(x, y + 1.0, 2, 0, 0)
    }
    if size >= 3 {
      vfx_slime_paint(x + 1.0, y, 2, 1, 0); vfx_slime_paint(x - 1.0, y - 1.0, 3, 2, 10); vfx_slime_paint(x, y - 1.0, 3, 4, 20)
    }
    vfx_slime_paint(x, y, if size >= 2 { 4 } else { 3 }, if size >= 2 { 4 } else { 4 }, 30)
    vfx_slime_glow(x, y, 5.0 + size.to_double(), 0.32)
  }

  // Spores rise out of the wet patch, brighten, drift and fade.
  for i in 0..<7 {
    let life = vfx_slime_range(i, 1, 13, 1.2, 1.8)
    let born = vfx_slime_random(i, 911, 13) * duration
    let ag = vfx_slime_wrap(t - born, duration)
    if ag > life { continue }
    let k = ag / life
    let x = vfx_slime_range(i, 2, 13, -24.0, 24.0) + @math.sin(ag * 2.1 + i.to_double() * 1.7) * 3.0
    let y = -2.0 - vfx_slime_range(i, 3, 13, 9.0, 17.0) * ag - 5.0 * ag * ag
    let alpha = vfx_slime_min(1.0, k * 4.0) * vfx_slime_min(1.0, (1.0 - k) * 2.5)
    let twinkle = 0.6 + 0.4 * @math.sin(ag * 7.0 + i.to_double() * 2.3)
    let big = vfx_slime_random(i, 4, 13) < 0.35
    vfx_slime_dot(x, y, if twinkle > 0.8 { 4 } else { 3 }, 4, alpha, i * 53, 20)
    if big {
      vfx_slime_dot(x + 1.0, y, 3, 4, alpha, i * 53 + 1, 10)
      vfx_slime_dot(x, y + 1.0, 3, 2, alpha, i * 53 + 2, 0)
      vfx_slime_dot(x + 1.0, y + 1.0, 3, 2, alpha * 0.6, i * 53 + 3, 0)
    }
    vfx_slime_glow(x, y, if big { 9.0 } else { 6.0 }, (if big { 0.45 } else { 0.32 }) * alpha * twinkle)
  }

  // Underside drips release during the ascent and plop back into the puddle.
  for (t0, dx) in [(1.02, -4.0), (1.18, 3.0)] {
    let a2 = vfx_slime_wrap(t - t0, duration)
    if a2 > 0.6 { continue }
    let p0 = vfx_slime_pose(t0)
    let (_, fy, _, _, landed, at, _) = vfx_slime_toss(dx, p0.1 - 0.5, 0.0, 12.0, a2, 640.0, -1.0)
    if !landed {
      vfx_slime_paint(dx, fy, 3, 4, 20); vfx_slime_paint(dx, fy - 1.0, 3, 2, 0); vfx_slime_glow(dx, fy, 4.0, 0.3)
    } else if a2 - at < 0.14 {
      let k = (a2 - at) / 0.14
      for side in [-1, 1] { vfx_slime_dot(dx + side.to_double() * (1.0 + k * 3.0), -2.0 - k * 3.0 + k * k * 3.0, 3, 4, 1.2 - k, side * 71, 15) }
    }
  }

  if q > 0.4 && q < 0.64 {
    let k = @math.sin(3.141592653589793 * vfx_slime_seg(q, 0.4, 0.64))
    let x = lean * 0.8 * h - w * 0.21
    let y = yb - h * 0.8
    let n = vfx_slime_round_i(1.0 + 2.5 * k)
    if n >= 1 {
      let sx = vfx_slime_floor_i(x)
      let sy = vfx_slime_floor_i(y)
      for d in 1..=n {
        let material = if d.to_double() > n.to_double() * 0.6 { 3 } else { 4 }
        for (dx, dy) in [(1, 0), (-1, 0), (0, 1), (0, -1)] { vfx_slime_paint((sx + dx * d).to_double(), (sy + dy * d).to_double(), material, 4, 25) }
      }
      if n >= 3 { for (dx, dy) in [(1, 1), (-1, 1), (1, -1), (-1, -1)] { vfx_slime_paint((sx + dx).to_double(), (sy + dy).to_double(), 4, 2, 0) } }
      if n >= 6 { for (dx, dy) in [(1, 1), (-1, 1), (1, -1), (-1, -1)] { vfx_slime_paint((sx + dx * 2).to_double(), (sy + dy * 2).to_double(), 3, 4, 15) } }
      vfx_slime_paint(sx.to_double(), sy.to_double(), 4, 4, 60)
    }
    vfx_slime_glow(x, y, 4.0 + n.to_double() * 2.0, 0.5 * k)
  }

  let light_x = lean * h * 0.4
  let light_y = yb - h * 0.45
  let near = vfx_slime_clamp(1.0 + by / 26.4, 0.0, 1.0)
  let breath = 0.9 + 0.1 * @math.sin(t / duration * tau * 2.0)
  vfx_slime_glow(light_x * 0.5, -14.0, 50.0, 0.28 * breath)
  vfx_slime_glow(light_x, light_y, 30.0 + w * 0.2, 0.22)
  vfx_slime_glow(light_x, light_y + 3.0, 14.0, 0.16)
  vfx_slime_glow(0.0, -2.0, puddle_r * 1.3 + 6.0, 0.12 + 0.08 * near)
  if t >= 1.44 || t < 0.5 { vfx_slime_glow(0.0, -3.0, 40.0, 0.42 * @math.exp(-age * 9.0)) }
}
