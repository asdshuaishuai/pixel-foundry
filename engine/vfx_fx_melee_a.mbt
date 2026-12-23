///| Melee variants 0..3: claw, dagger flurry, double slash and hammer smash.
fn vfx_melee_sliver(field : CreatureField, palette : FixedArray[FixedArray[Int32]], plane : VfxMeleePlane, x : Double, y : Double, angle : Double, radius : Double, arc : Double, material : Int32, alpha : Double, seed : Int32) -> Unit {
  let n = (radius * arc * 2.2).ceil().to_int()
  for j in (0)..=(n){
    let u = j.to_double() / n.to_double() - 0.5
    let a = angle + u * arc
    let w = 1.4 * (1.0 - u.abs() * 2.0)
    let mut o = -w * 0.5
    while o <= w * 0.5 + 0.01 {
      vfx_melee_dot(field, palette, plane, x + @math.cos(a) * (radius + o), y + @math.sin(a) * (radius + o), material, 4, alpha, seed + j * 13, 0)
      o += 0.5
    }
  }
}

fn vfx_melee_claw(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let plane = vfx_melee_plane(128, 96, 36, true)
  let actor_x = if time < 0.1 { 3.0 * vfx_melee_smooth(0.0, 0.1, time) } else { 3.0 - 9.0 * vfx_melee_smooth(0.42, 0.9, time) }
  vfx_melee_actor(field, palette, plane, actor_x, 0.0, 5.0, 4.0, 1, -0.8 + time * 5.0, 1.0, seed)
  let marks : Array[VfxMeleeSwing] = []
  for i in (0)..<(3){
    let s = vfx_melee_through(31.0 + i.to_double() * 8.0, -23.0 + i.to_double() * 2.0, 1.84, 1.0, 40.0, 0.84 - i.to_double() * 0.05, 0.5, 4.2 - i.to_double() * 0.4, i.to_double() * 0.04, 0.05, 0.0, 0.0, true)
    marks.push(s)
  }
  for i in (0)..<(marks.length()){
    let s = marks[i]
    let u = time - s.t0
    if u < 0.0 { continue }
    let head = s.span * vfx_melee_out_expo(u / 0.05)
    let close = vfx_melee_smooth(0.16, 0.46, u)
    let lo = s.span * 0.5 * close
    let hi = vfx_melee_min(head, s.span - s.span * 0.5 * close)
    let heat = vfx_melee_clamp(1.0 - u / 0.42, 0.0, 1.0)
    if hi - lo > 0.02 { vfx_melee_smear(field, palette, plane, s, lo, hi, s.width * (1.0 - close * 0.55), 8, 0, seed + i * 7, 3, heat) }
    let scar = 0.8 * (1.0 - vfx_melee_clamp((u - 0.31) / 0.4, 0.0, 1.0))
    if close > 0.05 && scar > 0.0 {
      vfx_melee_trace(field, palette, plane, s, s.radius - s.width / 2.0, 0.04 * s.span, lo, 1, 1, scar, seed + i, 0)
      vfx_melee_trace(field, palette, plane, s, s.radius - s.width / 2.0, s.span - lo, 0.96 * s.span, 1, 1, scar, seed + i + 2, 0)
    }
    let (ex, ey) = vfx_melee_on(s, s.radius, s.span)
    let g = u - 0.02
    if g > 0.0 && g < 0.16 {
      let r = 5.0 * vfx_melee_out_back(g / 0.04, 1.70158) * (1.0 - g / 0.16)
      vfx_melee_line(field, palette, plane, ex - r, ey, ex + r, ey, 5, 4, 1.0 - g / 0.16, seed + i, 60)
      vfx_melee_line(field, palette, plane, ex, ey - r, ex, ey + r, 5, 4, 1.0 - g / 0.16, seed + i + 1, 60)
    }
    for k in (0)..<(7){
      let age = u - 0.035 - vfx_melee_range(seed, i * 7 + k, 21, 0.0, 0.03)
      if age < 0.0 || age > 0.32 { continue }
      let a = 1.3 + vfx_melee_range(seed, i * 7 + k, 22, -0.5, 0.5)
      let sp = vfx_melee_range(seed, i * 7 + k, 23, 110.0, 260.0)
      vfx_melee_spark(field, palette, plane, ex, ey, @math.cos(a) * sp, @math.sin(a) * sp, age, 0.32, seed + i * 31 + k, 5, 1, 0)
    }
    for k in (0)..<(2){
      let age = u - 0.04 - k.to_double() * 0.015
      if age < 0.0 || age > 0.6 { continue }
      let a = vfx_melee_range(seed, i * 2 + k, 24, 0.35, 0.75)
      let (dx, dy) = vfx_melee_on(s, s.radius - 1.0, s.span * a)
      let py = dy + 12.0 * age + 0.3 * age * age
      vfx_melee_line(field, palette, plane, dx, py, dx, py + 2.0, 1, 3, 1.0 - age / 0.6, seed + k, 20)
    }
  }
}

fn vfx_melee_dagger(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let plane = vfx_melee_plane(148, 104, 36, true)
  let x = -4.0 + 13.0 * vfx_melee_smooth(0.0, 0.43, time) - 13.0 * vfx_melee_smooth(0.68, 0.95, time)
  vfx_melee_actor(field, palette, plane, x, 0.0, 5.0, 4.0, 2, -0.7 + time * 8.0, 1.0, seed)
  let cuts : Array[VfxMeleeSwing] = []
  let centres = [21.0, 33.0, 26.0, 37.0, 19.0, 30.0]
  let ys = [-27.0, -16.0, -38.0, -30.0, -17.0, -24.0]
  let rotations = [-0.5, 0.9, 2.4, -1.8, 0.2, 1.4]
  let dirs = [1.0, -1.0, 1.0, -1.0, 1.0, -1.0]
  for i in (0)..<(6){
    cuts.push(vfx_melee_swing(centres[i], ys[i], vfx_melee_range(seed, i, 31, 12.0, 15.0), vfx_melee_range(seed, i, 32, 0.55, 0.75), rotations[i], vfx_melee_range(seed, i, 33, -2.8, -2.2), dirs[i], vfx_melee_range(seed, i, 34, 2.3, 2.8), vfx_melee_range(seed, i, 35, 5.2, 6.4), i.to_double() * 0.055, 0.035, 0.03, 0.13, 0.0, false))
  }
  let big = vfx_melee_swing(24.0, -26.0, 30.0, 0.36, 0.12, 3.0, -1.0, 2.85, 11.0, 0.37, 0.055, 0.06, 0.24, 0.24, false)
  cuts.push(big)
  for i in (0)..<(cuts.length()){
    let s = cuts[i]
    vfx_melee_slash(field, palette, plane, s, time, 7, 0, seed + i * 3)
    let (ex, ey) = vfx_melee_on(s, s.radius - s.width * 0.3, s.span)
    let g = time - s.t0 - s.sweep * 0.6
    let life = if i == 6 { 0.24 } else { 0.12 }
    if g > 0.0 && g < life {
      let r = (if i == 6 { 10.0 } else { 4.0 }) * vfx_melee_out_back(g / 0.04, 1.70158) * (1.0 - g / life)
      vfx_melee_line(field, palette, plane, ex - r, ey, ex + r, ey, 5, 4, 1.0 - g / life, seed + i, 80)
      vfx_melee_line(field, palette, plane, ex, ey - r, ex, ey + r, 5, 4, 1.0 - g / life, seed + i + 1, 80)
    }
    let born = s.t0 + s.sweep
    let count = if i == 6 { 12 } else { 3 }
    for k in (0)..<(count){
      let age = time - born - k.to_double() * 0.004
      if age < 0.0 || age > 0.35 { continue }
      let a = -1.4 + vfx_melee_range(seed, i * 12 + k, 41, -0.5, 0.5)
      let sp = vfx_melee_range(seed, i * 12 + k, 42, 100.0, if i == 6 { 340.0 } else { 220.0 })
      vfx_melee_spark(field, palette, plane, ex, ey, @math.cos(a) * sp, @math.sin(a) * sp, age, 0.35, seed + i * 41 + k, 5, 1, 0)
    }
  }
  let q = time - big.t0 - big.sweep
  if q > 0.02 && q < 0.14 {
    let (ex, ey) = vfx_melee_on(big, big.radius - big.width * 0.3, big.span)
    let k = (q - 0.02) / 0.12
    for j in (0)..<(4){
      let a = -2.6 + j.to_double() * 1.1 + vfx_melee_range(seed, j, 44, -0.2, 0.2)
      vfx_melee_sliver(field, palette, plane, ex, ey, a, 5.0 + 90.0 * (q - 0.02), 0.55 * (1.0 - 0.4 * k), if k < 0.4 { 5 } else { 1 }, 1.0 - k, seed + j)
    }
  }
}

fn vfx_melee_double(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let plane = vfx_melee_plane(164, 108, 44, true)
  let x = -7.0 + 13.0 * vfx_melee_smooth(0.0, 0.21, time) - 13.0 * vfx_melee_smooth(0.5, 0.92, time)
  vfx_melee_actor(field, palette, plane, x, 0.0, 5.0, 5.0, 2, -1.2 + time * 7.0, 1.0, seed)
  let down = vfx_melee_through(34.0, -23.0, 0.72, 1.0, 62.0, 0.84, 0.55, 10.0, 0.0, 0.06, 0.07, 0.24, true)
  let up = vfx_melee_through(34.0, -23.0, -0.66, -1.0, 62.0, 0.84, 0.55, 11.0, 0.14, 0.06, 0.06, 0.26, true)
  let close = 0.152
  let flash = if time >= close && time < close + 0.07 { 1.0 } else { 0.0 }
  let d = { ..down, hot: flash }
  let u = { ..up, hot: flash }
  vfx_melee_slash(field, palette, plane, d, time, 7, 0, seed)
  vfx_melee_slash(field, palette, plane, u, time, 7, 0, seed + 3)
  for i in (0)..<(2){
    let s = if i == 0 { d } else { u }
    let (ex, ey) = vfx_melee_on(s, s.radius - s.width * 0.3, s.span)
    let g = time - s.t0 - s.sweep * 0.6
    if g > 0.0 && g < 0.2 {
      let r = 7.0 * vfx_melee_out_back(g / 0.05, 1.70158) * (1.0 - g / 0.2)
      vfx_melee_line(field, palette, plane, ex - r, ey, ex + r, ey, 5, 4, 1.0 - g / 0.2, seed + i, 70)
      vfx_melee_line(field, palette, plane, ex, ey - r, ex, ey + r, 5, 4, 1.0 - g / 0.2, seed + i + 2, 70)
    }
  }
  let q = time - close
  if q >= 0.0 && q < 0.26 {
    let k = q / 0.26
    vfx_melee_star(field, palette, plane, 34.0, -23.0, 8, 0.0, 1.5 * (1.0 - k), 0.7, seed, 12.0, 2.2, 4, 1, 0, 5)
    vfx_melee_glow(field, plane, 34.0, -23.0, 34.0, 0.35 * (1.0 - k))
  }
  if q >= 0.03 && q < 0.15 {
    let k = (q - 0.03) / 0.12
    for j in (0)..<(4){ vfx_melee_sliver(field, palette, plane, 34.0, -23.0, -2.4 + j.to_double() * 1.2, 6.0 + 95.0 * (q - 0.03), 0.55 * (1.0 - 0.4 * k), if k < 0.4 { 5 } else { 1 }, 1.0 - k, seed + j) }
  }
  for k in (0)..<(18){
    let age = q - k.to_double() * 0.002
    if age < 0.0 || age > 0.4 { continue }
    let a = vfx_melee_range(seed, k, 51, -2.5, 2.5)
    let sp = vfx_melee_range(seed, k, 52, 140.0, 360.0)
    vfx_melee_spark(field, palette, plane, 34.0, -23.0, @math.cos(a) * sp, @math.sin(a) * sp - 40.0, age, 0.4, seed + k, 5, 1, 0)
  }
}

fn vfx_melee_hammer(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let plane = vfx_melee_plane(208, 112, 80, true)
  let crouch = if time < 0.15 { 3.0 + 4.0 * vfx_melee_smooth(0.03, 0.15, time) } else { 7.0 - 2.0 * vfx_melee_smooth(0.62, 1.4, time) }
  vfx_melee_actor(field, palette, plane, 0.0, 0.0, crouch, 5.0, 3, -2.1 + 2.75 * vfx_melee_clamp((time + 0.03) / 0.18, 0.0, 1.0), 1.0, seed)
  let a = vfx_melee_swing(5.0, -25.0, 32.0, 1.0, 0.0, -2.25, 1.0, 3.13, 14.0, 0.0, 0.15, 0.07, 0.2, 0.0, false)
  let q = time - 0.15
  let h = vfx_melee_clamp((time + 0.03) / 0.18, 0.0, 1.0)
  let head = 0.28 * h + 0.72 * h * h
  let u = 3.13 * head
  let after = vfx_melee_smooth(0.15, 0.22, time)
  let lag = vfx_melee_max(0.0, u - (0.3 + 1.05 * head))
  let t = lag + (u - lag) * after * 0.8
  if u - t > 0.03 && after < 1.0 { vfx_melee_smear(field, palette, plane, a, t, u, 14.0, 8, 0, seed, 0, after) }
  let (hx, hy) = vfx_melee_on(a, 25.5, u)
  if time < 0.22 { vfx_melee_glow(field, plane, hx, hy, 34.0, 0.5 * (1.0 - vfx_melee_smooth(0.12, 0.15, time))) }
  if q < 0.0 { return }
  let xhit = 25.5
  let fade = 1.0 - vfx_melee_smooth(1.3, 1.7, q)
  for x in (-11)..=(11){
    let uu = x.to_double() / 10.0
    let dep = (3.2 * (1.0 - uu * uu) + (vfx_melee_rng(seed, x, 61) - 0.5) * 0.8).round().to_int()
    for y in (0)..<(dep){ vfx_melee_dot(field, palette, plane, xhit + x.to_double(), y.to_double(), 4, 0, fade, seed + x, 0) }
    if dep > 0 { vfx_melee_dot(field, palette, plane, xhit + x.to_double(), dep.to_double(), if x.abs() < 7 { 2 } else { 1 }, 3, fade, seed + x + 1, 20) }
  }
  for i in (0)..<(5){
    let side = if i % 2 == 0 { -1.0 } else { 1.0 }
    let reach = 24.0 * vfx_melee_range(seed, i, 62, 0.45, 1.0) * (if i < 2 { 1.0 } else { 0.7 })
    let grow = 30.0 * vfx_melee_out_cubic(vfx_melee_clamp((q - i.to_double() * 0.012) / 0.08, 0.0, 1.0))
    let mut x = xhit + side * 1.5
    let mut y = 0.0
    let mut d = 0.0
    while d < vfx_melee_min(reach, grow) {
      let step = vfx_melee_range(seed, i * 20 + d.to_int(), 63, 1.5, 3.5)
      x += side * step
      y = vfx_melee_min(6.0, vfx_melee_max(0.0, y + vfx_melee_range(seed, i * 20 + d.to_int(), 64, -0.6, 1.6)))
      vfx_melee_line(field, palette, plane, x - side * step, y - 1.0, x, y, if q < 0.05 { 5 } else { 4 }, if q < 0.05 { 4 } else { 1 }, fade, seed + i, 0)
      d += step
    }
  }
  let k = q / 0.5
  if k < 1.0 {
    let r = 6.0 + 50.0 * vfx_melee_out_cubic(k)
    for half in [-1, 1] {
      for j in (0)..<(r.to_int() * 2 + 1) {
        let ang = -vfx_melee_pi + j.to_double() * vfx_melee_pi / r.to_int().to_double()
        if (if @math.sin(ang) < 0.0 { -1 } else { 1 }) != half { continue }
        vfx_melee_dot(field, palette, plane, xhit + @math.cos(ang) * r, 0.5 + @math.sin(ang) * r * 0.16, if half < 0 { 2 } else { 1 }, 3, 1.15 - k, seed + j, 0)
      }
    }
  }
  let dome = (q - 0.045) / 0.4
  if dome >= 0.0 && dome < 1.0 {
    let r = 12.0 + 30.0 * vfx_melee_out_cubic(dome)
    let th = vfx_melee_max(1.0, 3.6 * @math.pow(1.0 - dome, 0.8))
    for y in (-r).floor().to_int()..=(0) {
      for x in (-r).floor().to_int()..=(r).ceil().to_int() {
        let e = r - (x.to_double() * x.to_double() + y.to_double() * y.to_double()).sqrt()
        if e < 0.0 || e > th { continue }
        let v = e / th
        let mat = if dome < 0.1 { if v < 0.6 { 5 } else { 2 } } else if v < 0.34 { 5 } else if v < 0.67 { 1 } else { 0 }
        vfx_melee_dot(field, palette, plane, xhit + x.to_double(), y.to_double(), mat, 4, if dome < 0.6 { 1.0 } else { (1.0 - dome) / 0.4 }, seed + x * 31 + y, 30)
      }
    }
  }
  if q < 0.07 {
    let hot = q < 0.035
    vfx_melee_ellipse(field, palette, plane, xhit, 0.0, if hot { 18.0 } else { 14.0 }, if hot { 4.0 } else { 3.0 }, 5, 4, 1.0, seed)
  }
  for i in (0)..<(15) {
    let age = q - vfx_melee_range(seed, i, 65, 0.0, 0.03)
    if age < 0.0 || age > 1.65 { continue }
    let side = if i % 2 == 0 { -1.0 } else { 1.0 }
    let vx = side * vfx_melee_range(seed, i, 66, 20.0, 105.0)
    let vy = -vfx_melee_range(seed, i, 67, 110.0, 300.0)
    let (px, py) = vfx_melee_particle(xhit + side * 2.5, -2.0, vx, vy, age, 100.0, 0.35)
    let ground_y = if py > 0.0 { 0.0 } else { py }
    let r = 1.0 + (i % 3).to_double()
    vfx_melee_disc(field, palette, plane, px, ground_y - r * 0.5, r, 2, 2, 1.0 - age / 1.65, seed + i, 0)
    vfx_melee_dot(field, palette, plane, px - r * 0.4, ground_y - r, 2, 4, 1.0 - age / 1.65, seed + i + 1, 20)
  }
  for i in (0)..<(40) {
    let age = q - vfx_melee_range(seed, i, 68, 0.0, 0.04)
    if age < 0.0 || age > 1.5 { continue }
    let a = -vfx_melee_pi / 2.0 + vfx_melee_range(seed, i, 69, -1.1, 1.1)
    let sp = vfx_melee_range(seed, i, 70, 50.0, 210.0)
    let (px, py) = vfx_melee_particle(xhit, -1.0, @math.cos(a) * sp, @math.sin(a) * sp, age, 120.0, 0.3)
    vfx_melee_dot(field, palette, plane, px, vfx_melee_min(-1.0, py), 2, 1 + i % 3, 1.0 - age / 1.5, seed + i, 0)
  }
  for i in (0)..<(24) {
    let age = q - i.to_double() * 0.002
    if age < 0.0 || age > 0.42 { continue }
    let a = -vfx_melee_pi / 2.0 + vfx_melee_range(seed, i, 71, -1.4, 1.4)
    let sp = vfx_melee_range(seed, i, 72, 150.0, 380.0)
    vfx_melee_spark(field, palette, plane, xhit, -2.0, @math.cos(a) * sp, @math.sin(a) * sp - 30.0, age, 0.42, seed + i, 5, 1, 0)
  }
  vfx_melee_glow(field, plane, xhit, -5.0, 26.0, 0.3 * @math.exp(-q / 0.05))
}
///| Melee variants 4..7: heavy cleave, scythe reap, spear sweep and spin slash.
fn vfx_melee_cleave(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let plane = vfx_melee_plane(208, 116, 68, true)
  let crouch = if time < 0.335 { 2.0 + 5.0 * vfx_melee_smooth(0.2, 0.335, time) } else { 7.0 - 3.0 * vfx_melee_smooth(0.85, 1.7, time) }
  vfx_melee_actor(field, palette, plane, 0.0, 0.0, crouch, 4.0, 2, -2.45 + 3.2 * vfx_melee_clamp((time - 0.2) / 0.135, 0.0, 1.0), 1.0, seed)
  let a = vfx_melee_swing(3.0, -22.0, 37.0, 0.88, 0.32, -2.45, 1.0, 3.13, 17.0, 0.2, 0.135, 0.05, 0.22, 0.0, false)
  let echo = { ..a, radius: 28.12 }
  let hit = 0.335
  let q = time - hit
  let head = vfx_melee_in_quad(vfx_melee_clamp((time - 0.2) / 0.135, 0.0, 1.0))
  let u = 3.13 * head
  let gone = vfx_melee_smooth(hit + 0.05, hit + 0.27, time)
  if u > 0.02 && gone < 1.0 {
    vfx_melee_smear(field, palette, plane, echo, 0.0, u, 5.0, 8, 0, seed + 2, 0, vfx_melee_max(0.0, time - hit))
    vfx_melee_smear(field, palette, plane, a, 0.0, u, 17.0 * (1.0 - gone * 0.75), 8, 0, seed, 0, vfx_melee_max(0.0, time - hit))
  }
  let (glx, gly) = vfx_melee_on(a, a.radius - 3.0, 0.0)
  if time < 0.23 {
    let g = vfx_melee_out_back(vfx_melee_clamp(time / 0.1, 0.0, 1.0), 1.70158) * (1.0 + 0.15 * @math.sin(time * 60.0)) * (if time > 0.2 { 1.0 - (time - 0.2) / 0.03 } else { 1.0 })
    vfx_melee_line(field, palette, plane, glx - 1.0 - 7.0 * g, gly, glx + 1.0 + 7.0 * g, gly, 5, 4, 1.0, seed, 70)
    vfx_melee_line(field, palette, plane, glx, gly - 1.0 - 7.0 * g, glx, gly + 1.0 + 7.0 * g, 5, 4, 1.0, seed + 1, 70)
    vfx_melee_glow(field, plane, glx, gly, 22.0, 0.3 * g)
  }
  if q < 0.0 { return }
  let xhit = 30.0
  let fade = 1.0 - vfx_melee_smooth(1.15, 1.5, q)
  let heat = @math.pow(vfx_melee_clamp(1.0 - q / 1.2, 0.0, 1.0), 1.2)
  for y in (0)..=(2) {
    for x in (-9)..=(9) {
      let d = (((x.to_double() + 0.5) / 9.0) * ((x.to_double() + 0.5) / 9.0) + ((y.to_double() + 0.5) / 3.5) * ((y.to_double() + 0.5) / 3.5)).sqrt()
      if d > 1.0 { continue }
      let t = @math.pow(vfx_melee_clamp(1.0 - q / 0.8, 0.0, 1.0), 1.4) * (1.2 - d) - vfx_melee_rng(seed, x + y * 19, 81) * 0.3
      if t > 0.08 { vfx_melee_dot(field, palette, plane, xhit + x.to_double(), y.to_double(), 0, vfx_melee_stop((t * 9.0).round().to_int(), 10), fade, seed + x, 45) }
      else { vfx_melee_dot(field, palette, plane, xhit + x.to_double(), y.to_double(), if d < 0.5 { 4 } else { 2 }, 0, fade, seed + x, 0) }
    }
  }
  for i in (0)..<(4) {
    let side = if i % 2 == 0 { -1.0 } else { 1.0 }
    let reach = 40.0 * vfx_melee_out_cubic(vfx_melee_clamp((q - i.to_double() * 0.025) / 0.13, 0.0, 1.0)) * (if i == 3 { 0.3 } else { 1.0 })
    let mut x = xhit
    let mut y = 0.0
    let mut d = 0.0
    while d < reach {
      let step = vfx_melee_range(seed, i * 30 + d.to_int(), 82, 1.5, 3.5)
      x += side * step
      y = vfx_melee_min(7.0, vfx_melee_max(0.0, y + vfx_melee_range(seed, i * 30 + d.to_int(), 83, -0.6, 1.6)))
      let h = heat * (1.0 - d / 46.0)
      let mat = if h > 0.72 { 5 } else if h > 0.08 { 0 } else { 4 }
      vfx_melee_line(field, palette, plane, x - side * step, y - 1.0, x, y, mat, if mat == 0 { vfx_melee_stop((h * 8.0).round().to_int(), 9) } else { 4 }, fade, seed + i, if h > 0.25 { 25 } else { 0 })
      d += step
    }
  }
  let k = q / 0.45
  if k < 1.0 {
    let r = 6.0 + 46.0 * vfx_melee_out_cubic(k)
    for half in [-1, 1] {
      for j in (0)..<(r.to_int() * 2 + 1) {
        let ang = j.to_double() * 6.283185307179586 / (r.to_int() * 2).to_double()
        if (if @math.sin(ang) < 0.0 { -1 } else { 1 }) != half { continue }
        vfx_melee_dot(field, palette, plane, xhit + @math.cos(ang) * r, 0.5 + @math.sin(ang) * r * 0.16, if half < 0 { 2 } else { 1 }, 3, 1.15 - k, seed + j, 0)
      }
    }
  }
  if q >= 0.0 && q < 0.035 { vfx_melee_star(field, palette, plane, xhit, -1.0, 10, -vfx_melee_pi / 2.0, 1.0, 1.0, seed, 13.0, 2.1, 1, 2, 5, 5) }
  else if q >= 0.035 && q < 0.07 { vfx_melee_star(field, palette, plane, xhit, -1.0, 10, -vfx_melee_pi / 2.0, 1.25, 0.55, seed, 13.0, 2.1, 1, 2, 5, 5) }
  if q >= 0.05 && q < 0.16 {
    let kk = (q - 0.05) / 0.11
    for j in (0)..<(4) { vfx_melee_sliver(field, palette, plane, xhit, -1.0, -2.5 + j.to_double() * 0.63, 8.0 + 105.0 * (q - 0.05), 0.48 * (1.0 - 0.4 * kk), if kk < 0.4 { 5 } else { 1 }, 1.0 - kk, seed + j) }
  }
  for i in (0)..<(26) {
    let age = q - i.to_double() * 0.002
    if age < 0.0 || age > 0.5 { continue }
    let a = -vfx_melee_pi / 2.0 + vfx_melee_range(seed, i, 84, -1.2, 1.35)
    let sp = vfx_melee_range(seed, i, 85, 140.0, 360.0)
    vfx_melee_spark(field, palette, plane, xhit, -1.0, @math.cos(a) * sp, @math.sin(a) * sp - 40.0, age, 0.5, seed + i, 5, 1, 0)
  }
  for i in (0)..<(44) {
    let age = q - vfx_melee_range(seed, i, 86, 0.0, 0.04)
    if age < 0.0 || age > 1.5 { continue }
    let a = -vfx_melee_pi / 2.0 + vfx_melee_range(seed, i, 87, -0.7, 1.0)
    let sp = vfx_melee_range(seed, i, 88, 60.0, 230.0)
    let (px, py) = vfx_melee_particle(xhit, -1.0, @math.cos(a) * sp, @math.sin(a) * sp, age, 110.0, 0.25)
    vfx_melee_dot(field, palette, plane, px, vfx_melee_min(-1.0, py), 2, 1 + i % 3, 1.0 - age / 1.5, seed + i, 0)
  }
  for i in (0)..<(20) {
    let age = q - i.to_double() * 0.025
    if age < 0.0 || age > 1.45 { continue }
    let side = if i % 2 == 0 { -1.0 } else { 1.0 }
    let (px, py) = vfx_melee_particle(xhit + side * 4.0, -4.0, side * 80.0, -8.0, age, -8.0, 4.5)
    vfx_melee_disc(field, palette, plane, px, py, 4.0 + age * 4.0, 3, 2, 0.35 * (1.0 - age / 1.45), seed + i, 0)
  }
  vfx_melee_glow(field, plane, xhit, -6.0, 30.0, 0.8 * @math.exp(-q / 0.05))
}

fn vfx_melee_scythe(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let plane = vfx_melee_plane(184, 116, 84, true)
  vfx_melee_actor(field, palette, plane, 1.0, 0.0, 5.0, 4.0, 3, -1.2 + 1.8 * vfx_melee_smooth(0.08, 0.42, time), 1.0, seed)
  let a = vfx_melee_swing(8.0, -33.0, 52.0, 0.6, 0.08, -0.5, 1.0, 3.5, 21.0, 0.08, 0.34, 0.14, 0.55, 0.1, false)
  let head = vfx_melee_in_out_sine(vfx_melee_clamp((time - 0.08) / 0.34, 0.0, 1.0))
  let u = a.span * head
  let tear = vfx_melee_smooth(0.56, 1.11, time)
  if u > 0.02 && tear < 1.0 {
    for half in [-1, 1] {
      let start = if half < 0 { 0.0 } else { vfx_melee_max(0.0, tear * 1.2 * a.span - 0.3) }
      if u > start { vfx_melee_smear(field, palette, plane, a, start, u, 21.0, 8, half, seed + half, 1, 0.0) }
    }
  }
  let (sx, sy) = vfx_melee_on(a, a.radius - 3.0, 0.0)
  if time < 0.13 {
    let r = 6.0 * vfx_melee_min(1.0, time / 0.04) * (1.0 - vfx_melee_smooth(0.06, 0.13, time))
    vfx_melee_line(field, palette, plane, sx - r, sy, sx + r, sy, 5, 4, 1.0, seed, 70)
    vfx_melee_line(field, palette, plane, sx, sy - r, sx, sy + r, 5, 4, 1.0, seed + 1, 70)
  }
  let (ex, ey) = vfx_melee_on(a, a.radius - 3.0, a.span)
  let g = time - 0.42
  if g > 0.0 && g < 0.3 {
    let r = 9.0 * vfx_melee_out_back(g / 0.06, 1.70158) * (1.0 - g / 0.3)
    vfx_melee_line(field, palette, plane, ex - r, ey, ex + r, ey, 5, 4, 1.0 - g / 0.3, seed, 80)
    vfx_melee_line(field, palette, plane, ex, ey - r, ex, ey + r, 5, 4, 1.0 - g / 0.3, seed + 1, 80)
  }
  for i in (0)..<(34) {
    let born = 0.56 + (i.to_double() / 34.0) * 0.55
    let age = time - born
    if age < 0.0 || age > 0.9 { continue }
    let f = i.to_double() / 34.0
    let (wx, wy) = vfx_melee_on(a, a.radius - vfx_melee_range(seed, i, 91, 0.0, 8.0), a.span * f)
    let vx = vfx_melee_range(seed, i, 92, -12.0, 12.0)
    let vy = -vfx_melee_range(seed, i, 93, 8.0, 26.0) - 30.0 * age
    let px = wx + vx * age + @math.sin(age * 9.0 + seed.to_double()) * 3.0
    let py = wy + vy * age + 0.5 * 30.0 * age * age
    let alpha = (1.0 - age / 0.9) * (0.3 + 0.7 * f)
    vfx_melee_line(field, palette, plane, px - vx * 0.04, py - vy * 0.04, px, py, if f > 0.75 { 5 } else { 0 }, if f > 0.75 { 4 } else { 2 }, alpha, seed + i, 15)
  }
  for i in (0)..<(18) {
    let age = time - 0.56 - i.to_double() * 0.025
    if age < 0.0 || age > 0.85 { continue }
    let f = vfx_melee_range(seed, i, 94, 0.0, 1.0)
    let (wx, wy) = vfx_melee_on(a, a.radius - 4.0, a.span * f)
    vfx_melee_disc(field, palette, plane, wx + @math.sin(age * 5.0 + i.to_double()) * 4.0, wy - age * 14.0, 2.5 + age * 3.0, 3, 3, 0.35 * (1.0 - age / 0.85), seed + i, 0)
  }
}
