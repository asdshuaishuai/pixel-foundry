///| Spawn recipes, part D: summon rise and egg hatch.
priv struct VfxSpawnBeast {
  part : FixedArray[Int32]
  amb : FixedArray[Double]
  down : FixedArray[Double]
  rim : FixedArray[Double]
  crease : FixedArray[Bool]
  outline : FixedArray[(Int32, Int32)]
  eyes : FixedArray[(Int32, Int32)]
  tusks : FixedArray[(Int32, Int32)]
  glints : FixedArray[(Int32, Int32)]
}
fn vfx_spawn_beast() -> VfxSpawnBeast {
  let w = 46
  let h = 46
  let n = w * h
  let part = FixedArray::make(n, 0)
  let mut cur = 0
  let put = fn(x : Double, y : Double) -> Unit { let xx = x.round().to_int(); let yy = y.round().to_int(); if xx >= 0 && yy >= 0 && xx < w && yy < h && cur > part[yy * w + xx] { part[yy * w + xx] = cur } }
  let ell = fn(cx : Double, cy : Double, rx : Double, ry : Double) -> Unit { for y in ((cy - ry).floor().to_int())..=((cy + ry).ceil().to_int()){ for x in ((cx - rx).floor().to_int())..=((cx + rx).ceil().to_int()){ let dx = (x.to_double() + 0.5 - cx) / rx; let dy = (y.to_double() + 0.5 - cy) / ry; if dx * dx + dy * dy <= 1.0 { put(x.to_double(), y.to_double()) } } }}
  let stroke = fn(pts : FixedArray[(Double, Double)], r0 : Double, r1 : Double) -> Unit {
    let mut total = 0.0
    for i in 1..<(pts.length()){ let a = pts[i - 1]; let b = pts[i]; total += ((b.0 - a.0) * (b.0 - a.0) + (b.1 - a.1) * (b.1 - a.1)).sqrt() }
    let mut acc = 0.0
    for i in 1..<(pts.length()){
      let a = pts[i - 1]
      let b = pts[i]
      let len = ((b.0 - a.0) * (b.0 - a.0) + (b.1 - a.1) * (b.1 - a.1)).sqrt()
      let steps = (len * 3.0).ceil().to_int() + 1
      for j in 0..=steps{ let u = j.to_double() / steps.to_double(); let r = r0 + (r1 - r0) * (acc + len * u) / total.max(0.001); ell(a.0 + (b.0 - a.0) * u, a.1 + (b.1 - a.1) * u, r, r) }
      acc += len
    }}
  for side in [-1, 1] {
    let x = fn(d : Double) -> Double { 22.5 + side.to_double() * d }
    cur = 8; stroke(FixedArray::from_array([(x(0.0), 30.0), (x(0.5), 36.0), (x(2.5), 41.5), (x(7.0), 44.6), (x(12.5), 44.2), (x(14.5), 42.5)]), 2.3, 0.6)
    cur = 7; stroke(FixedArray::from_array([(x(5.5), 31.0), (x(8.0), 37.0), (x(7.5), 42.0)]), 4.0, 3.0); ell(x(8.5), 44.3, 4.2, 1.7)
    cur = 6; ell(22.5, 29.5, 6.2, 4.5)
    cur = 5; ell(22.5, 22.5, 8.2, 7.5)
    cur = 4; ell(x(10.0), 16.0, 7.0, 5.0); ell(x(8.5), 19.5, 5.5, 4.2)
    cur = 3; stroke(FixedArray::from_array([(x(14.5), 16.5), (x(17.5), 22.0), (x(18.5), 28.0)]), 4.0, 3.2); stroke(FixedArray::from_array([(x(18.5), 28.0), (x(19.0), 33.0), (x(19.2), 36.5)]), 3.4, 2.8); ell(x(19.2), 37.8, 3.0, 2.3)
    stroke(FixedArray::from_array([(x(17.2), 39.0), (x(16.6), 41.8)]), 0.9, 0.4); stroke(FixedArray::from_array([(x(19.2), 39.5), (x(19.3), 42.6)]), 0.9, 0.4); stroke(FixedArray::from_array([(x(21.2), 38.8), (x(22.0), 41.4)]), 0.9, 0.4)
    cur = 2; stroke(FixedArray::from_array([(x(4.0), 11.0), (x(8.0), 8.0), (x(12.0), 6.5), (x(15.0), 4.0), (x(16.0), 1.5), (x(15.2), 0.0)]), 2.3, 0.45)
    cur = 1; ell(22.5, 12.5, 5.2, 4.6); ell(22.5, 16.0, 4.2, 2.8)
  }
  let a = FixedArray::make(n, 0.0)
  let b = FixedArray::make(n, 0.0)
  for _pass in 0..<2 {
    for y in 0..<h { for x in 0..<w { let mut s = 0.0; for d in -2..=2 { let xx = x + d; if xx >= 0 && xx < w { s += a[y * w + xx] } }; b[y * w + x] = s / 5.0 } }
    for y in 0..<h { for x in 0..<w { let mut s = 0.0; for d in -2..=2 { let yy = y + d; if yy >= 0 && yy < h { s += b[yy * w + x] } }; a[y * w + x] = s / 5.0 } }
  }
  let amb = FixedArray::make(n, 0.42)
  let down = FixedArray::make(n, 0.0)
  let rim = FixedArray::make(n, 0.0)
  let crease = FixedArray::make(n, false)
  let on = fn(x : Int32, y : Int32) -> Bool { x >= 0 && y >= 0 && x < w && y < h && part[y * w + x] > 0 }
  let at = fn(x : Int32, y : Int32) -> Double { if x < 0 || y < 0 || x >= w || y >= h { 0.0 } else { a[y * w + x] } }
  for y in 0..<h {
    for x in 0..<w {
      let i = y * w + x
      if part[i] == 0 { continue }
      let gx = at(x + 1, y) - at(x - 1, y)
      let gy = at(x, y + 1) - at(x, y - 1)
      let g = (gx * gx + gy * gy).sqrt().max(0.000001)
      let ox = -gx / g
      let oy = -gy / g
      let e = vfx_clamp(g / 0.28, 0.0, 1.0)
      amb[i] = 0.42 + e * (0.4 * (-oy).max(0.0) + 0.14 * (-ox).max(0.0) - 0.3 * oy.max(0.0) - 0.08 * ox.max(0.0))
      down[i] = e * oy.max(0.0) * (if (x.to_double() + 0.5 - 22.5).abs() < 7.0 && y > 27 { 0.3 } else { 1.0 })
      for d in [(1, 0), (-1, 0), (0, 1), (0, -1)] { let xx = x + d.0; let yy = y + d.1; if on(xx, yy) && part[yy * w + xx] > part[i] { crease[i] = true } }
      let k = if !on(x, y + 1) { 1.0 } else if !on(x, y + 2) { 0.5 } else { 0.0 }
      rim[i] = if (x.to_double() + 0.5 - 22.5).abs() < 7.0 && y > 27 { k * 0.3 } else { k }
    }
  }
  let outline : Array[(Int32, Int32)] = []
  for y in -1..=h { for x in -1..=w { if !on(x, y) && (on(x - 1, y) || on(x + 1, y) || on(x, y - 1) || on(x, y + 1)) { outline.push((x, y)) } } }
  { part: part, amb: amb, down: down, rim: rim, crease: crease, outline: FixedArray::from_array(outline), eyes: FixedArray::from_array([(20, 12), (22, 12), (25, 12), (27, 12)]), tusks: FixedArray::from_array([(19, 16), (18, 15), (26, 16), (27, 15)]), glints: FixedArray::from_array([(-3, -34), (3, -34)]) }
}
fn vfx_spawn_beast_shade(beast : VfxSpawnBeast, x : Int32, y : Int32, heat : Double, fade : Double) -> Int32 {
  let i = y * 46 + x
  let pt = beast.part[i]
  let a = beast.amb[i]
  let mut stop = if beast.crease[i] { 0 } else if a > 0.74 { 4 } else if a > 0.56 { 3 } else if a > 0.36 { 2 } else { 1 }
  if pt == 2 && stop > 0 { stop = (stop + (if y < 3 { 2 } else { 1 })).min(4) }
  let lr = beast.rim[i] * @math.exp(y.to_double() / 17.0) * heat.min(1.0)
  let lp = beast.down[i] * @math.exp(y.to_double() / 19.0) * heat.min(1.0) * 0.6
  let mut mat = 2
  let mut light = 0
  if lr > 0.7 { mat = 3; light = 3 } else if lr > 0.48 { mat = 3; light = 2 } else if lr > 0.3 || lp > 0.42 { mat = 3; light = 1 } else if lr > 0.17 || lp > 0.26 { mat = 2; light = 1 } else if lr > 0.08 || lp > 0.12 { mat = 1; light = 0 }
  if fade > 0.0 && fade > 0.06 + 0.86 * (0.55 * (1.0 - y.to_double() / 46.0) + 0.45 * vfx_hash(x, y * 31 + 3)) { return -1 }
  if pt == 2 { mat = if stop >= 3 { 2 } else { 1 } }
  if light >= 2 { 4 } else if light == 1 { 3 } else { mat }
}

fn vfx_spawn_summon(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let sw = 176
  let sh = 116
  let ground = 94.0
  vfx_scene_backdrop(field, palette, seed, 9, vfx_spawn_y(0.0, ground, sw, sh))
  let beast = vfx_spawn_beast()
  let r0 = 36.0
  let r1 = 27.0
  let sy = 0.3
  let rise = fn(t : Double) -> Double { if t < 1.05 { 0.0 } else { let a = vfx_spawn_out_cubic((t - 1.05) / 0.4) * 0.56; let sag = 0.04 * @math.sin(3.141592653589793 * vfx_clamp((t - 1.47) / 0.3, 0.0, 1.0)); let b = vfx_spawn_out_back(vfx_clamp((t - 1.67) / 0.45, 0.0, 1.0), 1.4) * 0.44; a - sag + b } }
  let heat = vfx_spawn_smooth(0.0, 0.5, time) * (1.0 - vfx_spawn_smooth(3.4, 4.2, time)) * (1.0 - 0.25 * vfx_spawn_smooth(2.5, 3.2, time)) * (0.85 + 0.15 * vfx_spawn_noise2(time * 9.0, 3.0, 0) + 0.5 * @math.exp(-((time - 1.05) * (time - 1.05)) / 0.02) + 0.3 * @math.exp(-((time - 2.3) * (time - 2.3)) / 0.01))
  if heat > 0.01 {
    vfx_spawn_glow(field, 0.0, -2.0, 52.0, sw, ground, sh, (0.28 * heat * 255.0).to_int())
    vfx_spawn_glow(field, 0.0, -22.0, 72.0, sw, ground, sh, (0.1 * heat * 255.0).to_int())
    let prog = vfx_clamp(time / 0.5, 0.0, 1.0) * 3.141592653589793
    for j in 0..<220 {
      let a = j.to_double() / 220.0 * vfx_spawn_tau
      let d = (vfx_wrap((a - 1.5707963267948966 + 3.141592653589793) / vfx_spawn_tau) * vfx_spawn_tau - 3.141592653589793).abs()
      if d > prog { continue }
      let fresh = prog - d < 0.25 && time < 0.6
      let f = vfx_spawn_noise2(a * 6.0 + time * 5.0, 4.0, 0) * 0.5 + 0.5
      let k = heat * (0.7 + 0.5 * f)
      let ca = @math.cos(a)
      let sa = @math.sin(a)
      vfx_spawn_blend(field, palette, ca * r0, sa * r0 * sy, sw, ground, sh, 1.0, seed + j, 3, if fresh { 4 } else if k > 0.95 { 4 } else if k > 0.6 { 3 } else if k > 0.35 { 2 } else { 1 }, if fresh { 80 } else { 0 })
      vfx_spawn_blend(field, palette, ca * (r0 + 2.2), sa * (r0 + 2.2) * sy, sw, ground, sh, 0.9, seed + j + 1, 3, if k > 0.8 { 3 } else { 2 }, 0)
      if time > 0.63 { vfx_spawn_blend(field, palette, ca * r1, sa * r1 * sy, sw, ground, sh, vfx_spawn_smooth(0.63, 0.83, time), seed + j + 2, 3, if k > 0.9 { 3 } else if k > 0.5 { 2 } else { 1 }, 0) }
    }
    let glyphs = FixedArray::make(6, FixedArray::make(1, FixedArray::make(1, (0.0, 0.0))))
    glyphs[0] = FixedArray::from_array([FixedArray::from_array([(0.0, -2.0), (0.0, 2.0)]), FixedArray::from_array([(-1.5, -1.0), (1.5, 1.0)])])
    glyphs[1] = FixedArray::from_array([FixedArray::from_array([(-1.5, 2.0), (0.0, -2.0), (1.5, 2.0)]), FixedArray::from_array([(-0.8, 0.4), (0.8, 0.4)])])
    glyphs[2] = FixedArray::from_array([FixedArray::from_array([(-1.5, -2.0), (-1.5, 2.0), (1.5, 2.0)]), FixedArray::from_array([(0.0, -2.0), (1.5, -0.5)])])
    glyphs[3] = FixedArray::from_array([FixedArray::from_array([(0.0, -2.0), (0.0, 2.0)]), FixedArray::from_array([(0.0, -2.0), (1.6, -0.6), (0.0, 0.6)])])
    glyphs[4] = FixedArray::from_array([FixedArray::from_array([(-1.5, -2.0), (1.5, 2.0)]), FixedArray::from_array([(1.5, -2.0), (-1.5, 2.0)]), FixedArray::from_array([(-1.5, 0.0), (1.5, 0.0)])])
    glyphs[5] = FixedArray::from_array([FixedArray::from_array([(-1.4, -2.0), (1.4, -2.0), (-1.4, 2.0), (1.4, 2.0)])])
    let rk = vfx_spawn_smooth(0.68, 0.93, time)
    if rk > 0.0 {
      for i in 0..<12 {
        let a = i.to_double() / 12.0 * vfx_spawn_tau + 0.13
        let k = heat * rk * (0.75 + 0.35 * vfx_spawn_noise2(time * 4.0 + a * 5.0, 8.0, 0))
        let mid = (r0 + r1) * 0.5 + 0.5
        let ta = [-@math.sin(a), @math.cos(a)]
        let na = [@math.cos(a), @math.sin(a)]
        let proj = fn(p : (Double, Double)) -> (Double, Double) { ((na[0] * mid + ta[0] * p.0 * 1.1 + na[0] * p.1), (na[1] * mid + ta[1] * p.0 * 1.1 + na[1] * p.1) * sy) }
        for stroke in glyphs[(i * 5 + 2) % 6] { for j in 1..<stroke.length() { let p0 = proj(stroke[j - 1]); let p1 = proj(stroke[j]); vfx_spawn_line(field, palette, p0.0, p0.1, p1.0, p1.1, sw, ground, sh, 3, if k > 0.9 { 4 } else if k > 0.55 { 3 } else { 2 }, 30) } }
      }
    }
  }
  for path in 0..<7 {
    let mut a = path.to_double() / 7.0 * vfx_spawn_tau + (vfx_hash(path, seed + 20) - 0.5) * 0.5
    let mut r = 3.0
    let len = r1 * (0.6 + vfx_hash(path, seed + 21) * 0.45)
    let mut prev = (0.0, 0.0)
    let ck = vfx_spawn_smooth(0.78, 1.05, time) * (1.0 - vfx_spawn_smooth(3.4, 4.1, time))
    let mut k = 0
    while r < len {
      r += 2.0 + vfx_hash(k, seed + 22 + path) * 2.0
      a += (vfx_hash(k, seed + 30 + path) - 0.5) * 0.6
      let p = (@math.cos(a) * r, @math.sin(a) * r * sy)
      let u = k.to_double() / 8.0
      if u <= ck * 1.1 { let cool = vfx_spawn_smooth(1.15, 2.15, time); let ci = (6.0 - u * 2.0 - cool * 2.6).round().to_int(); vfx_spawn_line(field, palette, prev.0, prev.1, p.0, p.1, sw, ground, sh, 3, if ci < 1 { 1 } else if ci > 4 { 4 } else { ci }, 20) }
      prev = p
      k += 1
    }
  }
  let rr = rise(time)
  let off = 46.0 * (1.0 - rr)
  let fade = vfx_spawn_smooth(3.5, 4.2, time)
  if rr > 0.0 {
    for p in beast.outline { let (x, y) = p; if y.to_double() + off - 46.0 < 0.0 && vfx_spawn_beast_shade(beast, x.max(0).min(45), y.max(0).min(45), heat, fade) >= 0 { vfx_paint(field, palette, vfx_spawn_x(x.to_double() - 23.0, sw, sh), vfx_spawn_y(y.to_double() + off - 46.0, ground, sw, sh), 0, 0, 0) } }
    for y in 0..<46 {
      let ly = y.to_double() + off - 46.0
      if ly >= 0.0 { continue }
      for x in 0..<46 {
        let i = y * 46 + x
        if beast.part[i] == 0 { continue }
        let stop = vfx_spawn_beast_shade(beast, x, y, heat, fade)
        if stop < 0 { continue }
        vfx_paint(field, palette, vfx_spawn_x(x.to_double() - 23.0, sw, sh), vfx_spawn_y(ly, ground, sw, sh), 3, stop, if stop == 4 { 35 } else { 0 })
      }
    }
    for p in beast.tusks { let (x, y) = p; if y.to_double() + off - 46.0 < 0.0 && vfx_spawn_beast_shade(beast, x, y, heat, fade) >= 0 { vfx_paint(field, palette, vfx_spawn_x(x.to_double() - 23.0, sw, sh), vfx_spawn_y(y.to_double() + off - 46.0, ground, sw, sh), 2, 4, 50) } }
    for p in beast.eyes { let (x, y) = p; if y.to_double() + off - 46.0 < 0.0 && vfx_spawn_beast_shade(beast, x, y, heat, fade) >= 0 { vfx_paint(field, palette, vfx_spawn_x(x.to_double() - 23.0, sw, sh), vfx_spawn_y(y.to_double() + off - 46.0, ground, sw, sh), if time > 2.25 && time < 2.4 { 5 } else if time > 1.55 { 4 } else { 0 }, 4, 100) } }
    if time > 2.25 {
      let k = (1.0 - vfx_spawn_smooth(4.0, 4.4, time)) * (0.85 + 0.15 * @math.sin(time * 13.0))
      for p in beast.glints { let (x, y) = p; let ey = y.to_double() + off; if ey >= 0.0 { continue }; vfx_spawn_glow(field, x.to_double() + 0.5, ey, 6.0, sw, ground, sh, (0.5 * k * 255.0).to_int()); let g = (time - 2.3) / 0.3; if g > 0.0 && g < 1.0 { let l = 9.0 * @math.pow(1.0 - g, 1.5); vfx_spawn_line(field, palette, x.to_double() - l, ey, x.to_double() + l, ey, sw, ground, sh, 5, 4, 100) } }
    }
    vfx_spawn_glow(field, 0.0, -6.0, 30.0, sw, ground, sh, (0.25 * heat * rr * 255.0).to_int())
  }
  for i in 0..<26 {
    let born = if i < 18 { 1.05 } else { 1.69 }
    let age = time - born
    let life = 1.6 + vfx_hash(i, seed + 40) * 0.8
    if age < 0.0 || age > life { continue }
    let x = (vfx_hash(i, seed + 41) - 0.5) * (if born < 1.5 { 28.0 } else { 44.0 }) + (vfx_hash(i, seed + 42) - 0.5) * 150.0 * age
    let y = -2.0 - (170.0 + vfx_hash(i, seed + 43) * 150.0) * age + 475.0 * age * age
    if y < 0.5 { vfx_spawn_rock(field, palette, x, y, 1.3 + vfx_hash(i, seed + 44) * 1.7, age * (vfx_hash(i, seed + 45) - 0.5) * 28.0, vfx_spawn_stone(seed + i, 6), sw, ground, sh, 1.0 - age / life, seed + i, false) }
  }
  for i in 0..<60 {
    let age = time - 1.05
    let life = 0.6 + vfx_hash(i, seed + 50) * 0.8
    if age < 0.0 || age > life { continue }
    let u = (vfx_hash(i, seed + 51) - 0.5) * 2.0
    let a = -1.5707963267948966 + u * 0.7
    let sp = (80.0 + vfx_hash(i, seed + 52) * 150.0) * (1.0 - 0.4 * u.abs())
    let x = u * 10.0 + @math.cos(a) * sp * age
    let y = -1.0 + @math.sin(a) * sp * age + 475.0 * age * age
    if y < 0.5 { vfx_paint(field, palette, vfx_spawn_x(x, sw, sh), vfx_spawn_y(y, ground, sw, sh), 2, 2 + i % 2, 0) }
  }
  for i in 0..<16 {
    let age = time - 1.05
    let life = 1.2 + vfx_hash(i, seed + 60) * 0.8
    if age < 0.0 || age > life { continue }
    let sd = if vfx_hash(i, seed + 61) < 0.5 { -1.0 } else { 1.0 }
    let x = sd * (2.0 + vfx_hash(i, seed + 62) * 12.0) + sd * (35.0 + vfx_hash(i, seed + 63) * 65.0) * vfx_spawn_travel(1.0, 0.0, 1.2, age)
    let y = -3.0 - (4.0 + vfx_hash(i, seed + 64) * 20.0) * age
    vfx_spawn_disc(field, palette, x, y, 2.0 + age * 3.0, 2.0 + age * 3.0, sw, ground, sh, 0.3 * (1.0 - age / life), seed + i, 2, 1)
  }
  let _ = r1
}

fn vfx_spawn_egg(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let sw = 120
  let sh = 96
  let ground = 84.0
  vfx_scene_backdrop(field, palette, seed, 3, vfx_spawn_y(0.0, ground, sw, sh))
  let eh = 20
  let zy = 11
  let egg : Array[(Int32, Int32, Int32)] = []
  for y in 0..<eh {
    for x in -8..<8 {
      let v = (y.to_double() + 0.5) / eh.to_double()
      let u = (x.to_double() + 0.5) / 8.0
      let half = (1.0 - (2.0 * v - 1.0) * (2.0 * v - 1.0)).max(0.0).sqrt() * (1.08 - 0.22 * v)
      if u.abs() <= half { egg.push((x, y, if y < zy { 2 } else { 0 })) }
    }
  }
  let has = fn(x : Int32, y : Int32) -> Bool { let mut found = false; for e in egg { if e.0 == x && e.1 == y { found = true } }; found }
  let angle = fn(t : Double) -> Double { let mut a = 0.0; for w in [(0.3, 0.11), (0.85, 0.19), (1.4, 0.28)] { let u = t - w.0; if u > 0.0 && u < 0.55 { a += w.1 * @math.sin(u * 22.0) * @math.exp(-u * 5.0) } }; if t > 1.84 && t < 1.98 { a += 0.05 * @math.sin(t * 120.0) }; a }
  let stage = if time > 1.73 { 3 } else if time > 1.25 { 2 } else if time > 0.70 { 1 } else { 0 }
  let inner = if time < 1.98 { stage.to_double() / 3.0 + 0.25 * @math.sin(time * 9.0).max(0.0) * stage.to_double() / 3.0 } else { 1.6 * @math.exp(-(time - 1.98) * 2.6) }
  let popped = time >= 1.98
  let crumbled = time >= 2.55
  let a = if popped { 0.0 } else { angle(time) }
  let ca = @math.cos(a)
  let sa = @math.sin(a)
  if !crumbled {
    for y in (-eh - 4)..=1 {
      for x in -12..=12 {
        let ux = (x.to_double() * ca + y.to_double() * sa).floor().to_int()
        let uy = (-(-x.to_double() * sa + y.to_double() * ca)).floor().to_int()
        let mut found = false
        for e in egg { if e.0 == ux && e.1 == uy { found = true } }
        let zig = if (ux + 8) % 3 == 0 { 1 } else if (ux + 8) % 3 == 1 { 0 } else { -1 }
        let keep = found && !(popped && uy >= zy + zig)
        if keep {
          let edge = !has(ux - 1, uy) || !has(ux + 1, uy) || !has(ux, uy - 1) || !has(ux, uy + 1)
          let mut stop = if edge { 1 } else if ux < -2 { 3 } else if ux > 3 { 1 } else { 2 }
          if uy < 4 { stop = 4 }
          if popped && uy >= zy - 1 { stop = if inner > 0.9 { 4 } else if inner > 0.4 { 3 } else if inner > 0.12 { 2 } else { 1 } }
          if stage > 0 && ((ux + uy * 3 + seed) % 17 == 0) { stop = if stop < 3 { 3 } else { stop } }
          vfx_paint(field, palette, vfx_spawn_x(x.to_double(), sw, sh), vfx_spawn_y(y.to_double(), ground, sw, sh), 2, stop, if stop >= 3 { 30 } else { 0 })
        } else {
          let mut near = false
          for d in [(1, 0), (-1, 0), (0, 1), (0, -1)] { if has(ux + d.0, uy + d.1) && !(popped && uy + d.1 >= zy) { near = true } }
          if near { vfx_paint(field, palette, vfx_spawn_x(x.to_double(), sw, sh), vfx_spawn_y(y.to_double(), ground, sw, sh), 0, 0, 0) }
        }
      }
    }
  }
  if popped && !crumbled && inner > 0.22 {
    let q = time - 1.98
    let oy = -zy.to_double() + 0.5
    for y in -2..=2 {
      for x in -7..=7 {
        let d = ((x.to_double() + 0.5) / 7.0 * ((x.to_double() + 0.5) / 7.0) + (y.to_double() + 0.5) / 2.2 * ((y.to_double() + 0.5) / 2.2)).sqrt()
        if d > 1.0 || (inner < 0.6 && d > 0.75) { continue }
        let stop = if inner > 1.0 { if d < 0.7 { 4 } else { 3 } } else if inner > 0.6 { if d < 0.5 { 3 } else { 2 } } else { if d < 0.45 { 2 } else { 1 } }
        vfx_paint(field, palette, vfx_spawn_x(x.to_double(), sw, sh), vfx_spawn_y(oy + y.to_double(), ground, sw, sh), 3, stop, 60)
      }
    }
    if q < 0.65 {
      let rk = q / 0.65
      let l = 36.0 * vfx_spawn_out_cubic(q / 0.1) * (1.0 - rk * 0.6)
      for i in 0..<7 { let an = -1.5707963267948966 + (i.to_double() - 3.0) * 0.24 + 0.05 * @math.sin(time * 6.0 + i.to_double()); let len = l * (if i % 2 == 1 { 0.65 } else { 1.0 }); let x1 = @math.cos(an) * len; let y1 = oy + @math.sin(an) * len; vfx_spawn_line(field, palette, 0.0, oy - 1.0, x1, y1, sw, ground, sh, 4, 4, 70) }
    }
    vfx_spawn_glow(field, 0.0, oy, 16.0, sw, ground, sh, (0.6 * inner * 255.0).to_int())
    vfx_spawn_line(field, palette, 0.0, oy, 0.0, oy - 26.0, sw, ground, sh, 4, 3, 0)
  }
  for i in 0..<12 {
    let born = if i < 4 { 0.35 } else if i < 8 { 0.90 } else if i < 10 { 1.45 } else if i < 14 { 1.98 } else { 2.0 + vfx_hash(i, seed + 20) * 0.4 }
    let age = time - born
    let life = 0.25 + vfx_hash(i, seed + 21) * 0.65
    if age < 0.0 || age > life { continue }
    let an = -1.5707963267948966 + (vfx_hash(i, seed + 22) - 0.5) * 2.4
    let sp = 50.0 + vfx_hash(i, seed + 23) * 120.0
    let x = (vfx_hash(i, seed + 24) - 0.5) * 10.0 + @math.cos(an) * sp * age
    let y = -zy.to_double() - 2.0 + @math.sin(an) * sp * age + 450.0 * age * age
    if y < 0.0 { vfx_spawn_star(field, palette, x, y, (0.8 + vfx_hash(i, seed + 25) * 1.4) * (1.0 - age / life), sw, ground, sh, 4, 4, seed + i) }
  }
  if popped {
    for i in 0..<18 {
      let born = if i < 6 { 1.98 } else { 2.55 }
      let age = time - born
      let life = 0.38 + vfx_hash(i, seed + 30) * 0.5
      if age < 0.0 || age > life { continue }
      let upper = i >= 6
      let y0 = if upper { -14.0 } else { -11.0 }
      let x = (vfx_hash(i, seed + 31) - 0.5) * 16.0 + (vfx_hash(i, seed + 32) - 0.5) * 80.0 * age
      let y = y0 - (40.0 + vfx_hash(i, seed + 33) * 140.0) * age + 450.0 * age * age
      if y < 0.0 { vfx_paint(field, palette, vfx_spawn_x(x, sw, sh), vfx_spawn_y(y, ground, sw, sh), 2, if age < 0.1 { 4 } else { 2 }, 40) }
    }
  }
  if !popped { vfx_spawn_glow(field, 0.0, -eh.to_double() * 0.55, 7.0 + stage.to_double() * 2.0, sw, ground, sh, (0.05 * inner * 255.0).to_int()) }
  vfx_spawn_glow(field, 0.0, -3.0, 22.0, sw, ground, sh, (0.18 * inner.min(1.2) * 255.0).to_int())
}
