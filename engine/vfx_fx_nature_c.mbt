///| Nature recipes, part C: healing bloom, leaf storm, poison cloud and quake.
fn vfx_nature_healing(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let sw = 124
  let sh = 120
  let ground = 108.0
  vfx_scene_backdrop(field, palette, seed, 3, vfx_nature_y(0.0, ground, sw, sh))
  let grow = fn() -> Double { vfx_nature_out_cubic(time / 0.42) * (1.0 - vfx_nature_in_cubic(vfx_clamp((time - 2.4) / 0.6, 0.0, 1.0))) }
  let sway_off = @math.sin(time * 2.6) * 1.4 * vfx_nature_smooth(0.2, 0.6, time)
  let stem = FixedArray::make(13, (0.0, 0.0))
  for i in 0..<13{ let s = i.to_double() / 12.0; stem[i] = (@math.sin(s * 3.2) * 2.2 * s + sway_off * s * s, (1.0 - grow()) * 39.6 - s * 36.0) }
  let open = fn() -> Double { vfx_nature_out_back(vfx_clamp((time - 0.75) / 0.3, 0.0, 1.0), 1.4) }
  let top = stem[12]
  let bloom = vfx_nature_smooth(0.9, 1.25, time) * (1.0 - vfx_nature_smooth(2.2, 2.9, time))
  for h in 0..<70{ if h % 7 == 0 { vfx_nature_glow(field, 0.0, -h.to_double(), 22.0, sw, ground, sh, (0.12 * bloom * (1.0 - h.to_double() / 80.0) * 255.0).to_int()) } }
  let k = vfx_clamp((time - 0.93) / 0.6, 0.0, 1.0)
  if k > 0.0 && k < 1.0 { vfx_nature_band(field, palette, 0.0, 0.5, 6.0 + 30.0 * vfx_nature_out_cubic(k), 0.18, (3.0 * (1.0 - k)).max(1.0), 1.1 - k, sw, ground, sh, seed, false, false) }
  let fw = 6.0 + 16.0 * vfx_nature_smooth(0.0, 0.8, time)
  for x in (-fw.floor().to_int())..=(fw.ceil().to_int()){
    let u = x.to_double().abs() / fw
    let a = (1.0 - u * u).max(0.0).sqrt() * vfx_nature_smooth(0.0, 0.4, time) * (1.0 - vfx_nature_smooth(2.4, 3.0, time))
    vfx_nature_blend(field, palette, x.to_double(), 0.0, sw, ground, sh, a, seed + x, if u < 0.3 { 4 } else if u < 0.65 { 3 } else { 2 }, 3, 0)
  }
  let petal = fn(i : Int32, front : Bool) -> Unit {
    if time < 0.70 { return }
    let az = i.to_double() / 6.0 * vfx_nature_tau + 0.3
    if (@math.sin(az) >= 0.0) != front { return }
    let gone = time >= 1.7 + (i.to_double() * 0.37 % 1.0) * 0.55
    if gone { return }
    let op = open()
    let e = 0.15 + (3.141592653589793 * 0.5 - 0.35) * op
    let dx = @math.sin(e) * @math.cos(az)
    let dz = @math.sin(e) * @math.sin(az)
    let dy = -@math.cos(e)
    let len = (8.0 + 4.0 * op) * (dx * dx + dy * dy).sqrt()
    let ang = @math.atan2(dy, dx)
    let back = dz < 0.0
    if len < 1.5 { return }
    vfx_nature_leaf(field, palette, top.0 + dx * (8.0 + 4.0 * op) * 0.5, top.1 - 3.0 + dy * (8.0 + 4.0 * op) * 0.5, len + 1.0, 3.0 + (1.0 - dz.abs()) * 0.8, ang, if back { 0.9 } else { 0.2 }, sw, ground, sh, 1, if back { 1 } else { 2 }, if back { 2 } else { 3 }, if back { 3 } else { 4 }, 1.0, seed + i)
  }
  for i in 0..<6{ petal(i, false) }
  if grow() > 0.02 {
    for i in 1..<13{
      let a = stem[i - 1]
      let b = stem[i]
      if b.1 > 0.0 { continue }
      vfx_nature_line(field, palette, a.0, a.1, b.0, b.1, sw, ground, sh, 3, 3, 0)
      vfx_nature_line(field, palette, a.0 + 1.0, a.1, b.0 + 1.0, b.1, sw, ground, sh, 2, 2, 0)
    }
    for item in [(4, -1, 0.1), (7, 1, 0.22)] {
      let (idx, sd, delay) = item
      let lk = vfx_nature_out_back(vfx_clamp((time - delay - 0.12) / 0.3, 0.0, 1.0), 1.6) * (1.0 - vfx_nature_smooth(2.4, 2.9, time) * 0.4)
      let p = stem[idx]
      if lk <= 0.0 || p.1 > -1.0 { continue }
      let la = if sd < 0 { -2.6 + 0.4 * (1.0 - lk) } else { -0.55 - 0.4 * (1.0 - lk) }
      vfx_nature_leaf(field, palette, p.0 + @math.cos(la) * 6.0 * lk, p.1 + @math.sin(la) * 6.0 * lk, 12.0 * lk, 3.4, la, 0.25, sw, ground, sh, 1, 2, 3, 4, 1.0, seed + idx)
    }
    if time > 0.32 && time < 0.95 {
      let b = vfx_clamp((time - 0.32) / 0.43, 0.0, 1.0)
      let w = 2.0 + 2.5 * b
      let hh = 3.5 + 5.0 * b
      vfx_nature_disc(field, palette, top.0, top.1 - hh * 0.6, w, hh, sw, ground, sh, 1.0, seed, 2, 2)
      vfx_nature_glow(field, top.0, top.1 - hh * 0.6, 8.0 + 8.0 * b, sw, ground, sh, (0.25 * b * 255.0).to_int())
    }
  }
  for i in 0..<6 { petal(i, true) }
  if time > 0.93 && time < 2.7 {
    let pulse = 0.85 + 0.15 * @math.sin(time * 9.0)
    let kk = 1.0 - vfx_nature_smooth(2.1, 2.7, time)
    let cy = top.1 - 4.0
    vfx_nature_disc(field, palette, top.0, cy, 3.3 * kk, 3.3 * kk, sw, ground, sh, 1.0, seed, 3, 2)
    vfx_nature_disc(field, palette, top.0 - 0.5, cy - 0.5, 2.2 * kk, 2.2 * kk, sw, ground, sh, 1.0, seed + 1, 4, 3)
    vfx_paint(field, palette, vfx_nature_x(top.0 - 1.0, sw, sh), vfx_nature_y(cy - 1.0, ground, sw, sh), 4, 4, 90)
    vfx_nature_glow(field, top.0, cy, 16.0 * pulse, sw, ground, sh, (0.5 * kk * 255.0).to_int())
    vfx_nature_glow(field, top.0, cy, 34.0, sw, ground, sh, (0.2 * kk * 255.0).to_int())
  }
  for i in 0..<6 {
    let at = 1.7 + (i.to_double() * 0.37 % 1.0) * 0.55
    let age = time - at
    let life = 0.75 + vfx_hash(i, seed + 80) * 0.25
    if age < 0.0 || age > life { continue }
    let az = i.to_double() / 6.0 * vfx_nature_tau + 0.3
    let dx = @math.cos(3.141592653589793 * 0.5 - 0.15) * @math.cos(az)
    let x = top.0 + dx * 6.0 + dx * (25.0 + vfx_hash(i, seed + 81) * 20.0) * age + @math.sin(age * (5.0 + vfx_hash(i, seed + 82) * 4.0)) * 12.0 * age
    let y = top.1 - 6.0 - (25.0 + vfx_hash(i, seed + 83) * 20.0) * age - 5.0 * age * age
    vfx_nature_leaf(field, palette, x, y, 6.0, 2.2, age * (vfx_hash(i, seed + 84) - 0.5) * 10.0, age * (5.0 + vfx_hash(i, seed + 85) * 4.0), sw, ground, sh, 1, 2, 3, 4, (1.0 - age / life).max(0.0), seed + i)
  }
  for i in 0..<14 {
    let life = 0.7 + vfx_hash(i, seed + 90) * 0.4
    let age = vfx_wrap(time / 3.3 + vfx_hash(i, seed + 91)) * life
    if age > life || time < 1.05 || time > 2.4 { continue }
    let u = age / life
    let x = (vfx_hash(i, seed + 92) - 0.5) * 44.0 + @math.sin(u * 5.0 + vfx_hash(i, seed + 93) * 9.0) * 2.0
    let y = -(2.0 + vfx_hash(i, seed + 94) * 34.0) - u * 24.0
    let l = if vfx_hash(i, seed + 95) < 0.35 { 3 } else { 2 }
    let a = @math.sin(3.141592653589793 * u)
    for d in -l..=l { vfx_nature_blend(field, palette, x, y + d.to_double(), sw, ground, sh, a, seed + i, 4, 4, 30) }
    for d in -l..=l { vfx_nature_blend(field, palette, x + d.to_double(), y, sw, ground, sh, a, seed + i + 1, 4, 4, 30) }
  }
  vfx_nature_glow(field, top.0, top.1 - 3.0, 70.0, sw, ground, sh, (bloom * 80.0).to_int())}

fn vfx_nature_leaf_storm(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, phase : Double, seed : Int32) -> Unit {
  let sw = 112
  let sh = 104
  let ground = 92.0
  vfx_scene_backdrop(field, palette, seed, 4, vfx_nature_y(0.0, ground, sw, sh))
  let ring_r = fn(y : Double) -> Double { 15.0 + 9.0 * vfx_clamp(-y / 64.0, 0.0, 1.0) }
  let leaves = fn(back : Bool) -> Unit {
    for i in 0..<28 {
      let life = 1.5 + vfx_hash(i, seed + 1) * 0.8
      let age = vfx_wrap(time / 2.4 + vfx_hash(i, seed + 2)) * life
      if age > life { continue }
      let k = age / life
      let turns = 1.4 + vfx_hash(i, seed + 3) * 0.8
      let th = vfx_hash(i, seed + 4) * vfx_nature_tau + turns * vfx_nature_tau * k
      let sn = @math.sin(th)
      if (sn > 0.0) == back { continue }
      let y = -(1.0 + 63.0 * @math.pow(k, 0.9)) - vfx_hash(i, seed + 5) * 6.0
      let fling = vfx_nature_smooth(0.75, 1.0, k)
      let rr = ring_r(y) * (0.85 + vfx_hash(i, seed + 6) * 0.3) + fling * 22.0
      let x = @math.cos(th) * rr
      let yy = y + sn * rr * 0.3
      let a = vfx_clamp(k * 7.0, 0.0, 1.0) * (1.0 - vfx_nature_smooth(0.85, 1.0, k))
      let o = (vfx_hash(i, seed + 7) * 3.0).floor().to_int() * 4
      let dark = if o == 8 { 0 } else { 1 }
      let shade = if o == 8 { 2 } else { 2 }
      let body = if o == 8 { 3 } else { 3 }
      let light = if o == 8 { 4 } else { 4 }
      vfx_nature_leaf(field, palette, x, yy, 6.5 + vfx_hash(i, seed + 8) * 2.5, 2.4 + vfx_hash(i, seed + 9) * 0.9, (vfx_hash(i, seed + 10) - 0.5) * 18.0 * age + th, age * (5.0 + vfx_hash(i, seed + 11) * 6.0), sw, ground, sh, dark, shade, body, light, a, seed + i)
      if !back && @math.cos(age * (5.0 + vfx_hash(i, seed + 11) * 6.0)).abs() > 0.97 { vfx_paint(field, palette, vfx_nature_x(x, sw, sh), vfx_nature_y(yy, ground, sw, sh), 5, 4, 70) }
    }}
  let wind = fn(back : Bool) -> Unit {
    for j in 0..<16 {
      let y0 = -(4.0 + vfx_hash(j, seed + 20) * 56.0)
      let r = ring_r(y0) * (1.0 + vfx_hash(j, seed + 21) * 0.25)
      let kt = 2 + (vfx_hash(j, seed + 22) * 2.0).floor().to_int()
      let span = 1.1 + vfx_hash(j, seed + 23) * 1.3
      let head = vfx_hash(j, seed + 24) * vfx_nature_tau + vfx_nature_tau * kt.to_double() * time / 2.4
      let rise = (vfx_hash(j, seed + 25) - 0.5) * 0.36
      let mut s = 0.0
      while s <= span {
        let th = head - s
        let sn = @math.sin(th)
        if (sn > 0.0) != back {
          let k = s / span
          let x = @math.cos(th) * r
          let y = y0 + sn * r * 0.3 + (th - head) * rise * 4.0
          let c = if back { if k < 0.3 { 2 } else { 1 } } else if k < 0.06 && vfx_hash(j, seed + 26) < 0.5 { 5 } else if k < 0.15 { 4 } else if k < 0.4 { 3 } else { 2 }
          if k < 0.45 { vfx_paint(field, palette, vfx_nature_x(x, sw, sh), vfx_nature_y(y, ground, sw, sh), c, 3, if c >= 4 { 25 } else { 0 }) }
          else { vfx_nature_blend(field, palette, x, y, sw, ground, sh, 1.6 * (1.0 - k), seed + j, c, 3, 0) }
        }
        s += 0.45 / r
      }
    }}
  let swirl = fn(back : Bool) -> Unit {
    for i in 0..<14 {
      let life = 0.6 + vfx_hash(i, seed + 30) * 0.5
      let age = vfx_wrap(time / 2.4 + vfx_hash(i, seed + 31)) * life
      if age > life { continue }
      let k = age / life
      let th = vfx_hash(i, seed + 32) * vfx_nature_tau + (6.0 + vfx_hash(i, seed + 33) * 3.0) * age
      let sn = @math.sin(th)
      if (sn > 0.0) == back { continue }
      let rr = 10.0 + vfx_hash(i, seed + 34) * 12.0 + k * 8.0
      let x = @math.cos(th) * rr
      let y = -1.0 - k * (2.0 + vfx_hash(i, seed + 35) * 6.0) + sn * rr * 0.25
      let s = (2.0 + vfx_hash(i, seed + 36) * 1.5) * (0.6 + k)
      vfx_nature_disc(field, palette, x, y, s, s, sw, ground, sh, (1.0 - k) * vfx_clamp(k * 6.0, 0.0, 1.0) * 0.3, seed + i, if back { 1 } else { 2 }, 2)
    }
    for j in 0..<6 {
      let rr = 12.0 + vfx_hash(j, seed + 40) * 12.0
      let th0 = vfx_hash(j, seed + 41) * vfx_nature_tau + vfx_nature_tau * 3.0 * time / 2.4
      let span = 0.5 + vfx_hash(j, seed + 42) * 0.5
      let mut s = 0.0
      while s < span {
        let th = th0 - s
        if (@math.sin(th) > 0.0) != back { vfx_nature_blend(field, palette, @math.cos(th) * rr, 0.5 + rr * 0.2 * @math.sin(th), sw, ground, sh, 1.0 - s / span, seed + j, if s < span * 0.4 { 2 } else { 1 }, 2, 0) }
        s += 0.6 / rr
      }
    }}
  vfx_nature_glow(field, 0.0, -30.0, 46.0, sw, ground, sh, 30)
  swirl(true); wind(true); leaves(true)
  swirl(false); wind(false); leaves(false)
  let _ = phase
}

fn vfx_nature_cloud_height(sheet : Int32, x : Double, ph : Double, seed : Int32, tongues : FixedArray[(Int32, Double, Double)]) -> Double {
  let hh = if sheet == 0 { 36.0 } else if sheet == 1 { 26.0 } else { 16.0 }
  let ee = if sheet == 0 { 0.84 } else if sheet == 1 { 0.96 } else { 1.04 }
  let flow = if sheet == 0 { 4.0 } else { 8.0 }
  let env = 1.0 - vfx_nature_smooth(0.5, 1.0, x.abs() / (96.0 * ee))
  let n = vfx_nature_tile(x.abs() * 0.07 - ph * flow, sheet.to_double() * 3.7, flow.to_int(), 0, seed + sheet)
  let mut h = hh * env * (0.55 + 0.45 * n)
  for t in tongues {
    let (side, tx, th) = t
    let behind = side.to_double() * (tx - x)
    if behind < -1.5 || behind > 30.0 { continue }
    let q = th * (1.0 - behind / 30.0).max(0.0).sqrt() * vfx_nature_smooth(-1.5, 1.5, behind)
    if q > h { h = q }
  }
  h
}

fn vfx_nature_poison_cloud(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let sw = 256
  let sh = 100
  let ground = 86.0
  vfx_scene_backdrop(field, palette, seed, 5, vfx_nature_y(0.0, ground, sw, sh))
  let ph = time / 4.0
  let pulse = 0.85 + 0.15 * @math.sin(vfx_nature_tau * time * 2.0 / 4.0)
  for x in -96..=96 { if x % 22 == 0 { vfx_nature_glow(field, x.to_double(), -3.0, 30.0, sw, ground, sh, (0.14 * pulse * (1.0 - x.to_double().abs() / 124.8) * 255.0).to_int()) } }
  for i in 0..<6 { let x = @math.sin(vfx_nature_tau * time / 4.0 + vfx_hash(i, seed + 7) * vfx_nature_tau) * 96.0 * (0.2 + vfx_hash(i, seed + 8) * 0.5); let k = 0.6 + 0.4 * @math.sin(vfx_nature_tau * time * 3.0 / 4.0 + i.to_double()); vfx_nature_glow(field, x, -(4.0 + vfx_hash(i, seed + 9) * 6.0), 14.0 + vfx_hash(i, seed + 10) * 8.0, sw, ground, sh, (0.2 * k * 255.0).to_int()) }
  for sheet in 0..<3 {
    let n = if sheet == 0 { 2 } else if sheet == 1 { 2 } else { 3 }
    let tongues : Array[(Int32, Double, Double)] = []
    for side in [-1, 1] {
      for i in 0..<n {
        let q = vfx_wrap(ph + i.to_double() / n.to_double() + sheet.to_double() * 0.17 + (if side > 0 { 0.5 / n.to_double() } else { 0.0 }))
        let hh = if sheet == 0 { 36.0 } else if sheet == 1 { 26.0 } else { 16.0 }
        tongues.push((side, side.to_double() * 96.0 * (0.3 + 0.82 * q), hh * (0.75 - 0.45 * q)))
      }
    }
    let tf = FixedArray::from_array(tongues)
    let dim = 2 - sheet
    for x in -120..=120 {
      let h = vfx_nature_cloud_height(sheet, x.to_double() + 0.5, ph, seed, tf)
      if h < 0.6 { continue }
      let top = (-h).round().to_int()
      for y in top..=1 {
        let v = vfx_clamp(-y.to_double() / h, 0.0, 1.0)
        let flow = if sheet == 0 { 4.0 } else { 8.0 }
        let streak = 0.7 + 0.3 * vfx_nature_tile(x.to_double() * 0.05 - ph * flow * (if x == 0 { 1.0 } else { if x < 0 { -1.0 } else { 1.0 } }), y.to_double() * 0.55, flow.to_int(), 0, seed + 9 + sheet)
        let lv = v - (streak - 0.7) * 0.6
        let mat = if y == top { (4 - dim).max(1) } else if lv < 0.16 { 6 - dim } else if lv < 0.42 { 5 - dim } else if lv < 0.68 { 4 - dim } else { (3 - dim).max(1) }
        let a = (if sheet == 0 { 0.46 } else if sheet == 1 { 0.5 } else { 0.56 }) * (if y == top { 0.65 } else { (0.6 + 0.4 * (1.0 - v)) * streak })
        vfx_nature_blend(field, palette, x.to_double(), y.to_double(), sw, ground, sh, a, seed + x * 17 + y, mat, 2, 0)
      }
    }
    for ti in 0..<tf.length() {
      let t = tf[ti]
      let (side, tx, th) = t
      let k = @math.sin(3.141592653589793 * vfx_wrap(ph + ti.to_double() / n.to_double()))
      if th < 4.0 { continue }
      let r = 1.8 + th * 0.22
      let cx = tx - side.to_double() * r * 0.6
      let cy = -th * 0.72
      let spin = -side.to_double() * vfx_hash(tx.round().to_int(), seed + 51) * vfx_nature_tau * 2.2
      let mut a = 0.0
      while a < 4.6 {
        let rr = r * (1.0 - a * 0.12)
        let px = cx + side.to_double() * @math.cos(spin + a) * rr
        let py = cy + @math.sin(spin + a) * rr
        let w = 1.6 * (1.0 - a / 6.0)
        let mut o = -w
        while o <= w {
          let qx = px + side.to_double() * @math.cos(spin + a) * o
          let qy = py + @math.sin(spin + a) * o
          vfx_nature_blend(field, palette, qx, qy, sw, ground, sh, 0.35 * k * (1.0 - a / 5.5), seed + a.round().to_int(), 4 - dim, 2, 0)
          o += 0.8
        }
        a += 0.1
      }
    }
  }
  for i in 0..<5 {
    let life = 2.4 + vfx_hash(i, seed + 60) * 0.8
    let age = vfx_wrap(time / 4.0 + vfx_hash(i, seed + 61)) * life
    if age > life { continue }
    let u = age / life
    let x0 = (vfx_hash(i, seed + 62) - 0.5) * 105.6
    let head = 14.0 + (13.0 + vfx_hash(i, seed + 63) * 6.0) * age
    let tail = (head - (34.0 + vfx_hash(i, seed + 64) * 14.0)).max(10.0)
    let fade = vfx_nature_smooth(0.0, 0.15, u) * (1.0 - vfx_nature_smooth(0.5, 1.0, u))
    let mut h = tail
    while h <= head {
      let s = (h - tail) / vfx_nature_max(1.0, head - tail)
      let tw = @math.cos(h * 0.22 + age * 2.4 + vfx_hash(i, seed + 65) * vfx_nature_tau)
      let w = 0.6 + 2.2 * tw.abs() * (1.0 - s * 0.5)
      let x = x0 + (3.0 + vfx_hash(i, seed + 66) * 2.0) * @math.sin(h * 0.12 + age + vfx_hash(i, seed + 67) * vfx_nature_tau) * (0.4 + s)
      let a = fade * @math.sin(3.141592653589793 * (s * 1.2).min(1.0)) * 0.32
      let mut o = -w
      while o <= w { let mat = if tw > 0.0 { if o.abs() < w * 0.5 { 5 } else { 4 } } else { if o.abs() < w * 0.5 { 2 } else { 1 } }; vfx_nature_blend(field, palette, x + o, -h, sw, ground, sh, a, seed + i, mat, 2, 0); o += 1.0 }
      h += 0.7
    }
  }
  for i in 0..<30 {
    let life = 1.5 + vfx_hash(i, seed + 70) * 1.1
    let age = vfx_wrap(time / 4.0 + vfx_hash(i, seed + 71)) * life
    if age > life { continue }
    let u = age / life
    let side = if vfx_hash(i, seed + 72) < 0.5 { -1.0 } else { 1.0 }
    let x = side * ((0.05 + vfx_hash(i, seed + 73) * 0.65) * 96.0 + age * (6.0 + vfx_hash(i, seed + 74) * 8.0))
    let y = -(2.0 + vfx_hash(i, seed + 75) * 18.0) - @math.sin(age * (1.5 + vfx_hash(i, seed + 76) * 1.5) + vfx_hash(i, seed + 77) * vfx_nature_tau) * 2.0
    let a = vfx_clamp(u * 5.0, 0.0, 1.0) * vfx_clamp((1.0 - u) * 3.0, 0.0, 1.0) * (0.6 + 0.4 * @math.sin(age * (6.0 + vfx_hash(i, seed + 78) * 4.0) + vfx_hash(i, seed + 79) * vfx_nature_tau))
    if a > 0.1 { vfx_paint(field, palette, vfx_nature_x(x, sw, sh), vfx_nature_y(y, ground, sw, sh), if a > 0.7 { 5 } else { 4 }, 4, 40) }
  }
  vfx_nature_glow(field, 0.0, -6.0, 86.4, sw, ground, sh, 25)
}

fn vfx_nature_quake(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let sw = 288
  let sh = 104
  let ground = 88.0
  vfx_scene_backdrop(field, palette, seed, 6, vfx_nature_y(0.0, ground, sw, sh))
  let jolts = [0.06, 0.5, 0.92]
  let close = 2.2
  let reach = 118.0
  let rift : Array[(Double, Int32)] = []
  let mut x = -reach
  while x <= reach { rift.push((x, (vfx_hash(x.round().to_int(), seed + 10) * 3.0).floor().to_int())); x += 2.5 + vfx_hash(x.round().to_int(), seed + 11) * 2.5 }
  let open = vfx_nature_out_cubic(vfx_clamp((time - jolts[0]) / 0.45, 0.0, 1.0)) * reach * (0.55 + 0.45 * vfx_nature_smooth(0.5, 0.8, time))
  let gap = fn(xx : Double) -> Double { (1.0 - vfx_nature_smooth(close, close + 0.5, time)) * (1.0 + 2.6 * (1.0 - xx.abs() / reach)) * (0.6 + 0.4 * vfx_nature_smooth(0.5, 1.12, time)) }
  let heat = vfx_nature_smooth(0.0, 0.3, time) * (1.0 - vfx_nature_smooth(1.4, 2.5, time)) * (0.8 + 0.2 * @math.sin(time * 17.0))
  let shake = fn() -> Double { let mut s = 0.0; for i in 0..<3 { let tj = jolts[i]; if time > tj { s += @math.exp(-(time - tj) * 9.0) * @math.sin((time - tj) * 80.0) * (1.6 - i.to_double() * 0.3) } }; s }
  let fade = 1.0 - vfx_nature_smooth(close + 0.3, close + 0.7, time)
  if time > 0.06 {
    for i in 1..<rift.length() {
      let (x0, d0) = rift[i - 1]
      let (x1, d1) = rift[i]
      if x0.abs() > open { continue }
      let mut xx = x0.ceil().to_int()
      while xx.to_double() < x1 {
        let u = (xx.to_double() - x0) / (x1 - x0)
        let d = (d0.to_double() + (d1 - d0).to_double() * u).round().to_int()
        let w = gap(xx.to_double())
        let px = xx.to_double() + shake()
        if w < 0.4 { vfx_nature_blend(field, palette, px, d.to_double(), sw, ground, sh, fade, seed + xx, 0, 1, 0) }
        else {
          vfx_paint(field, palette, vfx_nature_x(px, sw, sh), vfx_nature_y((d - 1).to_double(), ground, sw, sh), 3, 3, 0)
          let deep = vfx_hash((xx.to_double() / 3.0).floor().to_int(), seed + 41) + (w - 1.5) * 0.35
          let hot = heat * vfx_clamp(deep - 0.35, 0.0, 1.0) * 1.6
          for y in 0..<w.ceil().to_int() { let mat = if y.to_double() > w * 0.5 - 1.0 && hot > 0.25 { if hot > 0.9 && vfx_hash(xx, (time * 12.0).floor().to_int()) < 0.6 { 5 } else { 4 } } else if y.to_double() > w * 0.5 - 1.0 && hot > 0.08 { 2 } else { 0 }; vfx_paint(field, palette, vfx_nature_x(px, sw, sh), vfx_nature_y((d + y).to_double(), ground, sw, sh), mat, if mat >= 4 { 4 } else { 0 }, if mat >= 4 { 50 } else { 0 }) }
          vfx_paint(field, palette, vfx_nature_x(px, sw, sh), vfx_nature_y(d.to_double() + w.ceil(), ground, sw, sh), 0, 1, 0)
        }
        xx += 1
      }
    }
  }
  for i in 0..<18 {
    let sx = -110.0 + i.to_double() * 13.0 + (vfx_hash(i, seed + 20) - 0.5) * 4.0
    let mut triggered = -1.0
    for tj in jolts { if time >= tj && sx.abs() < open + 10.0 && vfx_hash(i, tj.round().to_int() * 31 + seed + 21) > 0.25 + sx.abs() / reach * 0.3 { triggered = tj } }
    if triggered < 0.0 { continue }
    let age = time - triggered
    let vy = -(70.0 + vfx_hash(i, seed + 22) * 100.0) * (1.0 - (if triggered == jolts[2] { 0.4 } else if triggered == jolts[1] { 0.2 } else { 0.0 })) * (1.0 - sx.abs() / reach * 0.5)
    let y = vy * age + 475.0 * age * age
    let a = age * (vfx_hash(i, seed + 23) - 0.5) * 16.0
    if y < 4.0 && time < close + 0.6 { vfx_nature_rock(field, palette, sx + shake(), y - 1.5 + vfx_nature_smooth(close, close + 0.6, time) * 4.0, 4.5 + vfx_hash(i, seed + 24) * 1.5, a, vfx_nature_stone(seed + i, 4), sw, ground, sh, 1.0 - vfx_nature_smooth(close, close + 0.6, time), seed + i, false) }
  }
  for event in 0..<3 {
    let born = jolts[event]
    let age = time - born
    if age < 0.0 { continue }
    let kk = 1.0 - event.to_double() * 0.2
    let ll = open + 10.0
    for i in 0..<(70.0 * kk).floor().to_int() {
      let life = 0.5 + vfx_hash(i, seed + 30 + event) * 0.7
      if age > life { continue }
      let x = (vfx_hash(i, seed + 31 + event) - 0.5) * 2.0 * ll
      let an = -1.5707963267948966 + (vfx_hash(i, seed + 32 + event) - 0.5) * 1.2
      let sp = (40.0 + vfx_hash(i, seed + 33 + event) * 160.0) * kk
      let px = x + @math.cos(an) * sp * age
      let py = -1.0 + @math.sin(an) * sp * age + 475.0 * age * age
      if py < 0.5 { vfx_paint(field, palette, vfx_nature_x(px, sw, sh), vfx_nature_y(py, ground, sw, sh), 3, 2 + i % 2, 0) }
    }
    for i in 0..<14 {
      let life = 1.0 + vfx_hash(i, seed + 40 + event) * 0.8
      if age > life { continue }
      let x = (vfx_hash(i, seed + 41 + event) - 0.5) * 1.8 * ll
      let y = -2.0 - (4.0 + vfx_hash(i, seed + 42 + event) * 16.0) * age
      let r = 2.0 + age * 3.0
      vfx_nature_disc(field, palette, x, y, r, r, sw, ground, sh, 0.3 * (1.0 - age / life), seed + i + event, 2, 1)
    }
    vfx_nature_glow(field, 0.0, -2.0, 60.0, sw, ground, sh, if age < 0.5 { (0.5 * kk * (1.0 - age / 0.5) * 255.0).to_int() } else { 0 })
  }
  vfx_nature_glow(field, 0.0, -3.0, 26.0, sw, ground, sh, (0.35 * heat * 255.0).to_int())
}
