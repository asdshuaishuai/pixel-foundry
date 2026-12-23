///| Spawn recipes, part A: shared actor/source rasterizers, poof, coin drop
///| and disintegrate. Every particle is evaluated from its birth time.
fn vfx_spawn_mask_init() -> FixedArray[Int32] {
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
let g_vfx_spawn_mask : FixedArray[Int32] = vfx_spawn_mask_init()
fn vfx_spawn_on(x : Int32, y : Int32) -> Bool { x >= 0 && y >= 0 && x < 24 && y < 38 && g_vfx_spawn_mask[y * 24 + x] != 0 }
fn vfx_spawn_tone(ch : Int32) -> Int32 { if ch == 65 || ch == 66 { 4 } else if ch == 67 || ch == 109 { 3 } else if ch == 68 || ch == 69 { 2 } else if ch == 70 || ch == 71 { 1 } else { 0 } }
fn vfx_spawn_actor(field : CreatureField, palette : FixedArray[FixedArray[Int32]], sw : Int32, ground : Double, sh : Int32) -> Unit {
  for my in -1..=38{ for mx in -1..=24{ if vfx_spawn_on(mx, my) || !(vfx_spawn_on(mx - 1, my) || vfx_spawn_on(mx + 1, my) || vfx_spawn_on(mx, my - 1) || vfx_spawn_on(mx, my + 1)) { continue }; vfx_paint(field, palette, vfx_spawn_x((mx - 12).to_double(), sw, sh), vfx_spawn_y((my - 38).to_double(), ground, sw, sh), 0, 0, 0) } }
  for my in 0..<38{ for mx in 0..<24{ let ch = g_vfx_spawn_mask[my * 24 + mx]; if ch != 0 { vfx_paint(field, palette, vfx_spawn_x((mx - 12).to_double(), sw, sh), vfx_spawn_y((my - 38).to_double(), ground, sw, sh), 3, vfx_spawn_tone(ch), 0) } } }
}
fn vfx_spawn_stone(seed : Int32, count : Int32) -> FixedArray[(Double, Double)] {
  let n = if count < 5 { 5 } else if count > 8 { 8 } else { count }
  let a0 = vfx_hash(seed, 11) * vfx_spawn_tau
  let squash = 0.7 + vfx_hash(seed, 12) * 0.3
  let pts = FixedArray::make(n, (0.0, 0.0))
  for i in 0..<n{ let a = a0 + (i.to_double() + (vfx_hash(seed, i * 31 + 13) - 0.5) * 0.56) * vfx_spawn_tau / n.to_double(); let r = 0.72 + vfx_hash(seed, i * 31 + 14) * 0.4; pts[i] = (@math.cos(a) * r, @math.sin(a) * r * squash) }
  pts
}
fn vfx_spawn_in_poly(pts : FixedArray[(Double, Double)], x : Double, y : Double) -> Bool {
  let mut inside = false
  let mut j = pts.length() - 1
  for i in 0..<(pts.length()){ let (xi, yi) = pts[i]; let (xj, yj) = pts[j]; if (yi > y) != (yj > y) && x < (xj - xi) * (y - yi) / (yj - yi) + xi { inside = !inside }; j = i }
  inside
}
fn vfx_spawn_rock(field : CreatureField, palette : FixedArray[FixedArray[Int32]], x : Double, y : Double, size : Double, angle : Double, pts : FixedArray[(Double, Double)], sw : Int32, ground : Double, sh : Int32, coverage : Double, seed : Int32, white : Bool) -> Unit {
  if size < 0.5 || coverage <= 0.0 { return }
  if size < 1.4 { vfx_spawn_blend(field, palette, x, y, sw, ground, sh, coverage, seed, 3, 3, 0); vfx_spawn_blend(field, palette, x + 1.0, y, sw, ground, sh, coverage, seed + 1, 2, 2, 0); return }
  let ca = @math.cos(angle)
  let sa = @math.sin(angle)
  let verts = FixedArray::make(pts.length(), (0.0, 0.0))
  for i in 0..<(pts.length()){ let (u, v) = pts[i]; verts[i] = ((u * ca - v * sa) * size, (u * sa + v * ca) * size) }
  let x0 = (x - size * 1.25 - 1.0).floor().to_int()
  let y0 = (y - size * 1.25 - 1.0).floor().to_int()
  let n = (size * 2.5 + 3.0).ceil().to_int()
  let at = fn(i : Int32, j : Int32) -> Bool { i >= 0 && j >= 0 && i < n && j < n && vfx_spawn_in_poly(verts, (x0 + i).to_double() + 0.5 - x, (y0 + j).to_double() + 0.5 - y) }
  for j in -1..=n{ for i in -1..=n{ let inside = at(i, j); let edge = !inside && (at(i - 1, j) || at(i + 1, j) || at(i, j - 1) || at(i, j + 1)); if !inside && !edge { continue }; let dx = (x0 + i).to_double() + 0.5 - x; let dy = (y0 + j).to_double() + 0.5 - y; let stop = if white { 4 } else if edge { if dx - dy * 0.8 < 0.0 { 4 } else { 1 } } else if dx < 0.0 && dy < 0.0 { 4 } else if dx + dy > 0.0 { 2 } else { 3 }; vfx_spawn_blend(field, palette, (x0 + i).to_double(), (y0 + j).to_double(), sw, ground, sh, coverage, seed + i * 17 + j, 3, stop, 0) } }
}

let vfx_spawn_tau : Double = 6.283185307179586
fn vfx_spawn_max(a : Double, b : Double) -> Double { if a > b { a } else { b } }
fn vfx_spawn_min(a : Double, b : Double) -> Double { if a < b { a } else { b } }
fn vfx_spawn_x(x : Double, sw : Int32, sh : Int32) -> Int32 { vfx_source_x(x, sw, sh) }
fn vfx_spawn_y(y : Double, ground : Double, sw : Int32, sh : Int32) -> Int32 { vfx_source_y(y, ground, sw, sh) }
fn vfx_spawn_line(field : CreatureField, palette : FixedArray[FixedArray[Int32]], x0 : Double, y0 : Double, x1 : Double, y1 : Double, sw : Int32, ground : Double, sh : Int32, material : Int32, stop : Int32, light : Int32) -> Unit {
  vfx_line(field, palette, vfx_spawn_x(x0, sw, sh), vfx_spawn_y(y0, ground, sw, sh), vfx_spawn_x(x1, sw, sh), vfx_spawn_y(y1, ground, sw, sh), material, stop, light)
}
fn vfx_spawn_blend(field : CreatureField, palette : FixedArray[FixedArray[Int32]], x : Double, y : Double, sw : Int32, ground : Double, sh : Int32, coverage : Double, seed : Int32, material : Int32, stop : Int32, light : Int32) -> Unit {
  if coverage > 0.0 { vfx_paint_dither(field, palette, vfx_spawn_x(x, sw, sh), vfx_spawn_y(y, ground, sw, sh), material, stop, coverage, seed, light) }
}
fn vfx_spawn_disc(field : CreatureField, palette : FixedArray[FixedArray[Int32]], cx : Double, cy : Double, rx : Double, ry : Double, sw : Int32, ground : Double, sh : Int32, coverage : Double, seed : Int32, material : Int32, stop : Int32) -> Unit {
  if rx <= 0.0 || ry <= 0.0 || coverage <= 0.0 { return }
  for y in ((cy - ry).floor().to_int())..=((cy + ry).ceil().to_int()){
    for x in ((cx - rx).floor().to_int())..=((cx + rx).ceil().to_int()){
      let dx = (x.to_double() + 0.5 - cx) / rx
      let dy = (y.to_double() + 0.5 - cy) / ry
      if dx * dx + dy * dy <= 1.0 && vfx_hash(x * 131 + y * 17, seed) <= coverage { vfx_paint(field, palette, vfx_spawn_x(x.to_double(), sw, sh), vfx_spawn_y(y.to_double(), ground, sw, sh), material, stop, 0) }
    }
  }}
fn vfx_spawn_ring(field : CreatureField, palette : FixedArray[FixedArray[Int32]], cx : Double, cy : Double, rx : Double, ry : Double, width : Double, sw : Int32, ground : Double, sh : Int32, coverage : Double, seed : Int32, material : Int32, stop : Int32) -> Unit {
  if rx <= 0.0 || ry <= 0.0 { return }
  for y in ((cy - ry - width).floor().to_int())..=((cy + ry + width).ceil().to_int()){
    for x in ((cx - rx - width).floor().to_int())..=((cx + rx + width).ceil().to_int()){
      let dx = (x.to_double() + 0.5 - cx) / rx
      let dy = (y.to_double() + 0.5 - cy) / ry
      if ((dx * dx + dy * dy).sqrt() - 1.0).abs() * vfx_spawn_max(rx, ry) <= width && vfx_hash(x * 131 + y * 17, seed) <= coverage { vfx_paint(field, palette, vfx_spawn_x(x.to_double(), sw, sh), vfx_spawn_y(y.to_double(), ground, sw, sh), material, stop, 0) }
    }
  }}
fn vfx_spawn_glow(field : CreatureField, x : Double, y : Double, radius : Double, sw : Int32, ground : Double, sh : Int32, power : Int32) -> Unit {
  let scale = vfx_source_canonical_scale(sw, sh)
  vfx_light(field, vfx_spawn_x(x, sw, sh), vfx_spawn_y(y, ground, sw, sh), (radius.abs() * scale).round().to_int(), power)
}
fn vfx_spawn_out_cubic(x : Double) -> Double { let t = vfx_clamp(x, 0.0, 1.0); 1.0 - @math.pow(1.0 - t, 3.0) }
fn vfx_spawn_in_cubic(x : Double) -> Double { let t = vfx_clamp(x, 0.0, 1.0); t * t * t }
fn vfx_spawn_out_back(x : Double, s : Double) -> Double { let t = vfx_clamp(x, 0.0, 1.0); if t <= 0.0 { 0.0 } else if t >= 1.0 { 1.0 } else { 1.0 + (s + 1.0) * @math.pow(t - 1.0, 3.0) + s * (t - 1.0) * (t - 1.0) } }
fn vfx_spawn_smooth(a : Double, b : Double, x : Double) -> Double { vfx_smooth((x - a) / (b - a)) }
fn vfx_spawn_travel(v : Double, g : Double, drag : Double, age : Double) -> Double { if drag <= 0.0 { v * age + 0.5 * g * age * age } else { (g / drag) * age + ((v - g / drag) * (1.0 - @math.exp(-drag * age))) / drag } }
fn vfx_spawn_noise2(x : Double, y : Double, seed : Int32) -> Double {
  let ix = x.floor().to_int()
  let iy = y.floor().to_int()
  let fx = x - ix.to_double()
  let fy = y - iy.to_double()
  let ux = fx * fx * (3.0 - 2.0 * fx)
  let uy = fy * fy * (3.0 - 2.0 * fy)
  let a = vfx_hash(ix, iy * 131 + seed)
  let b = vfx_hash(ix + 1, iy * 131 + seed)
  let c = vfx_hash(ix, (iy + 1) * 131 + seed)
  let d = vfx_hash(ix + 1, (iy + 1) * 131 + seed)
  let top = a + (b - a) * ux
  let bottom = c + (d - c) * ux
  (top + (bottom - top) * uy) * 2.0 - 1.0
}
fn vfx_spawn_body_list() -> Array[(Int32, Int32, Int32)] {
  let out : Array[(Int32, Int32, Int32)] = []
  for my in 0..<38{ for mx in 0..<24{ if vfx_spawn_on(mx, my) { out.push((mx, my, vfx_spawn_tone(g_vfx_spawn_mask[my * 24 + mx]))) } } }
  out
}
fn vfx_spawn_body(_field : CreatureField, _palette : FixedArray[FixedArray[Int32]], sw : Int32, ground : Double, sh : Int32, draw : (Int32, Int32, Int32, Int32) -> Unit) -> Unit {
  for b in vfx_spawn_body_list() { let (mx, my, _tone) = b; draw(mx, my, vfx_spawn_x((mx - 12).to_double(), sw, sh), vfx_spawn_y((my - 38).to_double(), ground, sw, sh)) }
}
fn vfx_spawn_rim() -> Array[(Int32, Int32)] {
  let out : Array[(Int32, Int32)] = []
  for my in -1..=38 { for mx in -1..=24 { if !vfx_spawn_on(mx, my) && (vfx_spawn_on(mx - 1, my) || vfx_spawn_on(mx + 1, my) || vfx_spawn_on(mx, my - 1) || vfx_spawn_on(mx, my + 1)) { out.push((mx, my)) } } }
  out
}
fn vfx_spawn_star(field : CreatureField, palette : FixedArray[FixedArray[Int32]], x : Double, y : Double, radius : Double, sw : Int32, ground : Double, sh : Int32, material : Int32, stop : Int32, seed : Int32) -> Unit {
  let r = radius.round().to_int()
  if r <= 0 { return }
  for i in 0..<8 { let a = i.to_double() / 8.0 * vfx_spawn_tau; let len = r.to_double() * (0.75 + vfx_hash(i, seed) * 0.25); vfx_spawn_line(field, palette, x, y, x + @math.cos(a) * len, y + @math.sin(a) * len, sw, ground, sh, material, stop, 0) }
}

fn vfx_spawn_poof(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let sw = 112
  let sh = 92
  let ground = 80.0
  vfx_scene_backdrop(field, palette, seed, 4, vfx_spawn_y(0.0, ground, sw, sh))
  let cy = -17.0
  let balls : Array[(Double, Double, Double, Double, Double, Double, Double, Double)] = []
  for i in 0..<21 {
    let ring = i < 9
    let small = i >= 16
    let a = if ring { i.to_double() / 9.0 * vfx_spawn_tau + (vfx_hash(i, seed + 10) - 0.5) * 0.4 } else { vfx_hash(i, seed + 10) * vfx_spawn_tau }
    let sp = if ring { 95.0 + vfx_hash(i, seed + 11) * 45.0 } else if small { 170.0 + vfx_hash(i, seed + 11) * 70.0 } else { 20.0 + vfx_hash(i, seed + 11) * 40.0 }
    let r = if ring { 5.0 + vfx_hash(i, seed + 12) * 2.0 } else if small { 2.2 + vfx_hash(i, seed + 12) * 1.4 } else { 6.5 + vfx_hash(i, seed + 12) * 2.0 }
    let r0 = if ring { r * 0.5 } else if small { r * 0.6 } else { 4.0 }
    let x = @math.cos(a) * (if ring { 3.0 } else if small { 4.0 } else { 2.0 })
    let y = cy + @math.sin(a) * (if ring { 3.0 } else if small { 4.0 } else { 2.0 })
    let vx = @math.cos(a) * sp
    let vy = @math.sin(a) * sp * (if small { 0.75 } else if ring { 0.8 } else { 1.0 }) - (if small { 10.0 } else if ring { 12.0 } else { 16.0 })
    let life = if ring { 0.7 + vfx_hash(i, seed + 13) * 0.35 } else if small { 0.32 + vfx_hash(i, seed + 13) * 0.18 } else { 0.85 + vfx_hash(i, seed + 13) * 0.35 }
    let delay = if ring { vfx_hash(i, seed + 14) * 0.03 } else if small { 0.01 + vfx_hash(i, seed + 14) * 0.03 } else { 0.02 + vfx_hash(i, seed + 14) * 0.04 }
    balls.push((x, y, vx, vy, r0, r, life, delay))
  }
  for b in balls {
    let (x0, y0, vx, vy, r0, r1, life, delay) = b
    let age = time - delay
    if age < 0.0 || age > life { continue }
    let u = age / life
    let grow = r0 + (r1 - r0) * vfx_spawn_out_back(age / 0.22, 2.0)
    let breathe = 1.0 + 0.06 * @math.sin(age * 14.0 + r1)
    let shrink = if u < 0.62 { 1.0 } else { 1.0 - vfx_spawn_out_back((u - 0.62) / 0.38, -1.4) }
    let r = grow * breathe * shrink
    if r < 0.6 { continue }
    let e = 1.0 - @math.exp(-7.0 * age)
    let x = x0 + vx / 7.0 * e
    let y = (y0 + vy / 7.0 * e - 30.0 / 49.0 * (age - (1.0 - e) / 7.0)).min(-r * 0.7)
    let a = vfx_clamp(age * 20.0, 0.0, 1.0)
    let lit = age < 0.12
    let lo = y - cy + 6.0 > 14.0 * 0.4
    let hi = y - cy + 6.0 < 14.0 * -0.3
    vfx_spawn_disc(field, palette, x + r * 0.16, y + r * 0.2, r, r, sw, ground, sh, 0.8 * a, seed + 1, if lit { 3 } else if lo { 1 } else { 2 }, 2)
    vfx_spawn_disc(field, palette, x - r * 0.06, y - r * 0.08, r * 0.86, r * 0.86, sw, ground, sh, 0.88 * a, seed + 2, if lit { 4 } else if lo { 2 } else { 3 }, 3)
    if !lo || lit {
      vfx_spawn_disc(field, palette, x - r * 0.28, y - r * 0.34, r * 0.42, r * 0.42, sw, ground, sh, 0.85 * a, seed + 3, if lit || hi { 5 } else { 4 }, 4)
      if age < 0.25 { vfx_spawn_disc(field, palette, x - r * 0.3, y - r * 0.38, r * 0.2, r * 0.2, sw, ground, sh, 0.9 * a * (1.0 - age / 0.25), seed + 4, 5, 4) }
    }
  }
  if time < 0.07 { let k = time / 0.07; vfx_spawn_disc(field, palette, 0.0, cy, 9.0 + 3.0 * k, 9.0 + 3.0 * k, sw, ground, sh, 1.0, seed, 4, 3); vfx_spawn_disc(field, palette, 0.0, cy, 7.0 + 3.0 * k, 7.0 + 3.0 * k, sw, ground, sh, 1.0, seed + 1, 5, 4); vfx_spawn_star(field, palette, 0.0, cy, 20.0 * (1.0 - k * 0.5), sw, ground, sh, 5, 4, seed) }
  let rk = (time - 0.03) / 0.2
  if rk > 0.0 && rk < 1.0 { vfx_spawn_ring(field, palette, 0.0, cy, 8.0 + 18.0 * vfx_spawn_out_cubic(rk), 8.0 + 18.0 * vfx_spawn_out_cubic(rk), (2.5 * (1.0 - rk)).max(1.0), sw, ground, sh, 1.1 - rk, seed, if rk < 0.3 { 5 } else { 4 }, 4) }
  for i in 0..<12 {
    let a = i.to_double() / 12.0 * vfx_spawn_tau + (vfx_hash(i, seed + 20) - 0.5) * 0.24 + 0.13
    let sa = @math.sin(a)
    let r1 = vfx_spawn_min(24.0 + vfx_hash(i, seed + 21) * 10.0, if sa > 0.1 { (-2.0 - cy) / sa } else { 99.0 })
    let u = (time - vfx_hash(i, seed + 22) * 0.04) / 0.2
    if u <= 0.0 || u >= 1.0 { continue }
    let head = 8.0 + (r1 - 8.0) * vfx_spawn_out_cubic(vfx_clamp(u / 0.6, 0.0, 1.0))
    let tail = 8.0 + (r1 - 8.0) * vfx_spawn_in_cubic(u)
    vfx_spawn_line(field, palette, @math.cos(a) * tail, cy + sa * tail, @math.cos(a) * head, cy + sa * head, sw, ground, sh, 5, 4, 30)
  }
  for i in 0..<17 {
    let life = if i < 7 { 0.55 + vfx_hash(i, seed + 30) * 0.4 } else { 0.3 + vfx_hash(i, seed + 30) * 0.3 }
    let age = time
    if age > life { continue }
    let a = if i < 7 { -3.141592653589793 + vfx_hash(i, seed + 31) * 3.441592653589793 } else { vfx_hash(i, seed + 31) * vfx_spawn_tau }
    let sp = if i < 7 { 70.0 + vfx_hash(i, seed + 32) * 55.0 } else { 40.0 + vfx_hash(i, seed + 32) * 70.0 }
    let x = @math.cos(a) * (if i < 7 { 6.0 } else { 5.0 }) + @math.cos(a) * sp * age
    let y = cy + @math.sin(a) * (if i < 7 { 6.0 } else { 5.0 }) + (@math.sin(a) * sp - (if i < 7 { 30.0 } else { 20.0 })) * age + 60.0 * age * age
    if y < 0.0 { vfx_spawn_star(field, palette, x, y, (1.3 + vfx_hash(i, seed + 33)) * (1.0 - age / life), sw, ground, sh, if i < 7 { 4 } else { 5 }, 4, seed + i) }
  }
  vfx_spawn_glow(field, 0.0, cy, 46.0, sw, ground, sh, if time < 0.5 { ((1.0 - time / 0.5) * 180.0).to_int() } else { 0 })
}

fn vfx_spawn_coin_draw(field : CreatureField, palette : FixedArray[FixedArray[Int32]], x : Double, y : Double, ph : Double, sw : Int32, ground : Double, sh : Int32, seed : Int32) -> Unit {
  let coin = FixedArray::from_array(["..oooo..", ".ohhlmo.", "ohlmmmdo", "ohmdhmdo", "olmdhmdo", "olmmmmdo", ".oddddo.", "..oooo.."])
  let c = @math.cos(ph)
  let sx = c.abs()
  if sx < 0.28 {
    for dy in -3..=3 { vfx_paint(field, palette, vfx_spawn_x(x, sw, sh), vfx_spawn_y(y + dy.to_double(), ground, sw, sh), 2, if dy.abs() == 3 { 1 } else if dy < 0 { 4 } else { 3 }, 0) }
    if sx > 0.12 { for dy in -2..=2 { vfx_paint(field, palette, vfx_spawn_x(x + (if c > 0.0 { 1.0 } else { -1.0 }), sw, sh), vfx_spawn_y(y + dy.to_double(), ground, sw, sh), 2, 2, 0) } }
    return
  }
  let half = 4.0 * sx
  for px in (x - half).floor().to_int()..=(x + half).ceil().to_int() {
    let mut col = ((px.to_double() + 0.5 - x) / sx + 4.0).floor().to_int()
    if col < 0 || col > 7 { continue }
    if c < 0.0 { col = 7 - col }
    for row in 0..<8 {
      let ch = coin[row].to_array()[col].to_int()
      if ch == 46 { continue }
      let mat = if ch == 111 { 1 } else if ch == 104 { 4 } else if ch == 108 { 3 } else if ch == 109 { 2 } else { 1 }
      vfx_paint(field, palette, vfx_spawn_x(px.to_double(), sw, sh), vfx_spawn_y(y - 4.0 + row.to_double(), ground, sw, sh), mat, if mat == 4 { 4 } else { 3 }, 0)
    }
  }
  let _ = seed
}
fn vfx_spawn_coin_drop(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let sw = 160
  let sh = 88
  let ground = 78.0
  vfx_scene_backdrop(field, palette, seed, 0, vfx_spawn_y(0.0, ground, sw, sh))
  let cy = -16.0
  for i in 0..<10 {
    let life = 0.55 + vfx_hash(i, seed + 10) * 0.3
    let age = time
    if age > life { continue }
    let a = i.to_double() / 10.0 * vfx_spawn_tau + (vfx_hash(i, seed + 11) - 0.5) * 0.5
    let sp = 60.0 + vfx_hash(i, seed + 12) * 40.0
    let r = 4.0 + vfx_hash(i, seed + 13) * 2.0
    let e = 1.0 - @math.exp(-7.0 * age)
    let x = @math.cos(a) * 2.0 + @math.cos(a) * sp / 7.0 * e
    let y = cy + @math.sin(a) * 2.0 + (@math.sin(a) * sp * 0.7 - 10.0) / 7.0 * e - 26.0 / 49.0 * (age - (1.0 - e) / 7.0)
    let k = life - age
    let rr = r * (0.6 + 0.6 * vfx_spawn_out_cubic(age / 0.2)) * (if k < 0.35 * life { k / life / 0.35 } else { 1.0 })
    if rr < 0.6 { continue }
    vfx_spawn_disc(field, palette, x + rr * 0.15, y + rr * 0.2, rr, rr, sw, ground, sh, 0.8, seed + i, 2, 1)
    vfx_spawn_disc(field, palette, x - rr * 0.06, y - rr * 0.08, rr * 0.86, rr * 0.86, sw, ground, sh, 0.85, seed + i + 1, 3, if y > cy + 2.0 { 1 } else { 2 })
    if y < cy + 2.0 { vfx_spawn_disc(field, palette, x - rr * 0.28, y - rr * 0.34, rr * 0.4, rr * 0.4, sw, ground, sh, 0.85, seed + i + 2, 4, 3) }
  }
  if time < 0.07 { let k = time / 0.07; vfx_spawn_disc(field, palette, 0.0, cy, 8.0 + 2.0 * k, 8.0 + 2.0 * k, sw, ground, sh, 1.0, seed, 4, 3); vfx_spawn_disc(field, palette, 0.0, cy, 6.0 + 2.0 * k, 6.0 + 2.0 * k, sw, ground, sh, 1.0, seed + 1, 5, 4); vfx_spawn_star(field, palette, 0.0, cy, 16.0 * (1.0 - k * 0.5), sw, ground, sh, 5, 4, seed) }
  for i in 0..<7 {
    let born = 0.04 + vfx_hash(i, seed + 20) * 0.08
    let out = 2.15 + i.to_double() * 0.07 + vfx_hash(i, seed + 21) * 0.1
    let u = if i == 6 { 0.0 } else { i.to_double() / 6.0 - 0.5 }
    let a = -1.5707963267948966 + u * 1.6 + (vfx_hash(i, seed + 22) - 0.5) * 0.2
    let sp = 230.0 + vfx_hash(i, seed + 23) * 70.0
    let vx = @math.cos(a) * sp * 0.4
    let vy = @math.sin(a) * sp
    let age = time - born
    if age < 0.0 { continue }
    let hit = (-vy + (vy * vy + 1640.0 * (cy + 1.5)).sqrt()) / 820.0
    let first_vy = vy + 820.0 * hit
    let rest = hit + (first_vy * 0.45 + (first_vy * 0.45).sqrt() * 0.0) / 820.0 + 0.25
    let mut x = 0.0
    let mut y = cy
    let mut resting = false
    let ph = vfx_hash(i, seed + 24) * vfx_spawn_tau + (9.0 + vfx_hash(i, seed + 25) * 6.0) * (if vfx_hash(i, seed + 26) < 0.5 { -1.0 } else { 1.0 }) * age
    if age < hit { x = vx * age; y = cy + vy * age + 410.0 * age * age }
    else if !resting && age < rest { let e = age - hit; let bvy = -first_vy * 0.45; x = vx * hit * 0.7 + vx * 0.35 * e; y = -1.5 + bvy * e - 410.0 * e * e; if y < -1.5 { y = -1.5; resting = true } }
    else { resting = true; y = -1.5 }
    if time > out + 0.12 { continue }
    if time > out { let k = (time - out) / 0.12; vfx_spawn_star(field, palette, x, -2.0, 5.0 * (1.0 - k), sw, ground, sh, 5, 4, seed + i); vfx_spawn_ring(field, palette, x, -3.0, 2.0 + 5.0 * vfx_spawn_out_cubic(k), 2.0 + 5.0 * vfx_spawn_out_cubic(k), 1.0, sw, ground, sh, 1.1 - k, seed + i, 4, 3) }
    else if resting {
      vfx_paint(field, palette, vfx_spawn_x(x.round() - 3.0, sw, sh), vfx_spawn_y(-3.0, ground, sw, sh), 3, 3, 0)
      vfx_spawn_glow(field, x, -2.0, 6.0, sw, ground, sh, 40)
      let g = vfx_wrap((age + vfx_hash(i, seed + 27)) / 0.95)
      if g < 0.2 { vfx_spawn_star(field, palette, x - 1.0, -3.0, 3.0 * @math.sin(g / 0.2 * 3.141592653589793), sw, ground, sh, 5, 4, seed + i) }
    } else { vfx_spawn_coin_draw(field, palette, x, y, ph, sw, ground, sh, seed + i); vfx_spawn_glow(field, x, y, 8.0, sw, ground, sh, 70); if @math.cos(ph).abs() > 0.96 { vfx_paint(field, palette, vfx_spawn_x(x - 1.0, sw, sh), vfx_spawn_y(y - 2.0, ground, sw, sh), 5, 4, 90) } }
  }
  vfx_spawn_glow(field, 0.0, cy, 44.0, sw, ground, sh, if time < 0.5 { ((1.0 - time / 0.5) * 170.0).to_int() } else { 0 })
}

fn vfx_spawn_disintegrate(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let sw = 176
  let sh = 100
  let ground = 86.0
  vfx_scene_backdrop(field, palette, seed, 1, vfx_spawn_y(0.0, ground, sw, sh))
  let flash = 0.42
  let p0 = 0.49
  let peel = 1.2
  let body = vfx_spawn_body_list()
  let rim = vfx_spawn_rim()
  let front = -0.06 + 1.14 * (-@math.cos(3.141592653589793 * vfx_clamp((time - p0) / peel, 0.0, 1.0)) + 1.0) * 0.5
  let key = fn(b : (Int32, Int32, Int32)) -> Double { let (mx, my, _tone) = b; (my.to_double() - 0.0) / 38.0 + 0.14 * (vfx_hash(mx, my * 31 + seed + 3) - 0.5) + 0.05 * vfx_spawn_noise2(mx.to_double() * 0.45, 7.0, seed) - (if vfx_spawn_on(mx - 1, my) && vfx_spawn_on(mx + 1, my) && vfx_spawn_on(mx, my - 1) && vfx_spawn_on(mx, my + 1) { 0.0 } else { 0.03 }) }
  if time < flash {
    for c in rim { let (mx, my) = c; let h = vfx_hash(mx * 61 + my, (time * 30.0).floor().to_int() * 31 + seed + 7); if h < 0.12 + 0.62 * (time / flash) * (time / flash) { vfx_paint(field, palette, vfx_spawn_x((mx - 12).to_double(), sw, sh), vfx_spawn_y((my - 38).to_double(), ground, sw, sh), if time / flash > 0.72 && vfx_hash(mx, my * 31 + (time * 30.0).floor().to_int()) < 0.5 { 5 } else { 4 }, 4, 60) } }
    vfx_spawn_glow(field, 0.0, -20.0, 26.0, sw, ground, sh, (0.42 * time / flash * 255.0).to_int())
  }
  if time >= flash - 0.1 {
    let white = time >= flash && time < p0
    let shake = if time < flash { if (time * 60.0).floor().to_int() % 2 == 1 { 1 } else { -1 } } else { 0 }
    for b in body {
      let (mx, my, tone) = b
      if time >= p0 && key(b) < front { continue }
      let x = vfx_spawn_x((mx - 12).to_double(), sw, sh) + shake
      let y = vfx_spawn_y((my - 38).to_double(), ground, sw, sh)
      let edge = !vfx_spawn_on(mx - 1, my) || !vfx_spawn_on(mx + 1, my) || !vfx_spawn_on(mx, my - 1) || !vfx_spawn_on(mx, my + 1)
      if white { vfx_paint(field, palette, x, y, if edge { 4 } else { 5 }, 4, 100) }
      else if time < flash { vfx_paint(field, palette, x, y, 3, tone, 0) }
      else { let d = key(b) - front; let above = !vfx_spawn_on(mx, my - 1); let stop = if above && d < 0.06 { 4 } else if d < 0.1 { 3 } else if edge { 2 } else { 1 }; vfx_paint(field, palette, x, y, 3, stop, if stop >= 3 { 40 } else { 0 }) }
    }
  } else { vfx_spawn_actor(field, palette, sw, ground, sh) }
  for i in 0..<14 {
    let age = time - flash
    let life = 0.35 + vfx_hash(i, seed + 20) * 0.45
    if age < 0.0 || age > life { continue }
    let a = vfx_hash(i, seed + 21) * vfx_spawn_tau
    let sp = 50.0 + vfx_hash(i, seed + 22) * 100.0
    let x = (vfx_hash(i, seed + 23) - 0.5) * 12.0 + @math.cos(a) * sp * age
    let y = -20.0 + (vfx_hash(i, seed + 24) - 0.5) * 20.0 + @math.sin(a) * sp * 0.7 * age - 25.0 * age + 60.0 * age * age
    if y < 0.0 { vfx_spawn_star(field, palette, x, y, (1.0 + vfx_hash(i, seed + 25)) * (1.0 - age / life), sw, ground, sh, 4, 4, seed + i) }
  }
  for i in 0..<body.length() {
    let b = body[i]
    if time < p0 || key(b) >= front { continue }
    let born = p0 + vfx_clamp((key(b) + 0.06) / 1.14, 0.0, 1.0) * peel
    let age = time - born
    let kind = if b.1 > 9 && vfx_hash(i, seed + 30) < 0.22 { 2 } else if vfx_hash(i, seed + 31) < 0.42 { 1 } else { 0 }
    let life = if kind == 2 { 0.7 + vfx_hash(i, seed + 32) * 0.5 } else if kind == 1 { 0.25 + vfx_hash(i, seed + 32) * 0.25 } else { 0.9 + vfx_hash(i, seed + 32) * 0.8 }
    if age < 0.0 || age > life { continue }
    let gust = 0.7 + 0.5 * (vfx_spawn_noise2(time * 1.6, 11.0, seed) * 0.5 + 0.5)
    let g = gust * (1.0 - 0.55 * vfx_spawn_smooth(p0 + peel, p0 + peel + 1.2, time))
    let x0 = b.0.to_double() - 11.5
    let y0 = b.1.to_double() - 37.5
    let mut x = x0
    let mut y = y0
    if kind == 2 { x += (30.0 * g + (vfx_hash(i, seed + 33) - 0.5) * 12.0) * age; y += (-20.0 + vfx_hash(i, seed + 34) * 20.0) * age + 130.0 * age * age; if y > -0.5 { y = -0.5 } }
    else { let fx = 100.0 * g + 30.0 * vfx_spawn_noise2(x0 * 0.07, y0 * 0.07 - time * 0.8, 3); let fy = -30.0 * (0.4 + vfx_hash(i, seed + 35)) + 42.0 * vfx_spawn_noise2(x0 * 0.06 + 40.0, y0 * 0.06 - time * 1.1, 5); let drag = if kind == 1 { 3.0 } else { 1.5 }; x += fx * vfx_spawn_travel(1.0, 0.0, drag, age); y += fy * vfx_spawn_travel(1.0, 0.0, drag, age) }
    let k = life - age
    let a = if k / life < 0.35 { k / life / 0.35 } else { 1.0 }
    let stop = if age < 0.06 { 4 } else if age < 0.15 { 3 } else if age / life > 0.5 { 1 } else { 2 }
    vfx_spawn_blend(field, palette, x, y, sw, ground, sh, a, seed + i, 4, stop, if kind == 2 { 20 } else { 50 })
    if kind == 0 && age > 0.15 { vfx_spawn_blend(field, palette, x - 1.2, y - 0.8, sw, ground, sh, a * 0.6, seed + i + 1, 3, 2, 0) }
  }
  let k = (time - flash) / 0.5
  if k > 0.0 && k < 1.0 { vfx_spawn_ring(field, palette, 0.0, 0.0, 6.0 + 30.0 * vfx_spawn_out_cubic(k), 1.08, 1.0, sw, ground, sh, 1.15 - k, seed, 4, 3) }
  if time >= p0 && front < 1.05 { let fy = -38.0 + vfx_clamp(front, 0.0, 1.0) * 38.0; let kk = 1.0 - vfx_spawn_smooth(0.85, 1.05, front); vfx_spawn_line(field, palette, -10.0, fy, 10.0, fy, sw, ground, sh, 4, 4, 0); vfx_spawn_glow(field, 0.0, fy, 22.0, sw, ground, sh, (0.2 * kk * 255.0).to_int()) }
  vfx_spawn_glow(field, 0.0, -20.0, 64.0, sw, ground, sh, if time >= flash && time < flash + 0.6 { ((1.0 - (time - flash) / 0.6) * 200.0).to_int() } else { 0 })
}

///|
fn vfx_fx_spawn(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, phase : Double, seed : Int32, variant : Int32) -> Unit {
  let v = if variant < 0 { 0 } else { variant % 10 }
  if v == 0 { vfx_spawn_coin_drop(field, palette, time, phase, seed) }
  else if v == 1 { vfx_spawn_disintegrate(field, palette, time, phase, seed) }
  else if v == 2 { vfx_spawn_dissolve(field, palette, time, phase, seed) }
  else if v == 3 { vfx_spawn_egg(field, palette, time, phase, seed) }
  else if v == 4 { vfx_spawn_poof(field, palette, time, phase, seed) }
  else if v == 5 { vfx_spawn_respawn(field, palette, time, phase, seed) }
  else if v == 6 { vfx_spawn_shatter(field, palette, time, phase, seed) }
  else if v == 7 { vfx_spawn_soul(field, palette, time, phase, seed) }
  else if v == 8 { vfx_spawn_portal(field, palette, time, phase, seed) }
  else { vfx_spawn_summon(field, palette, time, phase, seed) }
}
