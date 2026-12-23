///| Projectile variants 6..8: laser bolt, magic missile and pistol shot.
fn vfx_projectile_laser(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, phase : Double, seed : Int32) -> Unit {
  let plane = vfx_melee_plane(128, 32, 108, false)
  let duration = 0.5
  let length = 40.0
  let ph = phase
  let frame = (time * 30.0).floor().to_int()
  let left = -106.0
  vfx_projectile_beat(time, duration, 14, seed, 0.18, 0.3, fn(age, life, i) -> Unit {
    let k = age / life
    let x0 = -length * 0.8 - age * vfx_melee_range(seed, i, 451, 150.0, 230.0)
    let len = vfx_melee_range(seed, i, 452, 3.0, 7.0) * (1.0 - k * 0.5)
    let y = 0.5 + @math.sin(x0 * 0.25 + ph * 6.283185307179586 * 2.0) * (0.5 + k * 1.5) + vfx_melee_range(seed, i, 453, -0.6, 0.6) * k
    if x0 - len < left || vfx_melee_rng(seed, frame * 1000 + i, 454) < k * 0.5 { return }
    let mat = if k < 0.3 { 5 } else if k < 0.6 { 1 } else { 2 }
    vfx_projectile_line(field, palette, plane, x0, y, x0 - len, y, mat, 4, 1.0, seed + i, 0)
    if k < 0.4 { vfx_projectile_glow(field, plane, x0 - len / 2.0, y, 4.0, 0.3 * (1.0 - k)) }
  })
  for y in (-5)..=(6){
    for x in (-length - 1.0).floor().to_int()..=(4){
      let d = -x.to_double() + 3.0
      let u = d / (length + 3.0)
      if u < 0.0 || u > 1.0 { continue }
      let head = if d < 3.0 { (1.0 - ((3.0 - d) / 3.0) * ((3.0 - d) / 3.0)).sqrt() } else { 1.0 }
      let w = (3.4 * @math.pow(1.0 - u, 0.9) + 0.5) * head * (1.0 + 0.08 * @math.sin(d * 0.9 - ph * 6.283185307179586 * 4.0))
      let v = (y.to_double() + 0.5 - 0.5).abs() / w
      if v > 1.2 { continue }
      if v > 1.0 && (u > 0.5 || vfx_melee_rng(seed, x + frame * 131, 455) > 0.6) { continue }
      let pulse = if ((d * 0.05 - ph * 3.0) % 1.0 + 1.0) % 1.0 < 0.12 { 1 } else { 0 }
      let level = if v < 0.22 { if u < 0.6 { 7 } else { 6 } } else if v < 0.45 { 6 - (if u > 0.5 { 1 } else { 0 }) } else if v < 0.72 { 4 } else if v <= 1.0 { 3 } else { 2 }
      let ci = vfx_melee_imin(7, level + (if v < 0.72 { pulse } else { 0 }))
      vfx_projectile_dot(field, palette, plane, x.to_double(), y.to_double(), 0, vfx_melee_stop(ci, 8), 1.0, seed + x * 31 + y, if ci >= 6 { 40 } else { 0 })
    }
  }
  for side in [0.0, vfx_melee_pi] {
    let mut d = 2.0
    while d < length * 0.7 {
      let a = d * 0.45 - ph * 6.283185307179586 * 3.0 + side
      let y = 0.5 + @math.sin(a) * (2.2 * (1.0 - d / length) + 0.6)
      if @math.cos(a) > 0.3 { vfx_projectile_dot(field, palette, plane, -d, y, if @math.cos(a) > 0.8 { 5 } else { 0 }, 4, 1.0, seed + d.to_int(), 35) }
      d += 1.0
    }
  }
  let g = 0.75 + 0.25 * @math.sin(ph * 6.283185307179586 * 2.0)
  let r = 3.0 + (g * 2.0).round().to_int().to_double()
  vfx_projectile_line(field, palette, plane, 1.0 - r, 0.5, 1.0 + r, 0.5, 0, 4, 1.0, seed, 65)
  vfx_projectile_line(field, palette, plane, 1.0, 0.5 - r, 1.0, 0.5 + r, 0, 4, 1.0, seed + 1, 65)
  vfx_projectile_line(field, palette, plane, 1.0, 0.5, -length, 0.5, 2, 3, 0.4, seed + 2, 30)
  vfx_projectile_glow(field, plane, -2.0, 0.5, 20.0, 0.5 * g)
  vfx_projectile_glow(field, plane, 1.0, 0.5, 6.0, 0.25)
}

fn vfx_projectile_magic(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let plane = vfx_melee_plane(208, 112, 24, true)
  let charge = 0.2
  let fly = 0.62
  let height = 26.0
  let reach = 112.0
  let pos = fn(u : Double) -> (Double, Double) {
    let e = vfx_melee_in_out_sine(u)
    (reach * e + @math.sin(u * vfx_melee_pi) * 6.0, -height + @math.sin(u * 6.283185307179586 * 1.5) * 9.0 * @math.sin(u * vfx_melee_pi))
  }
  if time < charge {
    let count = (time * 80.0).floor().to_int()
    for i in (0)..<(count) {
      let born = i.to_double() / 80.0
      let age = time - born
      if age < 0.0 || age > 0.14 { continue }
      let a = vfx_melee_range(seed, i, 461, 0.0, 6.283185307179586)
      let d = vfx_melee_range(seed, i, 462, 12.0, 26.0)
      let sp = d / 0.14
      let (px, py) = vfx_melee_particle(@math.cos(a) * d, -height + @math.sin(a) * d, -@math.cos(a) * sp - @math.sin(a) * sp * 0.5, -@math.sin(a) * sp + @math.cos(a) * sp * 0.5, age, 0.0, 0.0)
      vfx_projectile_dot(field, palette, plane, px, py, if i % 3 == 0 { 5 } else { 0 }, 4, 1.0 - age / 0.14, seed + i, 30)
    }
  } else if time < charge + fly {
    let u = (time - charge) / fly
    let (x, y) = pos(u)
    let start = vfx_melee_max(charge, time - 0.32)
    let mut tt = start
    let mut previous = pos((start - charge) / fly)
    while tt <= time {
      let current = pos((tt - charge) / fly)
      let dx = current.0 - previous.0
      let dy = current.1 - previous.1
      let len = (dx * dx + dy * dy).sqrt()
      let nx = if len < 0.001 { 0.0 } else { -dy / len }
      let ny = if len < 0.001 { 0.0 } else { dx / len }
      let k = 1.0 - (time - tt) / 0.32
      let tw = @math.sin(tt * 26.0)
      let w = 3.2 * k * tw.abs() + 0.4
      let mut s = -w
      while s <= w {
        let edge = s.abs() > w - 0.8
        let mat = if tw > 0.0 { if edge { 0 } else if k > 0.6 { 1 } else { 2 } } else { if edge { 2 } else { 4 } }
        vfx_projectile_dot(field, palette, plane, current.0 + nx * s, current.1 + ny * s, mat, 4, if k > 0.35 { 1.0 } else { k / 0.35 }, seed + tt.to_int() * 31 + s.to_int(), 0)
        s += 0.5
      }
      previous = current
      tt += 0.02
    }
    for i in (0)..<(10) {
      let age = time - charge - i.to_double() * 0.02
      if age < 0.0 || age > 0.4 { continue }
      let a = vfx_melee_range(seed, i, 463, 0.0, 6.283185307179586)
      let v = vfx_melee_range(seed, i, 464, 40.0, 110.0)
      let (px, py) = vfx_melee_particle(x, y, @math.cos(a) * v, @math.sin(a) * v, age, 0.0, 2.0)
      vfx_projectile_dot(field, palette, plane, px, py, 1, 4, 1.0 - age / 0.4, seed + i, 25)
    }
  }
  if time < charge + fly {
    let k = if time < charge { time / charge } else { 1.0 }
    let (x, y) = if time < charge { (0.0, -height) } else { pos((time - charge) / fly) }
    let r = 1.0 + 3.0 * vfx_melee_out_back(k, 1.70158)
    vfx_projectile_disc(field, palette, plane, x, y, r + 1.4, 2, 3, 1.0, seed, 0)
    vfx_projectile_disc(field, palette, plane, x, y, r + 0.4, 1, 4, 1.0, seed + 1, 30)
    vfx_projectile_disc(field, palette, plane, x - 0.4, y - 0.4, r * 0.55, 5, 4, 1.0, seed + 2, 55)
    for i in (0)..<(3) {
      let a = time * 14.0 + i.to_double() * 6.283185307179586 / 3.0
      vfx_projectile_dot(field, palette, plane, x + @math.cos(a) * (r + 3.0), y + @math.sin(a) * (r + 3.0) * 0.6, if i == 0 { 5 } else { 0 }, 4, 1.0, seed + i, 40)
    }
    vfx_projectile_glow(field, plane, x, y, 20.0, 0.65 * k)
    vfx_projectile_glow(field, plane, x, y, 7.0, 0.5 * k)
  }
  let q = time - charge - fly
  if q >= 0.0 && q < 0.5 {
    let e = q / 0.5
    if e < 0.5 {
      let l = 26.0 * @math.pow(1.0 - e * 2.0, 1.2) + 2.0
      for dir in [-1.0, 1.0] {
        vfx_projectile_line(field, palette, plane, reach, -height, reach + l * dir, -height, 5, 4, 1.0 - e * 2.0, seed, 65)
        vfx_projectile_line(field, palette, plane, reach, -height, reach, -height + l * 0.45 * dir, 0, 4, 1.0 - e * 2.0, seed + 1, 45)
      }
    }
    if e < 0.12 { vfx_projectile_disc(field, palette, plane, reach, -height, 6.0 * (1.0 - e / 0.12) + 1.0, 5, 4, 1.0, seed + 2, 70) }
    vfx_projectile_ring(field, palette, plane, reach, -height, 4.0 + 20.0 * vfx_melee_out_cubic(e), vfx_melee_max(1.0, 2.5 * (1.0 - e)), if e < 0.3 { 0 } else { 1 }, 4, vfx_melee_min(1.0, (1.0 - e) * 1.5), seed + 3, 1.0)
  }
  for i in (0)..<(58) {
    let born = charge + fly
    let age = time - born - i.to_double() * 0.001
    if age < 0.0 || age > 0.45 { continue }
    let a = vfx_melee_range(seed, i, 465, 0.0, 6.283185307179586)
    let sp = vfx_melee_range(seed, i, 466, 60.0, 240.0) * (1.0 - 0.5 * vfx_melee_max(0.0, @math.sin(a)))
    if i < 26 { vfx_projectile_dot(field, palette, plane, reach + @math.cos(a) * sp * age, -height + @math.sin(a) * sp * age, if i % 3 == 0 { 5 } else { 1 }, 4, 1.0 - age / 0.45, seed + i, 35) }
    else { vfx_projectile_spark(field, palette, plane, reach, -height, @math.cos(a) * sp, @math.sin(a) * sp - 30.0, 1.0 - age / 0.3, seed + i, 5, 0, 2, 3) }
  }
  vfx_projectile_glow(field, plane, reach, -height, 52.0, 0.95 * @math.exp(-q / 0.12))
}

fn vfx_projectile_pistol(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let plane = vfx_melee_plane(96, 72, 44, true)
  let height = 26.0
  let puffs : Array[FixedArray[Double]] = []
  for i in (0)..<(3) {
    let age = time - i.to_double() * 0.012
    if age < 0.0 { continue }
    puffs.push(vfx_projectile_smoke(3.0, -height, vfx_melee_range(seed, i, 471, 70.0, 120.0), vfx_melee_range(seed, i, 472, -12.0, 6.0), age, 3.5, 10.0, 2.0, 1.6, 5.5, 1.05, 0.55, 0.9, 0.9))
  }
  for i in (0)..<(14) {
    let k = i.to_double() / 13.0
    let age = time - 0.02 - i.to_double() * 0.022
    if age < 0.0 { continue }
    puffs.push(vfx_projectile_smoke(2.0, -height, 115.0 - 75.0 * k, -6.0 - 10.0 * k, age, 2.2, 6.0, 1.6, 1.4, (3.6 + k * 2.6) * vfx_melee_range(seed, i, 473, 0.75, 1.25), 1.15 + k * 0.3, 0.62, vfx_melee_range(seed, i, 474, 0.85, 1.0), 0.7))
  }
  puffs.push(vfx_projectile_smoke(-7.0, -height - 2.0, -6.0, -18.0, time - 0.03, 2.5, 8.0, 2.0, 1.2, 4.0, 1.05, 0.4, 0.85, 0.0))
  vfx_projectile_cloud(field, palette, plane, puffs, seed, 1.5, 0.8)
  let shell = vfx_projectile_casing(-7.0, -height - 1.0, -vfx_melee_range(seed, 0, 475, 25.0, 45.0), -vfx_melee_range(seed, 0, 476, 95.0, 130.0), (if vfx_melee_rng(seed, 0, 477) < 0.5 { -1.0 } else { 1.0 }) * vfx_melee_range(seed, 0, 478, 22.0, 32.0), time, 850.0, -0.5, 0.42, vfx_melee_range(seed, 0, 479, 0.0, 6.283185307179586))
  let fade = vfx_melee_clamp((1.75 - time) / 0.3, 0.0, 1.0)
  let ca = @math.cos(shell[2])
  let sa = @math.sin(shell[2])
  vfx_projectile_dot(field, palette, plane, shell[0] - ca, shell[1] - 0.5 - sa, 2, 2, fade, seed, 0)
  vfx_projectile_dot(field, palette, plane, shell[0], shell[1] - 0.5, 2, 3, fade, seed + 1, 15)
  vfx_projectile_dot(field, palette, plane, shell[0] + ca, shell[1] - 0.5 + sa, 2, 4, fade, seed + 2, 25)
  if shell[4] >= 0.0 && shell[4] < 0.07 { vfx_projectile_glow(field, plane, shell[0], shell[1], 5.0, 0.55 * (1.0 - shell[4] / 0.07)) }
  if time < 2.0 / 30.0 {
    let f = if time < 1.0 / 30.0 { 1 } else { 2 }
    let shape_seed = seed * 1009 + 17
    let lobes = vfx_projectile_flash_shape(shape_seed, f, 1.15)
    vfx_projectile_flash(field, palette, plane, 0.0, -height, vfx_melee_range(seed, 0, 480, -0.05, 0.05), lobes, if f == 1 { 5 } else { 0 }, if f == 1 { 0 } else { 0 }, if f == 1 { 0 } else { 2 }, if f == 1 { 3 } else { 1 }, seed + f)
  }
  for i in (0)..<(11) {
    let age = time - i.to_double() * 0.002
    if age < 0.0 || age > 0.5 { continue }
    let a = vfx_melee_range(seed, i, 481, -0.35, 0.3)
    let sp = vfx_melee_range(seed, i, 482, 60.0, 400.0)
    vfx_projectile_spark(field, palette, plane, 3.0, -height, @math.cos(a) * sp, @math.sin(a) * sp, 1.0 - age / 0.5, seed + i, 5, 0, 2, 3)
  }
  let pop = @math.exp(-(time + 0.008) / 0.035)
  vfx_projectile_glow(field, plane, 4.0, -height, 30.0, 0.85 * pop)
  vfx_projectile_glow(field, plane, 2.0, -height, 8.0, 0.5 * pop)
  vfx_projectile_glow(field, plane, 4.0, 0.0, 16.0, 0.2 * pop)
}
///| Projectile variants 11..12: plasma shot and rocket.
fn vfx_projectile_plasma(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let plane = vfx_melee_plane(144, 60, 108, false)
  let duration = 0.8
  let radius = 6.0
  let speed = 200.0
  let w = time / duration * 6.283185307179586
  let t0 = -radius * 3.2
  let tail = fn(x : Double) -> Double { @math.sin(x * 0.2 + w * 2.0) * (0.3 + (t0 - x) / 44.0 * 1.8) }
  let mut x = t0
  while x > t0 - 44.0 {
    let u = (t0 - x) / 44.0
    let y = tail(x)
    let mat = if u < 0.2 { 0 } else if u < 0.45 { 1 } else { 2 }
    vfx_projectile_dot(field, palette, plane, x, y, mat, 4, if u < 0.55 { 1.0 } else { (1.0 - u) / 0.45 }, seed + x.to_int(), 25)
    if u < 0.3 { vfx_projectile_dot(field, palette, plane, x, y + 1.0, if u < 0.15 { 1 } else { 2 }, 4, 1.0, seed + x.to_int() + 1, 15) }
    x -= 1.0
  }
  let balls : Array[FixedArray[Double]] = []
  balls.push(FixedArray::from_array([0.0, 0.0, radius, 1.0, 0.8]))
  let rates = [2.0, -3.0, 5.0]
  for i in (0)..<(3) {
    let a = w * rates[i] + i.to_double() * 6.283185307179586 / 3.0
    let d = radius * (0.5 + 0.1 * @math.sin(w * 3.0 + i.to_double() * 2.0))
    balls.push(FixedArray::from_array([@math.cos(a) * d - 0.4, @math.sin(a) * d * 0.8, radius * 0.32, 1.0, 1.0]))
  }
  for i in (1)..=(6) {
    let px = -radius * (0.5 + i.to_double() * 0.42)
    let wag = @math.sin(w * 2.0 - i.to_double() * 0.9) * (0.3 + i.to_double() * 0.28)
    let r = radius * (0.62 - i.to_double() * 0.08)
    balls.push(FixedArray::from_array([px, wag, r, 0.96 - i.to_double() * 0.05, ((5.2 - i.to_double() * 0.65) * 0.3).sqrt() / r]))
  }
  let drops : Array[FixedArray[Double]] = []
  vfx_projectile_cycle(time, duration, 11, seed, 0.34, 0.5, fn(age, life, i) -> Unit {
    let k = age / life
    let pull = vfx_melee_range(seed, i, 541, 450.0, 800.0)
    let px = -radius * 2.9 - 0.5 * pull * age * age - vfx_melee_range(seed, i, 542, 0.0, 16.0) * age
    let py = @math.sin(w * 2.0 - 5.4 + age * 12.0) * 2.0 + vfx_melee_range(seed, i, 543, -30.0, 30.0) * age * (0.4 + age)
    let rad = radius * vfx_melee_range(seed, i, 544, 0.3, 0.48) * (1.0 - k * 0.6)
    drops.push(FixedArray::from_array([px, py, rad, 0.97 * (1.0 - k * 0.75), (vfx_melee_max(0.0, 1.0 - k * 1.3) * 7.0 * 0.3).sqrt() / rad, k]))
  })
  let all : Array[FixedArray[Double]] = []
  for b in balls { all.push(b) }
  for d in drops { all.push(d) }
  for y in (-20)..=(20) {
    for x in (-80)..=(10) {
      let mut f = 0.0
      let mut heat = 0.0
      let mut hh = 0.0
      for b in all {
        let dx = x.to_double() + 0.5 - b[0]
        let dy = y.to_double() + 0.5 - b[1]
        let d2 = dx * dx + dy * dy
        let q = d2 / (4.0 * b[2] * b[2])
        if q < 1.0 {
          let c = (1.0 - q) * (1.0 - q) / 0.5625
          f += c
          heat += c * b[3]
        }
        hh += b[4] * b[4] * b[2] * b[2] / (d2 + 0.3)
      }
      if f < 1.0 { continue }
      let level = if hh > 10.0 { 7 } else if hh > 4.6 { 6 } else if hh > 2.2 { 5 } else if f > 1.4 { 4 } else { 3 }
      let cap = (2.0 + heat / f * 5.4).round().to_int()
      let ci = if x.to_double() > radius * 0.3 && level < 5 { level + 1 } else { level }
      vfx_projectile_dot(field, palette, plane, x.to_double(), y.to_double(), 0, vfx_melee_stop(vfx_melee_imax(2, vfx_melee_imin(ci, cap)), 8), 1.0, seed + x * 31 + y, if ci >= 6 { 45 } else { 0 })
    }
  }
  let frame = (time * 30.0).floor().to_int()
  for j in (0)..<(3) {
    let a0 = vfx_melee_range(seed, frame * 7 + j, 545, -2.3, 2.3)
    let span = vfx_melee_range(seed, frame * 7 + j, 546, 0.45, 0.9) * (if vfx_melee_rng(seed, frame * 7 + j, 547) < 0.5 { -1.0 } else { 1.0 })
    let hgt = vfx_melee_range(seed, frame * 7 + j, 548, 1.5, 3.5)
    let points : Array[Double] = []
    for i in (0)..=(6) {
      let a = a0 + span * i.to_double() / 6.0
      let rr = radius + 0.6 + hgt * @math.sin(vfx_melee_pi * i.to_double() / 6.0) + (if i % 6 == 0 { 0.0 } else { vfx_melee_range(seed, frame * 7 + j, 549 + i, -0.5, 0.5) })
      points.push(@math.cos(a) * rr - 0.4)
      points.push(@math.sin(a) * rr * 0.92)
    }
    for i in (1)..<(points.length() / 2) { vfx_projectile_line(field, palette, plane, points[(i - 1) * 2], points[(i - 1) * 2 + 1], points[i * 2], points[i * 2 + 1], if j == 0 { 0 } else { 1 }, 4, 1.0, seed + j, 35) }
    vfx_projectile_dot(field, palette, plane, points[6], points[7], 5, 4, 1.0, seed + j + 1, 60)
  }
  for j in (0)..<(4) {
    let a = vfx_melee_range(seed, frame * 4 + j + 9, 550, -2.2, 2.2)
    let l = vfx_melee_range(seed, frame * 4 + j + 9, 551, 1.5, 4.0)
    let r0 = radius + 1.0
    let x0 = @math.cos(a) * r0 - 0.4
    let y0 = @math.sin(a) * r0 * 0.92
    vfx_projectile_line(field, palette, plane, x0, y0, x0 + @math.cos(a) * l, y0 + @math.sin(a) * l, if j % 2 == 0 { 2 } else { 1 }, 4, 1.0, seed + j, 25)
  }
  vfx_projectile_beat(time, duration, 14, seed + 5, 0.12, 0.3, fn(age, life, i) -> Unit {
    let a = vfx_melee_range(seed, i, 552, -2.4, 2.4)
    let sp = vfx_melee_range(seed, i, 553, 60.0, 130.0)
    let (x, y, vx, vy) = vfx_projectile_wake(@math.cos(a) * (radius + 1.0), @math.sin(a) * (radius + 1.0), @math.cos(a) * sp, @math.sin(a) * sp, age, speed * 0.7, 4.0, 0.0)
    if x > -106.0 && y.abs() < 26.0 { vfx_projectile_spark(field, palette, plane, x, y, vx, vy, 1.0 - age / life, seed + i, 5, 0, 1, 2) }
  })
  let pulse = 0.85 + 0.15 * @math.sin(w * 4.0)
  vfx_projectile_glow(field, plane, -2.0, 0.0, 34.0, 0.8 * pulse)
  vfx_projectile_glow(field, plane, 0.0, 0.0, 16.0, 0.35 * pulse)
  vfx_projectile_glow(field, plane, 1.0, 0.0, 7.0, 0.3 * pulse)
  vfx_projectile_line(field, palette, plane, -radius, 0.0, -radius * 4.6, 0.0, 2, 3, 0.3, seed, 30)
  for d in drops {
    if d[0] < -102.0 { continue }
    if d[5] < 0.6 && d[0] < -radius * 3.5 { vfx_projectile_dot(field, palette, plane, d[0], d[1], if d[5] < 0.3 { 5 } else { 0 }, 4, 1.0, seed + d[5].to_int(), 40) }
    vfx_projectile_glow(field, plane, d[0], d[1], 3.0 + d[2] * 2.0, 0.6 * (1.0 - d[5]))
  }
}

fn vfx_projectile_rocket(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let plane = vfx_melee_plane(288, 76, 252, false)
  let duration = 1.2
  let speed = 120.0
  let frame = (time * 30.0).floor().to_int()
  let bob = fn(t : Double) -> Double { (@math.sin(t / duration * 6.283185307179586) * 0.62).round() }
  let by = bob(time)
  let j = 22.0 * (0.84 + 0.32 * vfx_melee_rng(seed, frame, 561))
  let wob = 0.92 + 0.16 * vfx_melee_rng(seed, frame, 562)
  let fl = j / 22.0
  let left = -250.0
  let puffs : Array[FixedArray[Double]] = []
  vfx_projectile_beat(time, duration, 66, seed + 1, 1.1, 1.45, fn(age, life, i) -> Unit {
    let (x, y, _, _) = vfx_projectile_wake(-14.0 - 22.0 * vfx_melee_range(seed, i, 563, 0.62, 0.8), bob(time - age) + vfx_melee_range(seed, i, 564, -1.0, 1.0), -vfx_melee_range(seed, i, 565, 75.0, 105.0), vfx_melee_range(seed, i, 566, -20.0, 20.0), age, speed, 3.0, 0.0)
    let k = age / life
    let rise = 0.5 * vfx_melee_range(seed, i, 567, 6.0, 16.0) * age * age
    let sway = @math.sin(age * 2.3 + vfx_melee_range(seed, i, 568, 0.0, 6.283185307179586)) * age * 2.0
    let big = if vfx_melee_rng(seed, i, 569) < 0.25 { vfx_melee_range(seed, i, 570, 14.0, 19.0) } else { vfx_melee_range(seed, i, 570, 8.0, 13.0) }
    let rad = vfx_melee_range(seed, i, 571, 2.2, 3.0) + (big - 2.6) * (1.0 - @math.exp(-2.2 * age))
    let alpha = vfx_melee_min(1.0, age * 16.0) * @math.pow(1.0 - k, 1.25) * 0.68 * vfx_melee_smooth(left, left + 40.0, x - rad)
    puffs.push(FixedArray::from_array([x, y - rise + sway, rad, alpha, vfx_melee_clamp(0.95 - k * 0.75 + vfx_melee_range(seed, i, 572, -0.08, 0.08), 0.0, 1.0), @math.exp(-age * vfx_melee_range(seed, i, 573, 3.5, 6.0))]))
  })
  vfx_projectile_cloud(field, palette, plane, puffs, seed, 1.3, 0.86)
  vfx_projectile_glow(field, plane, -14.0 - 22.0 - 6.0, by, 26.0, 0.24 * fl)
  vfx_projectile_beat(time, duration, 9, seed + 4, 0.6, 1.1, fn(age, life, i) -> Unit {
    let k = 1.0 - age / life
    let (x, y, _, _) = vfx_projectile_wake(-14.0 - 22.0 * 0.6, bob(time - age), -vfx_melee_range(seed, i, 574, 40.0, 120.0), vfx_melee_range(seed, i, 575, -40.0, 30.0), age, speed, 2.5, -8.0)
    if x < left + 2.0 || (k < 0.3 && vfx_melee_rng(seed, frame * 1000 + i, 576) < 0.5) { return }
    let mat = if k > 0.6 { 0 } else if k > 0.3 { 2 } else { 1 }
    vfx_projectile_dot(field, palette, plane, x, y, mat, 4, 1.0, seed + i, 30)
    vfx_projectile_glow(field, plane, x, y, 3.0, 0.35 * k)
  })
  vfx_projectile_beat(time, duration, 30, seed + 3, 0.08, 0.16, fn(age, life, i) -> Unit {
    let k = age / life
    let (x, y, _, _) = vfx_projectile_wake(-14.0 - 22.0 * vfx_melee_range(seed, i, 577, 0.6, 0.9), bob(time - age) + vfx_melee_range(seed, i, 578, -1.5, 1.5), -vfx_melee_range(seed, i, 579, 10.0, 50.0), vfx_melee_range(seed, i, 580, -12.0, 12.0), age, speed, 4.0, -30.0)
    let idx = 7 - (@math.pow(k, 0.7) * 4.0).floor().to_int()
    let rad = vfx_melee_range(seed, i, 581, 1.2, 2.2) * (1.0 - k * 0.6)
    vfx_projectile_disc(field, palette, plane, x, y, rad, 0, vfx_melee_stop(idx - 2, 9), 1.0, seed + i, 20)
    vfx_projectile_disc(field, palette, plane, x + rad * 0.25, y - rad * 0.1, rad * 0.65, 0, vfx_melee_stop(idx, 9), 1.0, seed + i + 1, 30)
    vfx_projectile_glow(field, plane, x, y, rad * 2.4 + 2.0, 0.2 * (1.0 - k))
  })
  vfx_projectile_beat(time, duration, 30, seed + 2, 0.18, 0.45, fn(age, life, i) -> Unit {
    let (x, y, vx, vy) = vfx_projectile_wake(-14.0 - vfx_melee_range(seed, i, 582, 2.0, 22.0 * 0.7), bob(time - age) + vfx_melee_range(seed, i, 583, -1.5, 1.5), -vfx_melee_range(seed, i, 584, 20.0, 190.0), vfx_melee_range(seed, i, 585, -80.0, 50.0), age, speed, 2.6, 160.0)
    if x > left + 10.0 { vfx_projectile_spark(field, palette, plane, x, y, vx, vy, 1.0 - age / life, seed + i, 5, 0, 2, 3) }
  })
  vfx_projectile_beat(time, duration, 8, seed + 6, 0.5, 0.8, fn(age, life, i) -> Unit {
    let (x, y, vx, vy) = vfx_projectile_wake(-14.0 - vfx_melee_range(seed, i, 586, 4.0, 22.0 * 0.8), bob(time - age) + vfx_melee_range(seed, i, 587, -1.0, 1.0), -vfx_melee_range(seed, i, 588, 10.0, 80.0), vfx_melee_range(seed, i, 589, -60.0, 10.0), age, speed, 1.8, 170.0)
    if x > left + 10.0 { vfx_projectile_spark(field, palette, plane, x, y, vx, vy, 1.0 - age / life, seed + i, 5, 0, 2, 3) }
  })
  let diamonds = [0.0, 1.0, 2.0, 3.0]
  for y in (-6)..=(6) {
    for x in (-j - 2.0).floor().to_int()..=(0) {
      let u = -x.to_double()
      if u < 0.0 { continue }
      let q = u / j
      if q > 1.05 { continue }
      let ady = (y.to_double() + 0.5 - (by + 0.5)).abs()
      let qq = vfx_melee_min(q, 1.0)
      let width = (2.6 + 2.4 * @math.pow(qq, 0.7)) * (1.0 - qq * qq) * wob
      let m = width - ady + (vfx_melee_rng(seed, x * 7 + y * 131, 590) - 0.5) * 0.9 * vfx_melee_min(1.0, 0.25 + q * 2.0)
      if m < -0.5 { continue }
      let mut ci = if q < 0.45 { 3 } else { 2 }
      if m >= 0.5 {
        for i in (0)..<(diamonds.length()) {
          let dia = 3.6 + diamonds[i] * 4.3 + (vfx_melee_rng(seed, frame * 7 + i, 591) - 0.5) * 0.7
          if dia > j * 0.72 { break }
          let d = (u - dia).abs() / (1.9 - diamonds[i] * 0.15) + ady / (1.7 - diamonds[i] * 0.25)
          if d < 1.0 { ci = if d < 0.55 && i < 3 { 8 } else { 7 }; break }
        }
        if u < 1.6 && ady < 1.6 { ci = 8 }
        if ci < 7 {
          let level = (1.0 - ady / vfx_melee_max(0.6, width)) * (1.0 - @math.pow(qq, 1.5))
          ci = if level > 0.62 { if u < 3.0 { 7 } else { 5 } } else if level > 0.38 { 5 } else if level > 0.16 { 4 } else { 3 }
        }
      }
      vfx_projectile_dot(field, palette, plane, -14.0 + x.to_double(), by + 0.5 + y.to_double(), 0, vfx_melee_stop(ci, 9), 1.0, seed + x * 31 + y, if ci >= 7 { 55 } else { 20 })
    }
  }
  let codes = FixedArray::make(128, -1)
  codes[111] = 4; codes[49] = 2 * 5 + 1; codes[50] = 2 * 5 + 2; codes[51] = 2 * 5 + 3; codes[52] = 2 * 5 + 4; codes[53] = 2 * 5 + 4; codes[54] = 5 * 5 + 4
  codes[97] = 1; codes[98] = 1 * 5 + 2; codes[99] = 1 * 5 + 3; codes[100] = 1 * 5 + 4; codes[101] = 0; codes[119] = 5 * 5 + 4; codes[104] = 1; codes[120] = 5 * 5 + 4
  let ship = [
    "...............ooooooooo", ".............ooaaaaaaaaoo", "............oeeeeeeeeeeeo", "...........oeeedddddddeeo", "..........oeeedddddddddeo", ".........oeeedddddcccccdeo", "........oeeedddddccbbbbdeo", ".......oeeeeeeeeecbbbbbbao", "......oeeeeeeeeeeecbbbbbao", ".....oeeeeeeeeeeeeecbbbao", "....oeeeeeeeeeeeeeeecbbao", "...oeeeeeeeeeeeeeeeeecbao", "..oeeeeeeeeeeeeeeeeeeecao", ".oeeeeeeeeeeeeeeeeeeeeeao", "oooooeeeeeeeeeeeeeeeeeeao", "....oeeeeeeeeeeeeeeeeeeao", ".....oeeeeeeeeeeeeeeeeeeao", "......oeeeeeeeeeeeeeeeeeao", ".......oeeeeeeeeeeeeeeeeao", "........oooooooooooooooo",
  ]
  vfx_projectile_sprite(field, palette, plane, ship, codes, 0.0, by, 0.0, 15.0, 9.0, 1.0, seed)
  vfx_projectile_glow(field, plane, -24.0, by, 60.0, 0.28 * fl)
  vfx_projectile_line(field, palette, plane, -17.0, by + 0.5, -14.0 - j * 0.9, by + 0.5, 2, 3, 0.2, seed, 35)
  vfx_projectile_glow(field, plane, -15.0, by + 0.5, 8.0, 0.45)
  vfx_projectile_glow(field, plane, -11.0, by + 5.0, 12.0, 0.22 * fl)
}
