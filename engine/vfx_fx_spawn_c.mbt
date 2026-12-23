///| Spawn recipes, part C: soul rise and spawn portal.
fn vfx_spawn_soul(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let sw = 96
  let sh = 140
  let ground = 126.0
  vfx_scene_backdrop(field, palette, seed, 7, vfx_spawn_y(0.0, ground, sw, sh))
  let leave = 0.35
  let top_t = 2.05
  let gone = 2.55
  let rim = vfx_spawn_rim()
  let lift = 50.0 * (-@math.cos(3.141592653589793 * vfx_clamp((time - leave) / (top_t - leave), 0.0, 1.0)) + 1.0) * 0.5
  let stretch = 1.0 + 0.22 * (-@math.cos(3.141592653589793 * vfx_clamp((time - leave) / (top_t - leave), 0.0, 1.0)) + 1.0) * 0.5
  let sway = fn(row : Int32) -> Double { @math.sin(time * 3.0 - row.to_double() * 0.12) * 2.2 * vfx_spawn_smooth(leave, leave + 0.5, time) }
  let melt = vfx_spawn_smooth(leave + 0.1, leave + 0.9, time)
  let thin = vfx_spawn_smooth(top_t - 0.25, gone, time)
  if time < leave + 0.3 {
    let k = if time < leave { time / leave } else { 1.0 - (time - leave) / 0.3 }
    for c in rim { let (mx, my) = c; if vfx_hash(mx, my * 31 + (time * 30.0).floor().to_int()) < 0.25 + 0.7 * k { vfx_paint(field, palette, vfx_spawn_x((mx - 12).to_double(), sw, sh), vfx_spawn_y((my - 38).to_double(), ground, sw, sh), if k > 0.7 { 5 } else { 4 }, 4, 70) } }
    vfx_spawn_glow(field, 0.0, -19.0, 26.0, sw, ground, sh, (0.45 * k * 255.0).to_int())
  }
  let dim = vfx_spawn_smooth(leave, leave + 0.6, time) * (1.0 - vfx_spawn_smooth(gone, 3.1, time))
  if dim > 0.0 { vfx_spawn_body(field, palette, sw, ground, sh, fn(_mx : Int32, _my : Int32, x : Int32, y : Int32) -> Unit { vfx_paint_dither(field, palette, x, y, 0, 0, 0.45 * dim, seed + _mx * 17 + _my, 0) }) }
  let k = (time - leave) / 0.5
  if k > 0.0 && k < 1.0 { vfx_spawn_ring(field, palette, 0.0, 0.0, 6.0 + 26.0 * vfx_spawn_out_cubic(k), 1.08, 1.0, sw, ground, sh, 1.15 - k, seed, 4, 3) }
  if time >= leave && time <= gone + 0.1 {
    let s = stretch
    let top = -38.0 * s - lift
    let tail = (10.0 * melt).round().to_int()
    let y1 = top + (38.0 + tail.to_double()) * s
    let sx = 1.0 - 0.12 * (s - 1.0) * 4.0
    let fade_in = vfx_clamp((time - leave) / 0.15, 0.0, 1.0)
    for y in top.floor().to_int()..=y1.ceil().to_int() {
      let my = ((y.to_double() + 0.5 - top) / s).floor().to_int()
      if my < 0 { continue }
      let waist = (38.0 * 0.6).round().to_int()
      let kk = if my >= waist { (my - waist + 1).to_double() / (38.0 - waist.to_double() + tail.to_double()) } else { 0.0 }
      let narrow = 1.0 - kk * melt * 0.95
      if narrow <= 0.05 { continue }
      let cx = sway(my) + @math.sin(my.to_double() * 0.7 - time * 8.0) * 2.0 * kk * melt
      let a = (if my >= waist { 1.0 - kk * 0.45 } else { 1.0 }) * fade_in
      for x in (cx - 12.0 - 4.0).floor().to_int()..=(cx + 12.0 + 4.0).ceil().to_int() {
        let mx = ((x.to_double() + 0.5 - cx) / (sx * narrow) + 12.0).floor().to_int()
        if thin > 0.0 && my.to_double() / (38.0 + tail.to_double()) > 1.0 - thin * 1.25 + 0.25 * vfx_hash(mx, my * 31 + 5) - 0.1 { continue }
        let mut stop = -1
        if my < 38 {
          if mx < 0 || mx >= 24 || !vfx_spawn_on(mx, my) { continue }
          let edge = !vfx_spawn_on(mx - 1, my) || !vfx_spawn_on(mx + 1, my) || !vfx_spawn_on(mx, my - 1) || !vfx_spawn_on(mx, my + 1)
          stop = if edge { 4 } else { 2 + (vfx_spawn_tone(g_vfx_spawn_mask[my * 24 + mx]) % 3) }
        } else {
          let ww = (1.0 - (my - 38).to_double() / tail.to_double().max(1.0)) * 3.2 * melt
          let d = (x.to_double() + 0.5 - cx).abs()
          if d > ww { continue }
          stop = if d > ww - 1.0 { 3 } else { 2 }
        }
        if time < leave + 0.07 { vfx_paint(field, palette, vfx_spawn_x(x.to_double(), sw, sh), vfx_spawn_y(y.to_double(), ground, sw, sh), if stop >= 4 { 4 } else { 5 }, 4, 90) }
        else if stop >= 3 { vfx_spawn_blend(field, palette, x.to_double(), y.to_double(), sw, ground, sh, (a * 1.3).min(1.0), seed + x * 17 + y, if stop >= 4 { 5 } else { 4 }, 4, 40) }
        else { vfx_spawn_blend(field, palette, x.to_double(), y.to_double(), sw, ground, sh, a * 0.7, seed + x * 17 + y, 3, stop, 0) }
      }
    }
    let cy = top + 38.0 * s * 0.45
    vfx_spawn_glow(field, sway(10), cy, 30.0, sw, ground, sh, (0.42 * fade_in * (1.0 - thin) * 255.0).to_int())
    vfx_spawn_glow(field, sway(10), cy - 6.0, 14.0, sw, ground, sh, (0.3 * fade_in * (1.0 - thin) * 255.0).to_int())
  }
  for i in 0..<48 {
    if time <= leave || time >= gone { continue }
    let c = rim[(i * 17) % rim.length()]
    let row = c.1
    if row.to_double() / 38.0 < 1.0 - thin * 1.1 - 0.05 && thin > 0.0 { continue }
    let age = time - leave - vfx_hash(i, seed + 60) * (gone - leave)
    let life = 0.5 + vfx_hash(i, seed + 61) * 0.6
    if age < 0.0 || age > life { continue }
    let x = (c.0 - 12).to_double() * (1.0 - 0.12 * (stretch - 1.0) * 4.0) + sway(row) + (vfx_hash(i, seed + 62) - 0.5) * 24.0 * age
    let y = -38.0 * stretch - lift + row.to_double() * stretch - (25.0 + vfx_hash(i, seed + 63) * 35.0) * age
    if y < 0.0 { vfx_spawn_blend(field, palette, x, y, sw, ground, sh, 1.0 - age / life, seed + i, 4, 4, 50) }
  }
  vfx_spawn_glow(field, 0.0, -20.0, 50.0, sw, ground, sh, if time >= leave && time < leave + 0.55 { ((1.0 - (time - leave) / 0.55) * 200.0).to_int() } else { 0 })}

fn vfx_spawn_portal_radius(time : Double, rx : Double) -> Double {
  if time < 0.3 { rx * vfx_spawn_out_back(time / 0.3, 2.2) }
  else if time < 1.9 { rx * (1.0 + 0.035 * @math.sin(time * 9.0) + 0.1 * @math.exp(-((time - 1.05) * (time - 1.05)) / 0.006)) }
  else { let k = vfx_clamp((time - 1.9) / 0.32, 0.0, 1.0); if k < 0.35 { rx * (1.0 + 0.1 * @math.sin(k / 0.35 * 3.141592653589793 * 0.5)) } else { rx * 1.1 * (1.0 - @math.pow((k - 0.35) / 0.65, 1.6)) } }
}
fn vfx_spawn_portal_lip(th : Double, spin : Double) -> Double { 1.0 + 0.05 * vfx_spawn_noise2(th * 3.0 + spin * 0.6, 5.0, 0) + 0.035 * vfx_spawn_noise2(th * 8.0 - spin * 1.3, 9.0, 0) }
fn vfx_spawn_portal_hole(field : CreatureField, palette : FixedArray[FixedArray[Int32]], rx : Double, spin : Double, heat : Double, wind : Double, sw : Int32, ground : Double, sh : Int32, seed : Int32) -> Unit {
  if rx < 1.0 { return }
  let ry = rx * 0.34
  for y in ((-ry - 2.0).floor().to_int())..=((ry + 2.0).ceil().to_int()) {
    for x in (-rx - 2.0).floor().to_int()..=(rx + 2.0).ceil().to_int() {
      let u = x.to_double() / rx
      let v = y.to_double() / ry
      let q = (u * u + v * v).sqrt()
      let th = @math.atan2(v, u)
      let lip = vfx_spawn_portal_lip(th, spin)
      if q > lip { continue }
      let w = q / lip
      let stop = if v < 0.0 && w > 0.72 { if w > 0.86 { 2 } else { 1 } } else if w > 0.55 { 0 } else { 0 }
      vfx_paint(field, palette, vfx_spawn_x(x.to_double(), sw, sh), vfx_spawn_y(y.to_double(), ground, sw, sh), 0, stop, 0)
    }
  }
  let n = (rx * 5.0).round().to_int().max(40)
  for i in 0..<3 {
    for j in 0..=n {
      let q = 0.14 + 0.82 * j.to_double() / n.to_double()
      let th = spin + i.to_double() * vfx_spawn_tau / 3.0 - wind * @math.ln(q)
      let lip = vfx_spawn_portal_lip(th, spin)
      let x = @math.cos(th) * q * lip * rx
      let y = @math.sin(th) * q * lip * ry
      let mat = if q > 0.8 { if heat > 1.1 { 5 } else { 4 } } else if q > 0.55 { 3 } else if q > 0.32 { 2 } else { 1 }
      vfx_spawn_blend(field, palette, x, y, sw, ground, sh, if q > 0.3 { 1.0 } else { q / 0.3 }, seed + j, mat, 3, 40)
      if q > 0.4 && j % 2 == 0 { let t2 = th - 0.32; let x2 = @math.cos(t2) * q * 0.94 * lip * rx; let y2 = @math.sin(t2) * q * 0.94 * lip * ry; vfx_spawn_blend(field, palette, x2, y2, sw, ground, sh, 0.85, seed + j + 1, if q > 0.7 { 3 } else { 2 }, 2, 0) }
    }
  }
  vfx_spawn_glow(field, 0.0, 0.0, rx * 0.45, sw, ground, sh, (0.35 * heat * 255.0).to_int())}
fn vfx_spawn_portal_rim(field : CreatureField, palette : FixedArray[FixedArray[Int32]], rx : Double, spin : Double, heat : Double, near : Bool, sw : Int32, ground : Double, sh : Int32, seed : Int32) -> Unit {
  if rx < 1.0 { return }
  let ry = rx * 0.34
  let n = (rx * 7.0).ceil().to_int()
  for j in 0..<n {
    let th = j.to_double() / n.to_double() * vfx_spawn_tau
    let s = @math.sin(th)
    if (s >= 0.0) != near { continue }
    let l = vfx_spawn_portal_lip(th, spin)
    let x = @math.cos(th) * rx * l
    let y = s * ry * l
    let f = vfx_spawn_noise2(th * 9.0 + spin * 3.0, 13.0, 0)
    vfx_paint(field, palette, vfx_spawn_x(@math.cos(th) * (rx * l + 1.2), sw, sh), vfx_spawn_y(s * (ry * l + 1.0), ground, sw, sh), 0, 1, 0)
    vfx_paint(field, palette, vfx_spawn_x(x, sw, sh), vfx_spawn_y(y, ground, sw, sh), if near { if f > -0.3 || heat > 1.1 { 5 } else { 4 } } else { 3 }, 4, 80)
    if j % 6 == 0 { vfx_spawn_glow(field, x, y, 7.0, sw, ground, sh, ((if near { 0.3 } else { 0.2 }) * heat.min(1.4) * 255.0).to_int()) }
  }
  let _ = seed}
fn vfx_spawn_portal(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let sw = 208
  let sh = 150
  let ground = 122.0
  vfx_scene_backdrop(field, palette, seed, 8, vfx_spawn_y(0.0, ground, sw, sh))
  let rx0 = 28.0
  let rx = vfx_spawn_portal_radius(time, rx0)
  let spin = time * 2.4 + 1.5 * vfx_spawn_smooth(0.9, 1.3, time) + 10.0 * @math.pow(vfx_clamp((time - 1.9) / 0.32, 0.0, 1.0), 2.2)
  let heat = 0.85 + 0.15 * @math.sin(time * 7.0) + 0.6 * @math.exp(-((time - 1.0) * (time - 1.0)) / 0.01)
  if time < 2.22 { vfx_spawn_glow(field, 0.0, -4.0, rx * 1.8 + 10.0, sw, ground, sh, (0.32 * (rx / rx0).min(1.0) * 255.0).to_int()); vfx_spawn_line(field, palette, 0.0, -2.0, 0.0, -44.0, sw, ground, sh, 3, 2, 0) }
  if time < 0.18 { let k = time / 0.18; let ll = rx0 * 1.1 * vfx_spawn_out_cubic(k); vfx_spawn_line(field, palette, -ll, 0.0, ll, 0.0, sw, ground, sh, 5, 4, 90) }
  if time > 0.105 && time < 2.22 { vfx_spawn_portal_hole(field, palette, rx, spin, heat + 0.4 * vfx_spawn_smooth(1.9, 2.22, time), 2.3 + 2.6 * vfx_spawn_smooth(1.9, 2.17, time), sw, ground, sh, seed); vfx_spawn_portal_rim(field, palette, rx, spin, heat, false, sw, ground, sh, seed) }
  for i in 0..<3 {
    let born = if i == 0 { 0.21 } else if i == 1 { 1.0 } else if i == 2 { 2.22 } else { 1.06 }
    let life = if i == 0 { 0.42 } else if i == 1 { 0.55 } else if i == 2 { 0.35 } else { 0.45 }
    let age = time - born
    if age < 0.0 || age > life { continue }
    let k = age / life
    let r0 = if i == 0 { rx0 * 0.8 } else if i == 1 { rx0 } else if i == 2 { 2.0 } else { rx0 * 0.8 }
    let r1 = if i == 0 { rx0 * 1.9 } else if i == 1 { rx0 * 2.5 } else if i == 2 { rx0 * 1.9 } else { rx0 * 1.8 }
    let rr = r0 + (r1 - r0) * vfx_spawn_out_cubic(k)
    for y in -rr.ceil().to_int()..=rr.ceil().to_int() {
      for x in -rr.ceil().to_int()..=rr.ceil().to_int() {
        let dx = x.to_double() / rr
        let dy = y.to_double() / (rr * 0.34 * 0.62)
        let d = (dx * dx + dy * dy).sqrt()
        if (d - 1.0).abs() * rr > (2.5 * (1.0 - k)).max(1.0) || (@math.sin(@math.atan2(dy, dx)) >= 0.0) != (i % 2 == 0) { continue }
        vfx_spawn_blend(field, palette, x.to_double(), y.to_double(), sw, ground, sh, 1.15 - k, seed + x * 17 + y, if k < 0.15 && i != 3 { 5 } else { 4 }, 4, 40)
      }
    }
  }
  for i in 0..<30 {
    let born = if i < 6 { 0.52 } else if i < 14 { 0.76 } else if i < 32 { 1.0 } else if i < 44 { 2.22 } else { 1.1 + vfx_hash(i, seed + 60) * 0.7 }
    let age = time - born
    let life = 0.8 + vfx_hash(i, seed + 61) * 0.9
    if age < 0.0 || age > life { continue }
    let a = vfx_hash(i, seed + 62) * vfx_spawn_tau
    let d = vfx_hash(i, seed + 63) * 0.55 * rx0
    let sp = if born < 1.0 { 34.0 } else if born < 2.0 { 70.0 } else { 40.0 }
    let x = @math.cos(a) * d + (vfx_hash(i, seed + 64) - 0.5) * sp * 0.6 * vfx_spawn_travel(1.0, 0.0, 2.2, age)
    let y = @math.sin(a) * d * 0.34 - 2.0 - (0.4 + vfx_hash(i, seed + 65)) * sp * vfx_spawn_travel(1.0, 0.0, 2.2, age)
    let r = (1.2 + vfx_hash(i, seed + 66)) * (0.8 + age * 0.4)
    vfx_spawn_disc(field, palette, x, y, r, r, sw, ground, sh, 0.35 * (1.0 - age / life), seed + i, 2, 2)
  }
  for i in 0..<44 {
    let born = if i < 8 { 0.52 } else if i < 20 { 0.76 } else if i < 54 { 1.0 } else if i < 72 { 2.22 } else { 0.3 + vfx_hash(i, seed + 70) * 1.5 }
    let age = time - born
    let life = 0.25 + vfx_hash(i, seed + 71) * 0.55
    if age < 0.0 || age > life { continue }
    let spread = if born < 1.0 { 0.55 } else if born < 2.0 { 0.8 } else { 1.0 }
    let up = if born < 1.0 { 210.0 } else if born < 2.0 { 400.0 } else { 270.0 }
    let a = -1.5707963267948966 + (vfx_hash(i, seed + 72) - 0.5) * 2.0 * spread
    let sp = (0.5 + vfx_hash(i, seed + 73) * 0.5) * up
    let x = (vfx_hash(i, seed + 74) - 0.5) * rx0 + @math.cos(a) * sp * age
    let y = -1.0 + @math.sin(a) * sp * age + 475.0 * age * age
    if y < 0.5 { vfx_spawn_line(field, palette, x, y, x - @math.cos(a) * 2.0, y - @math.sin(a) * 2.0, sw, ground, sh, 4, 4, 70) }
  }
  for i in 0..<12 {
    let age = time - 1.0
    let life = 1.3 + vfx_hash(i, seed + 80) * 0.6
    if age < 0.0 || age > life { continue }
    let x = (if vfx_hash(i, seed + 81) < 0.5 { -1.0 } else { 1.0 }) * rx0 * (0.75 + vfx_hash(i, seed + 82) * 0.3) + (vfx_hash(i, seed + 83) - 0.5) * 200.0 * age
    let y = -1.0 - (150.0 + vfx_hash(i, seed + 84) * 130.0) * age + 475.0 * age * age
    if y < 0.5 { vfx_spawn_rock(field, palette, x, y, 1.0 + vfx_hash(i, seed + 85) * 1.4, age * (vfx_hash(i, seed + 86) - 0.5) * 28.0, vfx_spawn_stone(seed + i, 6), sw, ground, sh, 1.0 - age / life, seed + i, false) }
  }
  for i in 0..<5 {
    let age = time - 1.0
    let life = 0.75 + vfx_hash(i, seed + 90) * 0.25
    if age < 0.0 || age > life { continue }
    let a = -1.5707963267948966 + (i.to_double() - 2.0) * 0.27 + (vfx_hash(i, seed + 91) - 0.5) * 0.16
    let sp = 185.0 + vfx_hash(i, seed + 92) * 50.0
    let x = (vfx_hash(i, seed + 93) - 0.5) * 8.0 + @math.cos(a) * sp * age
    let y = -2.0 + @math.sin(a) * sp * age + 180.0 * age * age
    if y < 0.0 { vfx_spawn_line(field, palette, x, y, x - @math.cos(a) * 5.0, y - @math.sin(a) * 5.0, sw, ground, sh, 5, 4, 90); vfx_spawn_disc(field, palette, x, y, 2.0, 2.0, sw, ground, sh, 1.0, seed + i, 4, 3) }
  }
  for i in 0..<30 {
    let born = 0.12 + vfx_hash(i, seed + 100) * 1.9
    let age = time - born
    if age < 0.0 || age > 0.5 { continue }
    let a = vfx_hash(i, seed + 101) * vfx_spawn_tau
    let rr = (1.1 + vfx_hash(i, seed + 102) * 0.4) * (1.0 - age * (if time > 1.9 { 2.4 } else { 1.0 }))
    let x = @math.cos(a - age * 3.0) * rr * rx
    let y = @math.sin(a - age * 3.0) * rr * rx * 0.34
    if (@math.sin(a - age * 3.0) >= 0.0) == (i % 2 == 0) { vfx_paint(field, palette, vfx_spawn_x(x, sw, sh), vfx_spawn_y(y - 0.5, ground, sw, sh), 3, 3, 40) }
  }
  if time > 0.105 && time < 2.22 { vfx_spawn_portal_rim(field, palette, rx, spin, heat, true, sw, ground, sh, seed) }
  let b = time - 1.0
  if b > 0.0 && b < 0.45 { let k = b / 0.45; let top = -84.0 * vfx_spawn_out_cubic(b / 0.14); let bot = -1.0 - 60.0 * vfx_spawn_in_cubic(k); let w0 = rx0 * 0.55 * (1.0 - k * 0.8); for y in top.floor().to_int()..=bot.ceil().to_int() { let u = (y.to_double() - bot) / (top - bot); let half = w0 * @math.pow(1.0 - u, 0.8) * (0.85 + 0.15 * @math.sin(y.to_double() * 0.7 + time * 40.0)); for x in -half.ceil().to_int()..=half.ceil().to_int() { let d = x.to_double().abs() / half.max(0.5); if d <= 1.0 { vfx_paint(field, palette, vfx_spawn_x(x.to_double(), sw, sh), vfx_spawn_y(y.to_double(), ground, sw, sh), if d < 0.35 { 5 } else if d < 0.7 { 4 } else { 3 }, 4, 60) } } }; vfx_spawn_glow(field, 0.0, (bot + top) * 0.5, w0 + 12.0, sw, ground, sh, (0.55 * (1.0 - k) * 255.0).to_int()) }
  let q = time - 2.22
  if q > -0.08 && q < 0.25 { let k = (if q < 0.0 { 4.0 } else { 12.0 }) * (1.0 - vfx_clamp(q / 0.25, 0.0, 1.0)); vfx_spawn_star(field, palette, 0.0, -1.0, k, sw, ground, sh, 5, 4, seed) }
  vfx_spawn_glow(field, 0.0, -26.0, 74.0, sw, ground, sh, if time >= 1.0 && time < 1.75 { ((1.0 - (time - 1.0) / 0.75) * 220.0).to_int() } else { 0 })}
