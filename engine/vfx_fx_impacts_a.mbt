///| Impact variants 0..2: blunt hit, bullet impact and critical hit.
fn vfx_impact_blunt(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let plane = vfx_impact_plane(128, 88, 64, true)
  let x = 0.0
  let y = -22.0
  for i in (0)..<(35){
    let a = i.to_double() * 6.283185307179586 / 30.0 + vfx_melee_range(seed, i, 221, -0.12, 0.12)
    let side = @math.cos(a).abs()
    let v = vfx_melee_range(seed, i, 222, 40.0, 140.0) * (0.6 + 0.5 * side)
    let age = time - vfx_melee_range(seed, i, 223, 0.03, 0.1)
    let life = vfx_melee_range(seed, i, 224, 0.35, 0.85)
    if age < 0.0 || age > life { continue }
    let (px, py) = vfx_melee_particle(x + @math.cos(a) * 9.0, y + @math.sin(a) * 6.0, @math.cos(a) * v, @math.sin(a) * v * 0.5, age, -70.0, 4.5)
    let k = 1.0 - age / life
    let r = vfx_melee_range(seed, i, 225, 2.4, 6.2) * (0.75 + 0.35 * side) * (0.7 + (1.0 - k) * 0.85)
    vfx_impact_disc(field, palette, plane, px, py, r, 3, 2, 0.58 * @math.pow(k, 1.25), seed + i, 0)
    vfx_impact_disc(field, palette, plane, px - r * 0.22, py - r * 0.32, r * 0.58, 3, 4, 0.48 * @math.pow(k, 1.25), seed + i + 1, 0)
  }
  for i in (0)..<(5){
    let age = time - vfx_melee_range(seed, i, 226, 0.05, 0.1)
    let life = vfx_melee_range(seed, i, 227, 0.6, 0.85)
    if age < 0.0 || age > life { continue }
    let (px, py) = vfx_melee_particle(vfx_melee_range(seed, i, 228, -6.0, 6.0), y - 4.0, vfx_melee_range(seed, i, 229, -30.0, 30.0), -30.0, age, -80.0, 4.5)
    let k = 1.0 - age / life
    vfx_impact_disc(field, palette, plane, px, py, 4.5 * (0.7 + (1.0 - k) * 0.85), 3, 3, 0.5 * k, seed + i, 0)
  }
  for i in (0)..<(5){
    let age = time - i.to_double() * 0.015
    if age < 0.0 || age > 0.85 { continue }
    let side = if i % 2 == 0 { -1.0 } else { 1.0 }
    let a = -vfx_melee_pi / 2.0 + side * vfx_melee_range(seed, i, 230, 0.5, 1.3)
    let v = vfx_melee_range(seed, i, 231, 70.0, 140.0)
    let (px, py) = vfx_melee_particle(side * 6.0, y, @math.cos(a) * v, @math.sin(a) * v, age, 100.0, 0.6)
    vfx_impact_rock(field, palette, plane, px, vfx_melee_min(0.0, py), if i % 3 == 0 { 2.0 } else { 1.0 }, age * 9.0, 1.0 - age / 0.85, seed + i)
  }
  if time < 0.058 {
    let f = if time < 0.025 { 0.0 } else { 1.0 }
    let r0 = if f == 0.0 { 11.5 } else { 13.5 }
    for py in (y - r0 * 1.4).floor().to_int()..=(y + r0 * 1.4).ceil().to_int(){
      for px in (-r0 * 1.4).floor().to_int()..=(r0 * 1.4).ceil().to_int(){
        let dx = px.to_double() + 0.5 - x
        let dy = (py.to_double() + 0.5 - y) * (if f == 0.0 { 1.1 } else { 1.25 })
        let d = (dx * dx + dy * dy).sqrt()
        let a = @math.atan2(dy, dx)
        let ro = r0 * (1.0 + 0.15 * @math.sin(5.0 * a + seed.to_double()) + 0.08 * @math.sin(9.0 * a + seed.to_double() * 2.3))
        if d > ro { continue }
        let q = d / ro
        let stop = if f == 0.0 { if q < 0.55 { 4 } else if q < 0.86 { 3 } else { 2 } } else { if q < 0.3 { 4 } else if q < 0.72 { 3 } else if q < 0.9 { 2 } else { 1 } }
        vfx_impact_dot(field, palette, plane, px.to_double(), py.to_double(), 0, stop, 1.0, seed + px * 31 + py, if stop == 4 { 70 } else { 0 })
      }
    }
  }
  for i in (0)..<(9){
    let a = i.to_double() * 6.283185307179586 / 9.0 + vfx_melee_range(seed, i, 232, -0.2, 0.2)
    let t0 = vfx_melee_range(seed, i, 233, 0.015, 0.04)
    let out = vfx_melee_range(seed, i, 234, 0.04, 0.06)
    let back = vfx_melee_range(seed, i, 235, 0.09, 0.14)
    let u = time - t0
    if u < 0.0 || u > out + back { continue }
    let s = if u < out { vfx_melee_out_cubic(u / out) } else { 1.0 - vfx_melee_in_quad((u - out) / back) }
    let l = vfx_melee_range(seed, i, 236, 6.0, 15.0) * s
    if l < 1.5 { continue }
    let r0 = vfx_melee_range(seed, i, 237, 13.0, 16.0) + 2.0 * s
    let hw = vfx_melee_range(seed, i, 238, 3.2, 5.0) * (0.6 + 0.4 * s) / 2.0
    let ca = @math.cos(a)
    let sa = @math.sin(a)
    let nx = -sa * hw
    let ny = ca * hw
    let tipx = x + ca * r0
    let tipy = y + sa * r0
    let ex = x + ca * (r0 + l)
    let ey = y + sa * (r0 + l)
    vfx_impact_line(field, palette, plane, tipx - ca, tipy - sa, ex + nx * 1.5 + ca, ey + ny * 1.5 + sa, 4, 0, 1.0, seed + i, 0)
    vfx_impact_line(field, palette, plane, tipx - ca, tipy - sa, ex - nx * 1.5 + ca, ey - ny * 1.5 + sa, 4, 0, 1.0, seed + i + 1, 0)
    vfx_impact_line(field, palette, plane, ex + nx * 1.5 + ca, ey + ny * 1.5 + sa, ex - nx * 1.5 + ca, ey - ny * 1.5 + sa, if u < out + 0.02 { 5 } else { 0 }, 4, 1.0, seed + i + 2, 30)
    vfx_impact_line(field, palette, plane, tipx, tipy, ex, ey, if u < out + 0.02 { 5 } else { 0 }, 4, 1.0, seed + i + 3, 30)
  }
  vfx_impact_glow(field, plane, x, y, 28.0, 0.5 * @math.exp(-time / 0.06))
}

fn vfx_impact_bullet(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let plane = vfx_impact_plane(152, 100, 116, true)
  let y = -24.0
  let duration = 1.4
  let heat = @math.pow(vfx_melee_clamp(1.0 - time / 0.9, 0.0, 1.0), 1.3)
  let fade = 1.0 - vfx_melee_smooth(duration - 0.45, duration - 0.1, time)
  if fade > 0.0 {
    for i in (0)..<(3){
      let a = vfx_melee_range(seed, i, 241, -1.2, 1.2)
      let l = vfx_melee_range(seed, i, 242, 2.0, 4.5)
      vfx_impact_line(field, palette, plane, 1.0 + @math.cos(a) * 2.2, y + @math.sin(a) * 2.2, 1.0 + @math.cos(a) * (2.2 + l), y + @math.sin(a) * (2.2 + l), if heat > 0.5 { 0 } else { 2 }, if heat > 0.5 { 4 } else { 1 }, fade * (if heat > 0.5 { 1.0 } else { 0.85 }), seed + i, 0)
    }
    for py in (-2)..=(2){
      for px in (0)..=(3){
        let d = (((px.to_double() - 1.0) / 1.6) * ((px.to_double() - 1.0) / 1.6) + (py.to_double() / 2.1) * (py.to_double() / 2.1)).sqrt() + vfx_melee_rng(seed, px + py * 4, 243) * 0.35
        if d >= 1.25 { continue }
        let rim = if d < 0.75 { 0 } else { 1 }
        let h = heat * (if rim == 0 { 1.15 } else { 0.85 })
        let mat = if rim == 0 && h < 0.75 { 4 } else if h > 0.85 { 5 } else if h > 0.6 { 0 } else if h > 0.4 { 1 } else if h > 0.22 { 2 } else { 3 }
        vfx_impact_dot(field, palette, plane, px.to_double(), y + py.to_double(), mat, if mat == 0 { vfx_melee_stop(((h - 0.6) * 10.0).round().to_int(), 5) } else { 4 }, fade, seed + px * 31 + py, if h > 0.6 { 35 } else { 0 })
      }
    }
    if heat > 0.0 { vfx_impact_glow(field, plane, 1.0, y, 6.0 + 6.0 * heat, 0.5 * heat) }
  }
  let u = (time - 0.03) / 0.18
  if u >= 0.0 && u < 1.0 {
    let r = 5.0 + 12.0 * vfx_melee_out_cubic(u)
    let n = (r * 6.283185307179586 * 1.3).ceil().to_int()
    for j in (0)..<(n){
      let a = j.to_double() * 6.283185307179586 / n.to_double()
      if @math.cos(a - vfx_melee_pi) > -0.25 { vfx_impact_dot(field, palette, plane, @math.cos(a) * r, y + @math.sin(a) * r, if u < 0.3 { 0 } else if u < 0.6 { 1 } else { 2 }, 4, 1.15 - u, seed + j, 0) }
    }
  }
  for i in (0)..<(18){
    let age = time - i.to_double() * 0.0015
    if age < 0.0 || age > 0.4 { continue }
    let a = vfx_melee_pi - 0.08 + vfx_melee_range(seed, i, 244, -0.8, 0.8)
    let v = vfx_melee_range(seed, i, 245, 170.0, 450.0)
    vfx_melee_spark(field, palette, plane, -1.0, y, @math.cos(a) * v, @math.sin(a) * v - 30.0, age, 0.4, seed + i, 5, 1, 0)
  }
  for i in (0)..<(8){
    let age = time - i.to_double() * 0.004
    if age < 0.0 || age > 1.3 { continue }
    let a = vfx_melee_pi + vfx_melee_range(seed, i, 246, -0.8, 0.6)
    let v = vfx_melee_range(seed, i, 247, 60.0, 190.0)
    let (px, py) = vfx_melee_particle(-1.0, y, @math.cos(a) * v, @math.sin(a) * v - 45.0, age, 110.0, 0.4)
    vfx_impact_dot(field, palette, plane, px, vfx_melee_min(0.0, py), 2, 1 + i % 3, 1.0 - age / 1.3, seed + i, 0)
  }
  if time < 0.03 { vfx_impact_star(field, palette, plane, 0.0, y, 9, vfx_melee_pi - 0.08, 1.0, 1.0, seed, 9.0, 1.9, 2, 0, 1, 5) }
  else if time < 0.06 { vfx_impact_star(field, palette, plane, 0.0, y, 9, vfx_melee_pi - 0.08, 1.25, 0.55, seed, 9.0, 1.9, 1, 1, 0, 0) }
  vfx_impact_glow(field, plane, -2.0, y, 22.0, 0.6 * @math.exp(-time / 0.045))
}

fn vfx_impact_crit(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let plane = vfx_impact_plane(216, 136, 84, true)
  let y = -26.0
  let u = vfx_melee_clamp((time - 0.03) / 0.37, 0.0, 1.0)
  if time >= 0.03 && u < 1.0 {
    let r = 10.0 + 30.0 * vfx_melee_out_cubic(u)
    let brk = vfx_melee_smooth(0.12, 0.6, u)
    let th = vfx_melee_max(1.0, 3.6 * @math.pow(1.0 - u, 1.2))
    let mat = if u < 0.12 { 5 } else if u < 0.3 { 0 } else if u < 0.5 { 1 } else if u < 0.75 { 2 } else { 3 }
    vfx_impact_broken_ring(field, palette, plane, 0.0, y, r, th, 7, brk, mat, vfx_melee_imax(2, mat - 2), if u < 0.6 { 1.0 } else { (1.0 - u) / 0.4 }, 1.0, 0.0, seed)
  }
  let f = (time - 0.04) / 0.28
  if f > 0.0 && f < 1.0 {
    let l = 64.0 * @math.pow(1.0 - f, 1.3)
    for dir in [-1.0, 1.0] {
      vfx_impact_line(field, palette, plane, -l * dir, y, l * dir, y, 5, 4, 1.0 - f, seed, 70)
      vfx_impact_line(field, palette, plane, 0.0, y - l * 0.45 * dir, 0.0, y + l * 0.45 * dir, 5, 4, 1.0 - f, seed + 1, 55)
      vfx_impact_line(field, palette, plane, l * 0.16 * 0.7 * dir, y + l * 0.16 * 0.7 * dir, l * 0.16 * 0.7 * dir, y - l * 0.16 * 0.7 * dir, 0, 3, 1.0 - f, seed + 2, 0)
    }
    vfx_impact_glow(field, plane, 0.0, y, 56.0, 0.4 * (1.0 - f))
  }
  let mut scale = 0.0
  let mut thin = 0.0
  let mut mat = 0
  if time < 0.025 { scale = 1.0; thin = 1.0; mat = 5 }
  else if time < 0.058 { scale = 1.3; thin = 1.0; mat = 0 }
  else if time < 0.092 { scale = 1.05; thin = 0.72; mat = 1 }
  else if time < 0.125 { scale = 1.22; thin = 0.3; mat = 2 }
  if time < 0.125 { vfx_impact_star(field, palette, plane, 0.0, y, 14, 0.12, scale, thin, seed, 13.0, 2.2, mat, mat, mat, 5) }
  for i in (0)..<(36) {
    let age = time - i.to_double() * 0.001
    if age < 0.0 || age > 0.5 { continue }
    let back = i % 5 == 0
    let a = (if back { 0.12 + vfx_melee_pi } else { 0.12 }) + vfx_melee_range(seed, i, 251, -0.8, 0.8)
    let v = vfx_melee_range(seed, i, 252, 170.0, 430.0) * (if back { 0.6 } else { 1.0 })
    vfx_melee_spark(field, palette, plane, 0.0, y, @math.cos(a) * v, @math.sin(a) * v - 50.0, age, 0.5, seed + i, 5, 1, 0)
  }
  for i in (0)..<(10) {
    let age = time - i.to_double() * 0.003
    if age < 0.0 || age > 0.85 { continue }
    let a = 0.12 + vfx_melee_range(seed, i, 253, -1.1, 1.1) - 0.35
    let v = vfx_melee_range(seed, i, 254, 110.0, 280.0)
    let (px, py) = vfx_melee_particle(0.0, y, @math.cos(a) * v, @math.sin(a) * v - 40.0, age, 80.0, 0.7)
    vfx_impact_line(field, palette, plane, px - @math.cos(a) * 2.0, py - @math.sin(a) * 2.0, px, py, 5, 4, 1.0 - age / 0.85, seed + i, 35)
  }
  vfx_impact_glow(field, plane, 0.0, y, 44.0, 0.4 * @math.exp(-time / 0.05))
}
///| Impact variants 3..5: ground slam, heavy landing and hit flash.
fn vfx_impact_ground(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let plane = vfx_impact_plane(288, 208, 144, true)
  let duration = 3.2
  let fade = 1.0 - vfx_melee_smooth(duration - 0.9, duration - 0.15, time)
  let heat = @math.pow(vfx_melee_clamp(1.0 - time / 0.8, 0.0, 1.0), 1.4)
  if time > 0.02 {
    for x in (-12)..=(11) {
      let q = (x.to_double() + 0.5).abs() / 12.0
      let dep = (2.6 * (1.0 - q * q)).round().to_int()
      if q < 0.84 {
        for y in (0)..<(dep) { vfx_impact_dot(field, palette, plane, x.to_double(), y.to_double(), 4, 0, fade, seed + x, 0) }
        vfx_impact_dot(field, palette, plane, x.to_double(), dep.to_double(), if heat > 0.5 { 0 } else { 2 }, if heat > 0.5 { 4 } else { 3 }, fade, seed + x + 1, 30)
      } else {
        vfx_impact_dot(field, palette, plane, x.to_double(), -1.0, 2, 3, fade, seed + x, 0)
        if q < 0.9 { vfx_impact_dot(field, palette, plane, x.to_double(), -2.0, 2, 4, fade * 0.8, seed + x + 2, 0) }
      }
    }
  }
  vfx_impact_cracks(field, palette, plane, 0.0, 10, 58.0, 22.0, vfx_melee_clamp(time / 0.1, 0.0, 1.0), heat, fade, seed)
  for i in (0)..<(24) {
    let x = vfx_melee_range(seed, i, 261, -40.0, 40.0)
    let y = vfx_melee_range(seed, i, 262, 1.0, 18.0)
    let life = vfx_melee_range(seed, i, 263, 0.8, 2.2)
    let k = 1.0 - (time - 0.1) / life
    if time < 0.1 || k <= 0.0 { continue }
    let f = 0.6 + 0.4 * @math.sin(time * 23.0 + i.to_double())
    vfx_impact_dot(field, palette, plane, x, y, if k * f > 0.55 { 0 } else { 1 }, 4, k * f, seed + i, 40)
  }
  let front = 7.0 + 97.0 * vfx_melee_out_cubic(vfx_melee_clamp((time - 0.015) / 0.6, 0.0, 1.0))
  let u = vfx_melee_clamp((time - 0.015) / 0.7, 0.0, 1.0)
  if time >= 0.015 && u < 0.9 {
    for half in [-1, 1] {
      for j in (0)..<(front.to_int() * 2 + 1) {
        let a = j.to_double() * 6.283185307179586 / (front.to_int() * 2).to_double()
        if (if @math.sin(a) < 0.0 { -1 } else { 1 }) != half { continue }
        let mat = if u < 0.35 { 0 } else { 2 }
        vfx_impact_dot(field, palette, plane, @math.cos(a) * (front + 1.0), 0.5 + @math.sin(a) * (front + 1.0) * 0.16, mat, 4, if u < 0.55 { 1.1 } else { (0.9 - u) / 0.35 }, seed + j, 0)
      }
    }
  }
  let fu = vfx_melee_clamp((time - 0.03) / 0.76, 0.0, 1.0)
  if time >= 0.03 && fu < 1.0 {
    let h = 6.0 + 28.0 * @math.pow(1.0 - fu, 0.75)
    let w = 1.5 + 5.0 * @math.pow(1.0 - fu, 0.9)
    let k = if fu < 0.7 { 1.0 } else { (1.0 - fu) / 0.3 }
    let edge = if fu < 0.14 { 5 } else if fu < 0.34 { 0 } else if fu < 0.55 { 1 } else { 2 }
    let body = if fu < 0.14 { 0 } else if fu < 0.34 { 1 } else if fu < 0.55 { 2 } else { 3 }
    let back = if fu < 0.14 { 1 } else if fu < 0.34 { 2 } else if fu < 0.55 { 3 } else { 3 }
    for side in [-1.0, 1.0] {
      vfx_impact_front(field, palette, plane, side * front, side, h, w, edge, body, back, k, seed)
      vfx_impact_glow(field, plane, side * front, -h * 0.3, 8.0 + h * 0.7, 0.5 * (1.0 - fu) * k)
    }
  }
  if time < 0.035 {
    vfx_impact_ellipse(field, palette, plane, 0.0, 0.0, 30.0, 4.5, 0, 4, 1.0, seed)
    vfx_impact_star(field, palette, plane, 0.0, -1.0, 7, 0.0, 1.0, 1.0, seed, 24.0, 1.8, 1, 0, 5, 5)
  } else if time < 0.07 { vfx_impact_star(field, palette, plane, 0.0, -1.0, 7, 0.0, 1.25, 0.5, seed, 24.0, 1.8, 2, 1, 0, 5) }
  for i in (0)..<(56) {
    let age = time - i.to_double() * 0.0008
    if age < 0.0 || age > 0.65 { continue }
    let low = i < 14
    let side = if i % 2 == 0 { -1.0 } else { 1.0 }
    let a = if low { if side > 0.0 { -vfx_melee_range(seed, i, 264, 0.04, 0.6) } else { vfx_melee_pi + vfx_melee_range(seed, i, 264, 0.04, 0.6) } } else { -vfx_melee_pi / 2.0 + vfx_melee_range(seed, i, 265, -1.15, 1.15) }
    let v = if low { vfx_melee_range(seed, i, 266, 150.0, 380.0) } else { vfx_melee_range(seed, i, 266, 200.0, 500.0) }
    vfx_melee_spark(field, palette, plane, 0.0, -1.0, @math.cos(a) * v, @math.sin(a) * v, age, if low { 0.5 } else { 0.65 }, seed + i, 5, 1, 0)
  }
  for i in (0)..<(20) {
    let age = time - i.to_double() * 0.01
    if age < 0.0 || age > 2.7 { continue }
    let size = if i < 3 { 4.0 } else { 1.0 + (i % 3).to_double() }
    let a = -vfx_melee_pi / 2.0 + vfx_melee_range(seed, i, 267, -0.5, 0.5)
    let v = vfx_melee_range(seed, i, 268, 170.0, 380.0) * (if size > 3.0 { 0.6 } else { 1.0 })
    let (px, py) = vfx_melee_particle(vfx_melee_range(seed, i, 269, -7.0, 7.0), -2.0, @math.cos(a) * v, @math.sin(a) * v, age, 100.0, 0.4)
    vfx_impact_rock(field, palette, plane, px, vfx_melee_min(0.0, py), size, age * 8.0, 1.0 - age / 2.7, seed + i)
  }
  for i in (0)..<(110) {
    let age = time - vfx_melee_range(seed, i, 270, 0.0, 0.05)
    if age < 0.0 || age > 2.2 { continue }
    let u = vfx_melee_range(seed, i, 271, -1.0, 1.0)
    let a = -vfx_melee_pi / 2.0 + u * 0.65
    let v = vfx_melee_range(seed, i, 272, 110.0, 380.0) * (1.0 - 0.35 * u.abs())
    let (px, py) = vfx_melee_particle(u * 6.0, -1.0, @math.cos(a) * v, @math.sin(a) * v, age, 120.0, 0.25)
    vfx_impact_dot(field, palette, plane, px, vfx_melee_min(-1.0, py), 2, 1 + i % 3, 1.0 - age / 2.2, seed + i, 0)
  }
  for i in (0)..<(38) {
    let age = time - i.to_double() * 0.035
    if age < 0.0 || age > 2.7 { continue }
    let core = i < 14
    let side = if i % 2 == 0 { -1.0 } else { 1.0 }
    let (px, py) = vfx_melee_particle(if core { vfx_melee_range(seed, i, 273, -5.0, 5.0) } else { side * 8.0 }, -6.0, if core { 0.0 } else { side * 30.0 }, if core { -80.0 } else { -8.0 }, age, -10.0, 2.5)
    vfx_impact_disc(field, palette, plane, px, py, 4.0 + age * 4.0, 3, 2, 0.35 * (1.0 - age / 2.7), seed + i, 0)
  }
  vfx_impact_glow(field, plane, 0.0, 1.0, 46.0, 0.35 * heat)
}

fn vfx_impact_landing(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let plane = vfx_impact_plane(176, 80, 88, true)
  let y = -46.0 * (1.0 - vfx_melee_smooth(0.0, 0.01, time))
  vfx_melee_actor(field, palette, plane, 0.0, y, 7.0, 4.0, 0, 0.0, 1.0, seed)
  let fade = 1.0 - vfx_melee_smooth(1.1, 1.5, time)
  for x in (-10)..=(9) {
    let q = (x.to_double() + 0.5).abs() / 10.0
    let dep = (1.8 * (1.0 - q * q)).round().to_int()
    if q < 0.82 {
      for py in (0)..<(dep) { vfx_impact_dot(field, palette, plane, x.to_double(), py.to_double(), 4, 0, fade, seed + x, 0) }
      vfx_impact_dot(field, palette, plane, x.to_double(), dep.to_double(), 2, 3, fade, seed + x + 1, 0)
    } else { vfx_impact_dot(field, palette, plane, x.to_double(), -1.0, 2, 3, fade, seed + x, 0) }
  }
  vfx_impact_cracks(field, palette, plane, 0.0, 6, 20.0, 12.0, vfx_melee_clamp(time / 0.08, 0.0, 1.0), 0.0, fade, seed + 3)
  let rings = [(0.01, 0.45, 58.0, 4.5, 0.75, 1), (0.12, 0.85, 42.0, 6.0, 0.8, 0)]
  for i in (0)..<(rings.length()) {
    let (t0, dur, r1, w, k0, edge) = rings[i]
    let g = (time - t0) / dur
    if g <= 0.0 || g >= 1.0 { continue }
    let r = 6.0 + r1 * vfx_melee_out_cubic(g)
    for half in [-1, 1] { vfx_impact_dust_ring(field, palette, plane, 0.0, 0.0, r, w * (1.0 + g), k0 * @math.pow(1.0 - g, 1.2) * vfx_melee_min(1.0, g / 0.06), 3, 0.2, seed.to_double() + t0 * 10.0, g * 0.8, half, 0.0, seed + i) }
    if edge == 1 && g < 0.75 {
      for j in (0)..<(r.to_int() * 2 + 1) {
        let a = j.to_double() * 6.283185307179586 / (r.to_int() * 2).to_double()
        for half in [-1, 1] {
          if (if @math.sin(a) < 0.0 { -1 } else { 1 }) == half { vfx_impact_dot(field, palette, plane, @math.cos(a) * (r + 2.0), 0.5 + @math.sin(a) * (r + 2.0) * 0.2, 2, 4, 1.1 - g / 0.75, seed + j, 0) }
        }
      }
    }
  }
  for i in (0)..<(50) {
    let first = i < 20
    let t0 = if first { 0.01 } else if i < 38 { 0.12 } else { 0.02 }
    let age = time - t0 - vfx_melee_range(seed, i, 281, 0.0, 0.03)
    let life = if first { 0.65 } else if i < 38 { 0.9 } else { 0.7 }
    if age < 0.0 || age > life { continue }
    let a = i.to_double() * 6.283185307179586 / (if first { 20.0 } else { 18.0 }) + vfx_melee_range(seed, i, 282, -0.1, 0.1)
    let v = if first { vfx_melee_range(seed, i, 283, 140.0, 190.0) } else { vfx_melee_range(seed, i, 283, 70.0, 110.0) }
    let (px, py) = vfx_melee_particle(@math.cos(a) * 4.0, @math.sin(a) * 0.7 - 1.0, @math.cos(a) * v, @math.sin(a) * v * 0.16 - 6.0, age, 0.0, 4.5)
    vfx_impact_disc(field, palette, plane, px, py, if first { 3.0 + age } else { 4.5 + age * 2.0 }, 3, 2, 0.5 * (1.0 - age / life), seed + i, 0)
  }
  for i in (0)..<(12) {
    let age = time - i.to_double() * 0.02
    if age < 0.0 || age > 1.45 { continue }
    let side = if i % 2 == 0 { -1.0 } else { 1.0 }
    let v = side * vfx_melee_range(seed, i, 284, 50.0, 130.0)
    let (px, py) = vfx_melee_particle(side * 5.0, -1.0, v, -180.0, age, 100.0, 0.5)
    vfx_impact_rock(field, palette, plane, px, vfx_melee_min(0.0, py), if i % 3 == 0 { 2.0 } else { 1.0 }, age * 10.0, 1.0 - age / 1.45, seed + i)
  }
  if time < 0.035 { vfx_impact_ellipse(field, palette, plane, 0.0, 0.0, 15.0, 2.5, 5, 4, 1.0, seed) }
  else if time < 0.07 {
    for x in (-22)..=(22) { vfx_impact_dot(field, palette, plane, x.to_double(), 0.0, if x.abs() < 10 { 5 } else { 0 }, 4, 1.0 - x.to_double().abs() / 24.0, seed + x, 30) }
  }
  vfx_impact_glow(field, plane, 0.0, 0.0, 30.0, 0.45 * (1.0 - time / 0.12))
}
