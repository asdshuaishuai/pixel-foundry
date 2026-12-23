///| Projectile variants 0..2: arrow, bullet tracer and cannon shot.
fn vfx_projectile_arrow(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, phase : Double, seed : Int32) -> Unit {
  let plane = vfx_melee_plane(112, 32, 92, false)
  let duration = 0.6
  let length = 36.0
  let left = -90.0
  vfx_projectile_beat(time, duration, 9, seed, 0.14, 0.26, fn(age, life, i) -> Unit {
    let k = age / life
    let top = if vfx_melee_rng(seed, i, 361) < 0.5 { -1.0 } else { 1.0 }
    let from = if vfx_melee_rng(seed, i, 362) < 0.6 { -3.0 } else { -length + 6.0 }
    let x0 = from - age * vfx_melee_range(seed, i, 363, 160.0, 240.0)
    let len = vfx_melee_range(seed, i, 364, 8.0, 16.0) * (0.5 + k)
    let y = 0.5 + top * (vfx_melee_range(seed, i, 365, 3.0, 5.0) + k * vfx_melee_range(seed, i, 366, 1.0, 2.5))
    if x0 - len < left { return }
    let mat = if k < 0.4 { 2 } else { 3 }
    vfx_projectile_line(field, palette, plane, x0, y, x0 - len, y, mat, if k < 0.4 { 4 } else { 2 }, 1.0, seed + i, 0)
  })
  vfx_projectile_beat(time, duration, 6, seed + 3, 0.15, 0.25, fn(age, life, i) -> Unit {
    let k = age / life
    let cx = -length - 2.0 - age * vfx_melee_range(seed, i, 367, 100.0, 150.0)
    let cy = 0.5 + (if vfx_melee_rng(seed, i, 368) < 0.5 { -1.0 } else { 1.0 }) * vfx_melee_range(seed, i, 369, 2.0, 4.0)
    let a = age * 30.0 + vfx_melee_range(seed, i, 370, 0.0, 6.283185307179586)
    let rr = 1.2 + k * 1.5
    if cx < left + 4.0 { return }
    for j in (0)..<(4){ vfx_projectile_dot(field, palette, plane, cx + @math.cos(a + j.to_double() * 0.5) * rr, cy + @math.sin(a + j.to_double() * 0.5) * rr, 2, 3, (1.0 - k) * (1.0 - j.to_double() * 0.2), seed + i * 7 + j, 0) }
  })
  vfx_projectile_line(field, palette, plane, -length + 11.0, 0.0, -7.0, 0.0, 2, 3, 1.0, seed, 15)
  for x in (-length + 14.0).to_int()..<(-8).to_int(){ if (x + 25) % 6 == 0 { vfx_projectile_dot(field, palette, plane, x.to_double(), 0.0, 2, 4, 1.0, seed + x, 20) } }
  let pose = (vfx_melee_rng(seed, (time * 30.0).floor().to_int(), 371) * 3.0).floor().to_int() % 3
  let fletching = [
    ["AAa.........", ".aAAa.......", "..aaAAa.....", "nkkkkkkkkkkk", "..cCCc......", ".cCCc.......", "CCc........."],
    [".AAa........", "..aAAa......", "..aaAAAa....", "nkkkkkkkkkkk", "..cCCCc.....", "..cCCc......", ".CCc........"],
    ["AAAa........", "aAAa........", ".aaAAa......", "nkkkkkkkkkkk", "..ccCc......", "cCCc........", "CCc........."],
  ]
  let codes = FixedArray::make(128, -1)
  codes[65] = 5 * 5 + 3; codes[97] = 5 * 5 + 1; codes[99] = 0; codes[67] = 0 * 5 + 3; codes[107] = 2 * 5 + 2; codes[110] = 2 * 5
  vfx_projectile_sprite(field, palette, plane, fletching[pose], codes, -length, -3.0, 0.0, 0.0, 0.0, 1.0, seed)
  let head = ["..LL....", "..sLLL..", "bbsSSSSW", "..dDDD..", "..DD...."]
  codes[76] = 5 * 5 + 3; codes[115] = 2 * 5 + 3; codes[83] = 2 * 5 + 3; codes[100] = 2 * 5; codes[68] = 2 * 5 + 2; codes[98] = 2 * 5; codes[87] = 5 * 5 + 4
  vfx_projectile_sprite(field, palette, plane, head, codes, -7.0, -2.0, 0.0, 0.0, 0.0, 1.0, seed + 1)
  let g = (phase * 2.0) % 1.0
  if g < 0.25 {
    let x = -5.0 + g * 16.0
    let r = 1.0 + (2.0 * @math.sin(g / 0.25 * vfx_melee_pi)).round().to_int().to_double()
    vfx_projectile_line(field, palette, plane, x - r, -1.0, x + r, -1.0, 5, 4, 1.0, seed, 70)
    vfx_projectile_line(field, palette, plane, x, -1.0 - r, x, -1.0 + r, 5, 4, 1.0, seed + 1, 70)
  }
}

fn vfx_projectile_tracer(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let plane = vfx_melee_plane(200, 40, 184, false)
  let duration = 0.6
  let length = 120.0
  let speed = 520.0
  let left = -182.0
  let puffs : Array[FixedArray[Double]] = []
  vfx_projectile_beat(time, duration, 18, seed + 7, 0.5, 0.7, fn(age, life, i) -> Unit {
    let k = age / life
    let x = -length * vfx_melee_range(seed, i, 372, 0.45, 0.8) - age * 90.0
    let y = 0.5 + @math.sin(age * 6.0 + vfx_melee_range(seed, i, 373, 0.0, 6.283185307179586)) * age * 3.0 - age * age * 8.0
    if x < left + 6.0 { return }
    let edge = vfx_melee_smooth(left, left + 30.0, x)
    puffs.push(FixedArray::from_array([x, y, 1.2 + age * 4.0, 0.55 * (1.0 - k) * vfx_melee_min(1.0, age * 8.0) * edge, 0.95 - k * 0.4, 0.0]))
  })
  vfx_projectile_cloud(field, palette, plane, puffs, seed, 1.2, 0.6)
  let ph = time / duration * 6.283185307179586
  let hot = length * 0.32
  for y in (-4)..=(5){
    for x in (-hot - 1.0).floor().to_int()..=(1){
      let d = -x.to_double()
      let u = d / hot
      if u < 0.0 || u > 1.0 { continue }
      let w = 0.7 + 2.3 * @math.pow(1.0 - u, 1.4) * (0.9 + 0.1 * @math.sin(d * 0.8 - ph * 12.0))
      let yat = 0.5 + @math.sin(d * 0.09 + ph * 2.0) * (d / length) * 0.8
      let v = (y.to_double() + 0.5 - yat).abs() / w
      if v > 1.0 { continue }
      let heat = 1.0 - @math.pow(d / length, 0.8) + (@math.sin(d * 0.12 - time * 40.0) * 0.5) * 0.12 + 0.08 * @math.sin(d * 0.35 - ph * 9.0)
      let mat = if v < 0.38 { if heat > 0.8 { 5 } else { 0 } } else if v < 0.7 { if heat > 0.75 { 5 } else if heat > 0.6 { 0 } else { 1 } } else { if u < 0.5 { 1 } else { 2 } }
      vfx_projectile_dot(field, palette, plane, x.to_double(), y.to_double(), mat, 4, 1.0, seed + x * 31 + y, if mat == 5 { 45 } else { 0 })
    }
  }
  let mut d = hot
  while d <= length {
    let u = d / length
    let heat = 1.0 - @math.pow(d / length, 0.8) + @math.sin(d * 0.12 - time * 40.0) * 0.06 + 0.08 * @math.sin(d * 0.35 - ph * 9.0)
    if u <= 0.55 || vfx_melee_rng(seed, (d / 3.0).floor().to_int(), 374) >= (u - 0.55) * 1.6 {
      let mat = if heat > 0.55 { 0 } else if heat > 0.42 { 1 } else if heat > 0.3 { 2 } else if heat > 0.18 { 3 } else if heat > 0.08 { 1 } else { 0 }
      let y = 0.5 + @math.sin(d * 0.09 + ph * 2.0) * (d / length) * 0.8
      vfx_projectile_dot(field, palette, plane, -d, y, mat, 4, if u < 0.85 { 1.0 } else { (1.0 - u) / 0.15 }, seed + d.to_int(), 0)
    }
    d += 0.5
  }
  vfx_projectile_line(field, palette, plane, -2.0, 1.0, -length * 0.45, 1.0, 2, 3, 0.35, seed, 25)
  vfx_projectile_line(field, palette, plane, -2.0, 1.0, -length * 0.2, 1.0, 0, 4, 0.3, seed + 1, 35)
  vfx_projectile_beat(time, duration, 16, seed + 2, 0.1, 0.28, fn(age, life, i) -> Unit {
    let (x, y, vx, vy) = vfx_projectile_wake(-vfx_melee_range(seed, i, 375, 4.0, length * 0.5), 0.5 + vfx_melee_range(seed, i, 376, -0.5, 1.0), -vfx_melee_range(seed, i, 377, 10.0, 80.0), vfx_melee_range(seed, i, 378, -60.0, 50.0), age, speed * 0.35, 3.0, 260.0)
    if x > left + 8.0 { vfx_projectile_spark(field, palette, plane, x, y, vx, vy, 1.0 - age / life, seed + i, 5, 0, 2, 3) }
  })
  let codes = FixedArray::make(128, -1)
  codes[111] = 1; codes[121] = 0; codes[112] = 5; codes[119] = 5 * 5 + 4
  vfx_projectile_sprite(field, palette, plane, ["..oyyp..", ".ypwwwwp", "ywwwwwww", ".ypwwwwp", "..oyyp.."], codes, -1.0, -1.0, 0.0, 0.0, 0.0, 1.0, seed)
  vfx_projectile_glow(field, plane, 2.0, 1.0, 24.0, 0.5)
  vfx_projectile_glow(field, plane, 3.0, 1.0, 8.0, 0.55)
}

fn vfx_projectile_cannon(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let plane = vfx_melee_plane(208, 116, 48, true)
  let angle = -0.32
  let ca = @math.cos(angle)
  let sa = @math.sin(angle)
  let puffs : Array[FixedArray[Double]] = []
  for i in (0)..<(34){
    let delay = vfx_melee_range(seed, i, 381, 0.0, 0.05)
    let age = time - delay
    if age < 0.0 { continue }
    let a = angle + vfx_melee_range(seed, i, 382, -0.4, 0.35)
    let sp = vfx_melee_range(seed, i, 383, 40.0, 260.0) * (if i < 12 { 1.1 } else { 0.75 })
    let life = vfx_melee_range(seed, i, 384, 2.7, 3.5)
    puffs.push(vfx_projectile_smoke(6.0 + vfx_melee_range(seed, i, 385, 0.0, 6.0), -12.0 + vfx_melee_range(seed, i, 386, -2.0, 2.0), @math.cos(a) * sp, @math.sin(a) * sp, age, vfx_melee_range(seed, i, 387, 2.2, 3.2), vfx_melee_range(seed, i, 388, 7.0, 13.0), vfx_melee_range(seed, i, 389, 1.5, 2.4), vfx_melee_range(seed, i, 390, 3.0, 4.5), vfx_melee_range(seed, i, 391, 9.0, 16.0), life, vfx_melee_range(seed, i, 392, 0.6, 0.75), vfx_melee_range(seed, i, 393, 0.9, 1.0), 1.0))
  }
  let bx = 4.0 + ca * 330.0 * time
  let by = -12.0 + sa * 330.0 * time + 130.0 * time * time
  let distance = ((ca * 330.0 * time) * (ca * 330.0 * time) + (sa * 330.0 * time + 260.0 * time * time) * (sa * 330.0 * time + 260.0 * time * time)).sqrt()
  let trail_count = vfx_melee_imin(90, (distance / 2.0).floor().to_int())
  for i in (0)..<(trail_count){
    let born = i.to_double() * 2.0 / 330.0
    let age = time - born
    if age < 0.0 || age > 1.1 { continue }
    let px = 4.0 + ca * 330.0 * born
    let py = -12.0 + sa * 330.0 * born + 130.0 * born * born
    puffs.push(vfx_projectile_smoke(px - 3.0, py, -ca * 13.2, -sa * 13.2, age, 2.0, 5.0, 2.0, 1.0, 3.2 * (1.0 - time), 1.1, 0.5 * (1.0 - time), 0.95, 0.0))
  }
  vfx_projectile_cloud(field, palette, plane, puffs, seed, 1.35, 0.86)
  for i in (0)..<(40){
    let age = time - i.to_double() * 0.001
    if age < 0.0 || age > 0.9 { continue }
    let a = angle + vfx_melee_range(seed, i, 394, -0.45, 0.45)
    let sp = vfx_melee_range(seed, i, 395, 140.0, 380.0)
    vfx_projectile_spark(field, palette, plane, 6.0, -12.0, @math.cos(a) * sp, @math.sin(a) * sp, 1.0 - age / 0.9, seed + i, 5, 0, 2, 3)
  }
  if bx < 157.0 && by > -113.0 {
    vfx_projectile_disc(field, palette, plane, bx, by, 3.2, 4, 0, 1.0, seed, 0)
    vfx_projectile_disc(field, palette, plane, bx, by, 2.6, 2, 1, 1.0, seed + 1, 0)
    vfx_projectile_disc(field, palette, plane, bx - 0.7, by - 0.7, 1.8, 2, 3, 1.0, seed + 2, 25)
    vfx_projectile_dot(field, palette, plane, bx - 1.0, by - 1.5, 2, 4, 1.0, seed + 3, 35)
    vfx_projectile_dot(field, palette, plane, bx - 2.0, by - 1.0, 2, 4, 1.0, seed + 4, 35)
    vfx_projectile_dot(field, palette, plane, bx + 1.5, by + 1.0, if time < 0.3 { 0 } else { 2 }, 4, 1.0, seed + 5, 25)
    vfx_projectile_glow(field, plane, bx, by, 6.0, 0.45 * vfx_melee_clamp(1.0 - time / 0.5, 0.0, 1.0))
  }
  if time < 0.1 {
    let f = if time < 1.0 / 30.0 { 1 } else if time < 2.0 / 30.0 { 2 } else { 3 }
    let k = (if f == 1 { 1.0 } else if f == 2 { 1.15 } else { 0.8 }) * 1.3
    let lobes : Array[FixedArray[Double]] = []
    lobes.push(FixedArray::from_array([0.0, 0.0, 12.0 * k, 5.0 * k, 0.55]))
    lobes.push(FixedArray::from_array([2.0, 0.0, (24.0 + vfx_melee_rng(seed, 0, 396) * 8.0) * k, 2.2 * k, 0.4]))
    for i in (0)..<(6){
      let side = if i < 3 { -1.0 } else { 1.0 }
      let a = side * (0.4 + (i % 3).to_double() * 0.45 + vfx_melee_rng(seed, i + 1, 397) * 0.2)
      let down = @math.sin(angle + a)
      let mut len = (8.0 + vfx_melee_rng(seed, i + 7, 398) * 7.0) * k * (if f == 3 { 0.7 } else { 1.0 })
      if down > 0.1 { len = vfx_melee_min(len, 9.0 / down) }
      lobes.push(FixedArray::from_array([2.0, a, len, 1.6 * k, 0.25]))
    }
    let core = if f == 1 { 5 } else { 0 }
    let inner = if f == 1 { 0 } else if f == 2 { 0 } else { 1 }
    let body = if f == 1 { 0 } else if f == 2 { 2 } else { 2 }
    let rim = if f == 1 { 3 } else if f == 2 { 1 } else { 0 }
    vfx_projectile_flash(field, palette, plane, 4.0, -12.0, angle, lobes, core, inner, body, rim, seed + f)
    if f == 1 {
      vfx_projectile_disc(field, palette, plane, 7.0, -13.0, 6.5, 5, 4, 1.0, seed, 70)
      vfx_projectile_ring(field, palette, plane, 7.0, -13.0, 7.5, 1.0, 0, 4, 1.0, seed + 1, 1.0)
    }
  }
  vfx_projectile_glow(field, plane, 14.0, 0.0, 22.0, 0.25 * @math.exp(-(time + 0.008) / 0.06))
}
///| Projectile variants 3..5: energy disc, signal flare and homing missile.
fn vfx_projectile_energy_disc(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let plane = vfx_melee_plane(120, 52, 92, false)
  let duration = 0.5
  let radius = 9.0
  let teeth = 8
  let speed = 220.0
  let left = -90.0
  let rot = 6.283185307179586 * 3.0 * time / duration
  let seg = 6.283185307179586 / teeth.to_double()
  vfx_projectile_beat(time, duration, 8, seed + 4, 0.12, 0.22, fn(age, life, i) -> Unit {
    let k = age / life
    let side = if vfx_melee_rng(seed, i, 401) < 0.5 { -1.0 } else { 1.0 }
    let x0 = -2.0 - age * vfx_melee_range(seed, i, 402, 180.0, 260.0)
    let len = vfx_melee_range(seed, i, 403, 8.0, 16.0) * (0.5 + k)
    let y = side * (radius + vfx_melee_range(seed, i, 404, 0.5, 3.0))
    if x0 - len < left { return }
    let mat = if k < 0.35 { 5 } else if k < 0.7 { 1 } else { 2 }
    vfx_projectile_line(field, palette, plane, x0, y, x0 - len, y, mat, 4, 1.0, seed + i, 0)
  })
  vfx_projectile_line(field, palette, plane, -2.0, 0.0, -26.0, 0.0, 2, 3, 0.35, seed, 30)
  vfx_projectile_beat(time, duration, 20, seed, 0.12, 0.3, fn(age, life, i) -> Unit {
    let a = rot + vfx_melee_range(seed, i, 405, 0.0, 6.283185307179586)
    let tip = radius + 3.5
    let x0 = @math.cos(a) * tip
    let y0 = @math.sin(a) * tip
    let v = vfx_melee_range(seed, i, 406, 120.0, 230.0)
    let (x, y, vx, vy) = vfx_projectile_wake(x0, y0, -@math.sin(a) * v, @math.cos(a) * v, age, speed * 0.6, 2.4, 60.0)
    if x > left + 8.0 && y.abs() < 23.0 { vfx_projectile_spark(field, palette, plane, x, y, vx, vy, 1.0 - age / life, seed + i, 5, 1, 2, 3) }
  })
  for y in (-14)..=(14){
    for x in (-14)..=(14){
      let px = x.to_double() + 0.5
      let py = y.to_double() + 0.5
      let r = (px * px + py * py).sqrt()
      if r > radius + 4.6 { continue }
      let th = @math.atan2(py, px)
      let mut mat = 0
      let mut stop = 2
      if r <= radius {
        if r < 1.8 { mat = 5; stop = 4 }
        else if r < 2.9 { mat = 4; stop = 0 }
        else if r > radius - 1.1 { mat = 5; stop = 4 }
        else {
          let arm = @math.sin(3.0 * (th - rot * 0.5) - r * 0.85)
          mat = if arm > 0.65 { 5 } else if arm > 0.2 { 1 } else if arm > -0.3 { 2 } else { 0 }
          stop = if mat == 5 { 4 } else { 3 }
        }
      } else {
        let ph = ((th - rot) / seg) - ((th - rot) / seg).floor()
        let h = 4.2 * @math.pow(ph, 1.4)
        if r - radius < h { mat = if ph > 0.86 { 5 } else if ph > 0.6 { 0 } else if ph > 0.35 { 1 } else { 2 }; stop = 4 }
        else if r - radius < 1.6 { mat = 0; stop = 1 }
        else { continue }
      }
      vfx_projectile_dot(field, palette, plane, px, py, mat, stop, 1.0, seed + x * 31 + y, if mat == 5 { 45 } else { 0 })
    }
  }
  let frame = (time * 30.0).floor().to_int()
  for j in (0)..<(3){
    let a0 = vfx_melee_range(seed, frame * 7 + j, 407, 0.0, 6.283185307179586)
    let points : Array[Double] = []
    for i in (0)..=(4){
      let rr = 2.5 + (radius - 3.0) * i.to_double() / 4.0
      let a = a0 + i.to_double() * 0.25 + (if i == 0 { 0.0 } else { vfx_melee_range(seed, frame * 7 + j, 408 + i, -0.35, 0.35) })
      points.push(@math.cos(a) * rr)
      points.push(@math.sin(a) * rr)
    }
    for i in (1)..<(points.length() / 2){ vfx_projectile_line(field, palette, plane, points[(i - 1) * 2], points[(i - 1) * 2 + 1], points[i * 2], points[i * 2 + 1], if j == 0 { 5 } else { 0 }, 4, 1.0, seed + j, 35) }
  }
  vfx_projectile_ring(field, palette, plane, 0.0, 0.0, radius + 0.5, 1.0, 0, 4, 1.0, seed, 1.0)
  vfx_projectile_glow(field, plane, 0.0, 0.0, 30.0, 0.4)
  vfx_projectile_glow(field, plane, 0.0, 0.0, 6.0, 0.35)
  vfx_projectile_glow(field, plane, @math.cos(rot) * radius, @math.sin(rot) * radius, 5.0, 0.4)
}

fn vfx_projectile_flare(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let plane = vfx_melee_plane(152, 232, 76, true)
  let rise = 0.85
  let burn = 3.1
  let height = 150.0
  let at_rise = fn(t : Double) -> (Double, Double) {
    let k = vfx_melee_clamp(t / rise, 0.0, 1.0)
    (@math.sin(t * 3.0) * 2.0 * (t / rise), -height * (1.0 - @math.pow(1.0 - k, 3.0)))
  }
  let at_star = fn(t : Double) -> (Double, Double) {
    let u = t - rise
    let (rx, _) = at_rise(rise)
    (rx + @math.sin(u * 1.6) * 3.0, -height + u * 9.0 + @math.sin(u * 2.3) * 1.5)
  }
  let puffs : Array[FixedArray[Double]] = []
  for i in (0)..<(5){
    let age = time
    puffs.push(vfx_projectile_smoke(vfx_melee_range(seed, i, 411, -3.0, 3.0), -2.0, vfx_melee_range(seed, i, 412, -25.0, 25.0), -vfx_melee_range(seed, i, 413, 5.0, 20.0), age, 2.5, 6.0, 2.0, 2.0, vfx_melee_range(seed, i, 414, 4.0, 6.0), 1.6, 0.5, 0.85, 0.8))
  }
  if time < rise {
    let _ = at_rise(time)
    let emit = (height * (1.0 - @math.pow(1.0 - vfx_melee_clamp(time / rise, 0.0, 1.0), 3.0)) / 1.5).floor().to_int()
    for i in (0)..<(emit){
      let born = i.to_double() * 1.5 / height * rise
      let age = time - born
      if age < 0.0 { continue }
      let (px, py) = at_rise(born)
      puffs.push(vfx_projectile_smoke(px, py + 4.0, 0.0, 4.0, age, 2.0, 3.0, 1.4, 1.3, 4.0, 2.1, 0.5, 0.95, 0.9))
    }
  } else if time < rise + 0.25 {
    let (x, y) = at_star(rise)
    for i in (0)..<(10){
      let age = time - rise
      puffs.push(vfx_projectile_smoke(x + vfx_melee_range(seed, i, 415, -3.0, 3.0), y + vfx_melee_range(seed, i, 416, -3.0, 3.0), vfx_melee_range(seed, i, 417, -40.0, 40.0), vfx_melee_range(seed, i, 418, -40.0, 10.0), age, 2.5, 10.0, 2.0, 2.5, vfx_melee_range(seed, i, 419, 6.0, 9.0), 2.4, 0.55, 0.9, 1.0))
    }
  } else if time < rise + burn {
    let _ = at_star(time)
    let k = (time - rise) / burn
    let power = 1.0 - vfx_melee_smooth(0.75, 1.0, k)
    let count = (power * 45.0).floor().to_int()
    for i in (0)..<(count){
      let born = rise + i.to_double() / 26.0
      let age = time - born
      if age < 0.0 || age > 2.4 { continue }
      let (px, py) = at_star(born)
      puffs.push(vfx_projectile_smoke(px, py - 2.0, 0.0, -22.0, age, 1.6, 14.0, 1.2, 2.0, 8.0, 2.4 * (1.0 - 0.4 * k), 0.5, 0.85, 1.0))
    }
  }
  vfx_projectile_cloud(field, palette, plane, puffs, seed, 1.4, 0.8)
  for i in (0)..<(45){
    let born = if i < 30 { rise } else { rise + (i - 30).to_double() / 15.0 * burn }
    let age = time - born
    let life = if i < 30 { 0.7 } else { 0.8 }
    if age < 0.0 || age > life { continue }
    let a = if i < 30 { vfx_melee_range(seed, i, 420, 0.0, 6.283185307179586) } else { vfx_melee_range(seed, i, 420, -1.0, 1.0) }
    let (x, y) = if i < 30 { at_star(rise) } else { at_star(born) }
    let sp = if i < 30 { vfx_melee_range(seed, i, 421, 70.0, 190.0) } else { vfx_melee_range(seed, i, 421, 10.0, 60.0) }
    vfx_projectile_spark(field, palette, plane, x, y + 2.0, @math.cos(a) * sp, @math.sin(a) * sp - 30.0, 1.0 - age / life, seed + i, 5, 0, 2, 3)
  }
  if time < rise {
    let (x, y) = at_rise(time)
    vfx_projectile_line(field, palette, plane, x, y + 1.0, x, y + 5.0, 0, 4, 1.0, seed, 45)
    vfx_projectile_dot(field, palette, plane, x, y, 5, 4, 1.0, seed + 1, 80)
    vfx_projectile_dot(field, palette, plane, x, y - 1.0, 0, 4, 1.0, seed + 2, 55)
    vfx_projectile_glow(field, plane, x, y, 14.0, 0.6)
    vfx_projectile_glow(field, plane, x, y, 4.0, 0.4)
  } else if time < rise + burn {
    let (x, y) = at_star(time)
    let u = time - rise
    let k = u / burn
    let fl = 0.8 + 0.2 * vfx_melee_rng(seed, (time * 30.0).floor().to_int(), 422) + 0.08 * @math.sin(u * 19.0)
    let die = 1.0 - vfx_melee_smooth(0.78, 1.0, k)
    if u < 0.25 {
      let e = u / 0.25
      let l = 22.0 * (1.0 - e) + 3.0
      for dir in [-1.0, 1.0] {
        vfx_projectile_line(field, palette, plane, x, y, x + l * dir, y, 5, 4, 1.0 - e, seed, 65)
        vfx_projectile_line(field, palette, plane, x, y, x, y + l * 0.45 * dir, 0, 4, 1.0 - e, seed + 1, 45)
      }
      if e < 0.25 { vfx_projectile_disc(field, palette, plane, x, y, 5.0 * (1.0 - e * 3.0) + 1.0, 5, 4, 1.0, seed + 2, 70) }
    }
    let r = (2.0 + 0.6 * fl) * (0.4 + 0.6 * die)
    vfx_projectile_disc(field, palette, plane, x, y, r + 1.2, 2, 3, 1.0, seed + 3, 0)
    vfx_projectile_disc(field, palette, plane, x, y, r, if die > 0.4 { 0 } else { 1 }, 4, 1.0, seed + 4, 35)
    if die > 0.25 { vfx_projectile_disc(field, palette, plane, x - 0.3, y - 0.3, r * 0.55, if die > 0.6 { 5 } else { 0 }, 4, 1.0, seed + 5, 55) }
    vfx_projectile_glow(field, plane, x, y, 70.0 * (0.6 + 0.4 * die), 0.55 * fl * die)
    vfx_projectile_glow(field, plane, x, y, 22.0, 0.5 * fl * die)
    vfx_projectile_glow(field, plane, x, y, 6.0, 0.35 * die)
  }
}

fn vfx_projectile_missile(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let plane = vfx_melee_plane(248, 140, 160, true)
  let fly = 1.15
  let path = [(-130.0, -22.0), (-114.0, -110.0), (-30.0, -120.0), (0.0, 0.0)]
  let at = fn(u : Double) -> (Double, Double) {
    let v = 1.0 - u
    let a = v * v * v
    let b = 3.0 * v * v * u
    let c = 3.0 * v * u * u
    let d = u * u * u
    (a * path[0].0 + b * path[1].0 + c * path[2].0 + d * path[3].0, a * path[0].1 + b * path[1].1 + c * path[2].1 + d * path[3].1)
  }
  let heading = fn(u : Double) -> Double {
    let v = 1.0 - u
    let dx = 3.0 * v * v * (path[1].0 - path[0].0) + 6.0 * v * u * (path[2].0 - path[1].0) + 3.0 * u * u * (path[3].0 - path[2].0)
    let dy = 3.0 * v * v * (path[1].1 - path[0].1) + 6.0 * v * u * (path[2].1 - path[1].1) + 3.0 * u * u * (path[3].1 - path[2].1)
    @math.atan2(dy, dx)
  }
  let progress = fn(t : Double) -> Double { @math.pow(vfx_melee_clamp(t / fly, 0.0, 1.0), 1.45) }
  let puffs : Array[FixedArray[Double]] = []
  for _ in (0)..<(6) { puffs.push(vfx_projectile_smoke(-128.0, -20.0, 0.0, 0.0, time, 2.5, 8.0, 2.0, 2.0, 6.5, 1.8, 0.6, 0.9, 1.0)) }
  if time < fly {
    let u = progress(time)
    let (x, y) = at(u)
    let h = heading(u)
    let distance = ((x + 130.0) * (x + 130.0) + (y + 22.0) * (y + 22.0)).sqrt()
    let count = (distance / 1.5).floor().to_int()
    for i in (0)..<(count) {
      let uu = progress(i.to_double() * 1.5 / vfx_melee_max(1.0, distance) * fly)
      let (px, py) = at(uu)
      let age = time - i.to_double() * 1.5 / vfx_melee_max(1.0, distance) * fly
      if age < 0.0 { continue }
      puffs.push(vfx_projectile_smoke(px - @math.cos(h) * 7.0, py - @math.sin(h) * 7.0, -@math.cos(h) * 20.0, -@math.sin(h) * 20.0, age, 3.0, 4.0, 1.2, 1.4, 5.0, 2.3, 0.5, 0.9, 0.8))
    }
    if vfx_melee_rng(seed, (time * 30.0).floor().to_int(), 431) < 0.35 {
      let a = h + vfx_melee_pi + vfx_melee_range(seed, 0, 432, -0.5, 0.5)
      let v = vfx_melee_range(seed, 0, 433, 40.0, 140.0)
      vfx_projectile_spark(field, palette, plane, x - @math.cos(h) * 7.0, y - @math.sin(h) * 7.0, @math.cos(a) * v, @math.sin(a) * v, 1.0, seed, 5, 0, 2, 3)
    }
  }
  let q = time - fly
  if q >= 0.0 {
    for i in (0)..<(18) {
      let age = q - vfx_melee_range(seed, i, 434, 0.05, 0.35)
      if age < 0.0 || age > 2.2 { continue }
      let a = vfx_melee_range(seed, i, 435, vfx_melee_pi * 1.15, vfx_melee_pi * 1.85)
      let sp = vfx_melee_range(seed, i, 436, 20.0, 90.0)
      puffs.push(vfx_projectile_smoke(@math.cos(a) * 4.0, -6.0 + @math.sin(a) * 4.0, @math.cos(a) * sp * 0.7, @math.sin(a) * sp - 45.0 * i.to_double() / 18.0, age, 1.8, 30.0 + i.to_double() * 2.0, 2.0, 3.0, 11.0, 2.2, 0.62, 0.88, 1.0))
    }
    for i in (0)..<(12) {
      let age = q - i.to_double() * 0.015
      if age < 0.0 || age > 1.7 { continue }
      let side = if i % 2 == 0 { -1.0 } else { 1.0 }
      puffs.push(vfx_projectile_smoke(side * 3.0, -3.0, side * 100.0, -8.0, age, 3.0, 6.0, 2.0, 2.5, 7.5, 1.7, 0.5, 0.75, 0.3))
    }
  }
  vfx_projectile_cloud(field, palette, plane, puffs, seed, 1.4, 0.82)
  if q >= 0.0 {
    let fade = 1.0 - vfx_melee_smooth(2.8, 3.6, time)
    let rx = 16.0 * vfx_melee_min(1.0, q / 0.06)
    for y in (0)..=(2) {
      for x in (-rx).floor().to_int()..=(rx).ceil().to_int() {
        let d = (((x.to_double() + 0.5) / rx) * ((x.to_double() + 0.5) / rx) + ((y.to_double() + 0.5) / 4.0) * ((y.to_double() + 0.5) / 4.0)).sqrt()
        if d > 1.0 { continue }
        let t = @math.pow(vfx_melee_clamp(1.0 - q / 1.4, 0.0, 1.0), 1.4) * (1.25 - d) - vfx_melee_rng(seed, x * 31 + y, 437) * 0.35
        if t > 0.06 { vfx_projectile_dot(field, palette, plane, x.to_double(), y.to_double(), 0, vfx_melee_stop((t * 8.0).round().to_int(), 9), fade, seed + x, 40) }
        else { vfx_projectile_dot(field, palette, plane, x.to_double(), y.to_double(), 4, 0, fade, seed + x, 0) }
      }
    }
    if q < 0.45 {
      let k = q / 0.45
      let r = 60.0 * (1.0 - @math.pow(1.0 - k, 3.0))
      for half in [-1, 1] {
        for j in (0)..<(r.to_int() * 2 + 1) {
          let a = j.to_double() * 6.283185307179586 / (r.to_int() * 2).to_double()
          if (if @math.sin(a) < 0.0 { -1 } else { 1 }) == half { vfx_projectile_dot(field, palette, plane, @math.cos(a) * r, 0.5 + @math.sin(a) * r * 0.16, if half < 0 { 2 } else { 1 }, 3, 1.15 - k, seed + j, 0) }
        }
      }
    }
    for i in (0)..<(26) {
      let age = q - i.to_double() * 0.002
      if age < 0.0 || age > 0.95 { continue }
      let a = vfx_melee_range(seed, i, 438, 0.0, 6.283185307179586)
      let d = vfx_melee_range(seed, i, 439, 0.0, 6.0)
      let sp = vfx_melee_range(seed, i, 440, 30.0, 170.0)
      let (px, py) = vfx_melee_particle(@math.cos(a) * d, -6.0 + @math.sin(a) * d, @math.cos(a) * sp, @math.sin(a) * sp * 0.75 - 40.0, age, 80.0, 2.5)
      vfx_projectile_disc(field, palette, plane, px, py, 3.2 + age * 3.0, 0, 3, 0.65 * (1.0 - age / 0.95), seed + i, 25)
    }
    for i in (0)..<(70) {
      let age = q - i.to_double() * 0.001
      if age < 0.0 || age > 0.65 { continue }
      let a = vfx_melee_range(seed, i, 441, vfx_melee_pi + 0.12, 6.283185307179586 - 0.12)
      let sp = vfx_melee_range(seed, i, 442, 110.0, 280.0)
      vfx_projectile_spark(field, palette, plane, 0.0, -6.0, @math.cos(a) * sp, @math.sin(a) * sp - 40.0, 1.0 - age / 0.65, seed + i, 5, 0, 2, 3)
    }
    for i in (0)..<(16) {
      let age = q - i.to_double() * 0.004
      if age < 0.0 || age > 2.2 { continue }
      let vx = vfx_melee_range(seed, i, 443, -110.0, 110.0)
      let vy = -vfx_melee_range(seed, i, 444, 140.0, 290.0)
      let (px, py) = vfx_melee_particle(vfx_melee_range(seed, i, 445, -5.0, 5.0), -2.0, vx, vy, age, 100.0, 0.4)
      vfx_impact_rock(field, palette, plane, px, vfx_melee_min(0.0, py), 1.0 + (i % 2).to_double(), age * 8.0, 1.0 - age / 2.2, seed + i)
    }
    if q < 0.07 {
      let r = 14.0 * (0.8 + 0.2 * (1.0 - q / 0.07))
      vfx_projectile_disc(field, palette, plane, 0.0, -6.0, r + 1.2, 2, 3, 1.0, seed, 0)
      vfx_projectile_disc(field, palette, plane, 0.0, -6.0, r, if q < 0.035 { 5 } else { 0 }, 4, 1.0, seed + 1, 60)
      vfx_projectile_disc(field, palette, plane, 0.0, -6.0, r * 0.6, if q < 0.035 { 5 } else { 0 }, 4, 1.0, seed + 2, 70)
    }
    if q < 0.3 {
      let k = q / 0.3
      let r = 8.0 + 30.0 * (1.0 - @math.pow(1.0 - k, 3.0))
      vfx_projectile_ring(field, palette, plane, 0.0, -6.0, r, vfx_melee_max(1.0, 2.5 * (1.0 - k) + 0.4), 0, 4, 1.0, seed, 1.0)
    }
  }
  if time < fly {
    let u = progress(time)
    let (x, y) = at(u)
    let h = heading(u)
    let cx = @math.cos(h)
    let cy = @math.sin(h)
    let j = 5.0 + 3.0 * vfx_melee_rng(seed, (time * 30.0).floor().to_int(), 446)
    let mut d = 0.0
    while d <= j {
      let v = d / j
      let mat = if v < 0.3 { 5 } else if v < 0.6 { 0 } else { 2 }
      vfx_projectile_dot(field, palette, plane, x - cx * (6.5 + d), y - cy * (6.5 + d), mat, 4, 1.0, seed + d.to_int(), 45)
      if v < 0.5 { vfx_projectile_dot(field, palette, plane, x - cx * (6.5 + d) - cy * 0.8, y - cy * (6.5 + d) + cx * 0.8, 1, 4, 1.0, seed + d.to_int() + 1, 20) }
      d += 0.5
    }
    let codes = FixedArray::make(128, -1)
    codes[102] = 2 * 5 + 1; codes[104] = 2 * 5 + 4; codes[109] = 2 * 5 + 3; codes[115] = 2 * 5 + 1; codes[110] = 4; codes[114] = 2; codes[101] = 3; codes[100] = 1; codes[119] = 5 * 5 + 4
    vfx_projectile_sprite(field, palette, plane, ["ff..........", ".fhhhhhhhre.", "nmmmmmmmmrrw", ".fsssssssrd.", "ff.........."], codes, x, y, h, 6.0, 2.5, 1.0, seed)
    vfx_projectile_glow(field, plane, x - cx * 8.0, y - cy * 8.0, 18.0, 0.5)
    vfx_projectile_glow(field, plane, x - cx * 7.0, y - cy * 7.0, 6.0, 0.5)
  }
}
