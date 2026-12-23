///| Pixelfx melee family: deterministic indexed-pixel adaptation.
let vfx_melee_pi : Double = 3.141592653589793
priv struct VfxMeleePlane {
  scale : Double
  ox : Double
  oy : Double
}

priv struct VfxMeleeSwing {
  cx : Double
  cy : Double
  radius : Double
  sy : Double
  rotation : Double
  a0 : Double
  dir : Double
  cone : Double
  span : Double
  width : Double
  t0 : Double
  sweep : Double
  hold : Double
  trail : Double
  hot : Double
  lens : Bool
}

fn vfx_melee_clamp(value : Double, low : Double, high : Double) -> Double {
  if value < low { low } else if value > high { high } else { value }
}

fn vfx_melee_max(a : Double, b : Double) -> Double {
  if a > b { a } else { b }
}

fn vfx_melee_min(a : Double, b : Double) -> Double {
  if a < b { a } else { b }
}

fn vfx_melee_imax(a : Int32, b : Int32) -> Int32 {
  if a > b { a } else { b }
}

fn vfx_melee_imin(a : Int32, b : Int32) -> Int32 {
  if a < b { a } else { b }
}

fn vfx_melee_smooth(low : Double, high : Double, value : Double) -> Double {
  let x = vfx_melee_clamp((value - low) / (high - low), 0.0, 1.0)
  x * x * (3.0 - 2.0 * x)
}

fn vfx_melee_out_expo(value : Double) -> Double {
  let x = vfx_melee_clamp(value, 0.0, 1.0)
  if x >= 1.0 { 1.0 } else { 1.0 - @math.pow(2.0, -10.0 * x) }
}

fn vfx_melee_out_cubic(value : Double) -> Double {
  let x = vfx_melee_clamp(value, 0.0, 1.0)
  1.0 - (1.0 - x) * (1.0 - x) * (1.0 - x)
}

fn vfx_melee_in_quad(value : Double) -> Double {
  let x = vfx_melee_clamp(value, 0.0, 1.0)
  x * x
}

fn vfx_melee_in_out_sine(value : Double) -> Double {
  let x = vfx_melee_clamp(value, 0.0, 1.0)
  -( @math.cos(vfx_melee_pi * x) - 1.0) / 2.0
}

fn vfx_melee_out_back(value : Double, amount : Double) -> Double {
  let x = vfx_melee_clamp(value, 0.0, 1.0)
  let s = if amount <= 0.0 { 1.70158 } else { amount }
  1.0 + (s + 1.0) * @math.pow(x - 1.0, 3.0) + s * (x - 1.0) * (x - 1.0)
}

fn vfx_melee_rng(seed : Int32, index : Int32, salt : Int32) -> Double {
  vfx_hash(index * 374761393 + salt * 668265263, seed)
}

fn vfx_melee_range(seed : Int32, index : Int32, salt : Int32, low : Double, high : Double) -> Double {
  low + (high - low) * vfx_melee_rng(seed, index, salt)
}

fn vfx_melee_plane(width : Int32, height : Int32, origin_x : Int32, ground : Bool) -> VfxMeleePlane {
  let mag = vfx_target_h().to_double() / 120.0
  let sx = 160.0 / width.to_double()
  let sy = 120.0 / height.to_double()
  let scale = vfx_melee_min(1.0, vfx_melee_min(sx, sy)) * mag
  let margin_x = (vfx_target_w().to_double() - width.to_double() * scale) / 2.0
  let oy = if ground { 100.0 * mag } else { (vfx_target_h().to_double() - height.to_double() * scale) / 2.0 + (height.to_double() / 2.0) * scale }
  { scale, ox: margin_x + origin_x.to_double() * scale, oy }
}

fn vfx_melee_xy(plane : VfxMeleePlane, x : Double, y : Double) -> (Int32, Int32) {
  ((plane.ox + x * plane.scale).round().to_int(), (plane.oy + y * plane.scale).round().to_int())
}

fn vfx_melee_stop(index : Int32, count : Int32) -> Int32 {
  if count <= 1 { 4 } else { vfx_melee_clamp(index.to_double() * 4.0 / (count - 1).to_double(), 0.0, 4.0).round().to_int() }
}

fn vfx_melee_dot(field : CreatureField, palette : FixedArray[FixedArray[Int32]], plane : VfxMeleePlane, x : Double, y : Double, material : Int32, stop : Int32, alpha : Double, seed : Int32, light : Int32) -> Unit {
  if alpha <= 0.0 { return }
  let mat = if material < 0 { 0 } else if material >= palette.length() { palette.length() - 1 } else { material }
  let ci = (x + 0.5).floor()
  let cj = (y + 0.5).floor()
  let px0 = (plane.ox + (ci - 0.5) * plane.scale).round().to_int()
  let px1 = (plane.ox + (ci + 0.5) * plane.scale).round().to_int()
  let py0 = (plane.oy + (cj - 0.5) * plane.scale).round().to_int()
  let py1 = (plane.oy + (cj + 0.5) * plane.scale).round().to_int()
  if px1 <= px0 || py1 <= py0 { return }
  for py in py0..<py1 {
    for px in px0..<px1 {
      vfx_paint_dither_pixel(field, palette, px, py, mat, stop, alpha, seed + (px - px0) * 131 + (py - py0) * 17, light)
    }
  }
}

fn vfx_melee_line(field : CreatureField, palette : FixedArray[FixedArray[Int32]], plane : VfxMeleePlane, x0 : Double, y0 : Double, x1 : Double, y1 : Double, material : Int32, stop : Int32, alpha : Double, seed : Int32, light : Int32) -> Unit {
  if alpha <= 0.0 { return }
  let (ax, ay) = vfx_melee_xy(plane, x0, y0)
  let (bx, by) = vfx_melee_xy(plane, x1, y1)
  let steps = vfx_melee_max((bx - ax).abs().to_double(), (by - ay).abs().to_double()).to_int()
  if steps == 0 { vfx_melee_dot(field, palette, plane, x0, y0, material, stop, alpha, seed, light); return }
  for i in (0)..=(steps){
    let u = i.to_double() / steps.to_double()
    vfx_melee_dot(field, palette, plane, x0 + (x1 - x0) * u, y0 + (y1 - y0) * u, material, stop, alpha, seed + i * 17, light)
  }
}

fn vfx_melee_disc(field : CreatureField, palette : FixedArray[FixedArray[Int32]], plane : VfxMeleePlane, cx : Double, cy : Double, radius : Double, material : Int32, stop : Int32, alpha : Double, seed : Int32, light : Int32) -> Unit {
  if radius <= 0.0 || alpha <= 0.0 { return }
  let r = radius.ceil().to_int()
  for y in (cy.to_int() - r)..=(cy.to_int() + r){
    for x in (cx.to_int() - r)..=(cx.to_int() + r){
      let dx = x.to_double() + 0.5 - cx
      let dy = y.to_double() + 0.5 - cy
      let d = (dx * dx + dy * dy).sqrt() / radius
      if d <= 1.0 { vfx_melee_dot(field, palette, plane, x.to_double(), y.to_double(), material, stop, alpha * (1.0 - d * d * 0.35), seed + x * 31 + y * 17, light) }
    }
  }
}

fn vfx_melee_ring(field : CreatureField, palette : FixedArray[FixedArray[Int32]], plane : VfxMeleePlane, cx : Double, cy : Double, radius : Double, width : Double, material : Int32, stop : Int32, alpha : Double, seed : Int32, sy : Double) -> Unit {
  if radius <= 0.0 || alpha <= 0.0 { return }
  let outer = (radius + width + 1.0).ceil().to_int()
  for y in (cy.to_int() - (outer.to_double() * sy).ceil().to_int())..=(cy.to_int() + (outer.to_double() * sy).ceil().to_int()){
    for x in (cx.to_int() - outer)..=(cx.to_int() + outer){
      let dx = x.to_double() + 0.5 - cx
      let dy = (y.to_double() + 0.5 - cy) / sy
      let d = (dx * dx + dy * dy).sqrt()
      if (d - radius).abs() <= width { vfx_melee_dot(field, palette, plane, x.to_double(), y.to_double(), material, stop, alpha, seed + x * 43 + y * 29, 0) }
    }
  }
}

fn vfx_melee_ellipse(field : CreatureField, palette : FixedArray[FixedArray[Int32]], plane : VfxMeleePlane, cx : Double, cy : Double, rx : Double, ry : Double, material : Int32, stop : Int32, alpha : Double, seed : Int32) -> Unit {
  if rx <= 0.0 || ry <= 0.0 || alpha <= 0.0 { return }
  for y in (cy - ry).floor().to_int()..=(cy + ry).ceil().to_int(){
    for x in (cx - rx).floor().to_int()..=(cx + rx).ceil().to_int(){
      let dx = (x.to_double() + 0.5 - cx) / rx
      let dy = (y.to_double() + 0.5 - cy) / ry
      if dx * dx + dy * dy <= 1.0 { vfx_melee_dot(field, palette, plane, x.to_double(), y.to_double(), material, stop, alpha, seed + x * 37 + y * 13, 0) }
    }
  }
}

fn vfx_melee_glow(field : CreatureField, plane : VfxMeleePlane, x : Double, y : Double, radius : Double, power : Double) -> Unit {
  if power <= 0.0 || radius <= 0.0 { return }
  let (px, py) = vfx_melee_xy(plane, x, y)
  let mag = vfx_target_h().to_double() / 120.0
  vfx_light(field, px, py, (radius * plane.scale / mag).round().to_int(), (power * 255.0).round().to_int())
}

fn vfx_melee_swing(cx : Double, cy : Double, radius : Double, sy : Double, rotation : Double, a0 : Double, dir : Double, span : Double, width : Double, t0 : Double, sweep : Double, hold : Double, trail : Double, cone : Double, lens : Bool) -> VfxMeleeSwing {
  { cx, cy, radius, sy, rotation, a0, dir, cone, span, width, t0, sweep, hold, trail, hot: 0.0, lens }
}

fn vfx_melee_through(x : Double, y : Double, angle : Double, dir : Double, radius : Double, span : Double, at : Double, width : Double, t0 : Double, sweep : Double, hold : Double, trail : Double, lens : Bool) -> VfxMeleeSwing {
  let a = angle - dir * vfx_melee_pi / 2.0
  vfx_melee_swing(x - @math.cos(a) * radius, y - @math.sin(a) * radius, radius, 1.0, 0.0, a - dir * span * at, dir, span, width, t0, sweep, hold, trail, 0.0, lens)
}

fn vfx_melee_on(swing : VfxMeleeSwing, radius : Double, u : Double) -> (Double, Double) {
  let a = swing.a0 + swing.dir * u
  let lx = @math.cos(a) * radius
  let ly = @math.sin(a) * radius * swing.sy - swing.cone * (swing.radius - radius)
  let c = @math.cos(swing.rotation)
  let s = @math.sin(swing.rotation)
  (swing.cx + lx * c - ly * s, swing.cy + lx * s + ly * c)
}

fn vfx_melee_plane_of(swing : VfxMeleeSwing, x : Double, y : Double) -> (Double, Double) {
  let c = @math.cos(swing.rotation)
  let s = @math.sin(swing.rotation)
  let dx = x - swing.cx
  let dy = y - swing.cy
  let lx = dx * c + dy * s
  let ly = -dx * s + dy * c
  if swing.cone == 0.0 { return ((lx * lx + (ly / swing.sy) * (ly / swing.sy)).sqrt(), @math.atan2(ly / swing.sy, lx)) }
  let m = ly + swing.cone * swing.radius
  let a = swing.sy * swing.sy - swing.cone * swing.cone
  let b = 2.0 * m * swing.cone
  let cc = lx * lx * swing.sy * swing.sy + m * m
  let r = (-b + (b * b + 4.0 * a * cc).sqrt()) / (2.0 * a)
  (r, @math.atan2((m - swing.cone * r) / swing.sy, lx))
}

fn vfx_melee_smear(field : CreatureField, palette : FixedArray[FixedArray[Int32]], plane : VfxMeleePlane, swing : VfxMeleeSwing, u0 : Double, u1 : Double, width_max : Double, count : Int32, half : Int32, seed : Int32, mode : Int32, age : Double) -> Unit {
  if u1 - u0 < 0.005 { return }
  let bound = (swing.radius + width_max + 3.0).ceil().to_int()
  for y in (swing.cy - bound.to_double() - swing.cone * width_max).floor().to_int()..=(swing.cy + bound.to_double() + swing.cone * width_max).ceil().to_int(){
    for x in (swing.cx - bound.to_double()).floor().to_int()..=(swing.cx + bound.to_double()).ceil().to_int(){
      let (r, a) = vfx_melee_plane_of(swing, x.to_double() + 0.5, y.to_double() + 0.5)
      if r > swing.radius + 1.0 || r < swing.radius - width_max - 1.0 { continue }
      if half != 0 && (if @math.sin(a) < 0.0 { -1 } else { 1 }) != half { continue }
      let mut u = (swing.dir * (a - swing.a0)) % 6.283185307179586
      if u < 0.0 { u += 6.283185307179586 }
      while u < u0 { u += 6.283185307179586 }
      if u > u1 { continue }
      let v = (u - u0) / (u1 - u0)
      let width = if mode == 1 { width_max * @math.pow(@math.sin(vfx_melee_pi * v), 0.55) } else if mode == 2 { width_max * @math.pow(@math.sin(vfx_melee_pi * @math.pow(v, if swing.lens { 1.0 } else { 2.2 })), if swing.lens { 0.75 } else { 0.6 }) } else if mode == 3 { width_max * @math.pow(@math.sin(vfx_melee_pi * v), 1.15) } else { width_max * (1.0 - v * 0.55) }
      if width < 0.35 { continue }
      let q = (swing.radius - r) / width
      if q < 0.0 || q > 1.0 { continue }
      let ci = if mode == 1 { if q < 0.08 { 7 } else if q < 0.16 { 6 } else if q < 0.25 { 5 } else if q < 0.4 { 4 } else if q < 0.62 { 3 } else { 2 } } else if mode == 2 { (q * (count - 1).to_double() * 0.75 + age * 2.4 - v * 0.8 + 0.4 - swing.hot * 3.0).round().to_int() } else if mode == 3 { ((1.0 - age) * 5.2 + q * 1.6).round().to_int() } else { (q * (count - 1).to_double() * 0.62 + age * 7.0 - v * 0.8).round().to_int() }
      let index = count - 1 - vfx_melee_clamp(ci.to_double(), 0.0, (count - 1).to_double()).to_int()
      let alpha = if mode == 1 { vfx_melee_clamp(v / 0.25, 0.0, 1.0) } else { vfx_melee_clamp(v / 0.35, 0.0, 1.0) }
      vfx_melee_dot(field, palette, plane, x.to_double(), y.to_double(), 0, vfx_melee_stop(index, count), alpha, seed + x * 41 + y * 23, if index >= count - 2 { 35 } else { 0 })
    }
  }
}

fn vfx_melee_trace(field : CreatureField, palette : FixedArray[FixedArray[Int32]], plane : VfxMeleePlane, swing : VfxMeleeSwing, radius : Double, u0 : Double, u1 : Double, material : Int32, stop : Int32, alpha : Double, seed : Int32, half : Int32) -> Unit {
  let step = 0.6 / vfx_melee_max(4.0, radius)
  let mut u = u0
  while u <= u1 {
    let g = swing.a0 + swing.dir * u
    if half == 0 || (if @math.sin(g) < 0.0 { -1 } else { 1 }) == half {
      let (x, y) = vfx_melee_on(swing, radius, u)
      vfx_melee_dot(field, palette, plane, x, y, material, stop, alpha * (0.4 + 0.6 * u / vfx_melee_max(0.001, swing.span)), seed + u.to_int() * 19, 0)
    }
    u += step
  }
}

fn vfx_melee_slash(field : CreatureField, palette : FixedArray[FixedArray[Int32]], plane : VfxMeleePlane, swing : VfxMeleeSwing, time : Double, count : Int32, half : Int32, seed : Int32) -> Unit {
  let u = time - swing.t0
  if u < 0.0 { return }
  let life = swing.sweep + swing.hold + swing.trail
  let head = vfx_melee_out_expo(u / swing.sweep)
  let tail = vfx_melee_smooth(swing.sweep + swing.hold, life, u)
  let age = vfx_melee_clamp(u / life, 0.0, 1.0)
  let us = swing.span * head
  let ts = swing.span * tail
  if tail < 1.0 && us - ts > 0.01 { vfx_melee_smear(field, palette, plane, swing, ts, us, swing.width * (1.0 - tail * 0.55), count, half, seed, 2, age) }
  let th = 0.7 * (1.0 - vfx_melee_clamp((u - swing.sweep - swing.hold) / (swing.trail + 0.2), 0.0, 1.0))
  if tail > 0.02 && th > 0.0 { vfx_melee_trace(field, palette, plane, swing, swing.radius - 0.5, 0.0, ts, 1, 2, th, seed + 5, half) }
}

fn vfx_melee_star(field : CreatureField, palette : FixedArray[FixedArray[Int32]], plane : VfxMeleePlane, x : Double, y : Double, count : Int32, aim : Double, scale : Double, thin : Double, seed : Int32, base_len : Double, base_w : Double, rim : Int32, body : Int32, inner : Int32, core : Int32) -> Unit {
  if scale <= 0.01 { return }
  for pass in (0)..<(3){
    for i in (0)..<(count){
      let a = aim + i.to_double() * 6.283185307179586 / count.to_double() + vfx_melee_range(seed, i, 11, -0.14, 0.14)
      let cb = @math.cos(a - aim)
      let jag = if i % 2 == 0 { 1.0 } else { 0.55 }
      let len = base_len * vfx_melee_range(seed, i, 13, 0.8, 1.25) * (1.0 + 1.2 * @math.pow(vfx_melee_max(0.0, cb), 3.0)) * jag * scale
      let root = base_w * vfx_melee_range(seed, i, 17, 0.8, 1.2) * (if i % 2 == 0 { 1.0 } else { 0.75 })
      let mut d = 0.0
      while d <= len {
        if pass == 2 && d > len * 0.55 { break }
        let hw0 = root * thin * (1.0 - d / len) * vfx_melee_min(1.0, 0.5 + d / 3.0)
        let hw = if pass == 0 { hw0 + 0.8 } else if pass == 1 { hw0 } else { hw0 * 0.45 }
        let mut o = -hw
        while o <= hw {
          let mat = if pass == 0 { rim } else if pass == 1 { if d < len * 0.35 { inner } else { body } } else { core }
          vfx_melee_dot(field, palette, plane, x + @math.cos(a) * d - @math.sin(a) * o, y + @math.sin(a) * d + @math.cos(a) * o, mat, 4, 1.0, seed + i * 31 + d.to_int(), if pass == 2 { 50 } else { 0 })
          o += 0.5
        }
        d += 0.5
      }
    }
  }
  vfx_melee_disc(field, palette, plane, x, y, 2.4 * scale * thin.sqrt(), inner, 4, 1.0, seed, 0)
  vfx_melee_disc(field, palette, plane, x, y, 2.0 * scale * thin.sqrt(), core, 4, 1.0, seed + 1, 0)
}

fn vfx_melee_spark(field : CreatureField, palette : FixedArray[FixedArray[Int32]], plane : VfxMeleePlane, x : Double, y : Double, vx : Double, vy : Double, age : Double, life : Double, seed : Int32, hot : Int32, warm : Int32, cool : Int32) -> Unit {
  let k = 1.0 - age / life
  if k <= 0.0 { return }
  let speed = (vx * vx + vy * vy).sqrt()
  let ux = if speed < 0.001 { 1.0 } else { vx / speed }
  let uy = if speed < 0.001 { 0.0 } else { vy / speed }
  let len = vfx_melee_min(9.0, 1.0 + speed * 0.022)
  let mat = if k > 0.6 { hot } else if k > 0.3 { warm } else { cool }
  vfx_melee_line(field, palette, plane, x - ux * len, y - uy * len, x - ux * len * 0.4, y - uy * len * 0.4, cool, 2, k, seed, 0)
  vfx_melee_line(field, palette, plane, x - ux * len * 0.45, y - uy * len * 0.45, x, y, mat, 4, k, seed + 3, 20)
  vfx_melee_glow(field, plane, x, y, 3.0, 0.45 * k)
}

fn vfx_melee_particle(x : Double, y : Double, vx : Double, vy : Double, age : Double, gravity : Double, drag : Double) -> (Double, Double) {
  if drag <= 0.0 { return (x + vx * age, y + vy * age + 0.5 * gravity * age * age) }
  let e = @math.exp(-drag * age)
  let f = (1.0 - e) / drag
  let vt = gravity / drag
  (x + vx * f, y + vt * age + (vy - vt) * f)
}

fn vfx_melee_actor(field : CreatureField, palette : FixedArray[FixedArray[Int32]], plane : VfxMeleePlane, x : Double, y : Double, crouch : Double, lean : Double, weapon : Int32, angle : Double, alpha : Double, seed : Int32) -> Unit {
  let rows = [
    "...........kkk..........", "..........kAABk.........", ".........kAAABJk........", ".........kABBJJk........",
    ".........kBBBJCDk.......", ".........kBCJDDDk.......", ".........kkJJJDk........", ".......kkkkABBJCkk......",
    "......kAABCJBCCCkDk.....", "......kABBCJCCCmDkDk....", "......kBBCDDJCDDDkDk....", "......kABCDJDDDDDkk.....",
    ".....kAABDkDDDDJkk......", ".....kABCDkDDJJGkk......", ".....kABCkJJJGGGkk......", "....kJJCDkFFFGGGk.......",
    "....kAJJDkJJJGGGk.......", "....kJCJJkABBJGGk.......", ".....kJCCkBBCDJJJk......", ".....kCCCJBBCDJJDk......",
    ".....kCCCDJCCDkJDDk.....", "......kCDDJBCDkDDDk......", ".......kDJJJCDkDDDkk....", ".......kJBCJCDkDDDkk....",
    ".......kBDJBCDkCDDkk....", "........kJJBCDkCDDk.....", "........kBBBCDkCCDDk....", "........kBBBCDkCCDDk....",
    ".........kBBCDkJDDDk....", "........kBJJJJkCJJJk....", "........kBBCCDkCCDDk....", "........kBBCDDkCDDk.....",
    "........kBBCDkCCDDk.....", "........kBCCDkCCDDk.....", "........kBCDDkCDDDk.....", ".......kJBCJkkkDJkkkk...",
    ".......kAJJAAAAkCCCCCk..", "........kkkkkkkkkkkkk...",
  ]
  for row in (0)..<(rows.length()){
    let text = rows[row]
    for column in (0)..<(text.to_array().length()){
      let ch = text.to_array()[column]
      let code = ch.to_int()
      if code == 46 { continue }
      let py = y - 38.0 + row.to_double() + crouch * (1.0 - row.to_double() / 38.0)
      let px = x + column.to_double() - 12.0 + lean * (1.0 - row.to_double() / 38.0)
      let mat = if code == 107 { 4 } else if code == 65 || code == 66 { 2 } else if code == 67 || code == 68 { 1 } else { 3 }
      let stop = if code == 65 || code == 67 { 4 } else if code == 74 || code == 71 { 1 } else { 2 }
      vfx_melee_dot(field, palette, plane, px, py, mat, stop, alpha, seed + row * 41 + column, 0)
    }
  }
  if weapon > 0 {
    let hx = x + 9.0 + lean * 0.2
    let hy = y - 20.0 + crouch * 0.55
    let length = if weapon == 1 { 25.0 } else if weapon == 2 { 31.0 } else { 22.0 }
    vfx_melee_line(field, palette, plane, hx, hy, hx + @math.cos(angle) * length, hy + @math.sin(angle) * length, 2, 4, alpha, seed + 91, 25)
    if weapon >= 2 { vfx_melee_line(field, palette, plane, hx, hy + 2.0, hx + @math.cos(angle) * length * 0.7, hy + 2.0 + @math.sin(angle) * length * 0.7, 1, 2, alpha, seed + 93, 0) }
  }
}

///| One entry point for all twelve registered melee variants.
#warnings("-unused_value")
fn vfx_fx_melee(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, phase : Double, seed : Int32, variant : Int32) -> Unit {
  let v = if variant < 0 { 0 } else { variant % 12 }
  if v == 0 { vfx_melee_claw(field, palette, time, phase, seed) }
  else if v == 1 { vfx_melee_dagger(field, palette, time, phase, seed) }
  else if v == 2 { vfx_melee_double(field, palette, time, phase, seed) }
  else if v == 3 { vfx_melee_hammer(field, palette, time, phase, seed) }
  else if v == 4 { vfx_melee_cleave(field, palette, time, phase, seed) }
  else if v == 5 { vfx_melee_scythe(field, palette, time, phase, seed) }
  else if v == 6 { vfx_melee_spear(field, palette, time, phase, seed) }
  else if v == 7 { vfx_melee_spin(field, palette, time, phase, seed) }
  else if v == 8 { vfx_melee_sword(field, palette, time, phase, seed) }
  else if v == 9 { vfx_melee_thrust(field, palette, time, phase, seed) }
  else if v == 10 { vfx_melee_uppercut(field, palette, time, phase, seed) }
  else { vfx_melee_whip(field, palette, time, phase, seed) }
}
