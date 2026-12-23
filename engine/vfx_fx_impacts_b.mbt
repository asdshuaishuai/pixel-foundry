fn vfx_impact_flash(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let plane = vfx_impact_plane(80, 64, 40, true)
  let white = time < 0.058
  let red = time >= 0.125 && time < 0.36
  vfx_melee_actor(field, palette, plane, -5.0 - 3.0 * vfx_melee_smooth(0.16, 0.42, time), 0.0, 4.0, -4.0, 0, 0.0, 1.0, seed)
  if white {
    for y in (-38)..<(0){
      for x in (-12)..<(12){
        if (x * x / 144 + y * y / 1444) < 1 { vfx_impact_dot(field, palette, plane, x.to_double() - 5.0, y.to_double(), 5, 4, 1.0, seed + x * 31 + y, 60) }
      }
    }
  } else if red {
    for y in (-38)..<(0){
      for x in (-12)..<(12){
        if (x * x / 144 + y * y / 1444) < 1 { vfx_impact_dot(field, palette, plane, x.to_double() - 5.0, y.to_double(), 1, 2 + (x + y + 40) % 3, 0.85, seed + x * 31 + y, 15) }
      }
    }
  }
  let hx = 7.0
  let hy = -31.0
  if time < 0.07 {
    let big = if time < 0.035 { 1.0 } else { 1.3 }
    for i in (0)..<(8){
      let a = i.to_double() * 6.283185307179586 / 8.0 + 0.2
      let l = (if i % 2 == 0 { 4.0 } else { 9.0 }) * big
      vfx_impact_line(field, palette, plane, hx + @math.cos(a) * l * 0.45, hy + @math.sin(a) * l * 0.45, hx + @math.cos(a) * l, hy + @math.sin(a) * l, if time < 0.035 { 5 } else { 0 }, 4, 1.0, seed + i, 45)
    }
    vfx_impact_glow(field, plane, hx, hy, 14.0, 0.5 * (1.0 - time / 0.07))
  }
  for i in (0)..<(7){
    let a = -vfx_melee_pi - 0.3 + (i.to_double() + vfx_melee_range(seed, i, 291, 0.25, 0.75)) / 7.0 * (vfx_melee_pi + 0.6)
    let t0 = vfx_melee_range(seed, i, 292, 0.0, 0.04)
    let u = (time - t0) / 0.16
    if u < 0.0 || u >= 1.0 { continue }
    let d0 = vfx_melee_range(seed, i, 293, 15.0, 19.0) - 6.0 * vfx_melee_out_cubic(u)
    let l = vfx_melee_range(seed, i, 294, 6.0, 9.0) * (1.0 - u)
    if l < 1.0 { continue }
    let ca = @math.cos(a)
    let sa = @math.sin(a) * 1.15
    let w = (2.8 - 1.6 * u) / 2.0
    let nx = -sa * w
    let ny = ca * w
    let ex = ca * (d0 + l)
    let ey = sa * (d0 + l)
    vfx_impact_line(field, palette, plane, ca * d0 - ca, sa * d0 - sa, ex + nx * 1.5 + ca, ey + ny * 1.5 + sa, 0, 2, 1.0, seed + i, 0)
    vfx_impact_line(field, palette, plane, ex + nx * 1.5 + ca, ey + ny * 1.5 + sa, ex - nx * 1.5 + ca, ey - ny * 1.5 + sa, 0, 2, 1.0, seed + i + 1, 0)
    vfx_impact_line(field, palette, plane, ca * d0, sa * d0, ex, ey, if u < 0.5 { 5 } else { 0 }, 4, 1.0, seed + i + 2, 30)
  }
  vfx_impact_glow(field, plane, 0.0, -26.0, 26.0, 0.35 * @math.exp(-time / 0.08))
}
///| Impact variants 6..8: hit spark, impact frame and parry.
fn vfx_impact_ray(field : CreatureField, palette : FixedArray[FixedArray[Int32]], plane : VfxMeleePlane, x : Double, y : Double, angle : Double, length : Double, width : Double, from : Double, seed : Int32) -> Unit {
  let c = @math.cos(angle)
  let s = @math.sin(angle)
  let mut d = from * length
  while d <= length {
    let u = d / length
    let hw = width * @math.pow(1.0 - u, 1.6)
    let mat = if u < 0.3 { 5 } else if u < 0.62 { 0 } else if u < 0.88 { 1 } else { 2 }
    vfx_impact_dot(field, palette, plane, x + c * d, y + s * d, mat, 4, 1.0, seed + d.to_int(), if mat == 5 { 45 } else { 0 })
    if hw > 0.45 {
      let mut o = 0.5
      while o <= hw {
        for side in [-1.0, 1.0] { vfx_impact_dot(field, palette, plane, x + c * d - s * o * side, y + s * d + c * o * side, if u < 0.3 && o < 1.0 { 0 } else { 1 }, 3, 1.0, seed + d.to_int() + o.to_int(), 0) }
        o += 0.5
      }
    }
    d += 0.5
  }
}

fn vfx_impact_spark(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let plane = vfx_impact_plane(136, 80, 44, true)
  let y = -20.0
  let tilt = vfx_melee_range(seed, 0, 301, -0.08, 0.08)
  let lengths = [vfx_melee_range(seed, 0, 302, 33.0, 37.0), vfx_melee_range(seed, 1, 302, 8.0, 10.0), vfx_melee_range(seed, 2, 302, 15.0, 18.0), vfx_melee_range(seed, 3, 302, 10.0, 12.0), vfx_melee_range(seed, 4, 302, 5.0, 7.0)]
  let widths = [2.2, 2.2, 2.6, 2.3, 1.0]
  let angles = [0.1 + tilt, 0.1 + vfx_melee_pi + tilt, 0.1 - vfx_melee_pi / 2.0 + tilt, 0.1 + vfx_melee_pi / 2.0 + tilt, 0.1 - vfx_melee_pi / 4.0 + tilt]
  if time < 0.025 {
    for i in (0)..<(5) { vfx_impact_ray(field, palette, plane, 0.0, y, angles[i], lengths[i], widths[i], 0.0, seed + i) }
    let r = 4
    for dy in (-r - 1)..=(r + 1) {
      for dx in (-r - 1)..=(r + 1) {
        let m = dx.abs() + dy.abs()
        if m <= r { vfx_impact_dot(field, palette, plane, dx.to_double(), y + dy.to_double(), 5, 4, 1.0, seed + dx * 31 + dy, 70) }
        else if m == r + 1 { vfx_impact_dot(field, palette, plane, dx.to_double(), y + dy.to_double(), 2, 3, 1.0, seed + dx * 31 + dy, 0) }
      }
    }
  } else if time < 0.058 {
    for i in (0)..<(5) { vfx_impact_ray(field, palette, plane, 0.0, y, angles[i], lengths[i] * 1.2, widths[i] * 0.55, 0.12, seed + i) }
    for dy in (-4)..=(4) {
      for dx in (-4)..=(4) {
        let m = dx.abs() + dy.abs()
        if m <= 3 { vfx_impact_dot(field, palette, plane, dx.to_double(), y + dy.to_double(), 5, 4, 1.0, seed + dx * 31 + dy, 60) }
      }
    }
  } else if time < 0.092 { vfx_impact_ray(field, palette, plane, 0.0, y, angles[0], lengths[0] * 1.3, 0.6, 0.4, seed) }
  for i in (0)..<(9) {
    let age = time - i.to_double() * 0.002
    if age < 0.0 || age > 0.45 { continue }
    let a = 0.1 + vfx_melee_range(seed, i, 303, -0.6, 0.6) - 0.15
    let v = vfx_melee_range(seed, i, 304, 170.0, 360.0)
    vfx_melee_spark(field, palette, plane, 1.0, y, @math.cos(a) * v, @math.sin(a) * v - 40.0, age, 0.45, seed + i, 5, 1, 0)
  }
  for i in (0)..<(6) {
    let age = time - i.to_double() * 0.003
    if age < 0.0 || age > 0.45 { continue }
    let a = 0.1 + vfx_melee_range(seed, i, 305, -1.1, 0.5) - 0.3
    let v = vfx_melee_range(seed, i, 306, 70.0, 170.0)
    let (px, py) = vfx_melee_particle(1.0, y, @math.cos(a) * v, @math.sin(a) * v - 55.0, age, 120.0, 0.4)
    vfx_impact_dot(field, palette, plane, px, vfx_melee_min(0.0, py), 0, 4, 1.0 - age / 0.45, seed + i, 25)
  }
  vfx_impact_glow(field, plane, 0.0, y, 22.0, 0.3 * @math.exp(-time / 0.045))
}

fn vfx_impact_frame(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let f = (time * 30.0 + 0.000001).floor().to_int()
  if f < 0 || f >= 8 { return }
  let inv = f == 2 || f == 3
  let ink = if inv { 4 } else { 0 }
  let paper = if inv { 0 } else { 4 }
  let jx = if f < 4 { (vfx_melee_range(seed, f % 2, 311, -2.0, 2.0)).round().to_int() } else { 0 }
  let jy = if f < 4 { (vfx_melee_range(seed, f % 2 + 2, 312, -1.0, 1.0)).round().to_int() } else { 0 }
  let reach = if f < 4 { 0.0 } else { @math.pow((f.to_double() - 3.0) / 4.5, 1.5) }
  let thin = if f < 4 { 1.0 } else { 1.0 - (f.to_double() - 3.0) / 5.5 }
  for sy in (0)..<(120) {
    for sx in (0)..<(160) {
      let x = sx.to_double() * 2.0 - 159.5 - jx.to_double()
      let y = sy.to_double() * 2.0 - 89.5 - jy.to_double()
      let rho = (x * x + (y * 1.35) * (y * 1.35)).sqrt()
      let ang = @math.atan2(y * 1.35, x)
      let n = 64
      let slot = (((ang % 6.283185307179586) + 6.283185307179586) % 6.283185307179586 / (6.283185307179586 / n.to_double())).floor().to_int()
      let mut line = false
      for k in (-1)..=(1) {
        let ii = (slot + k + n) % n
        let set = f % 2
        let a = (ii.to_double() + vfx_melee_range(seed, ii + set * 97, 313, 0.1, 0.9)) / n.to_double() * 6.283185307179586
        let thick = vfx_melee_rng(seed, ii + set * 97, 314) < 0.18
        let inner = if thick { vfx_melee_range(seed, ii + set * 97, 315, 30.0, 48.0) } else { vfx_melee_range(seed, ii + set * 97, 315, 18.0, 70.0) }
        let w = if thick { vfx_melee_range(seed, ii + set * 97, 316, 5.0, 8.0) } else { vfx_melee_range(seed, ii + set * 97, 316, 1.2, 3.6) }
        let mut d = ((ang - a) % 6.283185307179586 + 6.283185307179586) % 6.283185307179586
        if d > vfx_melee_pi { d = 6.283185307179586 - d }
        let hw = w * vfx_melee_clamp((rho - inner - reach * 150.0) / 40.0, 0.0, 1.0) * thin
        if rho > inner + reach * 150.0 && d * rho < vfx_melee_max(0.5, hw) { line = true }
      }
      if f < 4 {
        let r2 = (x * x + (y * 1.1) * (y * 1.1)).sqrt()
        let a = @math.atan2(y * 1.1, x)
        let ph = vfx_melee_range(seed, f, 317, 0.0, 6.283185307179586)
        let core = 10.0 + 6.0 * @math.sin(a * 5.0 + ph).abs() + 4.0 * @math.sin(a * 11.0 + ph * 2.7).abs() + 2.0 * @math.sin(a * 23.0 + ph)
        let radius = core * (if f == 0 { 0.85 } else { 1.0 + f.to_double() * 0.08 })
        let value = if r2 < radius { if r2 < 4.0 + f.to_double() { 2 } else { 1 } } else if line { 1 } else { 2 }
        vfx_paint(field, palette, sx, sy, if value == 1 { ink } else { paper }, if value == 1 { 0 } else { 4 }, 0)
      } else if line { vfx_paint(field, palette, sx, sy, 4, 4, 0) }
    }
  }
}

fn vfx_impact_parry(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let plane = vfx_impact_plane(200, 112, 100, true)
  let y = -30.0
  let u = (time - 0.03) / 0.36
  if u >= 0.0 && u < 1.0 {
    let r = 8.0 + 24.0 * vfx_melee_out_cubic(u)
    let brk = vfx_melee_smooth(0.15, 0.6, u)
    let mat = if u < 0.15 { 5 } else if u < 0.35 { 0 } else if u < 0.6 { 1 } else { 2 }
    vfx_impact_broken_ring(field, palette, plane, 0.0, y, r, vfx_melee_max(1.0, 2.6 * @math.pow(1.0 - u, 1.2)), 6, brk, mat, vfx_melee_imax(2, mat - 2), if u < 0.6 { 1.0 } else { (1.0 - u) / 0.4 }, 1.0, 0.0, seed)
  }
  if time < 0.058 {
    for i in (0)..<(2) {
      let a = if i == 0 { -0.62 + vfx_melee_range(seed, i, 321, -0.08, 0.08) } else { vfx_melee_pi + 0.62 + vfx_melee_range(seed, i, 321, -0.08, 0.08) }
      let l = if time < 0.025 { 26.0 } else { 32.0 }
      let k = if time < 0.025 { 1.0 } else { 0.6 }
      let mut d = -l
      while d <= l {
        let q = d.abs() / l
        vfx_impact_dot(field, palette, plane, @math.cos(a) * d, y + @math.sin(a) * d, if q < 0.4 { 5 } else if q < 0.75 { 0 } else { 1 }, 4, if q < 0.6 { 1.0 } else { k * (1.3 - q) }, seed + i, 50)
        d += 0.5
      }
    }
  }
  if time < 0.025 { vfx_impact_star(field, palette, plane, 0.0, y, 8, 0.0, 1.0, 1.0, seed, 17.0, 2.0, 1, 5, 5, 5) }
  else if time < 0.058 { vfx_impact_star(field, palette, plane, 0.0, y, 8, 0.0, 1.25, 0.65, seed, 17.0, 2.0, 2, 0, 5, 5) }
  else if time < 0.092 { vfx_impact_star(field, palette, plane, 0.0, y, 8, 0.0, 1.4, 0.3, seed, 17.0, 2.0, 2, 1, 0, 5) }
  for i in (0)..<(24) {
    let age = time - i.to_double() * 0.003
    if age < 0.0 || age > 0.85 { continue }
    let side = if i % 2 == 0 { -1.0 } else { 1.0 }
    let a = -vfx_melee_pi / 2.0 + side * vfx_melee_range(seed, i, 322, 0.3, 1.3)
    let v = vfx_melee_range(seed, i, 323, 130.0, 290.0)
    vfx_melee_spark(field, palette, plane, side * 2.0, y, @math.cos(a) * v, @math.sin(a) * v, age, 0.85, seed + i, 5, 1, 0)
  }
  vfx_impact_glow(field, plane, 0.0, y, 30.0, 0.5 * @math.exp(-time / 0.05))
}
///| Impact variants 9..10: ricochet and shield block.
fn vfx_impact_tracer(field : CreatureField, palette : FixedArray[FixedArray[Int32]], plane : VfxMeleePlane, hx : Double, hy : Double, angle : Double, length : Double, alpha : Double, seed : Int32) -> Unit {
  let c = @math.cos(angle)
  let s = @math.sin(angle)
  let mut d = 0.0
  while d <= length {
    let u = d / length
    let mat = if u < 0.12 { 5 } else if u < 0.45 { 0 } else if u < 0.75 { 1 } else { 2 }
    vfx_impact_dot(field, palette, plane, hx - c * d, hy - s * d, mat, 4, if u < 0.45 { 1.0 } else { alpha * (1.25 - u) }, seed + d.to_int(), if mat == 5 { 50 } else { 0 })
    d += 0.5
  }
  vfx_impact_glow(field, plane, hx, hy, 9.0, 0.6 * alpha)
}

fn vfx_impact_ricochet(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let plane = vfx_impact_plane(232, 84, 64, true)
  let hit = 0.05
  let q = time - hit
  if q >= 0.0 {
    let heat = @math.pow(vfx_melee_clamp(1.0 - q / 0.85, 0.0, 1.0), 1.2)
    let fade = 1.0 - vfx_melee_smooth(1.05, 1.55, time)
    let l = 12.0 * vfx_melee_min(1.0, q / 0.03)
    for x in (-3)..=(l.to_int()) {
      let u = (x.to_double() + 3.0) / 15.0
      let h = heat * (1.15 - u * 0.6)
      let mat = if h > 0.8 { 5 } else if h > 0.55 { 0 } else if h > 0.35 { 1 } else if h > 0.18 { 2 } else if h > 0.08 { 3 } else { 4 }
      vfx_impact_dot(field, palette, plane, x.to_double(), 0.0, mat, 4, fade, seed + x, if h > 0.4 { 35 } else { 0 })
      if x > -2 && x < l.to_int() - 2 && x % 2 == 0 { vfx_impact_dot(field, palette, plane, x.to_double(), 1.0, if h > 0.4 { 2 } else { 4 }, 0, fade * 0.7, seed + x + 1, 0) }
    }
    if heat > 0.0 { vfx_impact_glow(field, plane, 0.0, 0.0, 16.0, 0.45 * heat) }
  }
  if time < hit {
    let d = (hit - time) * 760.0
    vfx_impact_tracer(field, palette, plane, -@math.cos(0.32) * d, -@math.sin(0.32) * d, 0.32, 22.0, 1.0, seed)
  } else {
    if q < 0.03 { vfx_impact_star(field, palette, plane, 0.0, -1.0, 9, -0.21, 1.0, 1.0, seed, 8.0, 1.7, 2, 0, 1, 5) }
    else if q < 0.06 { vfx_impact_star(field, palette, plane, 0.0, -1.0, 9, -0.21, 1.25, 0.55, seed, 8.0, 1.7, 1, 1, 0, 0) }
    if q < 0.2 {
      let head = 4.0 + q * 760.0
      let k = 1.0 - q / 0.2
      vfx_impact_tracer(field, palette, plane, @math.cos(-0.21) * head, -1.0 + @math.sin(-0.21) * head, -0.21, vfx_melee_min(head - 2.0, 18.0 + q * 200.0), k, seed)
    }
    let g = (q - 0.02) / 0.2
    if g >= 0.0 && g < 1.0 {
      let r = 5.0 + 12.0 * (1.0 - @math.pow(1.0 - g, 3.0))
      let n = (r * vfx_melee_pi * 1.3).ceil().to_int()
      for j in (0)..=(n) {
        let a = -vfx_melee_pi + j.to_double() * vfx_melee_pi / n.to_double()
        vfx_impact_dot(field, palette, plane, @math.cos(a) * r, -1.0 + @math.sin(a) * r, if g < 0.3 { 0 } else if g < 0.6 { 1 } else { 2 }, 4, 1.15 - g, seed + j, 20)
      }
    }
    for i in (0)..<(18) {
      let age = q - i.to_double() * 0.002
      if age < 0.0 || age > 0.55 { continue }
      let low = i < 12
      let a = -0.21 + (if low { vfx_melee_range(seed, i, 331, -0.22, 0.12) } else { vfx_melee_range(seed, i, 331, -0.7, 0.25) })
      let v = vfx_melee_range(seed, i, 332, 260.0, 520.0) * (if low { 1.0 } else { 0.7 })
      vfx_melee_spark(field, palette, plane, 0.0, -1.0, @math.cos(a) * v, @math.sin(a) * v, age, if low { 0.55 } else { 0.42 }, seed + i, 5, 1, 0)
    }
    for i in (0)..<(7) {
      let age = q - i.to_double() * 0.004
      if age < 0.0 || age > 0.95 { continue }
      let a = -vfx_melee_pi / 2.0 + vfx_melee_range(seed, i, 333, -0.2, 0.9)
      let v = vfx_melee_range(seed, i, 334, 60.0, 170.0)
      let (px, py) = vfx_melee_particle(2.0, -1.0, @math.cos(a) * v, @math.sin(a) * v, age, 120.0, 0.3)
      vfx_impact_dot(field, palette, plane, px, vfx_melee_min(-1.0, py), 2, 1 + i % 3, 1.0 - age / 0.95, seed + i, 0)
    }
    vfx_impact_glow(field, plane, 0.0, -2.0, 22.0, 0.75 * @math.exp(-q / 0.045))
  }
}

fn vfx_impact_shield(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let plane = vfx_impact_plane(148, 104, 40, true)
  vfx_melee_actor(field, palette, plane, -3.0, 0.0, 5.0, 1.0, 0, 0.0, 1.0, seed)
  let rx = 28.0
  let ry = 44.0
  let grid = 3.4
  let fade = 1.0 - vfx_melee_smooth(0.85, 1.05, time)
  if fade > 0.0 {
    for y in (-45)..<(0) {
      for x in (0)..=(29) {
        let u = (x.to_double() + 0.5) / rx
        let v = -(y.to_double() + 0.5) / ry
        let q = u * u + v * v
        if q > 1.0 || u < 0.0 || v < 0.0 { continue }
        let z = (1.0 - q).sqrt()
        let lon = @math.atan2(u, z)
        let lat = @math.asin(vfx_melee_clamp(v, -1.0, 1.0))
        let a = (lon + lat) * grid
        let b = (lon - lat) * grid
        let fa = a - a.floor()
        let fb = b - b.floor()
        let cell = vfx_melee_rng(seed, a.floor().to_int() + b.floor().to_int() * 37, 341)
        let line = vfx_melee_min(fa, vfx_melee_min(1.0 - fa, vfx_melee_min(fb, 1.0 - fb))) < 0.13
        let gone = 0.5 + cell * 0.35
        if time > gone { continue }
        let d = @math.acos(vfx_melee_clamp(@math.cos(lat) * @math.cos(0.5) * @math.cos(lon - 1.18) + @math.sin(lat) * @math.sin(0.5), -1.0, 1.0))
        let mut hit = 0.0
        for t0 in [0.0, 0.12] {
          let k = time - t0
          if k < 0.0 || k > 0.55 { continue }
          let front = k * 3.6
          if (d - front).abs() < 0.2 { hit = vfx_melee_max(hit, (if t0 == 0.0 { 1.0 } else { 0.55 }) * (1.0 - k / 0.55)) }
          else if d < front { hit = vfx_melee_max(hit, 0.3 * (if t0 == 0.0 { 1.0 } else { 0.55 }) * (1.0 - k / 0.55)) }
        }
        let rim = 1.0 - z.abs()
        let flash = time < 0.05
        let blink = time > gone - 0.06
        let sheen = ((((lat * 0.8 - lon * 0.3 - time * 1.6) % 1.0) + 1.0) % 1.0 - 0.5).abs() < 0.05
        let mat = if q > 0.9 { if flash || hit > 0.5 { 5 } else { 0 } } else if line { if flash || blink || hit > 0.5 { 5 } else if hit > 0.2 || sheen { 0 } else if rim > 0.7 { 1 } else if rim > 0.35 { 2 } else { 3 } } else { if flash || hit > 0.35 { 0 } else { 3 } }
        let alpha = if line || q > 0.9 { fade } else { fade * vfx_melee_min(0.85, (if flash { 0.35 } else { 0.1 + 0.25 * rim * rim }) + hit * 0.65) }
        vfx_impact_dot(field, palette, plane, x.to_double(), y.to_double(), mat, 4, alpha, seed + x * 31 + y, if mat == 5 { 45 } else { 0 })
      }
    }
    for x in (0)..=(28) { vfx_impact_dot(field, palette, plane, x.to_double(), 0.0, if time < 0.05 { 5 } else { 0 }, 4, fade * (0.6 + 0.4 * x.to_double() / rx), seed + x, 20) }
  }
  let hx = 3.0 + rx * @math.cos(0.5) * @math.sin(1.18)
  let hy = -ry * @math.sin(0.5)
  if time < 0.03 { vfx_impact_star(field, palette, plane, hx, hy, 8, 0.2, 1.0, 1.0, seed, 6.5, 1.7, 1, 1, 0, 5) }
  else if time < 0.06 { vfx_impact_star(field, palette, plane, hx, hy, 8, 0.2, 1.25, 0.55, seed, 6.5, 1.7, 1, 0, 2, 0) }
  for i in (0)..<(14) {
    let age = time - i.to_double() * 0.003
    if age < 0.0 || age > 0.42 { continue }
    let normal = @math.atan2(-@math.sin(0.5) / ry, @math.cos(0.5) * @math.sin(1.18) / rx)
    let a = normal + vfx_melee_range(seed, i, 342, -1.2, 0.9)
    let v = vfx_melee_range(seed, i, 343, 130.0, 300.0)
    vfx_melee_spark(field, palette, plane, hx + 1.0, hy, @math.cos(a) * v, @math.sin(a) * v - 30.0, age, 0.42, seed + i, 5, 1, 0)
  }
  vfx_impact_glow(field, plane, 3.0 + rx * 0.5, -ry * 0.45, ry * 0.9, 0.2 * (1.0 - vfx_melee_smooth(0.5, 1.05, time)) + 0.35 * @math.exp(-time / 0.08))
}
