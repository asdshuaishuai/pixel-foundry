///| Nature recipes, part D: root snare, spore burst and thorns.
fn vfx_nature_mask_init() -> FixedArray[Int32] {
  let rows = FixedArray::from_array([
    "...........kkk..........", "..........kAABk.........", ".........kAAABJk........",
    ".........kABBJJk........", ".........kBBBJCDk.......", ".........kBCJDDDk.......",
    ".........kkJJJDk........", ".......kkkkABBJCkk......", "......kAABCJBCCCkDk.....",
    "......kABBCJCCCmDkDk....", "......kBBCDDJCDDDkDk....", "......kABCDJDDDDDkk.....",
    ".....kAABDkDDDDJkk......", ".....kABCDkDDJJGkk......", ".....kABCkJJJGGGkk......",
    "....kJJCDkFFFGGGk.......", "....kAJJDkJJJGGGk.......", "....kJCJJkABBJGGk.......",
    ".....kJCCkBBCDJJJk......", ".....kCCCJBBCDJJDk......", ".....kCCCDJCCDkJDDk.....",
    "......kCDDJBCDkDDDk.....", ".......kDJJJCDkDDDkk....", ".......kJBCJCDkDDDkk....",
    ".......kBDJBCDkCDDkk....", "........kJJBCDkCDDk.....", "........kBBBCDkCCDDk....",
    "........kBBBCDkCCDDk....", ".........kBBCDkJDDDk....", "........kBJJJJkCJJJk....",
    "........kBBCCDkCCDDk....", "........kBBCDDkCDDk.....", "........kBCCDkCCDDk.....",
    "........kBCDDkCDDDk.....", ".......kJBCJkkkDJkkkk...", ".......kAJJAAAAkCCCCCk..",
    "........kkkkkkkkkkkkk...", "........................",
  ])
  let mask = FixedArray::make(24 * 38, 0)
  for y in 0..<38{ let line = rows[y].to_array(); for x in 0..<24{ if x < line.length() && line[x].to_int() != 46 { mask[y * 24 + x] = line[x].to_int() } } }
  mask
}
let g_vfx_nature_mask : FixedArray[Int32] = vfx_nature_mask_init()
fn vfx_nature_on(x : Int32, y : Int32) -> Bool { x >= 0 && y >= 0 && x < 24 && y < 38 && g_vfx_nature_mask[y * 24 + x] != 0 }
fn vfx_nature_tone(ch : Int32) -> Int32 { if ch == 65 || ch == 66 { 4 } else if ch == 67 || ch == 109 { 3 } else if ch == 68 || ch == 69 { 2 } else if ch == 70 || ch == 71 { 1 } else { 0 } }
fn vfx_nature_actor(field : CreatureField, palette : FixedArray[FixedArray[Int32]], sw : Int32, ground : Double, sh : Int32, material : Int32) -> Unit {
  for my in -1..=38{ for mx in -1..=24{ if vfx_nature_on(mx, my) || !(vfx_nature_on(mx - 1, my) || vfx_nature_on(mx + 1, my) || vfx_nature_on(mx, my - 1) || vfx_nature_on(mx, my + 1)) { continue }; vfx_paint(field, palette, vfx_nature_x((mx - 12).to_double(), sw, sh), vfx_nature_y((my - 38).to_double(), ground, sw, sh), 0, 0, 0) } }
  for my in 0..<38{ for mx in 0..<24{ let ch = g_vfx_nature_mask[my * 24 + mx]; if ch != 0 { vfx_paint(field, palette, vfx_nature_x((mx - 12).to_double(), sw, sh), vfx_nature_y((my - 38).to_double(), ground, sw, sh), material, vfx_nature_tone(ch), 0) } } }
}

fn vfx_nature_roots(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let sw = 128
  let sh = 96
  let ground = 78.0
  vfx_scene_backdrop(field, palette, seed, 7, vfx_nature_y(0.0, ground, sw, sh))
  let cinch = 0.62
  let brk = 1.75
  let squeeze = vfx_nature_smooth(cinch - 0.03, cinch + 0.05, time) * (1.0 - 0.4 * vfx_nature_smooth(cinch + 0.05, cinch + 0.25, time))
  let path = fn(i : Int32, s : Double, sq : Double) -> (Double, Double, Double) {
    let th0 = i.to_double() / 5.0 * vfx_nature_tau + (vfx_hash(i, seed + 10) - 0.5) * 0.6
    let dir = if i % 2 == 1 { 1.0 } else { -1.0 }
    let turns = 1.1 + vfx_hash(i, seed + 11) * 0.5
    let r0 = 14.0 + vfx_hash(i, seed + 12) * 5.0
    let leg = 8.0 + vfx_hash(i, seed + 13) * 2.0
    let hh = 13.0 + vfx_hash(i, seed + 14) * 8.0
    let th = th0 + dir * vfx_nature_tau * turns * s
    let rad = r0 + (leg - sq * 1.6 - r0) * vfx_nature_out_cubic((s * 3.5).min(1.0))
    (@math.cos(th) * rad, -hh * @math.pow(s, 1.05) + @math.sin(th) * rad * 0.34, @math.sin(th))
  }
  let root = fn(i : Int32, back : Bool) -> Unit {
    let at = 0.16 + i.to_double() * 0.07 + vfx_hash(i, seed + 15) * 0.04
    if time <= at || time >= brk { return }
    let g = vfx_nature_out_cubic((time - at) / 0.32)
    let n = (48.0 * g).floor().to_int()
    for k in 0..<n{
      let a = path(i, k.to_double() / 48.0, squeeze)
      let b = path(i, (k + 1).to_double() / 48.0, squeeze)
      let front = (a.2 + b.2) * 0.5 >= 0.0
      if front == back { continue }
      let dx = b.0 - a.0
      let dy = b.1 - a.1
      let len = (dx * dx + dy * dy).sqrt().max(0.001)
      let nx = -dy / len
      let ny = dx / len
      let up = if nx * -0.6 + ny * -0.8 > 0.0 { 1.0 } else { -1.0 }
      let w = (1.4 + 3.6 * @math.pow(1.0 - k.to_double() / 48.0, 0.8)) * 0.5 + 0.35
      for y in ((vfx_nature_min(a.1, b.1) - w - 1.0).floor().to_int())..=((vfx_nature_max(a.1, b.1) + w + 1.0).ceil().to_int()){
        if y > 0 { continue }
        for x in ((vfx_nature_min(a.0, b.0) - w - 1.0).floor().to_int())..=((vfx_nature_max(a.0, b.0) + w + 1.0).ceil().to_int()){
          let px = x.to_double() + 0.5 - a.0
          let py = y.to_double() + 0.5 - a.1
          let u = (px * dx + py * dy) / (len * len)
          if u < -0.2 || u > 1.2 { continue }
          let d = px * nx + py * ny
          if d.abs() > w { continue }
          let side = if d >= 0.0 { up } else { -up }
          let q = d.abs() / w
          let mut stop = if q > 0.72 { if side > 0.0 { 4 } else { 1 } } else if side > 0.0 { if q > 0.3 { 3 } else { 2 } } else { if q > 0.35 { 1 } else { 2 } }
          if q < 0.25 && vfx_hash((k.to_double() / 48.0 * 40.0).round().to_int(), seed + 3) < 0.4 { stop = 2 }
          if back && stop > 1 { stop -= 1 }
          vfx_paint(field, palette, vfx_nature_x(x.to_double(), sw, sh), vfx_nature_y(y.to_double(), ground, sw, sh), 3, stop, 0)
        }
      }
      if k % 7 == 3 && w > 1.2 { vfx_paint(field, palette, vfx_nature_x(a.0 - nx * up * (w + 1.0), sw, sh), vfx_nature_y(a.1 - ny * up * (w + 1.0), ground, sw, sh), 2, if back { 0 } else { 1 }, 0) }
    }}
  let open = vfx_nature_out_cubic(vfx_clamp(time / 0.25, 0.0, 1.0))
  let hot = vfx_nature_smooth(0.0, 0.3, time) * (1.0 - vfx_nature_smooth(0.5, 1.4, time))
  for side in [-1, 1] {
    let mut x = 0.0
    let mut k = 0
    while x.abs() < 22.0 {
      x += side.to_double() * (2.0 + vfx_hash(k, seed + 20) * 3.0)
      let y = (vfx_hash(k, seed + 21) * 3.0).floor()
      if k.to_double() < open * 8.0 { vfx_nature_line(field, palette, x - side.to_double() * 3.0, y + 1.0, x, y + 1.0, sw, ground, sh, 0, 0, 0); vfx_nature_line(field, palette, x - side.to_double() * 3.0, y, x, y, sw, ground, sh, 3, if hot > 0.5 { 4 } else if hot > 0.2 { 3 } else { 1 }, 0) }
      k += 1
    }
  }
  for i in 0..<5 { root(i, true) }
  vfx_nature_actor(field, palette, sw, ground, sh, 3)
  for i in 0..<5 {
    root(i, false)
    let at = 0.16 + i.to_double() * 0.07 + vfx_hash(i, seed + 15) * 0.04
    if time <= at || time >= brk { continue }
    for b in [0.35 + vfx_hash(i, seed + 30) * 0.2, 0.6 + vfx_hash(i, seed + 31) * 0.25] {
      let q = path(i, b, 1.0)
      let lk = vfx_clamp((time - cinch - 0.1 - b * 0.2) / 0.25, 0.0, 1.0)
      if lk <= 0.0 || q.2 < 0.0 { continue }
      vfx_nature_leaf(field, palette, q.0 + 2.0, q.1 - 2.0, 5.0 * lk, 1.6, -0.6 + @math.sin(time * 5.0 + b * 9.0) * 0.2, 0.3, sw, ground, sh, 1, 2, 3, 4, 1.0, seed + i)
    }
  }
  let e = time - cinch
  if e > 0.0 && e < 0.12 { for p in [(-8.0, -6.0), (8.0, -10.0), (-7.0, -15.0)] { let k = 1.0 - e / 0.12; vfx_nature_line(field, palette, p.0 - 5.0 * k, p.1, p.0 + 5.0 * k, p.1, sw, ground, sh, 4, 4, 60); vfx_nature_line(field, palette, p.0, p.1 - 5.0 * k, p.0, p.1 + 5.0 * k, sw, ground, sh, 4, 4, 60) } }
  if time >= brk {
    for i in 0..<60 {
      let age = time - brk
      let life = 0.7 + vfx_hash(i, seed + 40) * 0.25
      if age > life { continue }
      let p = path(i % 5, (i.to_double() * 4.0 / 60.0).min(0.99), 1.0)
      let x = p.0 + (if p.0 >= 0.0 { 1.0 } else { -1.0 }) * (25.0 + vfx_hash(i, seed + 41) * 60.0) * age + p.0 * 3.0 * age
      let y = p.1.min(-1.0) - (50.0 + vfx_hash(i, seed + 42) * 100.0) * age + 475.0 * age * age
      if y < 0.0 { vfx_nature_particle(field, palette, x, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1, sw, ground, sh, 3, 2, seed + i); vfx_paint(field, palette, vfx_nature_x(x, sw, sh), vfx_nature_y(y, ground, sw, sh), 3, 2 + i % 2, 0) }
    }
  }
  let hold = vfx_nature_smooth(0.3, cinch, time) * (1.0 - vfx_nature_smooth(brk, brk + 0.3, time)) * (0.8 + 0.2 * @math.sin(time * 8.0))
  vfx_nature_glow(field, 0.0, -12.0, 30.0, sw, ground, sh, (0.3 * hold * 255.0).to_int())
  vfx_nature_glow(field, 0.0, -1.0, 22.0, sw, ground, sh, (0.16 * hold * 255.0).to_int())}

fn vfx_nature_toadstool(field : CreatureField, palette : FixedArray[FixedArray[Int32]], g : Double, sx : Double, sy : Double, glow : Double, sink : Double, sw : Int32, ground : Double, sh : Int32, seed : Int32) -> Unit {
  if g < 0.05 { return }
  let h = 17.0 * g
  let cw = 17.0 * sx * g
  let ch = 13.0 * sy * g
  let top = sink - h
  for y in (top.floor().to_int())..=(sink.min(0.0).floor().to_int()) {
    for x in -4..=4 {
      let w = 3.0 + (y.to_double() - top) / h.max(0.001)
      if (x.to_double() + 0.5).abs() > w { continue }
      let q = (x.to_double() + 0.5 + w) / (2.0 * w)
      let stop = if (x.to_double() + 0.5).abs() > w - 0.8 { 1 } else if q < 0.4 { 4 } else if q < 0.7 { 3 } else { 2 }
      vfx_paint(field, palette, vfx_nature_x(x.to_double(), sw, sh), vfx_nature_y(y.to_double(), ground, sw, sh), 2, stop, 0)
    }
  }
  let gy = (top + 1.0).round().to_int()
  if gy <= 0 {
    for x in -cw.floor().to_int()..=cw.ceil().to_int() {
      let d = (x.to_double() + 0.5).abs() / cw.max(0.001)
      if d > 0.95 { continue }
      if glow > 0.05 { vfx_paint(field, palette, vfx_nature_x(x.to_double(), sw, sh), vfx_nature_y(gy.to_double(), ground, sw, sh), if glow > 0.6 && (x & 1) != 0 { 5 } else { 4 }, 4, 70) }
      else { vfx_paint(field, palette, vfx_nature_x(x.to_double(), sw, sh), vfx_nature_y(gy.to_double(), ground, sw, sh), 2, 2 + (x & 1), 0) }
    }
  }
  for y in (top - ch - 1.0).floor().to_int()..=(top + 1.0).ceil().to_int() {
    if y > 0 { continue }
    for x in (-cw - 1.0).floor().to_int()..=(cw + 1.0).ceil().to_int() {
      let dx = x.to_double() / cw.max(0.001)
      let dy = (top - y.to_double()) / ch.max(0.001)
      let d = dx * dx + dy * dy
      if dy < -0.12 || d > 1.12 { continue }
      let mut stop = if dx < -0.35 && dy > 0.45 { 4 } else if dx < 0.05 && dy > 0.3 { 3 } else if dy < 0.18 { 1 } else if dx > 0.55 { 1 } else { 2 }
      for spot in [(-0.45, 0.45, 1.4), (0.1, 0.72, 1.8), (0.55, 0.38, 1.2), (-0.12, 0.25, 1.0), (0.3, 0.12, 0.9), (-0.7, 0.16, 0.8)] {
        let ex = (dx - spot.0) * cw
        let ey = (dy - spot.1) * ch
        if ex * ex + ey * ey * 1.6 < spot.2 * spot.2 * g * g { stop = if ex < 0.0 && ey > 0.0 { 4 } else { 3 } }
      }
      vfx_paint(field, palette, vfx_nature_x(x.to_double(), sw, sh), vfx_nature_y(y.to_double(), ground, sw, sh), 2, stop, 0)
    }
  }
  vfx_paint(field, palette, vfx_nature_x(-cw * 0.45, sw, sh), vfx_nature_y(top - ch * 0.8, ground, sw, sh), 3, 4, 40)
  if glow > 0.05 { vfx_nature_glow(field, 0.0, gy.to_double() + 2.0, cw * 1.5 + 6.0, sw, ground, sh, (0.5 * glow * 255.0).to_int()) }
  let _ = seed}

fn vfx_nature_spores(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let sw = 212
  let sh = 132
  let ground = 118.0
  vfx_scene_backdrop(field, palette, seed, 8, vfx_nature_y(0.0, ground, sw, sh))
  let g = vfx_nature_out_back(vfx_clamp(time / 0.32, 0.0, 1.0), 1.6) * (1.0 - vfx_nature_in_cubic(vfx_clamp((time - 2.15) / 0.45, 0.0, 1.0)))
  let charge = vfx_nature_smooth(0.32, 0.8, time)
  let sx = if time < 0.8 { 1.0 + 0.28 * charge + @math.sin(time * 70.0) * 0.04 * charge } else { let e = time - 0.8; 1.0 + 0.25 * @math.exp(-e * 7.0) * @math.cos(e * 26.0) }
  let sy = if time < 0.8 { 1.0 + 0.22 * charge - @math.sin(time * 70.0) * 0.04 * charge } else { let e = time - 0.8; 1.0 - 0.35 * @math.exp(-e * 7.0) * @math.cos(e * 26.0) }
  let glow = if time < 0.8 { charge * (0.75 + 0.25 * @math.sin(time * (20.0 + 30.0 * charge))) } else { (1.0 - (time - 0.8) * 1.5).max(0.0) }
  let sink = vfx_nature_in_cubic(vfx_clamp((time - 2.15) / 0.45, 0.0, 1.0)) * 20.0
  let k = charge * (1.0 - vfx_nature_smooth(1.0, 2.0, time))
  if k > 0.0 {
    for x in -20..=20 { vfx_nature_blend(field, palette, x.to_double(), 0.0, sw, ground, sh, k * (1.0 - x.to_double().abs() / 21.0), seed + x, if x.abs() < 10 { 4 } else { 3 }, 3, 0) }
    vfx_nature_glow(field, 0.0, -2.0, 30.0, sw, ground, sh, (0.25 * k * 255.0).to_int())}
  vfx_nature_toadstool(field, palette, g, sx, sy, glow, sink, sw, ground, sh, seed)
  for i in 0..<36 {
    let born = 0.8
    let age = time - born
    let life = if i < 30 { 1.6 + vfx_hash(i, seed + 10) * 0.6 } else { 0.8 + vfx_hash(i, seed + 10) * 0.3 }
    if age < 0.0 || age > life { continue }
    let an = -1.5707963267948966 + (vfx_hash(i, seed + 11) - 0.5) * (if i < 30 { 2.2 } else { 2.8 })
    let sp = if i < 30 { 15.0 + vfx_hash(i, seed + 12) * 80.0 } else { 30.0 + vfx_hash(i, seed + 12) * 40.0 }
    let x0 = (vfx_hash(i, seed + 13) - 0.5) * (if i < 30 { 16.0 } else { 24.0 })
    let y0 = if i < 30 { -20.0 + (vfx_hash(i, seed + 14) - 0.5) * 6.0 } else { -5.0 }
    let vx = @math.cos(an) * sp * (if i < 30 { 1.3 } else { 1.0 })
    let vy = @math.sin(an) * sp - (if i < 30 { 10.0 } else { 8.0 })
    let rise = if i < 30 { 5.0 + vfx_hash(i, seed + 15) * 5.0 } else { 4.0 + vfx_hash(i, seed + 15) * 4.0 }
    let e = 1.0 - @math.exp(-age * 2.2)
    let x = x0 + vx / 2.2 * e + @math.sin(time * 1.7 + vfx_hash(i, seed + 16) * 100.0) * 2.5 * age.min(1.0)
    let y = y0 + vy / 2.2 * e - rise * age + @math.sin(time * 1.3 + vfx_hash(i, seed + 17) * 200.0) * 1.5 * age.min(1.0)
    let u = age / life
    let r0 = if i < 30 { 3.0 + vfx_hash(i, seed + 18) * 2.0 } else { 2.0 + vfx_hash(i, seed + 18) }
    let r1 = if i < 30 { 8.0 + vfx_hash(i, seed + 19) * 6.0 } else { 4.0 + vfx_hash(i, seed + 19) * 2.0 }
    let r = r0 + (r1 - r0) * (1.0 - @math.pow(1.0 - (age / 1.2).min(1.0), 3.0))
    let a = vfx_clamp(age / 0.15, 0.0, 1.0) * (1.0 - vfx_clamp((u - 0.4) / 0.6, 0.0, 1.0))
    vfx_nature_gas(field, palette, x, y, r, a * 0.62, sw, ground, sh, seed + i, 1, 3, 4, if u < 0.5 { 5 } else { -1 })
  }
  for i in 0..<40 {
    let age = time - 0.8
    let life = 1.0 + vfx_hash(i, seed + 30) * 1.0
    if age < 0.0 || age > life { continue }
    let an = -1.5707963267948966 + (vfx_hash(i, seed + 31) - 0.5) * 2.8
    let sp = 40.0 + vfx_hash(i, seed + 32) * 120.0
    let kk = if vfx_hash(i, seed + 33) < 0.5 { 0.35 } else { 0.7 }
    let x = (vfx_hash(i, seed + 34) - 0.5) * 10.0 + @math.cos(an) * sp * kk * age
    let y = -20.0 + @math.sin(an) * sp * kk * age + 60.0 * age * age
    if y < 0.0 { vfx_paint(field, palette, vfx_nature_x(x, sw, sh), vfx_nature_y(y, ground, sw, sh), 4, 3 + i % 2, 30) }
  }
  for i in 0..<20 {
    let born = 0.9 + vfx_hash(i, seed + 40) * 1.5
    let age = time - born
    let life = 0.9 + vfx_hash(i, seed + 41) * 0.6
    if age < 0.0 || age > life { continue }
    let x = (vfx_hash(i, seed + 42) - 0.5) * 80.0 + (vfx_hash(i, seed + 43) - 0.5) * 16.0 * age
    let y = -(30.0 + vfx_hash(i, seed + 44) * 40.0) + (4.0 + vfx_hash(i, seed + 45) * 10.0) * age
    vfx_paint(field, palette, vfx_nature_x(x, sw, sh), vfx_nature_y(y, ground, sw, sh), if i % 2 == 0 { 5 } else { 4 }, 4, 40)
  }
  if time >= 0.8 && time < 0.9 { vfx_nature_glow(field, 0.0, -20.0, 70.0, sw, ground, sh, ((1.0 - (time - 0.8) / 0.1) * 180.0).to_int()) }}

fn vfx_nature_thorns(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let sw = 232
  let sh = 92
  let ground = 78.0
  vfx_scene_backdrop(field, palette, seed, 9, vfx_nature_y(0.0, ground, sw, sh))
  let list : FixedArray[(Double, Double, Double, Double, Double, Double)] = FixedArray::make(6, (0.0, 0.0, 0.0, 0.0, 0.0, 0.0))
  for i in 0..<6 {
    let k = i.to_double() / 5.0
    let h = 12.0 + 36.0 * k + (vfx_hash(i, seed + 10) - 0.5) * 3.0
    list[i] = (10.0 + i.to_double() * 104.0 / 5.0 + (vfx_hash(i, seed + 11) - 0.5) * 6.0, h, 6.0 + 9.0 * k, (vfx_hash(i, seed + 12) - 0.5) * 2.0 + k * 2.0, h * (0.14 + vfx_hash(i, seed + 13) * 0.08), 0.12 + i.to_double() * 0.075)
  }
  let run = vfx_nature_out_cubic(vfx_clamp((time - 0.04) / 0.5, 0.0, 1.0)) * (list[5].0 + 8.0)
  let fade = 1.0 - vfx_nature_smooth(1.9, 2.3, time)
  for x in -2..=run.floor().to_int() {
    let hot = vfx_clamp(1.0 - (run - x.to_double()) / 18.0, 0.0, 1.0) * (1.0 - vfx_nature_smooth(0.6, 1.2, time))
    let h = vfx_hash(x, seed + 31)
    vfx_nature_blend(field, palette, x.to_double(), 0.0, sw, ground, sh, fade, seed + x, if hot > 0.4 { 4 } else if hot > 0.1 { 3 } else { 0 }, if hot > 0.4 { 4 } else { 1 }, 0)
    if h < 0.5 { vfx_nature_blend(field, palette, x.to_double(), 1.0, sw, ground, sh, fade * 0.8, seed + x + 1, 0, 1, 0) }
    if h < 0.15 { vfx_nature_blend(field, palette, x.to_double(), -1.0, sw, ground, sh, fade, seed + x + 2, 2, 2, 0) }
  }
  for i in 0..<6 {
    let s = list[i]
    let at = s.5
    let g = if time < at { 0.0 } else { vfx_nature_out_back((time - at) / 0.11, 2.4) }
    let sink = vfx_nature_smooth(1.45 + i.to_double() * 0.06, 1.81 + i.to_double() * 0.06, time)
    if g <= 0.0 || sink >= 1.0 { continue }
    let hh = s.1 * g
    let base = sink * s.1 * 1.05
    let cx = fn(u : Double) -> Double { s.0 + s.3 * u + s.4 * @math.pow(u, 2.4) }
    let hw = fn(u : Double) -> Double { s.2 * 0.5 * @math.pow(1.0 - u, 0.9) + 0.25 }
    let inside = fn(px : Int32, py : Int32) -> Bool { let u = (base - (py.to_double() + 0.5)) / hh.max(0.001); u >= 0.0 && u <= 1.0 && py.to_double() + 0.5 <= 0.0 && (px.to_double() + 0.5 - cx(u)).abs() <= hw(u) }
    for py in (base - hh - 1.0).floor().to_int()..=base.min(0.0).ceil().to_int() {
      for px in (s.0 - s.2 - s.4.abs() - 6.0).floor().to_int()..=(s.0 + s.2 * 0.5 + s.3.abs() + s.4.abs() + 2.0).ceil().to_int() {
        if !inside(px, py) {
          if inside(px - 1, py) || inside(px + 1, py) || inside(px, py + 1) || inside(px, py - 1) { vfx_paint(field, palette, vfx_nature_x(px.to_double(), sw, sh), vfx_nature_y(py.to_double(), ground, sw, sh), 0, 0, 0) }
          continue
        }
        let u = (base - (py.to_double() + 0.5)) / hh.max(0.001)
        let c = cx(u)
        let r = hw(u)
        let q = (px.to_double() + 0.5 - (c - r)) / (2.0 * r)
        let mut stop = if q < 0.0 { 2 } else if q < 0.16 { 4 } else if q < 0.36 { 3 } else if q < 0.46 { 4 } else if q < 0.7 { 2 } else if q < 0.86 { 1 } else { 0 }
        if u > 0.86 { stop = if q < 0.6 { 4 } else { 3 } }
        if stop < 4 && stop > 0 && vfx_hash(px, (py.to_double() - base).floor().to_int() * 31 + i) < 0.12 { stop -= 1 }
        vfx_paint(field, palette, vfx_nature_x(px.to_double(), sw, sh), vfx_nature_y(py.to_double(), ground, sw, sh), 3, stop, if stop == 4 { 30 } else { 0 })
      }
    }
    if hh > 14.0 {
      let y0 = base - 0.34 * hh
      let y1 = base - 0.46 * hh
      let e0 = cx(0.34) - hw(0.34)
      let e1 = cx(0.46) - hw(0.46)
      let l = s.2 * 0.45
      vfx_nature_line(field, palette, e0, y0, e1 - l, y1 - l * 0.7, sw, ground, sh, 2, 1, 0)
      vfx_paint(field, palette, vfx_nature_x(e1 - l, sw, sh), vfx_nature_y(y1 - l * 0.7, ground, sw, sh), 3, 4, 50)
    }
    let lk = vfx_clamp((time - at - 0.04) / 0.18, 0.0, 1.0) * (1.0 - sink)
    if lk > 0.05 {
      for item in [(-1, -2.5, 1.0), (1, -0.55, 0.9), (-1, -1.9, 0.7)] {
        let (sd, a0, sz) = item
        let la = a0 + sd.to_double() * 0.25 * (1.0 - lk) + @math.sin(time * 4.0 + s.0) * 0.06
        let len = (5.0 + s.2 * 0.45) * sz * lk
        vfx_nature_leaf(field, palette, s.0 + sd.to_double() * s.2 * 0.5 + @math.cos(la) * len * 0.5, -1.0 + @math.sin(la) * len * 0.5, len, 1.4 + s.2 * 0.1 * sz, la, 0.35, sw, ground, sh, 1, 2, 3, 4, 1.0, seed + i)
      }
    }
    let age = time - at
    if age < 0.3 { vfx_nature_glow(field, s.0, -s.1 * 0.5 * g, s.1 * 0.6 + 6.0, sw, ground, sh, (0.35 * (1.0 - age / 0.3) * 255.0).to_int()) }
    if age >= 0.0 && age < 1.2 {
      for j in 0..<26 {
        let life = 0.5 + vfx_hash(j, seed + 50 + i) * 0.7
        if age > life { continue }
        let an = -1.5707963267948966 + (vfx_hash(j, seed + 51 + i) - 0.5) * 2.2
        let sp = (60.0 + vfx_hash(j, seed + 52 + i) * 170.0) * (0.6 + 0.6 * s.1 / 48.0)
        let x = s.0 + (vfx_hash(j, seed + 53 + i) - 0.5) * s.2 * 0.66 + @math.cos(an) * sp * age
        let y = -1.0 + @math.sin(an) * sp * age + 475.0 * age * age
        if y < 0.5 { vfx_paint(field, palette, vfx_nature_x(x, sw, sh), vfx_nature_y(y, ground, sw, sh), 3, 2 + j % 2, 0) }
      }
    }
  }
  if time < 1.2 { vfx_nature_glow(field, 0.0, -2.0, 30.0, sw, ground, sh, ((1.0 - vfx_nature_smooth(0.6, 1.2, time)) * 60.0).to_int()) }}
