///| Pixelfx projectile family: steady emitters, closed-form motion and indexed sprites.
fn vfx_projectile_dot(field : CreatureField, palette : FixedArray[FixedArray[Int32]], plane : VfxMeleePlane, x : Double, y : Double, material : Int32, stop : Int32, alpha : Double, seed : Int32, light : Int32) -> Unit {
  vfx_melee_dot(field, palette, plane, x, y, material, stop, alpha, seed, light)
}

fn vfx_projectile_line(field : CreatureField, palette : FixedArray[FixedArray[Int32]], plane : VfxMeleePlane, x0 : Double, y0 : Double, x1 : Double, y1 : Double, material : Int32, stop : Int32, alpha : Double, seed : Int32, light : Int32) -> Unit {
  vfx_melee_line(field, palette, plane, x0, y0, x1, y1, material, stop, alpha, seed, light)
}

fn vfx_projectile_disc(field : CreatureField, palette : FixedArray[FixedArray[Int32]], plane : VfxMeleePlane, x : Double, y : Double, radius : Double, material : Int32, stop : Int32, alpha : Double, seed : Int32, light : Int32) -> Unit {
  vfx_melee_disc(field, palette, plane, x, y, radius, material, stop, alpha, seed, light)
}

fn vfx_projectile_ring(field : CreatureField, palette : FixedArray[FixedArray[Int32]], plane : VfxMeleePlane, x : Double, y : Double, radius : Double, width : Double, material : Int32, stop : Int32, alpha : Double, seed : Int32, sy : Double) -> Unit {
  vfx_melee_ring(field, palette, plane, x, y, radius, width, material, stop, alpha, seed, sy)
}

fn vfx_projectile_glow(field : CreatureField, plane : VfxMeleePlane, x : Double, y : Double, radius : Double, power : Double) -> Unit {
  vfx_melee_glow(field, plane, x, y, radius, power)
}

fn vfx_projectile_wrap(value : Double, period : Double) -> Double {
  ((value % period) + period) % period
}

fn vfx_projectile_cycle(t : Double, period : Double, count : Int32, seed : Int32, life0 : Double, life1 : Double, emit : (Double, Double, Int32) -> Unit) -> Unit {
  for i in (0)..<(count){
    let life = vfx_melee_range(seed, i, 911, life0, life1)
    let born = vfx_melee_rng(seed, i, 917) * period
    let mut age = vfx_projectile_wrap(t - born + 0.0000001, period)
    while age < life {
      emit(age, life, i)
      age += period
    }
  }
}

fn vfx_projectile_beat(t : Double, period : Double, count : Int32, seed : Int32, life0 : Double, life1 : Double, emit : (Double, Double, Int32) -> Unit) -> Unit {
  for i in (0)..<(count){
    let life = vfx_melee_range(seed, i, 911, life0, life1)
    let mut age = vfx_projectile_wrap(t - i.to_double() * period / count.to_double() + 0.0000001, period)
    while age < life {
      emit(age, life, i)
      age += period
    }
  }
}

fn vfx_projectile_wake(x : Double, y : Double, vx : Double, vy : Double, age : Double, air : Double, drag : Double, gravity : Double) -> (Double, Double, Double, Double) {
  let e = @math.exp(-drag * age)
  let f = (1.0 - e) / drag
  let vt = gravity / drag
  (x + vx * f - air * age, y + vt * age + (vy - vt) * f, vx * e - air, vt + (vy - vt) * e)
}

fn vfx_projectile_spark(field : CreatureField, palette : FixedArray[FixedArray[Int32]], plane : VfxMeleePlane, x : Double, y : Double, vx : Double, vy : Double, k : Double, seed : Int32, hot : Int32, warm : Int32, cool : Int32, tail : Int32) -> Unit {
  if k <= 0.0 { return }
  let speed = (vx * vx + vy * vy).sqrt()
  let ux = if speed < 0.001 { 1.0 } else { vx / speed }
  let uy = if speed < 0.001 { 0.0 } else { vy / speed }
  let len = vfx_melee_min(9.0, 1.0 + speed * 0.022)
  let head = if k > 0.6 { hot } else if k > 0.3 { warm } else { cool }
  vfx_projectile_line(field, palette, plane, x - ux * len, y - uy * len, x - ux * len * 0.4, y - uy * len * 0.4, if k > 0.5 { head } else { tail }, 3, k, seed, 0)
  vfx_projectile_line(field, palette, plane, x - ux * len * 0.45, y - uy * len * 0.45, x, y, head, 4, k, seed + 1, 20)
  vfx_projectile_glow(field, plane, x, y, 3.0, 0.45 * k)
}

fn vfx_projectile_cloud(field : CreatureField, palette : FixedArray[FixedArray[Int32]], plane : VfxMeleePlane, puffs : Array[FixedArray[Double]], seed : Int32, density : Double, maximum : Double) -> Unit {
  if puffs.length() == 0 { return }
  let mut x0 = 100000
  let mut y0 = 100000
  let mut x1 = -100000
  let mut y1 = -100000
  for q in puffs {
    x0 = vfx_melee_imin(x0, (q[0] - q[2]).floor().to_int())
    x1 = vfx_melee_imax(x1, (q[0] + q[2]).ceil().to_int())
    y0 = vfx_melee_imin(y0, (q[1] - q[2]).floor().to_int())
    y1 = vfx_melee_imax(y1, (q[1] + q[2]).ceil().to_int())
  }
  let w = x1 - x0 + 3
  let h = y1 - y0 + 3
  let d = FixedArray::make(w * h, 0.0)
  let l = FixedArray::make(w * h, 0.0)
  x0 -= 1
  y0 -= 1
  for q in puffs {
    let r = q[2]
    let r2 = r * r
    for y in (q[1] - r).floor().to_int()..=(q[1] + r).ceil().to_int() {
      let dy = y.to_double() + 0.5 - q[1]
      for x in (q[0] - r).floor().to_int()..=(q[0] + r).ceil().to_int() {
        let dx = x.to_double() + 0.5 - q[0]
        let d2 = (dx * dx + dy * dy) / r2
        if d2 >= 1.0 { continue }
        let k = (1.0 - d2).sqrt() * q[3]
        let i = (y - y0) * w + x - x0
        d[i] += k
        l[i] += k * q[4]
      }
    }
  }
  let blur = fn(src : FixedArray[Double], step : Int32, radius : Int32) -> FixedArray[Double] {
    let out = FixedArray::make(w * h, 0.0)
    let n = if step == 1 { w } else { h }
    let lines = if step == 1 { h } else { w }
    let k = 1.0 / (2.0 * radius.to_double() + 1.0)
    for line in (0)..<(lines) {
      let base = if step == 1 { line * w } else { line }
      let mut acc = 0.0
      for j in (-radius)..=(radius) { if j >= 0 && j < n { acc += src[base + j * step] } }
      for j in (0)..<(n) {
        out[base + j * step] = acc * k
        let a = j - radius
        let b = j + radius + 1
        if a >= 0 { acc -= src[base + a * step] }
        if b < n { acc += src[base + b * step] }
      }
    }
    out
  }
  let b = blur(blur(d, 1, 2), w, 2)
  for y in (y0 + 1)..=(y1 + 1) {
    for x in (x0 + 1)..=(x1 + 1){
      let cx = x - x0
      let cy = y - y0
      if cx < 1 || cy < 1 || cx >= w - 1 || cy >= h - 1 { continue }
      let i = cy * w + cx
      let dd = d[i]
      if dd < 0.05 { continue }
      let alpha = vfx_melee_min(maximum, ((1.0 - @math.exp(-dd * density)) * 6.0).ceil() / 6.0)
      if alpha < 0.15 { continue }
      let gy = b[i + w] - b[i - w]
      let gx = b[i + 1] - b[i - 1]
      let up = vfx_melee_clamp(0.5 + @math.atan((gy * 0.9 + gx * 0.35) / (b[i] * 0.16 + 0.03)) * 0.42, 0.0, 1.0)
      let level = vfx_melee_clamp((l[i] / dd) * (0.3 + 0.7 * up) * 4.0 + 0.25, 0.0, 4.0).round().to_int()
      vfx_projectile_dot(field, palette, plane, x.to_double(), y.to_double(), 3, level, alpha, seed + x * 31 + y, 0)
    }
  }
}

fn vfx_projectile_smoke(x : Double, y : Double, vx : Double, vy : Double, age : Double, drag : Double, rise : Double, grow : Double, radius0 : Double, radius1 : Double, life : Double, alpha : Double, brightness : Double, warm : Double) -> FixedArray[Double] {
  let e = @math.exp(-drag * age)
  let f = (1.0 - e) / drag
  let px = x + vx * f + @math.sin(age * 1.3 + x * 0.1) * age * 1.2
  let py = y + vy * f - rise * age * age * 0.5
  let r = radius0 + (radius1 - radius0) * (1.0 - @math.exp(-grow * age))
  let a = alpha * vfx_melee_min(1.0, age * 30.0) * @math.pow(vfx_melee_max(0.0, 1.0 - age / life), 1.3)
  FixedArray::from_array([px, py, r, a, brightness * (1.0 - age / life * 0.5), warm * @math.exp(-age * 5.0)])
}

fn vfx_projectile_flash_shape(seed : Int32, frame : Int32, size : Double) -> Array[FixedArray[Double]] {
  let k = if frame == 1 { 1.0 } else { 0.6 }
  let w = if frame == 1 { 1.0 } else { 0.72 }
  let out : Array[FixedArray[Double]] = []
  out.push(FixedArray::from_array([0.5, vfx_melee_range(seed, 0, 351, -0.08, 0.08), vfx_melee_range(seed, 0, 352, 5.5, 8.0) * size * k, vfx_melee_range(seed, 0, 353, 2.1, 2.6) * size * w, 0.5]))
  out.push(FixedArray::from_array([2.0, vfx_melee_range(seed, 1, 351, -0.07, 0.07), vfx_melee_range(seed, 1, 352, 15.0, 22.0) * size * k, vfx_melee_range(seed, 1, 353, 1.0, 1.3) * size * w, 0.35]))
  for side in [-1.0, 1.0] {
    if vfx_melee_rng(seed, 2, 354) < 0.85 { out.push(FixedArray::from_array([vfx_melee_range(seed, 2, 355, 0.5, 2.0), side * vfx_melee_range(seed, 2, 356, 0.3, 0.8), vfx_melee_range(seed, 2, 357, 7.0, 12.0) * size * k, vfx_melee_range(seed, 2, 358, 1.1, 1.5) * size * w, 0.25])) }
    if vfx_melee_rng(seed, 3, 354) < 0.6 { out.push(FixedArray::from_array([vfx_melee_range(seed, 3, 355, 0.5, 2.0), side * vfx_melee_range(seed, 3, 356, 1.15, 1.7), vfx_melee_range(seed, 3, 357, 4.5, 8.0) * size * k, vfx_melee_range(seed, 3, 358, 1.0, 1.3) * size * w, 0.25])) }
    if frame == 1 && vfx_melee_rng(seed, 4, 354) < 0.7 { out.push(FixedArray::from_array([vfx_melee_range(seed, 4, 355, 0.5, 2.0), side * vfx_melee_range(seed, 4, 356, 2.0, 2.7), vfx_melee_range(seed, 4, 357, 3.0, 5.5) * size * k, size * w, 0.25])) }
  }
  out
}

fn vfx_projectile_flash(field : CreatureField, palette : FixedArray[FixedArray[Int32]], plane : VfxMeleePlane, x : Double, y : Double, angle : Double, lobes : Array[FixedArray[Double]], core : Int32, inner : Int32, body : Int32, rim : Int32, seed : Int32) -> Unit {
  let c = @math.cos(angle)
  let s = @math.sin(angle)
  let mut ext = 2.0
  for lobe in lobes { ext = vfx_melee_max(ext, lobe[0] + lobe[2] + 2.0) }
  for py in (y - ext).floor().to_int()..=(y + ext).ceil().to_int() {
    for px in (x - ext).floor().to_int()..=(x + ext).ceil().to_int() {
      let dx = px.to_double() + 0.5 - x
      let dy = py.to_double() + 0.5 - y
      let along = dx * c + dy * s
      let across = -dx * s + dy * c
      let mut m = -9.0
      let mut hot = false
      let mut warm = false
      for lobe in lobes {
        let ca = @math.cos(lobe[1])
        let sa = @math.sin(lobe[1])
        let lu = (along - lobe[0]) * ca + across * sa
        let lv = -(along - lobe[0]) * sa + across * ca
        if lu < -1.5 || lu > lobe[2] + 1.0 { continue }
        let k = lu / lobe[2]
        let r = lobe[3] * @math.pow(vfx_melee_max(0.0, 1.0 - k), 0.8) * vfx_melee_min(1.0, 0.45 + k * 3.0)
        let mm = r - lv.abs()
        if mm > m { m = mm }
        if lu < lobe[2] * lobe[4] && lv.abs() <= r * 0.5 { hot = true }
        if mm > r * 0.4 { warm = true }
      }
      let dm = 1.6 - ((along - 0.5) * (along - 0.5) + across * across).sqrt()
      if dm > m { m = dm }
      if dm > 0.6 { hot = true }
      m += (vfx_melee_rng(seed, px * 73 + py * 151, 359) - 0.5) * 0.5 * vfx_melee_min(1.0, ext / 14.0)
      if m < -0.85 { continue }
      let mat = if m < 0 { rim } else if hot { core } else if warm { inner } else { body }
      vfx_projectile_dot(field, palette, plane, px.to_double(), py.to_double(), mat, 4, 1.0, seed + px * 31 + py, if mat == core { 55 } else { 0 })
    }
  }
}

fn vfx_projectile_casing(x : Double, y : Double, vx : Double, vy : Double, va : Double, age : Double, gravity : Double, floor : Double, bounce : Double, a0 : Double) -> FixedArray[Double] {
  let mut px = x
  let mut py = y
  let mut vvx = vx
  let mut vvy = vy
  let mut spin = va
  let mut angle = a0
  let mut t0 = 0.0
  let mut hit = -1.0
  for _ in (0)..<(6) {
    let d = floor - py
    let tt = (-vvy + (vfx_melee_max(0.0, vvy * vvy + 2.0 * gravity * d)).sqrt()) / gravity
    if age - t0 < tt {
      let u = age - t0
      return FixedArray::from_array([px + vvx * u, py + vvy * u + 0.5 * gravity * u * u, angle + spin * u, 0.0, hit])
    }
    px += vvx * tt
    angle += spin * tt
    t0 += tt
    hit = age - t0
    let vin = vvy + gravity * tt
    py = floor
    if vin * bounce < 45.0 {
      let u = age - t0
      let k = 7.0
      let s = (1.0 - @math.exp(-k * u)) / k
      return FixedArray::from_array([px + vvx * 0.6 * s, floor, (angle / vfx_melee_pi).round() * vfx_melee_pi, 1.0, hit])
    }
    vvy = -vin * bounce
    vvx *= 0.55
    spin *= 0.6
  }
  FixedArray::from_array([px, floor, (angle / vfx_melee_pi).round() * vfx_melee_pi, 1.0, hit])
}

fn vfx_projectile_sprite(field : CreatureField, palette : FixedArray[FixedArray[Int32]], plane : VfxMeleePlane, rows : Array[String], codes : FixedArray[Int32], x : Double, y : Double, angle : Double, pivot_x : Double, pivot_y : Double, alpha : Double, seed : Int32) -> Unit {
  if rows.length() == 0 { return }
  let h = rows.length()
  let w = rows[0].to_array().length()
  let c = @math.cos(angle)
  let s = @math.sin(angle)
  let radius = ((vfx_melee_max(pivot_x * pivot_x, (w.to_double() - pivot_x) * (w.to_double() - pivot_x)) + vfx_melee_max(pivot_y * pivot_y, (h.to_double() - pivot_y) * (h.to_double() - pivot_y))).sqrt() + 1.0).ceil().to_int()
  for py in (y - radius.to_double()).floor().to_int()..=(y + radius.to_double()).ceil().to_int() {
    for px in (x - radius.to_double()).floor().to_int()..=(x + radius.to_double()).ceil().to_int() {
      let dx = px.to_double() + 0.5 - x
      let dy = py.to_double() + 0.5 - y
      let i = (dx * c + dy * s + pivot_x).floor().to_int()
      let j = (-dx * s + dy * c + pivot_y).floor().to_int()
      if i < 0 || j < 0 || i >= w || j >= h { continue }
      let code = codes[rows[j].to_array()[i].to_int()]
      if code < 0 { continue }
      vfx_projectile_dot(field, palette, plane, px.to_double(), py.to_double(), code / 5, code % 5, alpha, seed + px * 31 + py, if code % 5 == 4 { 25 } else { 0 })
    }
  }
}

///| One entry point for all thirteen registered projectile variants.
#warnings("-unused_value")
fn vfx_fx_projectiles(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, phase : Double, seed : Int32, variant : Int32) -> Unit {
  let v = if variant < 0 { 0 } else { variant % 13 }
  if v == 0 { vfx_projectile_arrow(field, palette, time, phase, seed) }
  else if v == 1 { vfx_projectile_tracer(field, palette, time, phase, seed) }
  else if v == 2 { vfx_projectile_cannon(field, palette, time, phase, seed) }
  else if v == 3 { vfx_projectile_energy_disc(field, palette, time, phase, seed) }
  else if v == 4 { vfx_projectile_flare(field, palette, time, phase, seed) }
  else if v == 5 { vfx_projectile_missile(field, palette, time, phase, seed) }
  else if v == 6 { vfx_projectile_laser(field, palette, time, phase, seed) }
  else if v == 7 { vfx_projectile_magic(field, palette, time, phase, seed) }
  else if v == 8 { vfx_projectile_pistol(field, palette, time, phase, seed) }
  else if v == 9 { vfx_projectile_shotgun(field, palette, time, phase, seed) }
  else if v == 10 { vfx_projectile_smg(field, palette, time, phase, seed) }
  else if v == 11 { vfx_projectile_plasma(field, palette, time, phase, seed) }
  else { vfx_projectile_rocket(field, palette, time, phase, seed) }
}
///| Projectile variants 9..10: shotgun blast and SMG burst.
fn vfx_projectile_shotgun(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let plane = vfx_melee_plane(160, 88, 44, true)
  let height = 26.0
  let puffs : Array[FixedArray[Double]] = []
  for i in (0)..<(26) {
    let age = time - vfx_melee_range(seed, i, 491, 0.0, 0.04)
    if age < 0.0 { continue }
    let a = vfx_melee_range(seed, i, 492, -0.45, 0.35)
    let sp = vfx_melee_range(seed, i, 493, 60.0, 230.0) * (if i < 8 { 1.15 } else { 0.8 })
    puffs.push(vfx_projectile_smoke(4.0 + vfx_melee_range(seed, i, 494, 0.0, 4.0), -height + vfx_melee_range(seed, i, 495, -1.5, 1.5), @math.cos(a) * sp, @math.sin(a) * sp, age, vfx_melee_range(seed, i, 496, 2.6, 3.6), vfx_melee_range(seed, i, 497, 9.0, 15.0), vfx_melee_range(seed, i, 498, 1.8, 2.8), vfx_melee_range(seed, i, 499, 2.5, 3.5), vfx_melee_range(seed, i, 500, 7.0, 12.5), 2.9, vfx_melee_range(seed, i, 501, 0.55, 0.72), vfx_melee_range(seed, i, 502, 0.9, 1.0), 1.0))
  }
  for i in (0)..<(6) {
    let age = time - 0.08 - i.to_double() * 0.05
    if age < 0.0 { continue }
    puffs.push(vfx_projectile_smoke(2.0, -height, vfx_melee_range(seed, i, 503, 15.0, 50.0), -vfx_melee_range(seed, i, 504, 10.0, 25.0), age, 2.0, 10.0, 2.0, 1.5, 5.0, 2.4, 0.5, 1.0, 0.6))
  }
  vfx_projectile_cloud(field, palette, plane, puffs, seed, 1.4, 0.86)
  if time > 0.42 && time < 3.15 {
    let shell = vfx_projectile_casing(-9.0, -height, -vfx_melee_range(seed, 0, 505, 30.0, 55.0), -vfx_melee_range(seed, 0, 506, 110.0, 150.0), (if vfx_melee_rng(seed, 0, 507) < 0.5 { -1.0 } else { 1.0 }) * vfx_melee_range(seed, 0, 508, 16.0, 24.0), time - 0.42, 850.0, -1.0, 0.35, vfx_melee_range(seed, 0, 509, 0.0, 6.283185307179586))
    let fade = vfx_melee_clamp((3.15 - time) / 0.3, 0.0, 1.0)
    let ca = @math.cos(shell[2])
    let sa = @math.sin(shell[2])
    let mut d = -1.5
    while d <= 1.5 {
      let mat = if d > 0.8 { if d > 1.2 { 2 } else { 1 } } else if d > -0.6 { 0 } else { 1 }
      vfx_projectile_dot(field, palette, plane, shell[0] + ca * d, shell[1] + sa * d - 0.5, mat, 4, fade, seed + d.to_int(), 0)
      d += 0.5
    }
    d = -1.0
    while d <= 1.0 {
      vfx_projectile_dot(field, palette, plane, shell[0] + ca * d - sa, shell[1] + sa * d + ca - 0.5, if d > 0.6 { 1 } else { 4 }, if d > 0.6 { 4 } else { 0 }, fade, seed + d.to_int() + 3, 0)
      d += 0.5
    }
  }
  if time < 0.1 {
    let f = if time < 1.0 / 30.0 { 1 } else if time < 2.0 / 30.0 { 2 } else { 3 }
    let k = if f == 1 { 1.0 } else if f == 2 { 0.82 } else { 0.55 }
    let w = if f == 1 { 1.0 } else { 1.25 }
    let lobes : Array[FixedArray[Double]] = []
    lobes.push(FixedArray::from_array([0.5, 0.0, 11.0 * k, 3.6 * w, 0.5]))
    for i in (0)..<(9) {
      let u = i.to_double() / 8.0 - 0.5
      let a = u * 1.15 + vfx_melee_rng(seed, i * 3, 510) * 0.12
      let len = (17.0 + 11.0 * (1.0 - u.abs() * 1.4) + vfx_melee_rng(seed, i * 3 + 1, 511) * 7.0) * k
      lobes.push(FixedArray::from_array([2.0, a, len, (1.7 + vfx_melee_rng(seed, i * 3 + 2, 512)) * w, if f == 1 { 0.32 } else { 0.0 }]))
    }
    if f == 1 {
      for side in [-1.0, 1.0] { lobes.push(FixedArray::from_array([1.0, side * (1.6 + vfx_melee_rng(seed, if side > 0.0 { 28 } else { 27 }, 513) * 0.4), 5.0 + vfx_melee_rng(seed, 29, 514) * 3.0, 1.2, 0.0])) }
    }
    vfx_projectile_flash(field, palette, plane, 0.0, -height, 0.0, lobes, if f == 1 { 5 } else { 0 }, if f == 1 { 0 } else if f == 2 { 0 } else { 1 }, if f == 1 { 0 } else if f == 2 { 2 } else { 2 }, if f == 1 { 3 } else if f == 2 { 1 } else { 0 }, seed + f + 9)
  }
  if time < 0.2 {
    for i in (0)..<(10) {
      let a = vfx_melee_range(seed, i, 515, -0.13, 0.13)
      let v = vfx_melee_range(seed, i, 516, 900.0, 1150.0)
      let d0 = vfx_melee_range(seed, i, 517, 0.0, 4.0)
      let head = 6.0 + d0 + v * time
      let tail = vfx_melee_max(4.0, head - 26.0)
      let ca = @math.cos(a)
      let sa = @math.sin(a)
      let mut d = tail
      while d <= head {
        let x = ca * d
        if x > 114.0 { break }
        let u = (d - tail) / vfx_melee_max(1.0, head - tail)
        let mat = if u > 0.85 { 5 } else if u > 0.5 { 0 } else { 2 }
        vfx_projectile_dot(field, palette, plane, x, -height + sa * d, mat, 4, if u > 0.3 { 1.0 } else { u / 0.3 }, seed + i, if mat == 5 { 45 } else { 0 })
        d += 0.5
      }
      if ca * head < 114.0 { vfx_projectile_glow(field, plane, ca * head, -height + sa * head, 4.0, 0.5) }
    }
  }
  for i in (0)..<(23) {
    let age = time - i.to_double() * 0.0015
    if age < 0.0 || age > 0.9 { continue }
    let a = vfx_melee_range(seed, i, 518, -0.55, 0.55)
    let sp = vfx_melee_range(seed, i, 519, 70.0, 460.0)
    vfx_projectile_spark(field, palette, plane, 4.0, -height, @math.cos(a) * sp, @math.sin(a) * sp - 20.0, 1.0 - age / 0.9, seed + i, 5, 0, 2, 3)
  }
  let pop = @math.exp(-(time + 0.008) / 0.05)
  vfx_projectile_glow(field, plane, 8.0, -height, 46.0, 0.95 * pop)
  vfx_projectile_glow(field, plane, 4.0, -height, 12.0, 0.6 * pop)
  vfx_projectile_glow(field, plane, 10.0, 0.0, 30.0, 0.28 * pop)
}

fn vfx_projectile_smg(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let plane = vfx_melee_plane(112, 72, 56, true)
  let duration = 1.0
  let shots = 12
  let height = 26.0
  let puffs : Array[FixedArray[Double]] = []
  let mut pop = 0.0
  for s in (0)..<(shots) {
    let mut age = vfx_projectile_wrap(time - s.to_double() * duration / shots.to_double() + 0.0000001, duration)
    while age < 0.2 { pop = vfx_melee_max(pop, @math.exp(-(age + 0.008) / 0.035)); age += duration }
  }
  for s in (0)..<(shots) {
    let mut age = vfx_projectile_wrap(time - s.to_double() * duration / shots.to_double() + 0.0000001, duration)
    while age < 2.2 {
      for j in (0)..<(3) {
        let delay = j.to_double() * 0.03
        let life = vfx_melee_range(seed, s * 3 + j, 521, 1.5, 2.2)
        let a = age - delay
        if a < 0.0 || a >= life { continue }
        let k = a / life
        let port = j == 2
        let vx = if port { vfx_melee_range(seed, s * 3 + j, 522, -12.0, 6.0) } else { vfx_melee_range(seed, s * 3 + j, 522, 45.0, 100.0) * (1.0 - j.to_double() * 0.4) }
        let vy = if port { -vfx_melee_range(seed, s * 3 + j, 523, 14.0, 26.0) } else { -vfx_melee_range(seed, s * 3 + j, 523, 4.0, 16.0) }
        let x = (if port { -7.0 } else { 3.0 }) + vx * (1.0 - @math.exp(-3.2 * a)) / 3.2 - vfx_melee_range(seed, s * 3 + j, 524, 3.0, 7.0) * a * a + @math.sin(a * 2.1 + vfx_melee_range(seed, s * 3 + j, 525, 0.0, 6.283185307179586)) * a * 2.5
        let y = (if port { -height - 2.0 } else { -height }) + vy * (1.0 - @math.exp(-2.4 * a)) / 2.4 - 0.5 * vfx_melee_range(seed, s * 3 + j, 526, 9.0, 16.0) * a * a
        let rad = (if port { 1.0 } else { 1.2 }) + vfx_melee_range(seed, s * 3 + j, 527, 2.0, 4.5) * (1.0 - @math.exp(-1.4 * a))
        let alpha = vfx_melee_min(1.0, a * 10.0) * @math.pow(1.0 - k, 1.6) * (if port { 0.24 } else { 0.34 })
        puffs.push(FixedArray::from_array([x, y, rad, alpha, vfx_melee_clamp(0.92 - k * 0.6, 0.0, 1.0), pop * @math.exp(-(x * x + (y + height) * (y + height)).sqrt() / 9.0)]))
      }
      age += duration
    }
  }
  vfx_projectile_cloud(field, palette, plane, puffs, seed, 1.4, 0.7)
  for s in (0)..<(shots) {
    let age = vfx_projectile_wrap(time - s.to_double() * duration / shots.to_double() + 0.0000001, duration)
    let shell = vfx_projectile_casing(-7.0, -height - 1.0, -vfx_melee_range(seed, s * 7, 528, 18.0, 48.0), -vfx_melee_range(seed, s * 7, 529, 85.0, 135.0), (if vfx_melee_rng(seed, s * 7, 530) < 0.5 { -1.0 } else { 1.0 }) * vfx_melee_range(seed, s * 7, 531, 20.0, 32.0), age, 850.0, -0.5, 0.42, vfx_melee_range(seed, s * 7, 532, 0.0, 6.283185307179586))
    let fade = vfx_melee_clamp((duration - age) / 0.25, 0.0, 1.0)
    let ca = @math.cos(shell[2])
    let sa = @math.sin(shell[2])
    vfx_projectile_dot(field, palette, plane, shell[0] - ca, shell[1] - 0.5 - sa, 2, 2, fade, seed + s, 0)
    vfx_projectile_dot(field, palette, plane, shell[0], shell[1] - 0.5, 2, 3, fade, seed + s + 1, 15)
    vfx_projectile_dot(field, palette, plane, shell[0] + ca, shell[1] - 0.5 + sa, 2, 4, fade, seed + s + 2, 25)
  }
  for s in (0)..<(shots) {
    let age = vfx_projectile_wrap(time - s.to_double() * duration / shots.to_double() + 0.0000001, duration)
    if age >= 2.0 / 30.0 { continue }
    let f = if age < 1.0 / 30.0 { 1 } else { 2 }
    let tilt = vfx_melee_range(seed, s, 533, -0.06, 0.06)
    let lobes = vfx_projectile_flash_shape(seed + s * 13, f, vfx_melee_range(seed, s, 534, 0.95, 1.2))
    vfx_projectile_flash(field, palette, plane, 0.0, -height, tilt, lobes, if f == 1 { 5 } else { 0 }, if f == 1 { 0 } else { 0 }, if f == 1 { 0 } else { 2 }, if f == 1 { 3 } else { 1 }, seed + s * 7 + f)
  }
  for s in (0)..<(shots) {
    let mut age = vfx_projectile_wrap(time - s.to_double() * duration / shots.to_double() + 0.0000001, duration)
    while age < 0.3 {
      for j in (0)..<(5) {
        let life = vfx_melee_range(seed, s * 5 + j, 535, 0.05, 0.16) * (if j > 2 { 1.8 } else { 1.0 })
        if age >= life { continue }
        let a = vfx_melee_range(seed, s * 5 + j, 536, -0.3, 0.3)
        let sp = vfx_melee_range(seed, s * 5 + j, 537, 170.0, 380.0) * (if j > 2 { 0.5 } else { 1.0 })
        let (x, y, vx, vy) = vfx_projectile_wake(2.0, -height, @math.cos(a) * sp, @math.sin(a) * sp, age, 420.0, 2.2, 0.0)
        if j > 2 { vfx_projectile_dot(field, palette, plane, x, y, if age / life < 0.5 { 0 } else { 2 }, 4, 1.0, seed + s * 5 + j, 0) }
        else { vfx_projectile_spark(field, palette, plane, x, y, vx, vy, 1.0 - age / life, seed + s * 5 + j, 5, 0, 2, 3) }
      }
      age += duration
    }
  }
  for s in (0)..<(shots) {
    let mut age = vfx_projectile_wrap(time - s.to_double() * duration / shots.to_double() + 0.0000001, duration)
    while age < 0.15 {
      let k = @math.exp(-(age + 0.008) / 0.03)
      vfx_projectile_glow(field, plane, 4.0, -height, 26.0, 0.8 * k)
      vfx_projectile_glow(field, plane, 2.0, -height, 7.0, 0.45 * k)
      vfx_projectile_glow(field, plane, 2.0, 0.0, 12.0, 0.16 * k)
      age += duration
    }
  }
}
