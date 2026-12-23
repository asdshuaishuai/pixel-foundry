fn vfx_melee_spear(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let plane = vfx_melee_plane(216, 84, 104, true)
  vfx_melee_actor(field, palette, plane, 0.0, 0.0, 6.0, 5.0, 3, -0.7 + 1.0 * vfx_melee_smooth(0.0, 0.14, time), 1.0, seed)
  let a = vfx_melee_swing(2.0, -12.0, 50.0, 0.2, -0.04, vfx_melee_pi + 0.55, -1.0, vfx_melee_pi + 0.35, 19.0, 0.0, 0.13, 0.05, 0.3, 0.19, false)
  vfx_melee_slash(field, palette, plane, a, time, 7, -1, seed)
  vfx_melee_slash(field, palette, plane, a, time, 7, 1, seed + 2)
  let (ex, ey) = vfx_melee_on(a, a.radius - a.width * 0.3, a.span)
  let g = time - a.sweep * 0.6
  if g > 0.0 && g < 0.24 {
    let r = 9.0 * vfx_melee_out_back(g / 0.05, 1.70158) * (1.0 - g / 0.24)
    vfx_melee_line(field, palette, plane, ex - r, ey, ex + r, ey, 5, 4, 1.0 - g / 0.24, seed, 75)
    vfx_melee_line(field, palette, plane, ex, ey - r, ex, ey + r, 5, 4, 1.0 - g / 0.24, seed + 1, 75)
  }
  let u = a.span * vfx_melee_out_expo(time / a.sweep)
  let count = (u / 0.09).floor().to_int()
  for i in (0)..<(count){
    let uu = i.to_double() * 0.09
    let (tx, ty) = vfx_melee_on(a, a.radius, uu)
    let (nx, ny) = vfx_melee_on(a, a.radius, uu + 0.01)
    let len = ((nx - tx) * (nx - tx) + (ny - ty) * (ny - ty)).sqrt()
    let dx = if len < 0.001 { 1.0 } else { (nx - tx) / len }
    let _dy = if len < 0.001 { 0.0 } else { (ny - ty) / len }
    let age = time - uu / a.span * a.sweep
    if age < 0.0 || age > 1.15 { continue }
    let sp = vfx_melee_range(seed, i, 101, 30.0, 90.0)
    let (px, py) = vfx_melee_particle(tx, -2.0, dx * sp, -8.0, age, -6.0, 4.5)
    vfx_melee_disc(field, palette, plane, px, py, 3.0 + age * 3.0, 3, 2, 0.4 * (1.0 - age / 1.15), seed + i, 0)
    if i % 2 == 0 {
      let (gx, gy) = vfx_melee_particle(tx, -1.0, dx * 80.0, -70.0, age, 120.0, 0.2)
      vfx_melee_dot(field, palette, plane, gx, vfx_melee_min(-1.0, gy), 2, 2, 1.0 - age / 1.15, seed + i, 0)
    }
  }
  for i in (0)..<(8){
    let age = time - a.sweep - i.to_double() * 0.003
    if age < 0.0 || age > 0.3 { continue }
    let a0 = -1.2 + vfx_melee_range(seed, i, 102, -0.5, 0.3)
    let sp = vfx_melee_range(seed, i, 103, 120.0, 260.0)
    vfx_melee_spark(field, palette, plane, ex, ey, @math.cos(a0) * sp, @math.sin(a0) * sp - 40.0, age, 0.3, seed + i, 5, 1, 0)
  }
  if time < a.sweep + 0.12 {
    let (px, py) = vfx_melee_on(a, a.radius - 5.0, u)
    vfx_melee_glow(field, plane, px, py, 36.0, 0.45 * (1.0 - time / (a.sweep + 0.12)))
  }
}

fn vfx_melee_spin(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let plane = vfx_melee_plane(208, 104, 104, true)
  vfx_melee_actor(field, palette, plane, 0.0, 0.0, 5.0, 2.0, 2, -0.2 - time * 18.0, 1.0, seed)
  let a = vfx_melee_swing(0.0, -17.0, 46.0, 0.27, -0.1, 0.5, -1.0, 6.283185307179586, 16.0, 0.0, 0.17, 0.0, 0.3, 0.15, false)
  let echo = { ..a, radius: 36.8, cone: 0.1 }
  let turn = 1.0 - @math.pow(1.0 - vfx_melee_clamp(time / 0.17, 0.0, 1.0), 1.6)
  let u = 6.283185307179586 * turn
  if u > 0.02 && time < 0.19 {
    vfx_melee_smear(field, palette, plane, echo, 0.0, u, 5.0, 7, -1, seed + 2, 0, time)
    vfx_melee_smear(field, palette, plane, echo, 0.0, u, 5.0, 7, 1, seed + 2, 0, time)
    vfx_melee_smear(field, palette, plane, a, 0.0, u, 16.0, 7, -1, seed, 0, time)
    vfx_melee_smear(field, palette, plane, a, 0.0, u, 16.0, 7, 1, seed, 0, time)
  }
  if time < 0.22 {
    let (px, py) = vfx_melee_on(a, a.radius - 5.0, u)
    vfx_melee_glow(field, plane, px, py, if @math.sin(a.a0 + a.dir * u) < 0.0 { 26.0 } else { 38.0 }, 0.4 * (1.0 - vfx_melee_smooth(0.13, 0.22, time)))
  }
  if time >= 0.17 {
    let f = (time - 0.17) / 0.3
    if f < 1.0 {
      let r = a.radius + 6.0 * vfx_melee_out_cubic(f)
      let th = if f < 0.13 { 9.0 } else { vfx_melee_max(1.0, 6.0 * @math.pow(1.0 - f, 1.5) + 0.5) }
      let closed = { ..a, radius: r }
      for half in [-1, 1] { vfx_melee_smear(field, palette, plane, closed, 0.0, 6.283185307179586, th, 7, half, seed + half, 0, f) }
      vfx_melee_glow(field, plane, 0.0, -17.0, 48.0, 0.32 * (1.0 - f) * (1.0 - f))
    }
    let k = 1.0 - vfx_melee_clamp((time - 0.23) / 0.4, 0.0, 1.0)
    if k > 0.0 {
      for half in [-1, 1] { vfx_melee_trace(field, palette, plane, a, a.radius - 0.5, 0.0, 6.283185307179586, 1, 3, k * 0.95, seed + half, half) }
    }
  }
  for i in (0)..<(25) {
    let born = if i < 9 { 0.17 } else { i.to_double() / 25.0 * 0.17 }
    let age = time - born
    if age < 0.0 || age > 0.36 { continue }
    let a0 = vfx_melee_range(seed, i, 111, 0.0, 6.283185307179586)
    let (px, py) = vfx_melee_on(a, a.radius, a0)
    let sp = vfx_melee_range(seed, i, 112, 110.0, 360.0)
    vfx_melee_spark(field, palette, plane, px, py, @math.cos(a0) * sp, @math.sin(a0) * sp - 40.0, age, 0.36, seed + i, 5, 1, 0)
  }
  let (tipx, tipy) = vfx_melee_on(a, a.radius - 3.0, 6.283185307179586)
  let g = time - 0.1445
  if g > 0.0 && g < 0.24 {
    let r = 10.0 * vfx_melee_out_back(g / 0.05, 1.70158) * (1.0 - g / 0.24)
    vfx_melee_line(field, palette, plane, tipx - r, tipy, tipx + r, tipy, 5, 4, 1.0 - g / 0.24, seed, 80)
    vfx_melee_line(field, palette, plane, tipx, tipy - r, tipx, tipy + r, 5, 4, 1.0 - g / 0.24, seed + 1, 80)
  }
}
///| Melee variants 8..11: sword slash, thrust, uppercut and whip crack.
fn vfx_melee_sword(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let plane = vfx_melee_plane(136, 104, 44, true)
  let x = -8.0 + 10.0 * vfx_melee_smooth(0.0, 0.3, time) - 9.0 * vfx_melee_smooth(0.58, 0.86, time)
  vfx_melee_actor(field, palette, plane, x, 0.0, 3.0, 3.0, 2, -2.4 + 3.1 * vfx_melee_out_expo(time / 0.06), 1.0, seed)
  let a = vfx_melee_swing(6.0, -26.0, 42.0, 0.6, -0.38, -2.55, 1.0, 3.5, 12.0, 0.0, 0.06, 0.06, 0.24, 0.0, false)
  let e = { ..a, radius: 33.0, width: 4.5, a0: -2.1, span: 2.975, t0: 0.017, hold: 0.03, trail: 0.2 }
  vfx_melee_slash(field, palette, plane, e, time, 7, 0, seed + 3)
  vfx_melee_slash(field, palette, plane, a, time, 7, 0, seed)
  let (tx, ty) = vfx_melee_on(a, a.radius - a.width * 0.3, a.span)
  let g = time - 0.036
  if g > 0.0 && g < 0.22 {
    let r = 9.0 * vfx_melee_out_back(g / 0.05, 1.70158) * (1.0 - g / 0.22)
    vfx_melee_line(field, palette, plane, tx - r, ty, tx + r, ty, 5, 4, 1.0 - g / 0.22, seed, 85)
    vfx_melee_line(field, palette, plane, tx, ty - r, tx, ty + r, 5, 4, 1.0 - g / 0.22, seed + 1, 85)
  }
  if time < 0.3 {
    let (px, py) = vfx_melee_on(a, a.radius - 4.0, a.span * vfx_melee_out_expo(time / 0.06))
    vfx_melee_glow(field, plane, px, py, 40.0, 0.5 * (1.0 - time / 0.3))
  }
  for i in (0)..<(10) {
    let age = time - 0.06 - i.to_double() * 0.002
    if age < 0.0 || age > 0.35 { continue }
    let a0 = 0.2 + vfx_melee_range(seed, i, 121, -0.5, 0.5)
    let sp = vfx_melee_range(seed, i, 122, 150.0, 400.0)
    vfx_melee_spark(field, palette, plane, tx, ty, @math.cos(a0) * sp, @math.sin(a0) * sp, age, 0.35, seed + i, 5, 1, 0)
  }
  for i in (0)..<(16) {
    let age = time - 0.06 - i.to_double() * 0.002
    if age < 0.0 || age > 0.55 { continue }
    let u = a.span * vfx_melee_range(seed, i, 123, 0.3, 1.0)
    let (px, py) = vfx_melee_on(a, a.radius, u)
    let ox = px - a.cx
    let oy = py - a.cy
    let len = (ox * ox + oy * oy).sqrt()
    let sp = vfx_melee_range(seed, i, 124, 30.0, 100.0)
    let (qx, qy) = vfx_melee_particle(px, py, ox / len * sp, oy / len * sp - 10.0, age, 80.0, 1.5)
    vfx_melee_dot(field, palette, plane, qx, qy, 1, 3 + i % 2, 1.0 - age / 0.55, seed + i, 25)
  }
}

fn vfx_melee_thrust(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let plane = vfx_melee_plane(196, 76, 34, true)
  let x = -14.0 + 37.0 * vfx_melee_smooth(0.0, 0.07, time) - 37.0 * vfx_melee_smooth(0.3, 0.7, time)
  vfx_melee_actor(field, palette, plane, x, 0.0, 5.0, 5.0, 3, 0.0, 1.0, seed)
  let hx = 9.0
  let hy = -20.0
  let tx = hx + 66.0
  let pull = vfx_melee_smooth(0.13, 0.33, time)
  for i in (0)..<(7) {
    let off = -7.0 + i.to_double() * 2.0
    let x0 = hx + 1.0 + vfx_melee_range(seed, i, 131, 0.0, 5.0) + off.abs() * 0.6
    let t0 = vfx_melee_range(seed, i, 132, 0.0, 0.02) + off.abs() * 0.003
    let u = vfx_melee_clamp((time - t0) / 0.07, 0.0, 1.0)
    if u <= 0.0 || pull >= 1.0 { continue }
    let head = vfx_melee_out_expo(u)
    let len = vfx_melee_range(seed, i, 133, 0.75, 1.0)
    let end = x0 + (tx - x0) * len
    let x1 = x0 + (end - x0) * head
    let xa = x0 + (end - x0) * vfx_melee_max(pull, head * 0.35 * (1.0 - len) * 3.0)
    let mut px = xa
    while px <= x1 {
      let v = (px - xa) / vfx_melee_max(1.0, x1 - xa)
      let py = hy + off + (hy - hy - off) * vfx_melee_clamp((px - x0) / (tx - x0), 0.0, 1.0) * 0.85
      let mat = if v > 0.88 { 5 } else if i == 3 { if v > 0.35 { 5 } else { 1 } } else if v > 0.55 { 1 } else { 0 }
      vfx_melee_dot(field, palette, plane, px, py, mat, 4, if v < 0.12 { v / 0.12 } else { 1.0 }, seed + i, if mat == 5 { 55 } else { 0 })
      if i == 3 && v > 0.1 { vfx_melee_dot(field, palette, plane, px, py + 1.0, 1, 3, if v < 0.2 { v / 0.2 } else { 1.0 }, seed + i + 1, 0) }
      px += 0.5
    }
  }
  if time < 0.05 {
    let r = 5.0 * (1.0 - time / 0.05) + 1.0
    vfx_melee_line(field, palette, plane, hx + 2.0 - r, hy, hx + 2.0 + r, hy, 5, 4, 1.0, seed, 70)
    vfx_melee_line(field, palette, plane, hx + 2.0, hy - r, hx + 2.0, hy + r, 5, 4, 1.0, seed + 1, 70)
  }
  let q = time - 0.07
  if q >= 0.0 && q < 0.4 {
    let g = vfx_melee_out_back(vfx_melee_clamp(q / 0.04, 0.0, 1.0), 2.4) * (1.0 - vfx_melee_smooth(0.08, 0.4, q)) * (1.0 + 0.12 * @math.sin(q * 70.0))
    let l = 24.0 * g
    let arms = [(1.0, 0.0, l), (-1.0, 0.0, l * 0.7), (0.0, -1.0, l * 0.42), (0.0, 1.0, l * 0.42)]
    for i in (0)..<(arms.length()) {
      let (dx, dy, len) = arms[i]
      let mut d = 1.0
      while d <= len {
        let u = d / len
        let mat = if u < 0.3 { 5 } else if u < 0.65 { 1 } else { 0 }
        vfx_melee_dot(field, palette, plane, tx + dx * d, hy + dy * d, mat, 4, if u < 0.7 { 1.0 } else { 1.0 - (u - 0.7) / 0.35 }, seed + i, 50)
        if u < 0.25 && len > 6.0 {
          vfx_melee_dot(field, palette, plane, tx + dx * d - dy, hy + dy * d + dx, 1, 4, 1.0, seed + i + 1, 0)
          vfx_melee_dot(field, palette, plane, tx + dx * d + dy, hy + dy * d - dx, 1, 4, 1.0, seed + i + 2, 0)
        }
        d += 0.5
      }
    }
    for sx in [-1.0, 1.0] {
      for sy in [-1.0, 1.0] {
        for d in (1)..=(vfx_melee_min(3.0, l * 0.14).to_int()) { vfx_melee_dot(field, palette, plane, tx + sx * d.to_double(), hy + sy * d.to_double(), if d < 2 { 1 } else { 0 }, 4, 1.0, seed + d, 0) }
      }
    }
    vfx_melee_glow(field, plane, tx, hy, 6.0 + l * 1.3, 0.35 * (1.0 - q / 0.4))
  }
  if q >= 0.0 && q < 0.2 {
    let k = q / 0.2
    let rx = 2.0 + 7.0 * vfx_melee_out_cubic(k)
    let ry = 4.0 + 12.0 * vfx_melee_out_cubic(k)
    for j in (0)..<(80) {
      let a = j.to_double() * 6.283185307179586 / 80.0
      vfx_melee_dot(field, palette, plane, tx + 4.0 + 10.0 * k + @math.cos(a) * rx, hy + @math.sin(a) * ry, if k < 0.3 { 5 } else { 1 }, 4, 1.15 - k, seed + j, 20)
    }
  }
  for i in (0)..<(12) {
    let age = q - i.to_double() * 0.002
    if age < 0.0 || age > 0.35 { continue }
    let a = vfx_melee_range(seed, i, 134, -0.55, 0.45)
    let sp = vfx_melee_range(seed, i, 135, 150.0, 330.0)
    vfx_melee_spark(field, palette, plane, tx, hy, @math.cos(a) * sp, @math.sin(a) * sp - 30.0, age, 0.35, seed + i, 5, 1, 0)
  }
}

fn vfx_melee_uppercut(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let plane = vfx_melee_plane(132, 128, 48, true)
  let y = -11.0 * vfx_melee_smooth(0.03, 0.076, time) * (1.0 - vfx_melee_smooth(0.3, 0.6, time))
  vfx_melee_actor(field, palette, plane, 1.0, y, if time < 0.6 { -1.0 } else { 4.0 }, 3.0, 1, -1.2 + 2.4 * vfx_melee_smooth(0.0, 0.076, time), 1.0, seed)
  let a = vfx_melee_swing(8.0, -25.0, 27.0, 1.0, 0.0, 1.08, -1.0, 2.5, 13.0, 0.02, 0.07, 0.05, 0.22, 0.0, false)
  vfx_melee_slash(field, palette, plane, a, time, 7, 0, seed)
  let (topx, topy) = vfx_melee_on(a, a.radius - a.width * 0.3, a.span)
  let sx = topx + 3.0
  let sy = topy - 5.0
  let hit = 0.076
  let q = time - hit
  if q >= 0.0 && q < 0.36 {
    let pop = vfx_melee_out_back(vfx_melee_clamp(q / 0.05, 0.0, 1.0), 2.6)
    let out = 1.0 - vfx_melee_smooth(0.16, 0.36, q)
    let sc = pop * (0.35 + 0.65 * out)
    if sc > 0.08 {
      vfx_melee_star(field, palette, plane, sx, sy, 10, -vfx_melee_pi / 2.0 + q * 1.2, sc * 1.12, 1.0, seed, 11.0, 2.6, 4, 4, 4, 4)
      vfx_melee_star(field, palette, plane, sx, sy, 10, -vfx_melee_pi / 2.0 + q * 1.2, sc, 1.0, seed + 1, 11.0, 2.6, 0, 1, 0, 5)
    }
    vfx_melee_glow(field, plane, sx, sy, 30.0, 0.45 * out)
  }
  if q >= 0.02 && q < 0.24 {
    let k = (q - 0.02) / 0.22
    let r = 7.0 + 17.0 * vfx_melee_out_cubic(k)
    let th = vfx_melee_max(1.0, 2.2 * (1.0 - k))
    let n = (r * 10.0).ceil().to_int()
    for j in (0)..=(n) {
      let mat = if k < 0.25 { 5 } else if k < 0.5 { 1 } else if k < 0.75 { 0 } else { 2 }
      vfx_melee_ring(field, palette, plane, sx, sy, r, th, mat, 4, 1.15 - k, seed + j, 1.0)
    }
  }
  for i in (0)..<(16) {
    let age = q - i.to_double() * 0.002
    if age < 0.0 || age > 0.45 { continue }
    let a = -vfx_melee_pi / 2.0 + vfx_melee_range(seed, i, 141, -1.6, 1.6)
    let sp = vfx_melee_range(seed, i, 142, 120.0, 320.0)
    vfx_melee_spark(field, palette, plane, sx, sy, @math.cos(a) * sp, @math.sin(a) * sp, age, 0.45, seed + i, 5, 1, 0)
  }
  let u = time - a.t0
  if u > 0.0 && u < 0.16 {
    let k = u / 0.16
    let lines = [(43.0, -16.0, 18.0), (45.0, -30.0, 12.0), (4.0, -40.0, 10.0)]
    for i in (0)..<(lines.length()) {
      let (dx, y0, l) = lines[i]
      let y = y0 - 30.0 * k
      for d in (0)..<(l.to_int()) { vfx_melee_dot(field, palette, plane, dx, y + d.to_double(), if d < 3 { 5 } else if d.to_double() < l * 0.5 { 1 } else { 0 }, 4, (1.0 - d.to_double() / l) * (1.0 - k), seed + i, 0) }
    }
  }
}

fn vfx_melee_whip(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let plane = vfx_melee_plane(192, 80, 30, true)
  vfx_melee_actor(field, palette, plane, -7.0 + 7.0 * vfx_melee_smooth(0.0, 0.21, time) - 7.0 * vfx_melee_smooth(0.44, 0.92, time), 0.0, 4.0, 4.0, 1, -0.4 + 0.8 * vfx_melee_smooth(0.0, 0.21, time), 1.0, seed)
  let length = 76.0
  let hx = 11.0
  let hy = -21.0
  let roll = vfx_melee_in_quad(vfx_melee_clamp((time - 0.02) / 0.19, 0.0, 1.0))
  let l = length * (0.34 + 0.66 * roll)
  let r = 6.5 - 3.5 * l / length
  let recoil = vfx_melee_smooth(0.25, 0.41, time)
  let len = length * (1.0 - recoil * 0.85)
  let fade = 1.0 - vfx_melee_smooth(0.35, 0.41, time)
  if time < 0.41 {
    for lag in [0.03, 0.015] {
      let old = vfx_melee_in_quad(vfx_melee_clamp((time - lag - 0.02) / 0.19, 0.0, 1.0))
      let ll = length * (0.34 + 0.66 * old)
      let rr = 6.5 - 3.5 * ll / length
      let mut s = 0.0
      while s <= len {
        let p = vfx_melee_whip_point(hx, hy, s, ll, rr, length, 0.0)
        if s.to_int() % 4 == 0 { vfx_melee_dot(field, palette, plane, p[0], p[1], if lag > 0.02 { 4 } else { 1 }, 1, fade * (if lag > 0.02 { 0.5 } else { 0.7 }), seed + s.to_int(), 0) }
        s += 1.0
      }
    }
    let mut s = 0.0
    while s <= len {
      let p = vfx_melee_whip_point(hx, hy, s, l, r, length, recoil)
      let q = vfx_melee_whip_point(hx, hy, vfx_melee_min(len, s + 1.0), l, r, length, recoil)
      let in_loop = time < 0.21 && s > l && s < l + vfx_melee_pi * r
      let lead = in_loop && (s - l - vfx_melee_pi * r / 2.0).abs() < r * 0.9
      let mat = if lead { 5 } else if in_loop { 1 } else if s / len < 0.5 { 0 } else { 2 }
      vfx_melee_line(field, palette, plane, p[0], p[1], q[0], q[1], mat, 4, fade, seed + s.to_int(), if lead { 45 } else { 0 })
      if s / len < 0.4 { vfx_melee_line(field, palette, plane, p[0], p[1] + 1.0, q[0], q[1] + 1.0, 3, 1, fade, seed + s.to_int() + 1, 0) }
      s += 1.0
    }
    if time < 0.21 { vfx_melee_glow(field, plane, hx + l + r, hy + r, 12.0, 0.4) }
  }
  let tipx = hx + length
  let tipy = hy - 1.0
  let q = time - 0.21
  if q >= 0.0 && q < 0.035 { vfx_melee_star(field, palette, plane, tipx, tipy, 8, 0.0, 1.0, 1.0, seed, 9.0, 1.8, 5, 1, 5, 0) }
  else if q >= 0.035 && q < 0.07 { vfx_melee_star(field, palette, plane, tipx, tipy, 8, 0.0, 1.3, 0.5, seed, 9.0, 1.8, 5, 1, 1, 0) }
  if q >= 0.02 && q < 0.2 {
    let k = (q - 0.02) / 0.18
    let r = 4.0 + 16.0 * vfx_melee_out_cubic(k)
    let n = (r * vfx_melee_pi * 1.3).ceil().to_int()
    for j in (0)..=(n) {
      let a = -vfx_melee_pi + j.to_double() * vfx_melee_pi / n.to_double()
      let mat = if k < 0.25 { 5 } else if k < 0.5 { 1 } else if k < 0.75 { 0 } else { 2 }
      vfx_melee_dot(field, palette, plane, tipx + @math.cos(a) * r, tipy + @math.sin(a) * r * 0.8, mat, 4, 1.15 - k, seed + j, 20)
    }
  }
  if q >= 0.04 && q < 0.16 {
    let k = (q - 0.04) / 0.12
    for j in (0)..<(4) { vfx_melee_sliver(field, palette, plane, tipx, tipy, -1.2 + j.to_double() * 0.6, 5.0 + 100.0 * (q - 0.04), 0.55 * (1.0 - 0.4 * k), if k < 0.4 { 5 } else { 1 }, 1.0 - k, seed + j) }
  }
  for i in (0)..<(16) {
    let age = q - i.to_double() * 0.002
    if age < 0.0 || age > 0.36 { continue }
    let a = vfx_melee_range(seed, i, 151, -1.3, 1.2)
    let sp = vfx_melee_range(seed, i, 152, 130.0, 300.0)
    vfx_melee_spark(field, palette, plane, tipx, tipy, @math.cos(a) * sp, @math.sin(a) * sp - 40.0, age, 0.36, seed + i, 5, 1, 0)
  }
  vfx_melee_glow(field, plane, tipx, tipy, 26.0, 0.7 * @math.exp(-q / 0.04))
}

fn vfx_melee_whip_point(hx : Double, hy : Double, s : Double, l : Double, r : Double, length : Double, recoil : Double) -> FixedArray[Double] {
  let mut x = 0.0
  let mut y = 0.0
  if s <= l {
    x = hx + s
    y = hy - @math.sin(vfx_melee_pi * s / vfx_melee_max(1.0, l)) * 2.5 * (1.0 - l / length)
  } else if s <= l + vfx_melee_pi * r {
    let th = (s - l) / r
    x = hx + l + @math.sin(th) * r
    y = hy + r - @math.cos(th) * r
  } else {
    x = hx + l - (s - l - vfx_melee_pi * r)
    y = hy + 2.0 * r
  }
  if recoil > 0.0 { y += @math.sin(vfx_melee_pi * s / length) * 6.0 * recoil }
  FixedArray::from_array([x, y])
}
