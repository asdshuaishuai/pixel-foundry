///| Nature recipes, part E: tornado, toxic puddle and vine whip.
fn vfx_nature_tornado(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let sw = 196
  let sh = 168
  let ground = 152.0
  vfx_scene_backdrop(field, palette, seed, 10, vfx_nature_y(0.0, ground, sw, sh))
  let fh = 112.0
  let ph = vfx_nature_tau * time / 2.0
  let ax = fn(u : Double) -> Double { 8.5 * @math.sin(ph - 2.6 * u) * (0.2 + 0.8 * u) + 3.0 * @math.sin(2.0 * ph + 1.3 - 4.5 * u) * u }
  let rad = fn(u : Double) -> Double { 3.0 + 20.0 * @math.pow(u, 1.5) + 17.0 * @math.pow(vfx_nature_smooth(0.78, 1.0, u), 2.0) }
  let flash = (1.0 - (vfx_wrap(time / 2.0) - 0.62).abs() / 0.025).max(0.0) + 0.6 * (1.0 - (vfx_wrap(time / 2.0) - 0.69).abs() / 0.015).max(0.0)
  let body = fn() -> Unit {
    for y in (-fh.ceil().to_int() + 2)..=0{
      let u = -y.to_double() / fh
      let cx = ax(u)
      let r = rad(u)
      let kk = 2 + (if vfx_hash(y, seed) < 0.35 { 1 } else { 0 })
      let rot = vfx_nature_tau * kk.to_double() * time / 2.0
      let fade = vfx_clamp(u * 8.0 + 0.25, 0.0, 1.0) * (1.0 - vfx_nature_smooth(0.9, 1.02, u))
      for x in ((cx - r).floor().to_int())..=((cx + r).ceil().to_int()){
        let c = (x.to_double() + 0.5 - cx) / r
        if c.abs() > 1.0 { continue }
        let n = vfx_nature_tile((@math.acos(c) + rot) * 6.0 / vfx_nature_tau, y.to_double() * 0.34, 6, 0, seed)
        let v = -c * 0.55 + 0.15 + n * 0.55
        let mut stop = if v > 0.6 { 4 } else if v > 0.28 { 3 } else if v > -0.05 { 2 } else if v > -0.4 { 1 } else { 0 }
        if u < 0.3 && stop > 0 { stop = if stop > 2 { 2 } else { 1 } }
        let a = (0.14 + 0.36 * (1.0 - c * c).max(0.0).sqrt()) * fade
        vfx_nature_blend(field, palette, x.to_double(), y.to_double(), sw, ground, sh, a, seed + x * 17 + y, 2, stop, 0)
      }
    }}
  let bands = fn(back : Bool) -> Unit {
    for j in 0..<58{
      let u = (j.to_double() + 0.1 + vfx_hash(j, seed + 10) * 0.8) / 58.0
      let kk = 2 + (vfx_hash(j, seed + 11) * 3.0).floor().to_int()
      let span = 0.7 + vfx_hash(j, seed + 12) * 1.4
      let lvl = vfx_hash(j, seed + 13)
      let cx = ax(u)
      let r = rad(u) * (1.0 + vfx_hash(j, seed + 14) * 0.1)
      let y0 = -u * fh
      let head = vfx_hash(j, seed + 15) * vfx_nature_tau + vfx_nature_tau * kk.to_double() * time / 2.0
      if u > 0.97 { continue }
      let mut s = 0.0
      while s <= span {
        let th = head - s
        let sn = @math.sin(th)
        if (sn > 0.0) != back {
          let k = s / span
          let x = cx + r * @math.cos(th)
          let y = y0 + r * 0.28 * sn
          let lit = @math.cos(th) < 0.2
          let mut stop = if lvl < 0.18 { 1 } else if k < 0.15 && lvl > 0.55 { 4 } else if k < 0.45 { if lit { 3 } else { 2 } } else { if lit { 2 } else { 1 } }
          if back && stop > 1 { stop -= 1 }
          if k < 0.5 { vfx_paint(field, palette, vfx_nature_x(x, sw, sh), vfx_nature_y(y, ground, sw, sh), 2, stop, if stop >= 3 { 20 } else { 0 }) }
          else { vfx_nature_blend(field, palette, x, y, sw, ground, sh, 2.0 * (1.0 - k), seed + j, 2, stop, 0) }
        }
        s += 0.5 / r.max(2.0)
      }
      if !back && lvl > 0.6 && @math.sin(head) > 0.0 { let hx = cx + r * @math.cos(head); let hy = y0 + r * 0.28 * @math.sin(head); vfx_paint(field, palette, vfx_nature_x(hx, sw, sh), vfx_nature_y(hy, ground, sw, sh), 5, 4, 90) }
    }}
  let crown = fn(back : Bool) -> Unit {
    let cx = ax(1.0)
    let r = rad(1.0)
    let y0 = -fh - 3.0
    if back { vfx_nature_disc(field, palette, cx, y0 + 1.0, r * 0.85, 6.0, sw, ground, sh, 0.6, seed, 1, 0); vfx_nature_disc(field, palette, cx - 4.0, y0 - 3.0, r * 0.6, 3.5, sw, ground, sh, 0.45, seed + 1, 2, 2) }
    for j in 0..<16{
      let rr = r * (0.4 + vfx_hash(j, seed + 20) * 0.75)
      let kk = 1 + (vfx_hash(j, seed + 21) * 2.0).floor().to_int()
      let span = 1.4 + vfx_hash(j, seed + 22) * 1.4
      let head = vfx_hash(j, seed + 23) * vfx_nature_tau + vfx_nature_tau * kk.to_double() * time / 2.0
      let th0 = 3.2 + vfx_hash(j, seed + 24) * 2.8
      let lift = -4.0 + vfx_hash(j, seed + 25) * 7.0 - (1.0 - rr / (r * 1.15)) * 5.0
      let mut s = 0.0
      while s <= span {
        let th = head - s
        let sn = @math.sin(th)
        if (sn > 0.0) != back {
          let k = s / span
          let th2 = th0 * @math.sin(3.141592653589793 * @math.pow(1.0 - k, 0.7))
          let x = cx + rr * @math.cos(th)
          let y = y0 + lift + rr * 0.28 * sn
          let t = th2.round().to_int().max(1)
          for i in 0..<t{ let stop = if i == 0 { if @math.cos(th) < 0.3 { if back { 1 } else { 3 } } else { if back { 0 } else { 2 } } } else if i == t - 1 && t > 2 { 0 } else { if i == 1 { if back { 0 } else { 2 } } else { if back { 0 } else { 1 } } }; vfx_nature_blend(field, palette, x, y - t.to_double() * 0.5 + i.to_double(), sw, ground, sh, (0.55 + 0.35 * (1.0 - k)) * (if back { 0.75 } else { 1.0 }), seed + j, 2, stop, 0) }
        }
        s += 0.6 / rr
      }
    }}
  let debris = fn(back : Bool) -> Unit {
    for i in 0..<24{
      let life = 1.3 + vfx_hash(i, seed + 30) * 0.65
      let age = vfx_wrap(time / 2.0 + vfx_hash(i, seed + 31)) * life
      if age > life { continue }
      let k = age / life
      let sk = 0.15 + vfx_hash(i, seed + 32) * 0.15
      let q = vfx_clamp((k - sk) / (1.0 - sk), 0.0, 1.0)
      let u = 0.03 + 0.95 * @math.pow(q, 0.85)
      let th = vfx_hash(i, seed + 33) * vfx_nature_tau + (2.0 + vfx_hash(i, seed + 34) * 1.2) * vfx_nature_tau * k
      let sn = @math.sin(th)
      if (sn > 0.0) == back { continue }
      let fling = vfx_nature_smooth(0.78, 1.0, q)
      let inward = 1.0 - vfx_nature_smooth(0.0, sk, k)
      let rr0 = rad(u) * (1.12 + fling * 1.1) + 2.0 + vfx_hash(i, seed + 35) * 5.0
      let rr = rr0 + ((26.0 + vfx_hash(i, seed + 36) * 18.0) - rr0) * inward
      let x = ax(u) + rr * @math.cos(th)
      let y = (-u * fh + rr * 0.28 * sn - fling * 8.0).min(-1.0)
      let a = vfx_clamp(k * 8.0, 0.0, 1.0) * (1.0 - vfx_nature_smooth(0.85, 1.0, k))
      let kind = vfx_hash(i, seed + 37)
      let spin = (vfx_hash(i, seed + 38) - 0.5) * 28.0 * age
      if kind < 0.62 { vfx_nature_leaf(field, palette, x, y, 6.0 + vfx_hash(i, seed + 39) * 3.0, 1.8 + vfx_hash(i, seed + 40) * 0.8, spin, age * (5.0 + vfx_hash(i, seed + 41) * 5.0), sw, ground, sh, 1, 2, 3, 4, a, seed + i) }
      else if kind < 0.8 { let ca = @math.cos(spin) * 2.5; let sa = @math.sin(spin) * 2.5; vfx_nature_line(field, palette, x - ca, y - sa, x + ca, y + sa, sw, ground, sh, 2, 2, 0); vfx_paint(field, palette, vfx_nature_x(x + ca, sw, sh), vfx_nature_y(y + sa, ground, sw, sh), 3, 3, 0) }
      else { vfx_nature_rock(field, palette, x, y, 1.6 + vfx_hash(i, seed + 42), spin, vfx_nature_stone(seed + i, 5), sw, ground, sh, a, seed + i, false) }
    }}
  let skirt = fn(back : Bool) -> Unit {
    let cx0 = ax(0.0)
    for i in 0..<40{
      let life = 0.7 + vfx_hash(i, seed + 50) * 0.6
      let age = vfx_wrap(time / 2.0 + vfx_hash(i, seed + 51)) * life
      if age > life { continue }
      let k = age / life
      let th = vfx_hash(i, seed + 52) * vfx_nature_tau + (5.0 + vfx_hash(i, seed + 53) * 4.0) * age
      let sn = @math.sin(th)
      if (sn > 0.0) == back { continue }
      let rr = 4.0 + k * (14.0 + vfx_hash(i, seed + 54) * 14.0)
      let x = cx0 + rr * @math.cos(th)
      let y = -1.5 - k * (4.0 + vfx_hash(i, seed + 55) * 12.0) + rr * 0.3 * sn
      let s = (3.0 + vfx_hash(i, seed + 56) * 3.0) * (0.6 + 0.8 * k)
      let a = vfx_clamp(k * 6.0, 0.0, 1.0) * (1.0 - k) * 0.6
      vfx_nature_disc(field, palette, x, y + s * 0.2, s, s, sw, ground, sh, a, seed + i, 2, if back { 1 } else { 2 })
      vfx_nature_disc(field, palette, x - s * 0.2, y - s * 0.3, s * 0.55, s * 0.55, sw, ground, sh, a * 0.8, seed + i + 1, 3, 3)
    }
    if back { return }
    for i in 0..<16{
      let life = 0.35 + vfx_hash(i, seed + 60) * 0.25
      let age = vfx_wrap(time / 2.0 + vfx_hash(i, seed + 61)) * life
      if age > life { continue }
      let th = vfx_hash(i, seed + 62) * vfx_nature_tau
      let v = 25.0 + vfx_hash(i, seed + 63) * 30.0
      let x = cx0 + @math.cos(th) * (4.0 + v * age)
      let y = @math.sin(th) * 2.0 - (40.0 + vfx_hash(i, seed + 64) * 40.0) * age + 260.0 * age * age
      if y < 0.5 { vfx_paint(field, palette, vfx_nature_x(x, sw, sh), vfx_nature_y(y.min(0.0), ground, sw, sh), 3, 3 + i % 2, 0) }
    }
    for j in 0..<7{
      let rr = 12.0 + vfx_hash(j, seed + 70) * 16.0
      let th0 = vfx_hash(j, seed + 71) * vfx_nature_tau + vfx_nature_tau * 3.0 * time / 2.0
      let span = 0.5 + vfx_hash(j, seed + 72) * 0.6
      let mut s = 0.0
      while s < span { let th = th0 - s; vfx_nature_blend(field, palette, cx0 + rr * @math.cos(th), 0.5 + rr * 0.18 * @math.sin(th), sw, ground, sh, 1.0 - s / span, seed + j, 3, if s < span * 0.4 { 3 } else { 2 }, 0); s += 0.6 / rr }
    }}
  skirt(true); crown(true); bands(true); debris(true); body()
  bands(false); crown(false); skirt(false); debris(false)
  vfx_nature_line(field, palette, ax(0.1), -fh * 0.1, ax(1.0), -fh * 0.9, sw, ground, sh, 2, 3, 0)
  vfx_nature_glow(field, ax(0.0), -2.0, 30.0, sw, ground, sh, 30)
  if flash > 0.05 {
    let (xs, ys) = vfx_bolt_points(ax(1.0) - 18.0, -fh - 6.0, ax(1.0) + 16.0, -fh + 2.0, seed + 99)
    vfx_bolt(field, palette, xs, ys, (flash * 1.5).min(1.0), flash > 0.6)
    vfx_nature_glow(field, ax(1.0), -fh - 2.0, 70.0, sw, ground, sh, (0.45 * flash * 255.0).to_int())
  }
}

fn vfx_nature_puddle_surf(x : Double, w : Double, time : Double) -> Int32 {
  let d = (x.abs() / w).min(1.0)
  let ph = vfx_nature_tau * time / 4.0
  let lens = (1.0 - d * d).max(0.0).sqrt() * 6.6 + (if d > 0.8 { 1.6 * vfx_nature_smooth(0.8, 0.9, d) } else { 0.0 })
  let swell = @math.pow((@math.sin(x * 0.09 - ph)).max(0.0), 6.0) * 1.2 + @math.pow((@math.sin(x * 0.06 + ph * 2.0 + 1.0)).max(0.0), 8.0) * 0.9
  (-(lens + swell * (1.0 - d))).round().to_int()
}
fn vfx_nature_ribbon(field : CreatureField, palette : FixedArray[FixedArray[Int32]], x0 : Double, y0 : Double, age : Double, life : Double, seed : Int32, k : Double, sw : Int32, ground : Double, sh : Int32) -> Unit {
  let u = age / life.max(0.001)
  let len = 16.0 + vfx_hash(seed, 10) * 10.0
  let rise = 9.0 + vfx_hash(seed, 11) * 5.0
  let amp = 2.0 + vfx_hash(seed, 12) * 2.5
  let w = 0.18 + vfx_hash(seed, 13) * 0.12
  let ph = vfx_hash(seed, 14) * vfx_nature_tau
  let head = rise * age
  let tail = (head - len).max(0.0)
  let fray = vfx_nature_smooth(0.35, 0.85, u)
  let fade = vfx_nature_smooth(0.0, 0.12, u) * (1.0 - vfx_nature_smooth(0.5, 1.0, u)) * k
  if fade < 0.02 { return }
  let n = if fray > 0.05 { 3 } else { 1 }
  let mut h = tail
  while h <= head {
    let s = (h - tail) / (head - tail).max(1.0)
    let cx = x0 + amp * @math.sin(h * w + ph + age * 1.6) * (0.3 + s)
    let y = y0 - h
    let a = fade * @math.sin(3.141592653589793 * s) * 0.45
    let lit = (1.0 - h / 22.0).max(0.0) * (1.0 - 0.6 * fray)
    for q in 0..<n{
      let off = if n == 1 { 0.0 } else { fray * s * (q.to_double() - 1.0) * 3.0 + fray * 2.5 * @math.sin(h * (0.35 + q.to_double() * 0.17) + ph * (q.to_double() + 1.0) + age * 2.0) }
      vfx_nature_blend(field, palette, cx + off, y, sw, ground, sh, a * (if n == 1 { 1.0 } else { 0.65 - 0.25 * fray }) * (0.8 + 0.4 * lit), seed + q, if lit > 0.35 { 4 } else { 2 }, if lit > 0.35 { 3 } else { 1 }, 0)
    }
    h += 0.5}
}
fn vfx_nature_puddle(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let sw = 176
  let sh = 100
  let ground = 86.0
  vfx_scene_backdrop(field, palette, seed, 11, vfx_nature_y(0.0, ground, sw, sh))
  let w = 42.0
  let ph = time / 4.0
  let pulse = 0.85 + 0.15 * @math.sin(vfx_nature_tau * time * 2.0 / 4.0)
  vfx_nature_glow(field, 0.0, -3.0, w * 1.25, sw, ground, sh, (0.22 * pulse * 255.0).to_int())
  vfx_nature_glow(field, 0.0, -10.0, w * 1.1, sw, ground, sh, (0.1 * pulse * 255.0).to_int())
  for side in [-1, 1] { vfx_nature_glow(field, side.to_double() * w, -1.0, 12.0, sw, ground, sh, (0.35 * pulse * 255.0).to_int()) }
  for x in (-w.floor().to_int() - 1)..=(w.ceil().to_int() + 1) {
    let d = (x.to_double() + 0.5).abs() / w
    if d > 1.03 { continue }
    let top = vfx_nature_puddle_surf(x.to_double() + 0.5, w, time)
    let oil = 0.6 * vfx_nature_tile(x.to_double() * 0.08, ph * 4.0, 0, 4, seed) + 0.6 * vfx_nature_tile(x.to_double() * 0.11 - ph * 4.0, 1.0, 4, 0, seed + 1)
    let _hue = vfx_nature_tile(x.to_double() * 0.05, ph * 2.0 + 7.0, 0, 2, seed + 3)
    for y in top..=2 {
      if (y == 2 && d > 0.75) || (y == 1 && d > 0.9) { continue }
      let mut mat = 1
      let mut stop = 1
      if d > 0.93 && y <= 0 { mat = 4; stop = if y == top { 4 } else { 3 } }
      else if y == top { let glint = (vfx_wrap(x.to_double() * 0.07 - ph * 3.0 + 0.5) - 0.5).abs() < 0.012 || vfx_hash(x, (time * 10.0).floor().to_int()) < 0.015; mat = if glint { 5 } else if oil > 0.55 { 3 } else if oil > 0.15 { 2 } else { 4 }; stop = if glint { 4 } else { 3 } }
      else if y == top + 1 { mat = if oil > 0.4 { 0 } else { 2 }; stop = 1 }
      else if y >= 1 { mat = 0; stop = 0 }
      else { let pp = 0.5 + 0.5 * @math.sin(vfx_nature_tau * time / 4.0 + x.to_double() * 0.03); let v = (vfx_nature_tile(x.to_double() * 0.09, y.to_double() * 0.75 + ph * 4.0, 0, 4, seed + 7) + 0.2 * @math.sin(vfx_nature_tau * time * 2.0 / 4.0 + x.to_double() * 0.15)).abs(); let ww = 0.6 + 0.6 * pp; mat = if v < 0.035 * ww { 5 } else if v < 0.08 * ww { 4 } else if v < 0.14 * ww { 3 } else { 0 }; stop = if mat == 5 { 4 } else if mat == 4 { 3 } else { 1 } }
      vfx_paint(field, palette, vfx_nature_x(x.to_double(), sw, sh), vfx_nature_y(y.to_double(), ground, sw, sh), mat, stop, if mat >= 4 { 25 } else { 0 })
    }
    if d > 0.9 && d <= 1.03 { vfx_paint(field, palette, vfx_nature_x(x.to_double(), sw, sh), vfx_nature_y((top - 1).to_double(), ground, sw, sh), 0, 1, 0) }
  }
  for side in [-1, 1] { for k in 1..=6 { vfx_nature_blend(field, palette, side.to_double() * (w + k.to_double()), 0.0, sw, ground, sh, 1.0 - k.to_double() / 7.0, seed + k + side, if k < 3 { 4 } else { 3 }, 3, 0) } }
  for i in 0..<8 {
    let life = 2.4 + vfx_hash(i, seed + 20) * 0.8
    let age = vfx_wrap(time / 4.0 + vfx_hash(i, seed + 21)) * life
    if age > life { continue }
    let swell = 1.0 + vfx_hash(i, seed + 22) * 0.6
    let x = (vfx_hash(i, seed + 23) - 0.5) * 1.4 * w
    let rmax = 4.5 + vfx_hash(i, seed + 24) * 3.5
    let sy = vfx_nature_puddle_surf(x, w, time).to_double() + 0.5
    if age < swell {
      let k = age / swell
      let st = vfx_nature_smooth(0.65, 1.0, k)
      let gr = vfx_nature_out_cubic((k * 1.3).min(1.0))
      let rx = rmax * gr * (1.0 - 0.18 * st)
      let ry = rmax * gr * (1.0 + 0.5 * st)
      for j in (-ry.ceil().to_int() - 1)..=0 {
        for ii in (-rx.ceil().to_int() - 1)..=(rx.ceil().to_int() + 1) {
          let dd = ((ii.to_double() / rx.max(0.6)) * (ii.to_double() / rx.max(0.6)) + (j.to_double() / ry.max(0.6)) * (j.to_double() / ry.max(0.6))).sqrt()
          if dd > 1.1 { continue }
          let stop = if dd > 0.9 { 0 } else if dd < 0.55 * (0.35 + 0.65 * k) && j.to_double() > -ry * 0.75 { if dd < 0.3 * (0.35 + 0.65 * k) { 4 } else { 3 } } else if dd < 0.8 * (0.35 + 0.65 * k) { 2 } else { if j.to_double() < -ry * 0.5 { 1 } else { 2 } }
          vfx_paint(field, palette, vfx_nature_x(x + ii.to_double(), sw, sh), vfx_nature_y(sy + j.to_double(), ground, sw, sh), 2, stop, if stop >= 3 { 25 } else { 0 })
        }
      }
      vfx_nature_glow(field, x, sy - ry * 0.5, 7.0 + rx * 1.4, sw, ground, sh, ((0.2 + 0.35 * st) * gr * 255.0).to_int())
    } else {
      let e = age - swell
      if e < 0.3 { let k = e / 0.3; let rr = 2.0 + 14.0 * vfx_nature_out_cubic(k); vfx_nature_ring(field, palette, x, sy, rr, rr * 0.22, 1.0, sw, ground, sh, (1.0 - k) * 1.4, seed + i, 4, 4) }
      for j in 0..<7 { let vx = (vfx_hash(j, seed + 30) - 0.5) * 80.0; let vy = -45.0 - vfx_hash(j, seed + 33) * 70.0; let dx = x + vx * e; let dy = sy - 2.0 + vy * e + 210.0 * e * e; if dy < sy && e < 0.6 { vfx_paint(field, palette, vfx_nature_x(dx, sw, sh), vfx_nature_y(dy, ground, sw, sh), 0, 1, 0); vfx_paint(field, palette, vfx_nature_x(dx, sw, sh), vfx_nature_y(dy - 1.0, ground, sw, sh), 3, 3, 20) } }
      vfx_nature_ribbon(field, palette, x, sy - 2.0, e, life - swell, seed + i, 0.9, sw, ground, sh)
    }
  }
  for i in 0..<9 {
    let life = 2.4 + vfx_hash(i, seed + 40)
    let age = vfx_wrap(time / 4.0 + vfx_hash(i, seed + 41)) * life
    if age > life { continue }
    let x = (vfx_hash(i, seed + 42) - 0.5) * 1.7 * w
    vfx_nature_ribbon(field, palette, x, vfx_nature_puddle_surf(x, w, time).to_double() - 1.0, age, life, seed + 50 + i, 0.75, sw, ground, sh)
  }}

fn vfx_nature_vine(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let sw = 216
  let sh = 128
  let ground = 114.0
  vfx_scene_backdrop(field, palette, seed, 12, vfx_nature_y(0.0, ground, sw, sh))
  let n = 24
  let ls = 3.3
  let lash = 0.36
  let lag = 0.0052
  let tau_s = 0.055
  let omega = vfx_nature_tau / 0.21
  let crack = lash + lag * n.to_double() + (3.141592653589793 - @math.atan(omega * tau_s)) / omega
  let spring = fn(u : Double) -> Double { if u <= 0.0 { 0.0 } else { 1.0 - @math.exp(-u / tau_s) * (@math.cos(omega * u) + @math.sin(omega * u) / (omega * tau_s)) } }
  let pose = fn(tt : Double) -> FixedArray[(Double, Double)] {
    let grow = vfx_nature_out_cubic(tt / 0.14) * (1.0 - vfx_nature_in_cubic(vfx_clamp((tt - 1.0) / 0.3, 0.0, 1.0)))
    let rear = vfx_nature_smooth(0.1, lash, tt)
    let relax = vfx_nature_smooth(0.82, 1.0, tt)
    let pts = FixedArray::make(n + 1, (0.0, 0.0))
    pts[0] = (0.0, (1.0 - grow) * (n.to_double() * ls + 6.0))
    for i in 0..<n {
      let s = i.to_double() / n.to_double()
      let stand = -1.5707963267948966 + 0.25 * @math.sin(s * 3.0 + tt * 7.0) * s
      let back = -1.5707963267948966 - 0.3 - 1.65 * @math.pow(s, 1.3)
      let out = -1.0 + 0.9 * @math.pow(s, 0.6)
      let mut a = stand + (back - stand) * rear
      a = a + (out - a) * spring(tt - lash - lag * i.to_double())
      a = a + (stand - a) * relax
      pts[i + 1] = (pts[i].0 + @math.cos(a) * ls, pts[i].1 + @math.sin(a) * ls)
    }
    pts}
  let width = fn(s : Double) -> Double { 1.2 + 4.8 * @math.pow(1.0 - s, 0.7) }
  let vine = fn(pts : FixedArray[(Double, Double)]) -> Unit {
    for i in 0..<n {
      let a = pts[i]
      let b = pts[i + 1]
      let dx = b.0 - a.0
      let dy = b.1 - a.1
      let len = (dx * dx + dy * dy).sqrt().max(0.001)
      let nx = -dy / len
      let ny = dx / len
      let w0 = width(i.to_double() / n.to_double()) * 0.5
      let w1 = width((i + 1).to_double() / n.to_double()) * 0.5
      let up = if nx * -0.6 + ny * -0.8 > 0.0 { 1.0 } else { -1.0 }
      for y in (vfx_nature_min(a.1, b.1) - 4.0).floor().to_int()..=(vfx_nature_max(a.1, b.1) + 4.0).ceil().to_int() {
        if y > 0 { continue }
        for x in (vfx_nature_min(a.0, b.0) - 4.0).floor().to_int()..=(vfx_nature_max(a.0, b.0) + 4.0).ceil().to_int() {
          let px = x.to_double() + 0.5 - a.0
          let py = y.to_double() + 0.5 - a.1
          let u = (px * dx + py * dy) / (len * len)
          if u < -0.15 || u > 1.15 { continue }
          let d = px * nx + py * ny
          let w = w0 + (w1 - w0) * vfx_clamp(u, 0.0, 1.0) + 0.35
          if d.abs() > w { continue }
          let side = if d >= 0.0 { up } else { -up }
          let q = d.abs() / w
          let mut stop = if q > 0.8 { if side > 0.0 { 3 } else { 0 } } else if side > 0.0 { if q > 0.35 { 2 } else { 1 } } else { if q > 0.4 { 1 } else { 2 } }
          if w > 1.6 && (vfx_wrap(((i.to_double() + u) * ls + d * 0.8) / 5.0) - 0.5).abs() < 0.09 && q < 0.8 { stop = 1 }
          vfx_paint(field, palette, vfx_nature_x(x.to_double(), sw, sh), vfx_nature_y(y.to_double(), ground, sw, sh), 3, stop, 0)
        }
      }
    }}
  let pts = pose(time)
  vine(pts)
  for i in 2..<(n - 1) {
    if i % 2 != 0 { continue }
    let a = pts[i]
    let b = pts[i + 1]
    let dx = b.0 - a.0
    let dy = b.1 - a.1
    let len = (dx * dx + dy * dy).sqrt().max(0.001)
    let side = if (i / 2) % 2 == 1 { 1.0 } else { -1.0 }
    let nx = -dy / len * side
    let ny = dx / len * side
    let w = width(i.to_double() / n.to_double()) * 0.5
    let tl = 1.8 + 2.4 * (1.0 - i.to_double() / n.to_double())
    let x0 = a.0 + nx * (w - 0.5)
    let y0 = a.1 + ny * (w - 0.5)
    let tx = x0 + nx * tl - dx / len * tl * 0.7
    let ty = y0 + ny * tl - dy / len * tl * 0.7
    if y0 <= 0.0 { vfx_nature_line(field, palette, x0, y0, tx, ty, sw, ground, sh, 2, 2, 0); vfx_paint(field, palette, vfx_nature_x(tx, sw, sh), vfx_nature_y(ty, ground, sw, sh), 3, 4, 50) }
  }
  for k in [7, 13, 18] {
    let a = pts[k]
    let b = pts[k + 1]
    if a.1 > -2.0 { continue }
    let ang = @math.atan2(b.1 - a.1, b.0 - a.0)
    let side = if k % 2 == 1 { 1.0 } else { -1.0 }
    let la = ang + side * 1.1 + @math.sin(time * 9.0 + k.to_double()) * 0.2
    vfx_nature_leaf(field, palette, a.0 + @math.cos(la) * 4.0, a.1 + @math.sin(la) * 4.0, 7.0, 2.2, la, 0.3 + @math.sin(time * 5.0 + k.to_double()) * 0.4, sw, ground, sh, 1, 2, 3, 4, 1.0, seed + k)
  }
  if time > lash + 0.04 && time < crack + 0.1 {
    let hist = FixedArray::make(12, FixedArray::make(1, (0.0, 0.0)))
    for k in 0..<12 { hist[k] = pose(time - k.to_double() * 0.0045) }
    for i in (n - 12)..=n {
      if i % 2 != 0 { continue }
      let q = (n - i).to_double() / 12.0
      let col = if q < 0.1 { 5 } else if q < 0.3 { 4 } else if q < 0.55 { 3 } else if q < 0.8 { 2 } else { 1 }
      let len = (11.0 * (1.0 - q * 0.6)).round().to_int()
      for k in 0..<len { if k + 1 >= hist.length() { continue }; vfx_nature_line(field, palette, hist[k][i].0, hist[k][i].1, hist[k + 1][i].0, hist[k + 1][i].1, sw, ground, sh, 3, if q < 0.1 { 4 } else { col }, 0) }
    }
  }
  let e = time - crack
  if e >= 0.0 && e < 0.12 {
    let tip = pts[n]
    let k = 1.0 - e / 0.12
    for j in 0..<7 { let an = j.to_double() / 7.0 * vfx_nature_tau + 0.3; let r0 = 4.0 + 10.0 * (1.0 - k); let r1 = r0 + 5.0 * k; vfx_nature_line(field, palette, tip.0 + @math.cos(an) * r0, tip.1 + @math.sin(an) * r0, tip.0 + @math.cos(an) * r1, tip.1 + @math.sin(an) * r1, sw, ground, sh, 5, 4, 70) }
    vfx_nature_glow(field, tip.0, tip.1, 22.0, sw, ground, sh, (0.5 * k * 255.0).to_int())
  }
  for i in 0..<18 {
    let age = time - crack
    let life = 0.35 + vfx_hash(i, seed + 80) * 0.35
    if age < 0.0 || age > life { continue }
    let an = @math.atan2(pts[n].1 - pts[n - 1].1, pts[n].0 - pts[n - 1].0) + (vfx_hash(i, seed + 81) - 0.5) * 1.4
    let sp = 80.0 + vfx_hash(i, seed + 82) * 180.0
    let x = pts[n].0 + @math.cos(an) * sp * age
    let y = pts[n].1 + @math.sin(an) * sp * age + 475.0 * age * age
    if y < 0.5 { vfx_paint(field, palette, vfx_nature_x(x, sw, sh), vfx_nature_y(y, ground, sw, sh), 4, 4, 40) }
  }
  for i in 0..<30 {
    let born = if i < 12 { 0.0 } else { 1.08 }
    let age = time - born
    let life = 0.6 + vfx_hash(i, seed + 90) * 0.3
    if age < 0.0 || age > life { continue }
    let an = -1.5707963267948966 + (vfx_hash(i, seed + 91) - 0.5) * 2.4
    let sp = 60.0 + vfx_hash(i, seed + 92) * 140.0
    let x = (vfx_hash(i, seed + 93) - 0.5) * 6.0 + @math.cos(an) * sp * age
    let y = -1.0 + @math.sin(an) * sp * age + 475.0 * age * age
    if y < 0.5 { vfx_paint(field, palette, vfx_nature_x(x, sw, sh), vfx_nature_y(y, ground, sw, sh), 3, 2 + i % 2, 0) }
  }
  let hole = 1.0 - vfx_nature_smooth(1.15, 1.35, time)
  if hole > 0.0 { for x in -5..=5 { vfx_nature_blend(field, palette, x.to_double(), 0.0, sw, ground, sh, hole * (1.0 - x.to_double().abs() / 7.0), seed + x, 0, if x.abs() < 3 { 0 } else { 1 }, 0) } }}
