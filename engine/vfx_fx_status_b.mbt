///| Status recipes, part B: cursed, frozen and poisoned body auras.
fn vfx_status_cursed_reach(x : Int32, time : Double, seed : Int32) -> Double {
  let tide = 0.3 + 0.12 * @math.sin(time / 2.4 * vfx_status_tau)
  tide + 0.13 * vfx_status_fbm(x.to_double() * 0.35, time / 2.4 * 4.0, 0, 4, seed, 2)
}

fn vfx_status_cursed_trails(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, seed : Int32, front : Bool) -> Unit {
  let sw = 64
  let sh = 84
  let ground = 76.0
  let spots : FixedArray[(Double, Int32)] = FixedArray::from_array([(0.12, -1), (0.10, 1), (0.50, -1), (0.48, 1)])
  for j in 0..<4{
    if (j % 2 == 0) != front { continue }
    let (l, r) = vfx_status_row(spots[j].1, spots[j].0)
    let x0 = if spots[j].1 < 0 { l.to_double() - 12.0 } else { r.to_double() - 11.0 }
    let y0 = (38.0 * spots[j].0).round() - 38.0
    for i in 0..<18{
      let age = vfx_wrap((time - i.to_double() / 18.0 * 2.4 - j.to_double() * 0.37) / 2.4) * 2.4
      let u = age / 1.6
      if u >= 1.0 { continue }
      let tb = time - age
      let sway = @math.sin(tb / 2.4 * vfx_status_tau * 2.0 + j.to_double() * 1.7) * 4.0 * vfx_clamp(u * 1.6, 0.0, 1.0)
      let x = x0 + spots[j].1.to_double() * u * 7.0 + sway + (vfx_hash(i, j * 100 + 70) - 0.5) * 2.5 * u
      let y = y0 - age * 19.0 - 5.0 * u * u
      let rad = (1.3 + 3.6 * (1.0 - @math.pow(1.0 - u, 3.0))) * (0.7 + 0.6 * vfx_hash(i, j * 100 + 72))
      let k = vfx_smooth(u / 0.12) * (1.0 - vfx_smooth((u - 0.45) / 0.55)) * (if front { 0.5 } else { 0.62 })
      let c = if vfx_hash(i, j * 100 + 71) < 0.5 { 3 } else { 2 }
      vfx_status_disc(field, palette, x, y, rad * 1.08, rad * 1.08, sw, ground, sh, k * 0.4, seed + i + j * 31, c, if u > 0.5 { 1 } else { 2 })
      vfx_status_disc(field, palette, x + rad * 0.05, y + rad * 0.08, rad * 0.76, rad * 0.76, sw, ground, sh, k * 0.55, seed + i + j * 31 + 1, c, if u > 0.5 { 1 } else { 2 })
      vfx_status_disc(field, palette, x - rad * 0.22, y - rad * 0.3, rad * 0.48, rad * 0.48, sw, ground, sh, k * 0.38 * (1.0 - u * 0.6), seed + i + j * 31 + 2, 4, 3)
      if i % 3 == 0 { vfx_status_glow(field, x, y, rad * 1.6, sw, ground, sh, (0.08 * k * 255.0).to_int()) }
    }
  }}

fn vfx_status_cursed(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let sw = 64
  let sh = 84
  let ground = 76.0
  vfx_scene_backdrop(field, palette, seed, 4, vfx_status_y(0.0, ground, sw, sh))
  let (fl, fr) = vfx_status_row(-1, 1.0)
  let cx = (fl.to_double() + fr.to_double() + 1.0) * 0.5 - 12.0
  let rx = (fr.to_double() - fl.to_double()) * 0.5 + 7.0 + 2.0 * @math.sin(time / 2.4 * vfx_status_tau)
  for x in ((cx - rx - 1.0).floor().to_int())..=((cx + rx + 1.0).ceil().to_int()){
    let q = (x.to_double() + 0.5 - cx).abs() / rx
    let n = vfx_hash(x, 31)
    if q > 1.0 + n * 0.12 { continue }
    vfx_paint(field, palette, vfx_status_x(x.to_double(), sw, sh), vfx_status_y(0.0, ground, sw, sh), if q > 0.8 { 3 } else if n < 0.2 { 2 } else { 1 }, if q > 0.8 { 3 } else { 2 }, 0)
    if q < 0.85 { vfx_paint(field, palette, vfx_status_x(x.to_double(), sw, sh), vfx_status_y(1.0, ground, sw, sh), 0, 1, 0) }
    if q < 0.55 && n < 0.7 { vfx_paint(field, palette, vfx_status_x(x.to_double(), sw, sh), vfx_status_y(2.0, ground, sw, sh), 0, 1, 0) }
  }
  vfx_status_glow(field, cx, 0.0, rx + 6.0, sw, ground, sh, 50)
  vfx_status_cursed_trails(field, palette, time, seed, false)
  vfx_status_actor(field, palette, sw, ground, sh, 3)
  vfx_status_body(field, palette, sw, ground, sh, fn(mx : Int32, my : Int32, x : Int32, y : Int32) -> Unit {
    let up = 1.0 - (my.to_double() + 0.5) / 38.0
    let lv = vfx_status_cursed_reach(mx, time, seed)
    if up > lv + 0.035 { return }
    let tone = vfx_status_tone(vfx_status_mask()[my * 24 + mx])
    if up > lv - 0.02 { vfx_paint(field, palette, x, y, 4, 4, 90) }
    else if up > lv - 0.06 { vfx_paint(field, palette, x, y, 3, 3, 35) }
    else { vfx_paint(field, palette, x, y, if tone > 2 { 2 } else { 0 }, if tone > 2 { 2 } else { 1 }, 0) }
  })
  for mx in 0..<24{
    let my = ((1.0 - vfx_status_cursed_reach(mx, time, seed)) * 38.0).floor().to_int()
    if vfx_status_on(mx, my) { vfx_status_glow(field, (mx - 12).to_double(), (my - 38).to_double(), 4.0, sw, ground, sh, 35) }
  }
  for eye in [(13, 3), (15, 3)] {
    for dy in 0..<2 { vfx_paint(field, palette, vfx_status_x((eye.0 - 12).to_double(), sw, sh), vfx_status_y((eye.1 + dy - 38).to_double(), ground, sw, sh), 5, if dy == 0 { 4 } else { 3 }, 100) }
    vfx_status_glow(field, eye.0.to_double() - 11.5, eye.1.to_double() - 36.5, 5.0, sw, ground, sh, 100)
  }
  vfx_status_cursed_trails(field, palette, time, seed, true)
  if time >= 0.5 && time < 2.1 {
    let glitch = if time < 0.75 { 1.0 - (time - 0.5) / 0.25 } else if time > 1.85 { (time - 1.85) / 0.25 } else { 0.0 }
    let f = (time * 30.0).floor().to_int()
    if glitch < 0.15 || vfx_hash(f, seed + 3) > glitch * 0.6 {
      let skull = FixedArray::from_array(["...#####...", ".#########.", "###########", "##eee#eee##", "##eEe#eEe##", "##eee#eee##", "#####.#####", ".####.####.", "..#######..", "..#.#.#.#..", "...#####..."])
      let y = -50.0 + @math.sin(time / 2.4 * vfx_status_tau * 2.0) * 1.2
      if glitch > 0.0 {
        vfx_status_icon_rows(field, palette, skull, 1, 7, -2.0, y, sw, ground, sh, 2, 0.7 * glitch, seed + f)
        vfx_status_icon_rows(field, palette, skull, 1, 7, 2.0, y, sw, ground, sh, 4, 0.5 * glitch, seed + f + 1)
      }
      vfx_status_icon_rows(field, palette, skull, 1, 8, 0.0, y, sw, ground, sh, 3, 1.0, seed + f + 2)
      for ex in [-3.0, 3.0] { vfx_status_glow(field, ex, y - 1.0, 5.0, sw, ground, sh, 150) }
      for row in 0..<11 {
        let shift = if glitch > 0.0 && vfx_hash(f, (row >> 1) * 100 + 7) < glitch * 0.8 { ((vfx_hash(f, row * 100 + 9) - 0.5) * 6.0 * glitch).round().to_int() } else { 0 }
        for col in 0..<11 {
          let ch = skull[row].to_array()[col]
          if ch.to_int() == 46 { continue }
          if ch.to_int() == 101 || ch.to_int() == 69 { vfx_paint(field, palette, vfx_status_x(col.to_double() - 5.0 + shift.to_double(), sw, sh), vfx_status_y(y + row.to_double() - 5.0, ground, sw, sh), 0, 0, 0) }
        }
      }
      if glitch > 0.1 {
        for k in 0..<3 {
          let ly = y - 5.0 + (vfx_hash(f, k * 100 + 11) * 11.0).floor()
          let lx = ((vfx_hash(f, k * 100 + 12) - 0.5) * 10.0).round()
          let len = 3.0 + (vfx_hash(f, k * 100 + 13) * 8.0).floor()
          vfx_status_line(field, palette, lx - len * 0.5, ly, lx + len * 0.5, ly, sw, ground, sh, if k % 2 == 1 { 4 } else { 3 }, 3, 0)
        }
      }
    }
  }
  vfx_status_glow(field, 0.0, -38.0 + 38.0 * (1.0 - (0.3 + 0.12 * @math.sin(time / 2.4 * vfx_status_tau))), 24.0, sw, ground, sh, 50)}

fn vfx_status_frozen_best(hangs : Array[(Int32, Int32, Int32)], lo : Int32, hi : Int32, left : Bool, reverse : Bool) -> (Int32, Int32, Int32) {
  let mut best = (-1, -1, -1)
  for h in hangs {
    let (x, y, _c) = h
    if y < lo || y >= hi || (if left { x >= 12 } else { x < 12 }) { continue }
    if best.0 < 0 || (if reverse { x > best.0 } else { x < best.0 }) { best = h }
  }
  best
}

fn vfx_status_frozen(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let sw = 72
  let sh = 64
  let ground = 54.0
  vfx_scene_backdrop(field, palette, seed, 5, vfx_status_y(0.0, ground, sw, sh))
  let reach = 13.0 + 3.5 * @math.sin(time / 2.0 * vfx_status_tau)
  for x in (-(reach.ceil().to_int()) - 1)..=(reach.to_int() + 1) {
    let q = (x.to_double() + 0.5).abs() / reach
    let h = vfx_hash(x, seed + 17)
    if q > 1.0 + h * 0.15 { continue }
    let tw = @math.sin(time / 2.0 * vfx_status_tau * 2.0 + vfx_hash(x, seed + 3) * vfx_status_tau) > 0.94
    vfx_paint(field, palette, vfx_status_x(x.to_double(), sw, sh), vfx_status_y(0.0, ground, sw, sh), 5, if tw || h < 0.3 { 4 } else if q > 0.85 { 3 } else { 2 }, 0)
    if h < 0.3 { vfx_paint(field, palette, vfx_status_x(x.to_double(), sw, sh), vfx_status_y(-1.0, ground, sw, sh), 4, 4, 20) }
    for j in 1..=(1 + (2.0 * (1.0 - q * q)).round().to_int()) { vfx_status_blend(field, palette, x.to_double(), j.to_double(), sw, ground, sh, (1.05 - j.to_double() / 4.0) * 0.85, seed + x + j, if j == 1 { 4 } else { 3 }, 3, 0) }
  }
  vfx_status_glow(field, 0.0, 0.5, 24.0, sw, ground, sh, 60)
  let ph = time % 1.0
  let shake = if ph < 0.22 { if (time * 50.0).floor().to_int() % 2 == 1 { 1 } else { -1 } } else { 0 }
  let ferns : Array[(Int32, Int32, Double)] = []
  let mut roots = 0
  for my in 8..<32 {
    for mx in 0..<24 {
      if roots >= 6 { continue }
      if vfx_status_on(mx, my) && (!vfx_status_on(mx - 1, my) || !vfx_status_on(mx + 1, my)) {
        roots += 1
        let dir = if !vfx_status_on(mx - 1, my) { -1.0 } else { 1.0 }
        let mut x = mx.to_double()
        let mut y = my.to_double()
        let mut ang = if dir < 0.0 { -0.5 } else { 3.641592653589793 }
        ang += (vfx_hash(mx, my * 31 + seed) - 0.5) * 0.8
        for s in 0..<9 {
          x += @math.cos(ang) * 1.1
          y += @math.sin(ang) * 1.1
          let px = x.round().to_int()
          let py = y.round().to_int()
          if !vfx_status_on(px, py) { continue }
          ferns.push((px, py, s.to_double() / 9.0))
          if s % 2 == 1 {
            for side in [-1, 1] {
              let ba = ang + side.to_double() * 1.05
              let len = 1 + ((vfx_hash(s, mx * 31 + my) * 2.0).round().to_int())
              for k in 1..=len {
                let bx = (x + @math.cos(ba) * k.to_double()).round().to_int()
                let by = (y + @math.sin(ba) * k.to_double()).round().to_int()
                if vfx_status_on(bx, by) { ferns.push((bx, by, (s.to_double() + k.to_double() * 0.6) / 9.0)) }
              }
            }
          }
          ang += (vfx_hash(s, mx * 17 + my + seed) - 0.5) * 0.5
        }
      }
    }
  }
  vfx_status_body(field, palette, sw, ground, sh, fn(mx : Int32, my : Int32, x : Int32, y : Int32) -> Unit {
    let tone = vfx_status_tone(vfx_status_mask()[my * 24 + mx])
    let rim = !vfx_status_on(mx - 1, my) || !vfx_status_on(mx, my - 1) || !vfx_status_on(mx + 1, my)
    let ice = if tone < 2 { 1 } else if tone < 4 { 2 } else { 3 }
    if rim && tone < 2 { vfx_paint(field, palette, x + shake, y, if my < 19 || !vfx_status_on(mx - 1, my) { 4 } else { 2 }, 3, 25) }
    else { vfx_paint(field, palette, x + shake, y, 3, ice, 0) }
  })
  let grow = 0.2 + 0.65 * vfx_smooth((ph - 0.05) / 0.9)
  for f in ferns {
    let (mx, my, u) = f
    if u < grow { vfx_paint(field, palette, vfx_status_x((mx - 12 + shake).to_double(), sw, sh), vfx_status_y((my - 38).to_double(), ground, sw, sh), if u > grow - 0.1 { 5 } else if vfx_hash(mx, my * 31 + seed + 5) < 0.5 { 4 } else { 3 }, 4, 20) }
  }
  for my in 0..<23 {
    for mx in 0..<24 {
      if !vfx_status_on(mx, my) || vfx_status_on(mx, my - 1) { continue }
      vfx_paint(field, palette, vfx_status_x((mx - 12 + shake).to_double(), sw, sh), vfx_status_y((my - 39).to_double(), ground, sw, sh), 5, 4, 35)
      if vfx_hash(mx, seed + 3) < 0.45 { vfx_paint(field, palette, vfx_status_x((mx - 12 + shake).to_double(), sw, sh), vfx_status_y((my - 40).to_double(), ground, sw, sh), 4, 4, 20) }
    }
  }
  let hangs : Array[(Int32, Int32, Int32)] = []
  for my in 5..<28 {
    for mx in 0..<24 {
      if !vfx_status_on(mx, my) || vfx_status_on(mx, my + 1) || !vfx_status_on(mx, my - 1) { continue }
      let mut clear = 0
      while clear < 7 && my + 1 + clear < 38 && !vfx_status_on(mx, my + 1 + clear) { clear += 1 }
      if clear >= 4 { hangs.push((mx, my + 1, clear)) }
    }
  }
  let picks = [vfx_status_frozen_best(hangs, 0, 14, true, false), vfx_status_frozen_best(hangs, 0, 14, false, true), vfx_status_frozen_best(hangs, 14, 19, true, true), vfx_status_frozen_best(hangs, 14, 19, false, false), vfx_status_frozen_best(hangs, 19, 38, true, false), vfx_status_frozen_best(hangs, 19, 38, false, true)]
  for i in 0..<picks.length() {
    let ic = picks[i]
    if ic.0 < 0 { continue }
    let per = if i % 2 == 1 { 1.0 } else { 2.0 }
    let u = vfx_wrap(time / per + vfx_hash(i, seed + 40))
    let len = (3.0 + vfx_hash(i, seed + 41) * 2.5) * (0.55 + 0.45 * vfx_smooth(u / 0.7))
    let x = vfx_status_x((ic.0 - 12 + shake).to_double(), sw, sh)
    let y0 = vfx_status_y((ic.1 - 38).to_double(), ground, sw, sh)
    for j in 0..<len.round().to_int() {
      let v = j.to_double() / len
      vfx_paint(field, palette, x, y0 + j, if v > 0.75 { 5 } else if v < 0.3 { 4 } else { 3 }, 4, 30)
      if v < 0.5 { vfx_paint(field, palette, x + 1, y0 + j, 2, 3, 0) }
    }
    if u > 0.7 && u < 0.86 { vfx_paint(field, palette, x, y0 + len.round().to_int(), 4, 4, 20) }
    else if u >= 0.86 {
      let f = (u - 0.86) * per
      let y = y0.to_double() + len + 380.0 * f * f
      if y < -1.0 { vfx_paint(field, palette, x, y.round().to_int(), 4, 4, 0); vfx_paint(field, palette, x, y.round().to_int() - 1, 3, 4, 0) }
    }
  }
  for i in 0..<4 {
    let age = ph - 0.35 - i.to_double() * 0.05
    if age < 0.0 || age > 0.65 { continue }
    let u = age / 0.65
    let x = 1.0 + vfx_status_travel(16.0, 0.0, 2.2, age) + i.to_double()
    let y = -26.0 - vfx_status_travel(6.0, 3.0, 1.0, age) - i.to_double() * 0.5
    let rad = 0.8 + 2.4 * u.sqrt()
    vfx_status_disc(field, palette, x, y, rad, rad, sw, ground, sh, 0.5 * (1.0 - u) * vfx_clamp(u * 8.0, 0.0, 1.0), seed + i, 4, 4)
    vfx_status_disc(field, palette, x - rad * 0.2, y - rad * 0.3, rad * 0.5, rad * 0.5, sw, ground, sh, 0.4 * (1.0 - u), seed + i + 1, 5, 4)
  }
  for i in 0..<9 {
    let life = 1.2 + vfx_hash(i, seed + 2) * 0.6
    let age = vfx_wrap(time / 2.0 + vfx_hash(i, seed + 3)) * life
    if age > life { continue }
    let x = (vfx_hash(i, seed + 4) - 0.5) * 28.0 + @math.sin(age * 3.0 + vfx_hash(i, seed + 5) * vfx_status_tau) * 1.5
    let y = -54.0 + age * 14.0
    if y > 2.0 { continue }
    vfx_status_blend(field, palette, x, y, sw, ground, sh, vfx_clamp(age * 4.0, 0.0, 1.0), seed + i, if vfx_hash(i, seed + 6) < 0.5 { 5 } else { 4 }, 4, 0)
  }
  if ph < 0.5 {
    for i in 0..<8 {
      let side = if i % 2 == 1 { 1.0 } else { -1.0 }
      let vx = side * (20.0 + 30.0 * vfx_hash(i, seed + 4))
      let vy = -(20.0 + 30.0 * vfx_hash(i, seed + 5))
      let x = side * (6.0 + 6.0 * vfx_hash(i, seed + 6)) + vx * ph
      let y = 3.0 * vfx_hash(i, seed + 7) + vy * ph + 150.0 * ph * ph
      vfx_status_blend(field, palette, x, y, sw, ground, sh, 1.2 - ph * 2.0, seed + i, if i % 3 == 0 { 5 } else { 4 }, 4, 0)
    }
  }
  vfx_status_glow(field, 0.0, -21.0, 30.0, sw, ground, sh, 50 + (0.12 * @math.exp(-ph / 0.2) * 255.0).to_int())
}

fn vfx_status_poisoned_veins(seed : Int32) -> Array[(Int32, Int32, Double)] {
  let (wx, wy) = vfx_status_row(1, 0.6)
  let out : Array[(Int32, Int32, Double)] = []
  for i in 0..<4 {
    let mut x = (wx - 1).to_double()
    let mut y = wy.to_double()
    let mut ang = 3.141592653589793 + (i.to_double() / 4.0 - 0.45) * 2.2
    for s in 0..<11 {
      ang += (vfx_hash(i * 31 + s, seed + 3) - 0.5)
      x += @math.cos(ang)
      y += @math.sin(ang)
      let px = x.round().to_int()
      let py = y.round().to_int()
      if vfx_status_on(px, py) { out.push((px, py, s.to_double() / 11.0)) }
    }
  }
  out
}

fn vfx_status_poisoned(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let sw = 72
  let sh = 64
  let ground = 54.0
  vfx_scene_backdrop(field, palette, seed, 8, vfx_status_y(0.0, ground, sw, sh))
  let ph = time % 0.8
  let tick = (time / 0.8).floor().to_int() % 2
  let k = ph / 0.55
  if k < 1.0 {
    let rr = 5.0 + 22.0 * k.sqrt()
    for x in -rr.round().to_int()..=rr.round().to_int() {
      let q = x.to_double() / rr
      if q * q <= 1.0 && x < 0 { vfx_status_blend(field, palette, x.to_double(), 0.0, sw, ground, sh, (1.0 - k) * 0.6, seed + x, 3, 2, 0) }
    }
  }
  vfx_status_glow(field, 0.0, 0.5, 24.0, sw, ground, sh, ((0.14 + 0.2 * @math.exp(-ph / 0.2)) * 255.0).to_int())
  let veins = vfx_status_poisoned_veins(seed)
  vfx_status_body(field, palette, sw, ground, sh, fn(mx : Int32, my : Int32, x : Int32, y : Int32) -> Unit {
    let lean = (1.3 * @math.sin(time / 1.6 * vfx_status_tau) * (1.0 - my.to_double() / 38.0)).round().to_int()
    let wob = if ph < 0.12 { (@math.sin(my.to_double() * 0.42 + ph * 40.0) * @math.sin(ph / 0.12 * 3.141592653589793)).round().to_int() } else { 0 }
    let wave = 0.5 + 0.5 * @math.sin(vfx_status_tau * (my.to_double() / 38.0 * 1.6 + time / 1.6 * 2.0))
    let tone = vfx_status_tone(vfx_status_mask()[my * 24 + mx])
    let stop = if wave > 0.85 && tone > 2 { 4 } else if tone < 2 { 1 } else if tone < 4 { 2 } else { 3 }
    vfx_paint(field, palette, x + lean + wob, y, 1 + tone % 3, stop, 0)
  })
  let grow = vfx_smooth(time / 0.88) * (1.0 - vfx_smooth((time - 0.992) / 0.608)) * 1.15
  for v in veins {
    let (mx, my, u) = v
    if u < grow {
      let lean = (1.3 * @math.sin(time / 1.6 * vfx_status_tau) * (1.0 - my.to_double() / 38.0)).round().to_int()
      vfx_paint(field, palette, vfx_status_x((mx - 12).to_double(), sw, sh) + lean, vfx_status_y((my - 38).to_double(), ground, sw, sh), if u > grow - 0.12 { 1 } else { 0 }, if u > grow - 0.12 { 2 } else { 0 }, 0)
    }
  }
  let (wx, wy) = vfx_status_row(1, 0.6)
  vfx_paint(field, palette, vfx_status_x((wx - 12).to_double(), sw, sh), vfx_status_y((wy - 38).to_double(), ground, sw, sh), 4, 4, 70)
  for b in 0..<6 {
    let group = if b < 3 { 0 } else { 1 }
    if group != tick { continue }
    let mut mx = 0
    let mut my = 0
    let mut found = false
    for my0 in 5..<37 {
      for mx0 in 0..<23 {
        if !found && vfx_status_on(mx0, my0) && vfx_status_on(mx0 - 1, my0) && vfx_status_on(mx0 + 1, my0) && vfx_status_on(mx0, my0 - 1) && vfx_hash(mx0, my0 * 37 + seed + b) > 0.82 { mx = mx0; my = my0; found = true }
      }
    }
    if !found { continue }
    let lean = (1.3 * @math.sin(time / 1.6 * vfx_status_tau) * (1.0 - my.to_double() / 38.0)).round().to_int()
    let x = vfx_status_x((mx - 12).to_double(), sw, sh) + lean
    let y = vfx_status_y((my - 38).to_double(), ground, sw, sh)
    let r = 1.1 + vfx_hash(b, seed + 9) * 0.7
    if ph <= 0.38 {
      let grow2 = vfx_clamp(ph / 0.16, 0.0, 1.0)
      vfx_ring(field, palette, x, y, (r + 0.6) * grow2, 1.0, seed + b, 2, 2)
      vfx_disc(field, palette, x, y, r * grow2, 1.0, seed + b + 1, 3, 3)
      if grow2 > 0.5 { vfx_paint(field, palette, x, y - 1, 5, 4, 70) }
    } else if ph < 0.56 {
      let q = (ph - 0.38) / 0.18
      for j in 0..<6 {
        let an = j.to_double() / 6.0 * vfx_status_tau + mx.to_double()
        let d = r + 0.5 + q * 3.5
        vfx_status_blend(field, palette, (mx - 12).to_double() + @math.cos(an) * d, (my - 38).to_double() + @math.sin(an) * d - q * 2.0, sw, ground, sh, 1.2 - q, seed + b + j, if j % 2 == 1 { 4 } else { 3 }, 3, 0)
      }
    }
  }
  let sweat : FixedArray[(Int32, Int32)] = FixedArray::from_array([(12, 2), (16, 2), (1, 27), (22, 26)])
  for i in 0..<sweat.length() {
    let (sx, sy) = sweat[i]
    let per = 0.8
    let age = vfx_wrap((time - i.to_double() * 0.37) / per) * per
    let lean = (1.3 * @math.sin(time / 1.6 * vfx_status_tau) * (1.0 - sy.to_double() / 38.0)).round().to_int()
    let x = vfx_status_x(sx.to_double() - 11.5, sw, sh) + lean
    let y0 = vfx_status_y((sy - 38).to_double(), ground, sw, sh)
    if age < 0.35 {
      let run = (age / 0.35 * 2.0).round().to_int()
      vfx_paint(field, palette, x, y0 + run, 4, 4, 30)
      if age > 0.175 { vfx_paint(field, palette, x, y0 + run - 1, 3, 3, 0) }
    } else {
      let f = age - 0.35
      let fall_h = vfx_status_max(1.0, -1.0 - (y0.to_double() + 2.0) * 64.0 / 120.0)
      let tf = (2.0 * fall_h / 760.0).sqrt()
      if f < tf {
        let y = y0.to_double() + 2.0 + 380.0 * f * f
        vfx_line(field, palette, x, (y - vfx_status_min(3.0, 760.0 * f * 0.012)).round().to_int(), x, y.round().to_int(), 3, 3, 0)
        vfx_paint(field, palette, x, y.round().to_int(), 4, 4, 30)
      } else {
        let h = f - tf
        if h <= 0.4 {
          let q = h / 0.4
          vfx_status_line(field, palette, (sx - 12).to_double() - 1.0 - q * 2.0, -1.0, (sx - 12).to_double() + 1.0 + q * 2.0, -1.0, sw, ground, sh, 4, if q < 0.4 { 3 } else { 2 }, 0)
          vfx_status_disc(field, palette, (sx - 12).to_double() + @math.sin(q * 6.0) * 1.5, -3.0 - q * 6.0, 1.0 + q * 1.5, 1.0 + q * 1.5, sw, ground, sh, 0.35 * (1.0 - q), seed + i, 3, 3)
        }
      }
    }
  }
  if k < 1.0 {
    let rr = 5.0 + 22.0 * k.sqrt()
    for x in -rr.round().to_int()..=rr.round().to_int() {
      let q = x.to_double() / rr
      if q * q <= 1.0 && x >= 0 { vfx_status_blend(field, palette, x.to_double(), 0.0, sw, ground, sh, (1.0 - k) * 0.6, seed + x, 3, 2, 0) }
    }
  }
  vfx_status_glow(field, 0.0, -21.0, 26.0, sw, ground, sh, ((0.14 + 0.2 * @math.exp(-ph / 0.18)) * 255.0).to_int())
}
