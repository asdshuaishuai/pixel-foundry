///| Status recipes, part C: burning, haste, petrified and rage.
fn vfx_status_burning(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let sw = 72
  let sh = 80
  let ground = 70.0
  vfx_scene_backdrop(field, palette, seed, 1, vfx_status_y(0.0, ground, sw, sh))
  let ph = time % 0.6
  let flare = @math.exp(-ph / 0.12)
  let tick = (time / 0.6).floor().to_int() % 2
  let spots : FixedArray[(Int32, Int32, Int32, Int32)] = FixedArray::from_array([(5, 0, 3, 1), (17, 16, 2, 1), (2, 23, 2, -1), (20, 22, 2, 1)])
  vfx_status_disc(field, palette, 0.0, 0.5, 26.0, 4.5, sw, ground, sh, (0.16 + 0.22 * flare) * (0.8 + 0.2 * (vfx_status_noise(time * 7.5, 9, seed) + 1.0) * 0.5), seed, 2, 2)
  for i in 0..<16{
    let life = 0.8 + vfx_hash(i, seed + 4) * 0.4
    let age = vfx_wrap(time / 1.2 + vfx_hash(i, seed + 5)) * life
    let sp = spots[i % 4]
    let x = (sp.0 - 12).to_double() + vfx_status_travel(-8.4, -7.0, 0.8, age) + @math.sin(age * 4.0 + i.to_double()) * 1.2
    let y = (sp.1 - 38).to_double() - 3.0 - vfx_status_travel(18.0, 6.0, 1.0, age)
    let r = (1.1 + vfx_hash(i, seed + 6) * 0.8) * (0.65 + vfx_status_min(1.0, age / life * 2.5) * 0.45 + age / life * 0.4)
    vfx_status_disc(field, palette, x, y, r, r, sw, ground, sh, 0.35 * (1.0 - age / life), seed + i, 1, 1)
  }
  vfx_status_body(field, palette, sw, ground, sh, fn(mx : Int32, my : Int32, x : Int32, y : Int32) -> Unit {
    if ph < 0.034 { vfx_paint(field, palette, x, y, 5, 4, 120) }
    else if ph < 0.22 { vfx_paint_dither(field, palette, x, y, 3, 3, 0.55 * (1.0 - (ph - 0.034) / 0.186), seed + mx * 17 + my, 0) }
    else { vfx_paint(field, palette, x, y, 3, vfx_status_tone(vfx_status_mask()[my * 24 + mx]), 0) }
  })
  for k in 0..<2{
    let sp = spots[(tick * 2 + k + 1) % 4]
    let cx = (sp.0 - 12).to_double()
    let cy = (sp.1 - 38).to_double()
    let grow = vfx_clamp(ph / 0.14, 0.0, 1.0)
    let fade = 1.0 - vfx_clamp((ph - 0.25) / 0.33, 0.0, 1.0)
    let radius = 3.2 + vfx_hash(k, seed + tick) * 1.2
    vfx_status_body(field, palette, sw, ground, sh, fn(mx : Int32, my : Int32, x : Int32, y : Int32) -> Unit {
      let d = ((mx - 12).to_double() + 0.5 - cx) * ((mx - 12).to_double() + 0.5 - cx) + ((my - 38).to_double() + 0.5 - cy) * ((my - 38).to_double() + 0.5 - cy) * 1.44
      if d > radius * radius * (0.4 + 0.6 * grow) { return }
      vfx_paint_dither(field, palette, x, y, 0, if d < radius * radius * 0.25 { 0 } else { 1 }, fade, seed + mx * 31 + my, 0)
    })
    vfx_status_glow(field, cx, cy, 6.0, sw, ground, sh, (0.3 * fade * 255.0).to_int())
  }
  for sp in spots {
    for j in 0..<sp.2 {
      let n = sp.0 * 17 + j * 5 + seed
      let h = (4.0 + vfx_hash(j, n) * 1.5) * (0.85 + 0.25 * (vfx_status_noise(time * 5.0, 9, n) + 1.0) * 0.5) * (1.0 + 1.6 * flare)
      let x = (sp.0 - 12).to_double() + (j.to_double() - (sp.2.to_double() - 1.0) * 0.5) * 1.6
      let y = (sp.1 - 38).to_double()
      for layer in 0..<4 {
        let lh = if layer == 0 { 1.0 } else if layer == 1 { 0.86 } else if layer == 2 { 0.68 } else { 0.42 }
        let lw = if layer == 0 { 1.0 } else if layer == 1 { 0.76 } else if layer == 2 { 0.54 } else { 0.30 }
        if layer == 3 && h < 4.0 { continue }
        let hh = h * lh
        for r in 0..=hh.ceil().to_int() {
          let u = r.to_double() / vfx_status_max(1.0, hh)
          let half = 1.1 * lw * @math.pow(1.0 - u, 0.85) * vfx_status_min(1.0, (r.to_double() + 1.5) / 3.5) + vfx_status_noise((time / 1.2) * 9.0 + r.to_double() * 0.45, 9, n) * 0.5
          if half < 0.3 { continue }
          let cx = x + (-1.12 * h / 4.0 + vfx_status_noise((time / 1.2) * 4.0 + r.to_double() * 0.2, 4, n + 7) * 0.8) * u * u
          for px in (cx - half).round().to_int()..=(cx + half).round().to_int() { vfx_paint(field, palette, vfx_status_x(px.to_double(), sw, sh), vfx_status_y(y - r.to_double(), ground, sw, sh), 4 - layer, if layer == 0 { 1 } else if layer == 1 { 2 } else if layer == 2 { 3 } else { 4 }, if layer >= 2 { 35 } else { 0 }) }
        }
      }
    }
    vfx_status_glow(field, (sp.0 - 12).to_double(), (sp.1 - 40).to_double(), 9.0 + 6.0 * flare, sw, ground, sh, ((0.22 + 0.35 * flare) * 255.0).to_int())
  }
  for i in 0..<20 {
    let life = 0.5 + vfx_hash(i, seed + 6) * 0.4
    let age = vfx_wrap(time / 1.2 + vfx_hash(i, seed + 7)) * life
    let sp = spots[i % 4]
    let x = (sp.0 - 12).to_double() + (vfx_hash(i, seed + 8) - 0.5) * 3.0 + vfx_status_travel(-14.0 + (vfx_hash(i, seed + 9) - 0.5) * 16.0, -8.4, 1.2, age) + @math.sin(age * 9.0 + i.to_double()) * 1.2 * age
    let y = (sp.1 - 40).to_double() + vfx_status_travel(-(25.0 + vfx_hash(i, seed + 10) * 30.0), -18.0, 1.4, age)
    vfx_paint(field, palette, vfx_status_x(x, sw, sh), vfx_status_y(y, ground, sw, sh), if age / life > 0.5 { 1 } else { 3 }, if age / life > 0.5 { 1 } else { 2 }, 20)
  }
  if ph < 0.3 {
    for k in 0..<4 {
      let sp = spots[k]
      for j in 0..<4 {
        let an = -1.5707963267948966 + (vfx_hash(k * 7 + j, seed + tick) - 0.5) * 2.2
        let v = 50.0 + 50.0 * vfx_hash(k * 7 + j, seed + 2)
        let x = (sp.0 - 12).to_double() + @math.cos(an) * vfx_status_travel(v, 0.0, 3.0, ph)
        let y = (sp.1 - 40).to_double() + @math.sin(an) * vfx_status_travel(v, 0.0, 3.0, ph) + 60.0 * ph * ph
        vfx_paint(field, palette, vfx_status_x(x, sw, sh), vfx_status_y(y, ground, sw, sh), if ph < 0.12 { 1 } else { 3 }, 2, 0)
      }
    }
  }}

fn vfx_status_haste(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, phase : Double, seed : Int32) -> Unit {
  let sw = 100
  let sh = 56
  let ground = 48.0
  vfx_scene_backdrop(field, palette, seed, 6, vfx_status_y(0.0, ground, sw, sh))
  let f = (time * 30.0).floor().to_int()
  for g in [3, 2, 1] {
    let dx = -g * 14 - (vfx_hash(f >> 1, g * 31 + seed + 3) * 1.6).round().to_int()
    let every = if g == 3 { 0 } else if g == 2 { 4 } else { 3 }
    vfx_status_actor_outline(field, palette, sw, ground, sh, dx, 3, 3, if g == 3 { 0.5 } else { 1.0 }, seed + g)
    if every > 0 {
      vfx_status_body(field, palette, sw, ground, sh, fn(mx : Int32, my : Int32, _x : Int32, _y : Int32) -> Unit {
        if ((my + f) % every + every) % every != 0 { return }
        let tone = vfx_status_tone(vfx_status_mask()[my * 24 + mx])
        let stop = if 4 - g + tone - 1 < 0 { 0 } else if 4 - g + tone - 1 > 4 { 4 } else { 4 - g + tone - 1 }
        vfx_paint(field, palette, vfx_status_x((mx - 12 + dx).to_double(), sw, sh), vfx_status_y((my - 38).to_double(), ground, sw, sh), 3, stop, 0)
      })
    }
    vfx_status_glow(field, dx.to_double(), -17.0, 16.0, sw, ground, sh, (0.12 * (1.0 - g.to_double() * 0.25) * 255.0).to_int())
  }
  for my in 0..<38 {
    for mx in 0..<24 {
      if !vfx_status_on(mx, my) || vfx_status_on(mx - 1, my) || (my + (f >> 1)) % 3 != 0 { continue }
      let len = 3 + (vfx_hash(my, (f >> 1) * 31 + seed + 5) * 6.0).floor().to_int()
      for d in 1..=len { vfx_status_blend(field, palette, (mx - 12 - d).to_double(), (my - 38).to_double(), sw, ground, sh, 1.0 - d.to_double() / (len.to_double() + 1.0), seed + d + my, 3, if d < 3 { 4 } else { 3 }, 0) }
    }
  }
  let lines = fn(front : Bool) -> Unit {
    let count = if front { 5 } else { 11 }
    for i in 0..<count {
      let life = 0.12 + vfx_hash(i, seed + (if front { 9 } else { 7 })) * 0.14
      let age = vfx_wrap(time / 1.2 + vfx_hash(i, seed + 1)) * life
      if age > life { continue }
      let u = age / life
      let y = 2.0 + vfx_hash(i, seed + 2) * 33.0
      let len = (10.0 + vfx_hash(i, seed + 3) * 16.0) * (if front { 0.7 } else { 1.0 })
      let x = -14.0 + vfx_hash(i, seed + 4) * 18.0 - age * (160.0 + vfx_hash(i, seed + 5) * 80.0)
      for d in 0..<len.round().to_int() {
        if d.to_double() > len * 0.45 && d % 2 == 1 { continue }
        vfx_status_blend(field, palette, x + d.to_double(), y, sw, ground, sh, (1.0 - d.to_double() / len) * (1.0 - u) * (if front { 0.7 } else { 1.1 }), seed + i + d, 3, if d < 2 { 4 } else if d.to_double() < len * 0.4 { 3 } else { 2 }, 0)
      }
    }
  }
  lines(false)
  for i in 0..<12 {
    let life = 0.45 + vfx_hash(i, seed + 5) * 0.25
    let age = vfx_wrap(time / 1.2 + vfx_hash(i, seed + 6)) * life
    if age > life { continue }
    let u = age / life
    let foot = if i % 2 == 1 { -7.0 } else { 3.0 }
    let x = foot + vfx_status_travel(-(50.0 + vfx_hash(i, seed + 7) * 50.0), 0.0, 3.5, age)
    let y = -1.5 - vfx_status_travel(6.0 + vfx_hash(i, seed + 8) * 12.0, 0.0, 3.5, age)
    let rad = (2.6 + vfx_hash(i, seed + 9) * 2.0) * (0.6 + u)
    let cover = @math.pow(1.0 - u, 1.2) * vfx_clamp(u * 10.0, 0.0, 1.0)
    vfx_status_disc(field, palette, x, y, rad, rad, sw, ground, sh, cover * 0.5, seed + i, 2, 2)
    vfx_status_disc(field, palette, x - rad * 0.22, y - rad * 0.3, rad * 0.5, rad * 0.5, sw, ground, sh, cover * 0.25, seed + i + 1, 3, 3)
  }
  vfx_status_actor(field, palette, sw, ground, sh, 3)
  vfx_status_body(field, palette, sw, ground, sh, fn(mx : Int32, my : Int32, x : Int32, y : Int32) -> Unit {
    if !vfx_status_on(mx + 1, my) && vfx_hash(mx, my * 31 + (time * 15.0).floor().to_int()) < 0.85 { vfx_paint(field, palette, x, y, 3, if vfx_hash(my, (time * 15.0).floor().to_int() * 31 + seed + 2) < 0.3 { 4 } else { 3 }, 30) }
  })
  lines(true)
  vfx_status_glow(field, -6.0, -19.0, 22.0, sw, ground, sh, 40)
  vfx_status_glow(field, 0.0, -17.0, 30.0, sw, ground, sh, 40)
  vfx_status_glow(field, 12.0, -19.0, 10.0, sw, ground, sh, 30 + (@math.sin(time / 1.2 * vfx_status_tau * 3.0) * 6.0).to_int())
  let _ = phase}

fn vfx_status_petrified(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let sw = 120
  let sh = 74
  let ground = 64.0
  vfx_scene_backdrop(field, palette, seed, 7, vfx_status_y(0.0, ground, sw, sh))
  let level = if time >= 0.95 { 1.2 } else { 1.2 * vfx_smooth(time / 0.95) + 0.025 * @math.sin(time / 0.95 * vfx_status_tau * 3.0) }
  let body : Array[(Int32, Int32, Int32)] = []
  vfx_status_body(field, palette, sw, ground, sh, fn(mx : Int32, my : Int32, _x : Int32, _y : Int32) -> Unit { body.push((mx, my, vfx_status_tone(vfx_status_mask()[my * 24 + mx]))) })
  let stone : Array[(Int32, Int32, Double, Int32)] = []
  for b in body {
    let (mx, my, tone) = b
    let mottle = vfx_status_fbm(mx.to_double() * 0.32, my.to_double() * 0.32, 0, 0, seed + 5, 2)
    let mut idx = 1 + ((tone.to_double() - 0.06) / 0.78 * 4.6 + mottle * 1.1).round().to_int()
    if !vfx_status_on(mx - 1, my) || !vfx_status_on(mx, my - 1) { idx += 1 } else if !vfx_status_on(mx + 1, my) || !vfx_status_on(mx, my + 1) { idx -= 1 }
    stone.push((mx, my, 1.0 - (my.to_double() + 0.5) / 38.0, if idx < 1 { 1 } else if idx > 4 { 4 } else { idx }))
  }
  let shiver = if time >= 1.75 { (@math.sin(time * 90.0) * vfx_clamp((time - 1.75) / 0.45, 0.0, 1.0) * 1.2).round().to_int() } else { 0 }
  if time < 2.2 {
    for q in stone {
      let (mx, my, up, tone) = q
      let front = level + 0.06 * vfx_status_fbm(mx.to_double() * 0.4, 0.5, 0, 0, seed, 2)
      let d = front - up
      if d < 0.0 { continue }
      let x = vfx_status_x((mx - 12 + shiver).to_double(), sw, sh)
      let y = vfx_status_y((my - 38).to_double(), ground, sw, sh)
      if d < 0.035 && time < 0.95 { vfx_paint(field, palette, x, y, if vfx_hash(mx, my * 31 + (time * 24.0).floor().to_int()) < 0.5 { 5 } else { 4 }, 4, 60) }
      else if d < 0.07 && time < 0.95 { vfx_paint(field, palette, x, y, 3, 3, 20) }
      else { vfx_paint(field, palette, x, y, 3, tone, if time > 2.165 { 100 } else { 0 }) }
    }
    if time >= 1.75 {
      let k = vfx_clamp((time - 1.75) / 0.3, 0.0, 1.0)
      for path in 0..<7 {
        let mut x = 13.0
        let mut y = 16.0
        let mut ang = path.to_double() / 7.0 * vfx_status_tau + (vfx_hash(path, seed + 60) - 0.5) * 0.6
        let n = (14.0 * k).floor().to_int()
        for s in 0..<n {
          ang += (vfx_hash(path * 31 + s, seed + 61) - 0.5) * 1.1
          x += @math.cos(ang) * (1.4 + vfx_hash(path * 31 + s, seed + 62))
          y += @math.sin(ang) * (1.4 + vfx_hash(path * 31 + s, seed + 63))
          let px = x.round().to_int()
          let py = y.round().to_int()
          if !vfx_status_on(px, py) { continue }
          vfx_paint(field, palette, vfx_status_x((px - 12 + shiver).to_double(), sw, sh), vfx_status_y((py - 38).to_double(), ground, sw, sh), if s > n - 3 { 5 } else { 0 }, 4, if s > n - 3 { 80 } else { 0 })
          if s <= n - 3 { vfx_paint(field, palette, vfx_status_x((px - 12 + shiver).to_double(), sw, sh), vfx_status_y((py - 39).to_double(), ground, sw, sh), 3, 3, 0) }
        }
      }
    }
  } else {
    for i in 0..<18 {
      let q = stone[(i * 37 + seed.abs()) % stone.length()]
      let (mx, my, _up, tone) = q
      let age = time - 2.2
      let life = 1.1 + vfx_hash(i, seed + 70) * 0.4
      if age > life { continue }
      let dx = (mx - 13).to_double()
      let dy = (my - 16).to_double()
      let d = vfx_status_max(1.0, (dx * dx + dy * dy).sqrt())
      let sp = 35.0 + vfx_hash(i, seed + 71) * 75.0
      let x = dx / d * sp * vfx_status_travel(1.0, 0.0, 0.4, age)
      let y = dy / d * sp * 0.6 * vfx_status_travel(1.0, 0.0, 0.4, age) - (60.0 + vfx_hash(i, seed + 72) * 100.0) * age + 475.0 * age * age
      if y > 1.0 { continue }
      let sz = 1 + (vfx_hash(i, seed + 73) * 2.0).round().to_int()
      vfx_polygon(field, palette, FixedArray::from_array([vfx_status_x(x - sz.to_double(), sw, sh), vfx_status_y(y, ground, sw, sh), vfx_status_x(x + sz.to_double(), sw, sh), vfx_status_y(y - sz.to_double(), ground, sw, sh), vfx_status_x(x + sz.to_double(), sw, sh), vfx_status_y(y + sz.to_double(), ground, sw, sh), vfx_status_x(x - sz.to_double(), sw, sh), vfx_status_y(y + sz.to_double(), ground, sw, sh)]), 3, tone, 0)
    }
    for i in 0..<stone.length() {
      if vfx_hash(i, seed + 9) > 0.22 { continue }
      let q = stone[i]
      let age = time - 2.2
      let life = 0.9 + vfx_hash(i, seed + 74) * 0.5
      if age > life { continue }
      let dx = (q.0 - 13).to_double()
      let dy = (q.1 - 16).to_double()
      let d = vfx_status_max(1.0, (dx * dx + dy * dy).sqrt())
      let sp = 40.0 + vfx_hash(i, seed + 75) * 90.0
      let x = dx / d * sp * vfx_status_travel(1.0, 0.0, 0.5, age)
      let y = dy / d * sp * 0.6 * vfx_status_travel(1.0, 0.0, 0.5, age) - (40.0 + vfx_hash(i, seed + 76) * 100.0) * age + 475.0 * age * age
      if y < 1.0 { vfx_paint(field, palette, vfx_status_x(x, sw, sh), vfx_status_y(y, ground, sw, sh), 3, q.3, 0) }
    }
    for i in 0..<16 {
      let age = time - 2.2
      let life = 0.9 + vfx_hash(i, seed + 80) * 0.5
      if age > life { continue }
      let an = -1.5707963267948966 + (vfx_hash(i, seed + 81) - 0.5) * 2.8
      let sp = 50.0 + vfx_hash(i, seed + 82) * 70.0
      let x = @math.cos(an) * sp * age
      let y = -16.0 + @math.sin(an) * sp * age + 380.0 * age * age
      if y < 0.0 { vfx_status_line(field, palette, x, y, x - @math.cos(an) * 2.0, y - @math.sin(an) * 2.0, sw, ground, sh, 4, 4, 30) }
    }
  }
  for i in 0..<42 {
    let birth = vfx_hash(i, seed + 90) * 0.95
    let age = time - birth
    let life = 0.35 + vfx_hash(i, seed + 91) * 0.5
    if age < 0.0 || age > life { continue }
    let q = body[(i * 29) % body.length()]
    let side = if q.0 < 12 { -1.0 } else { 1.0 }
    let x = (q.0 - 12).to_double() + side * (15.0 + vfx_hash(i, seed + 92) * 45.0) * age
    let y = (q.1 - 38).to_double() - (30.0 + vfx_hash(i, seed + 93) * 60.0) * age + 475.0 * age * age
    if y < 0.5 { vfx_paint(field, palette, vfx_status_x(x, sw, sh), vfx_status_y(y, ground, sw, sh), 3, 2 + i % 2, 0) }
  }
  for i in 0..<12 {
    let age = time - (0.95 + vfx_hash(i, seed + 100) * 1.1)
    let life = 0.6 + vfx_hash(i, seed + 101) * 0.8
    if age < 0.0 || age > life { continue }
    let side = if i % 2 == 0 { -1.0 } else { 1.0 }
    let x = side * (2.0 + vfx_hash(i, seed + 102) * 20.0) + side * age * (20.0 + vfx_hash(i, seed + 103) * 40.0)
    let y = -1.0 - age * (4.0 + vfx_hash(i, seed + 104) * 12.0)
    vfx_status_disc(field, palette, x, y, 2.0 + age * 2.0, 2.0 + age * 2.0, sw, ground, sh, 0.35 * (1.0 - age / life), seed + i, 2, 1)
  }
  vfx_status_glow(field, 0.0, -19.0, 34.0, sw, ground, sh, if time >= 0.95 && time < 1.25 { 90 } else { 0 })
  if time >= 2.2 && time < 2.7 { vfx_status_glow(field, 0.0, -17.0, 46.0, sw, ground, sh, ((1.0 - (time - 2.2) / 0.5) * 180.0).to_int()) }}

fn vfx_status_rage(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let sw = 80
  let sh = 80
  let ground = 70.0
  vfx_scene_backdrop(field, palette, seed, 9, vfx_status_y(0.0, ground, sw, sh))
  let pulse = fn(at : Double, w : Double) -> Double { let d = vfx_wrap((time - at + 0.6) / 1.2) - 0.5; @math.exp(-@math.pow(d / w, 2.0)) }
  let beat = pulse(0.05, 0.06) + 0.65 * pulse(0.29, 0.06)
  let since = fn(at : Double) -> Double { vfx_wrap((time - at) / 1.2) * 1.2 }
  let shaking = since(0.03) < 0.13 || since(0.27) < 0.09
  for i in 0..<9 {
    let life = 0.7 + vfx_hash(i, seed + 2) * 0.4
    let age = vfx_wrap(time / 1.2 + vfx_hash(i, seed + 3)) * life
    if age > life { continue }
    let u = age / life
    let x0 = (vfx_hash(i, seed + 4) - 0.5) * 32.0
    let y = -28.0 + vfx_hash(i, seed + 5) * 30.0 - age * (14.0 + vfx_hash(i, seed + 6) * 8.0)
    let len = 6.0 + vfx_hash(i, seed + 7) * 5.0
    let ph = vfx_hash(i, seed + 8) * vfx_status_tau
    for d in 0..<len.round().to_int() { vfx_status_blend(field, palette, x0 - len * 0.5 + d.to_double(), y + (@math.sin(d.to_double() * 0.9 + ph + age * 12.0) * 0.8).round(), sw, ground, sh, @math.sin(3.141592653589793 * u) * 0.55 * (1.0 - (d.to_double() / len - 0.5).abs() * 1.4), seed + i + d, if d % 3 == 0 { 0 } else { 1 }, 1, 0) }
  }
  vfx_status_glow(field, 0.0, 0.5, 28.0, sw, ground, sh, ((0.2 + 0.3 * beat) * 255.0).to_int())
  let stamp = @math.exp(-since(0.05) / 0.18)
  for path in 0..<4 {
    let dir = if path % 2 == 0 { -1.0 } else { 1.0 }
    let mut x = if path < 2 { -5.0 + path.to_double() * 2.0 } else { 5.0 }
    let mut y = 0.5
    let n = 5 + (vfx_hash(path, seed * 31 + 7) * 5.0).floor().to_int()
    for i in 1..=n {
      let x0 = x
      let y0 = y
      x += dir * (1.2 + vfx_hash(path * 31 + i, seed + 11) * 1.2)
      y = vfx_clamp(y + (vfx_hash(path * 31 + i, seed + 12) - 0.5) * 1.8, 0.0, 2.5)
      let heat = 0.25 + 0.75 * stamp
      let far = i.to_double() / n.to_double()
      vfx_status_line(field, palette, x0, y0, x, y, sw, ground, sh, 2, if heat * (1.0 - far * 0.6) > 0.6 { 4 } else if heat * (1.0 - far * 0.5) > 0.35 { 3 } else { 1 }, 0)
      if i % 2 == 1 { vfx_status_glow(field, x, y, 4.0, sw, ground, sh, (0.25 * heat * (1.0 - far * 0.5) * 255.0).to_int()) }
    }
  }
  let dx = if shaking { if (time * 60.0).floor().to_int() % 2 == 1 { 1 } else { -1 } } else { 0 }
  let dy = if shaking && since(0.03) < 0.06 { -1 } else { 0 }
  vfx_status_body(field, palette, sw, ground, sh, fn(mx : Int32, my : Int32, x : Int32, y : Int32) -> Unit {
    let tone = vfx_status_tone(vfx_status_mask()[my * 24 + mx])
    if tone >= 3 || shaking { vfx_paint(field, palette, x + dx, y + dy, if tone >= 3 { 3 } else { 1 }, if tone >= 3 { 3 } else { tone }, 0) }
  })
  for eye in [(13, 3), (15, 3)] {
    let ex = vfx_status_x((eye.0 - 12).to_double(), sw, sh) + dx
    let ey = vfx_status_y((eye.1 - 38).to_double(), ground, sw, sh) + dy
    for j in 0..<2 { vfx_paint(field, palette, ex + j, ey + j, 5, if j == 0 { 4 } else { 3 }, 100) }
    vfx_status_glow(field, eye.0.to_double() - 11.5, eye.1.to_double() - 37.0, 5.0, sw, ground, sh, ((0.35 + 0.35 * beat) * 255.0).to_int())
  }
  let big = pulse(0.07, 0.05) > 0.35 || pulse(0.31, 0.04) > 0.6
  let mark = if big { FixedArray::from_array(["...#.#...", "...#.#...", "..##.##..", "###...###", ".........", "###...###", "..##.##..", "...#.#...", "...#.#..."]) } else { FixedArray::from_array(["..#.#..", "..#.#..", "##...##", ".......", "##...##", "..#.#..", "..#.#.."]) }
  let mx = 80.0 * 0.86 + dx.to_double()
  let my = -35.0 + dy.to_double()
  vfx_status_icon_rows(field, palette, mark, 1, 5, mx, my, sw, ground, sh, 3, 1.0, seed)
  vfx_status_glow(field, mx, my, 8.0, sw, ground, sh, ((0.25 + 0.4 * beat) * 255.0).to_int())
  for event in [(0.09, 7, 1.0), (0.33, 4, 0.75)] {
    for side in [-1, 1] {
      for i in 0..<event.1 {
        let age = since(event.0 + i.to_double() * 0.016)
        let life = 0.22 + 0.12 * vfx_hash(i, side * 13 + seed + 3)
        if age >= life { continue }
        let u = age / life
        let an = -1.5707963267948966 + side.to_double() * (0.5 + 0.2 * vfx_hash(i, side * 13 + seed + 5))
        let sp = (90.0 + 40.0 * vfx_hash(i, side * 13 + seed + 7)) * event.2
        let x = side.to_double() * 24.0 * 0.36 + @math.cos(an) * vfx_status_travel(sp, 0.0, 7.0, age)
        let y = -35.0 + @math.sin(an) * vfx_status_travel(sp, 0.0, 7.0, age) - 8.0 * age
        let rad = (1.0 + 3.2 * u.sqrt()) * (0.8 + 0.4 * vfx_hash(i, side * 13 + seed + 9))
        let k = vfx_clamp(u * 12.0, 0.0, 1.0) * (1.0 - u) * (1.0 - u)
        vfx_status_disc(field, palette, x, y, rad, rad, sw, ground, sh, 0.7 * k, seed + i + side, 4, 4)
        vfx_status_disc(field, palette, x - rad * 0.2, y - rad * 0.25, rad * 0.6, rad * 0.6, sw, ground, sh, 0.6 * k, seed + i + side + 1, 5, 4)
      }
    }
  }
  for event in [(0.05, 8, 7.0), (0.29, 6, 5.0)] {
    let age = since(event.0)
    if age > 0.2 { continue }
    let k = age / 0.2
    for i in 0..<event.1 {
      let an = -1.5707963267948966 + ((i.to_double() + 0.5) / event.1.to_double() - 0.5) * 4.4
      let ca = @math.cos(an)
      let sa = @math.sin(an)
      for j in 0..<3 {
        let r0 = 15.0 + 6.0 * k
        let r = r0 + j.to_double() / 3.0 * event.2
        let off = if j % 2 == 1 { 1.3 } else { -0.4 }
        let x = ca * r - sa * off
        let y = -26.0 + sa * r + ca * off
        if j == 0 { vfx_paint(field, palette, vfx_status_x(x, sw, sh), vfx_status_y(y, ground, sw, sh), 3, if j > 1 { 4 } else { 3 }, 0) }
        else { vfx_status_line(field, palette, x, y, ca * (r + event.2 / 3.0) - sa * (if j % 2 == 1 { -0.4 } else { 1.3 }), -26.0 + sa * (r + event.2 / 3.0) + ca * (if j % 2 == 1 { -0.4 } else { 1.3 }), sw, ground, sh, 3, 3, 0) }
      }
    }
  }
  let st = since(0.05)
  for i in 0..<10 {
    let life = 0.5 + vfx_hash(i, seed + 11) * 0.5
    let age = st - 0.02 * vfx_hash(i, seed + 12)
    if age < 0.0 || age > life { continue }
    let x = (vfx_hash(i, seed + 13) - 0.5) * 30.0 + @math.sin(age * 9.0 + i.to_double()) * 1.5 * age
    let y = -1.0 + vfx_status_travel(-(40.0 + 50.0 * vfx_hash(i, seed + 14)), -20.0, 1.6, age)
    if y < 0.0 { vfx_paint(field, palette, vfx_status_x(x, sw, sh), vfx_status_y(y, ground, sw, sh), 2, if age / life > 0.5 { 1 } else { 3 }, 20) }
  }
  for i in 0..<12 {
    let vx = (vfx_hash(i, seed + 21) - 0.5) * 90.0
    let vy = -(40.0 + 70.0 * vfx_hash(i, seed + 22))
    let x = (vfx_hash(i, seed + 23) - 0.5) * 18.0 + vx * st
    let y = -1.0 + vy * st + 380.0 * st * st
    if st <= 0.6 && y < 0.0 { vfx_paint(field, palette, vfx_status_x(x, sw, sh), vfx_status_y(y, ground, sw, sh), 1, 2, 0) }
  }
  vfx_status_glow(field, 0.0, -28.0, 26.0, sw, ground, sh, ((0.12 + 0.4 * beat) * 255.0).to_int())}
