///| Status recipes, part A: shared actor/icon rasterizers, bleeding, burning,
///| charmed and confused. Source pixels are nearest-neighbour mapped to 160x120.
let vfx_status_tau : Double = 6.283185307179586
fn vfx_status_max(a : Double, b : Double) -> Double { if a > b { a } else { b } }
fn vfx_status_min(a : Double, b : Double) -> Double { if a < b { a } else { b } }
fn vfx_status_mask_init() -> FixedArray[Int32] {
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
  for y in 0..<38{
    let line = rows[y].to_array()
    for x in 0..<24{
      if x < line.length() && line[x].to_int() != 46 { mask[y * 24 + x] = line[x].to_int() }
    }
  }
  mask
}
let g_vfx_status_mask : FixedArray[Int32] = vfx_status_mask_init()
fn vfx_status_mask() -> FixedArray[Int32] { g_vfx_status_mask }

fn vfx_status_on(x : Int32, y : Int32) -> Bool {
  if x < 0 || y < 0 || x >= 24 || y >= 38 { return false }
  vfx_status_mask()[y * 24 + x] != 0
}

fn vfx_status_tone(ch : Int32) -> Int32 {
  if ch == 65 || ch == 66 { 4 } else if ch == 67 || ch == 109 { 3 } else if ch == 68 || ch == 69 { 2 } else if ch == 70 || ch == 71 { 1 } else { 0 }
}

fn vfx_status_x(x : Double, sw : Int32, sh : Int32) -> Int32 { vfx_source_x(x, sw, sh) }
fn vfx_status_y(y : Double, ground : Double, sw : Int32, sh : Int32) -> Int32 { vfx_source_y(y, ground, sw, sh) }

fn vfx_status_line(field : CreatureField, palette : FixedArray[FixedArray[Int32]], x0 : Double, y0 : Double, x1 : Double, y1 : Double, sw : Int32, ground : Double, sh : Int32, material : Int32, stop : Int32, light : Int32) -> Unit {
  vfx_line(field, palette, vfx_status_x(x0, sw, sh), vfx_status_y(y0, ground, sw, sh), vfx_status_x(x1, sw, sh), vfx_status_y(y1, ground, sw, sh), material, stop, light)
}

fn vfx_status_disc(field : CreatureField, palette : FixedArray[FixedArray[Int32]], cx : Double, cy : Double, rx : Double, ry : Double, sw : Int32, ground : Double, sh : Int32, coverage : Double, seed : Int32, material : Int32, stop : Int32) -> Unit {
  if rx <= 0.0 || ry <= 0.0 || coverage <= 0.0 { return }
  for y in ((cy - ry).floor().to_int())..=((cy + ry).ceil().to_int()){
    for x in ((cx - rx).floor().to_int())..=((cx + rx).ceil().to_int()){
      let dx = (x.to_double() + 0.5 - cx) / rx
      let dy = (y.to_double() + 0.5 - cy) / ry
      if dx * dx + dy * dy > 1.0 || vfx_hash(x * 131 + y * 17, seed) > coverage { continue }
      vfx_paint(field, palette, vfx_status_x(x.to_double(), sw, sh), vfx_status_y(y.to_double(), ground, sw, sh), material, stop, 0)
    }
  }}

fn vfx_status_ring(field : CreatureField, palette : FixedArray[FixedArray[Int32]], cx : Double, cy : Double, rx : Double, ry : Double, width : Double, sw : Int32, ground : Double, sh : Int32, coverage : Double, seed : Int32, material : Int32, stop : Int32) -> Unit {
  if rx <= 0.0 || ry <= 0.0 { return }
  for y in ((cy - ry - width).floor().to_int())..=((cy + ry + width).ceil().to_int()){
    for x in ((cx - rx - width).floor().to_int())..=((cx + rx + width).ceil().to_int()){
      let dx = (x.to_double() + 0.5 - cx) / rx
      let dy = (y.to_double() + 0.5 - cy) / ry
      if ((dx * dx + dy * dy).sqrt() - 1.0).abs() * (vfx_status_max(rx, ry)) > width || vfx_hash(x * 131 + y * 17, seed) > coverage { continue }
      vfx_paint(field, palette, vfx_status_x(x.to_double(), sw, sh), vfx_status_y(y.to_double(), ground, sw, sh), material, stop, 0)
    }
  }}

fn vfx_status_blend(field : CreatureField, palette : FixedArray[FixedArray[Int32]], x : Double, y : Double, sw : Int32, ground : Double, sh : Int32, coverage : Double, seed : Int32, material : Int32, stop : Int32, light : Int32) -> Unit {
  if coverage <= 0.0 { return }
  vfx_paint_dither(field, palette, vfx_status_x(x, sw, sh), vfx_status_y(y, ground, sw, sh), material, stop, coverage, seed, light)
}

fn vfx_status_glow(field : CreatureField, x : Double, y : Double, radius : Double, sw : Int32, ground : Double, sh : Int32, power : Int32) -> Unit {
  let scale = vfx_source_canonical_scale(sw, sh)
  vfx_light(field, vfx_status_x(x, sw, sh), vfx_status_y(y, ground, sw, sh), (radius.abs() * scale).round().to_int(), power)
}

fn vfx_status_body(_field : CreatureField, _palette : FixedArray[FixedArray[Int32]], sw : Int32, ground : Double, sh : Int32, draw : (Int32, Int32, Int32, Int32) -> Unit) -> Unit {
  for my in 0..<38{
    for mx in 0..<24{
      let ch = vfx_status_mask()[my * 24 + mx]
      if ch == 0 { continue }
      draw(mx, my, vfx_status_x((mx - 12).to_double(), sw, sh), vfx_status_y((my - 38).to_double(), ground, sw, sh))
    }
  }}

fn vfx_status_actor(field : CreatureField, palette : FixedArray[FixedArray[Int32]], sw : Int32, ground : Double, sh : Int32, material : Int32) -> Unit {
  for my in -1..=38{
    for mx in -1..=24{
      if vfx_status_on(mx, my) || !(vfx_status_on(mx - 1, my) || vfx_status_on(mx + 1, my) || vfx_status_on(mx, my - 1) || vfx_status_on(mx, my + 1)) { continue }
      vfx_paint(field, palette, vfx_status_x((mx - 12).to_double(), sw, sh), vfx_status_y((my - 38).to_double(), ground, sw, sh), 0, 0, 0)
    }
  }
  vfx_status_body(field, palette, sw, ground, sh, fn(_mx : Int32, _my : Int32, x : Int32, y : Int32) -> Unit {
    let tone = vfx_status_tone(vfx_status_mask()[_my * 24 + _mx])
    vfx_paint(field, palette, x, y, material, tone, 0)
  })}

fn vfx_status_actor_outline(field : CreatureField, palette : FixedArray[FixedArray[Int32]], sw : Int32, ground : Double, sh : Int32, shift : Int32, material : Int32, stop : Int32, coverage : Double, seed : Int32) -> Unit {
  for my in -1..=38{
    for mx in -1..=24{
      if vfx_status_on(mx, my) || !(vfx_status_on(mx - 1, my) || vfx_status_on(mx + 1, my) || vfx_status_on(mx, my - 1) || vfx_status_on(mx, my + 1)) { continue }
      vfx_paint_dither(field, palette, vfx_status_x((mx - 12 + shift).to_double(), sw, sh), vfx_status_y((my - 38).to_double(), ground, sw, sh), material, stop, coverage, seed + mx * 31 + my, 0)
    }
  }}

fn vfx_status_row(side : Int32, q : Double) -> (Int32, Int32) {
  let y = (38.0 * q).round().to_int()
  let mut l = 24
  let mut r = -1
  for x in 0..<24{ if vfx_status_on(x, y) { if x < l { l = x }; if x > r { r = x } } }
  if side < 0 { (l + 1, y) } else { (r - 1, y) }}

fn vfx_status_rows_inside(rows : FixedArray[String], k : Int32, dx : Int32, dy : Int32) -> Bool {
  let w = rows[0].to_array().length()
  let h = rows.length()
  let ox = (w * k) / 2
  let oy = (h * k) / 2
  let bx = (dx + ox) / k
  let by = (dy + oy) / k
  if bx < 0 || by < 0 || bx >= w || by >= h { return false }
  rows[by].to_array()[bx].to_int() != 46
}

fn vfx_status_icon_rows(field : CreatureField, palette : FixedArray[FixedArray[Int32]], rows : FixedArray[String], k : Int32, ext : Int32, cx : Double, cy : Double, sw : Int32, ground : Double, sh : Int32, material : Int32, coverage : Double, seed : Int32) -> Unit {
  for dy in (-ext - 1)..=(ext + 1){
    for dx in (-ext - 1)..=(ext + 1){
      let inside = vfx_status_rows_inside(rows, k, dx, dy)
      let mut stop = -1
      if inside {
        let top = !vfx_status_rows_inside(rows, k, dx, dy - 1)
        let left = !vfx_status_rows_inside(rows, k, dx - 1, dy)
        let bottom = !vfx_status_rows_inside(rows, k, dx, dy + 1)
        let right = !vfx_status_rows_inside(rows, k, dx + 1, dy)
        stop = if top || left { 4 } else if bottom || right { 1 } else { 2 }
      } else if vfx_status_rows_inside(rows, k, dx - 1, dy) || vfx_status_rows_inside(rows, k, dx + 1, dy) || vfx_status_rows_inside(rows, k, dx, dy - 1) || vfx_status_rows_inside(rows, k, dx, dy + 1) { stop = 0 }
      if stop < 0 { continue }
      vfx_status_blend(field, palette, cx + dx.to_double(), cy + dy.to_double(), sw, ground, sh, coverage, seed + dx * 17 + dy, material, stop, 0)
    }
  }}

fn vfx_status_icon_shape(field : CreatureField, palette : FixedArray[FixedArray[Int32]], inside : (Int32, Int32) -> Bool, ext : Int32, cx : Double, cy : Double, sw : Int32, ground : Double, sh : Int32, material : Int32, coverage : Double, seed : Int32) -> Unit {
  for dy in (-ext - 1)..=(ext + 1){
    for dx in (-ext - 1)..=(ext + 1){
      let hit = inside(dx, dy)
      let mut stop = -1
      if hit { stop = if !inside(dx, dy - 1) || !inside(dx - 1, dy) { 4 } else if !inside(dx, dy + 1) || !inside(dx + 1, dy) { 1 } else { 2 } }
      else if inside(dx - 1, dy) || inside(dx + 1, dy) || inside(dx, dy - 1) || inside(dx, dy + 1) { stop = 0 }
      if stop >= 0 { vfx_status_blend(field, palette, cx + dx.to_double(), cy + dy.to_double(), sw, ground, sh, coverage, seed + dx * 17 + dy, material, stop, 0) }
    }
  }}

fn vfx_status_heart(u : Double, v : Double) -> Bool {
  (u + 0.5) * (u + 0.5) + (v + 0.32) * (v + 0.32) <= 0.55 * 0.55 ||
  (u - 0.5) * (u - 0.5) + (v + 0.32) * (v + 0.32) <= 0.55 * 0.55 ||
  (v >= -0.32 && v <= 1.0 && u.abs() <= 1.04 * @math.pow(1.0 - (v + 0.32) / 1.32, 0.75))
}

fn vfx_status_shaped_heart(scale : Double, cx : Double, cy : Double, dx : Int32, dy : Int32) -> Bool {
  let x = dx.to_double() + 0.5 - cx
  let y = dy.to_double() + 0.5 - cy
  vfx_status_heart(x / scale, y / scale)
}

fn vfx_status_noise(x : Double, period : Int32, seed : Int32) -> Double {
  let i = x.floor().to_int()
  let f = x - i.to_double()
  let u = f * f * (3.0 - 2.0 * f)
  let a = vfx_hash(((i % period) + period) % period, seed)
  let b = vfx_hash((((i + 1) % period) + period) % period, seed)
  (a + (b - a) * u) * 2.0 - 1.0
}

fn vfx_status_fbm(x : Double, y : Double, px : Int32, _py : Int32, seed : Int32, octaves : Int32) -> Double {
  let mut sum = 0.0
  let mut amp = 0.5
  let mut norm = 0.0
  let mut k = 1.0
  for _o in 0..<octaves{
    sum += vfx_status_noise(x * k + y * 0.37, vfx_status_max(2.0, (px * k.to_int()).to_double()).to_int(), seed + _o * 101) * amp
    norm += amp
    amp *= 0.5
    k *= 2.0
  }
  sum / norm}

fn vfx_status_travel(v : Double, g : Double, drag : Double, age : Double) -> Double {
  if drag <= 0.0 { v * age + 0.5 * g * age * age } else { (g / drag) * age + ((v - g / drag) * (1.0 - @math.exp(-drag * age))) / drag }
}

fn vfx_status_out_back(x : Double, s : Double) -> Double {
  if x <= 0.0 { 0.0 } else if x >= 1.0 { 1.0 } else { 1.0 + (s + 1.0) * @math.pow(x - 1.0, 3.0) + s * (x - 1.0) * (x - 1.0) }
}


fn vfx_status_bleeding(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let sw = 60
  let sh = 56
  let ground = 46.0
  vfx_scene_backdrop(field, palette, seed, 0, vfx_status_y(0.0, ground, sw, sh))
  let (lx, ly) = vfx_status_row(-1, 0.57)
  let (rx, ry) = vfx_status_row(1, 0.60)
  let mut front = (rx, (38.0 * 0.55).round().to_int())
  for my in ((38.0 * 0.50).round().to_int())..=((38.0 * 0.62).round().to_int()){
    for mx in 14..<18{ if vfx_status_on(mx, my) && vfx_status_on(mx, my + 3) { front = (mx, my) } }
  }
  let wounds : FixedArray[(Int32, Int32, Int32, Int32, Double, Int32)] = FixedArray::from_array([(lx, ly, 3, 3, 0.0, -1), (front.0, front.1, 2, 2, 0.35, 1), (rx, ry, 2, 2, 0.7, 1)])
  let pulse = @math.exp(-((time % 1.2) / 0.25))
  let px = ((lx.to_double() + rx.to_double()) * 0.5 - 13.0)
  for x in ((px - 7.5).floor().to_int())..=((px + 7.5).ceil().to_int()){
    let q = (x.to_double() + 0.5 - px).abs() / 6.5
    if q > 1.1 { continue }
    vfx_paint(field, palette, vfx_status_x(x.to_double(), sw, sh), vfx_status_y(-1.0, ground, sw, sh), if q > 0.85 { 1 } else { 0 }, if q > 0.85 { 2 } else { 1 }, 0)
    if q < 0.8 { vfx_paint(field, palette, vfx_status_x(x.to_double(), sw, sh), vfx_status_y(0.0, ground, sw, sh), 0, if q < 0.5 { 1 } else { 0 }, 0) }
    if q < 0.45 { vfx_paint(field, palette, vfx_status_x(x.to_double(), sw, sh), vfx_status_y(1.0, ground, sw, sh), 0, 0, 0) }
  }
  vfx_status_glow(field, px, -1.0, 8.0, sw, ground, sh, ((0.06 + 0.04 * pulse) * 255.0).to_int())
  vfx_status_actor(field, palette, sw, ground, sh, 3)
  let hurt = vfx_status_max(0.0, 1.0 - (time % 1.2) / 0.12)
  if hurt > 0.0 {
    vfx_status_body(field, palette, sw, ground, sh, fn(_mx : Int32, _my : Int32, x : Int32, y : Int32) -> Unit { vfx_paint_dither(field, palette, x, y, 3, 3, 0.26 * hurt, seed + _mx * 17 + _my, 0) })
  }
  for w in wounds {
    let (mx, my, drops, _count, offset, side) = w
    let x = (mx - 12).to_double()
    let y0 = (my - 38).to_double()
    let mut run = 1
    while run < 3 && vfx_status_on(mx, my + run + 1) { run += 1 }
    let yb = y0 + run.to_double() + 1.0
    vfx_paint(field, palette, vfx_status_x(x, sw, sh), vfx_status_y(y0 - 1.0, ground, sw, sh), 0, 1, 0)
    vfx_paint(field, palette, vfx_status_x(x - side.to_double(), sw, sh), vfx_status_y(y0 - 1.0, ground, sw, sh), 0, 0, 0)
    vfx_paint(field, palette, vfx_status_x(x - side.to_double(), sw, sh), vfx_status_y(y0, ground, sw, sh), 1, 2, 0)
    for j in 0..<(run + 1) { vfx_paint(field, palette, vfx_status_x(x, sw, sh), vfx_status_y(y0 + j.to_double(), ground, sw, sh), if j == 0 { 3 } else if j >= run { 2 } else { 1 }, if j == 0 { 3 } else if j >= run { 1 } else { 2 }, 0) }
    let period = 2.4 / drops.to_double()
    for k in 0..<drops {
      let born = offset * period + k.to_double() * period
      let age = vfx_wrap((time - born) / 2.4) * 2.4
      let swell = period * 0.62
      let big = (k + mx) % 2 == 0
      let fall_h = vfx_status_max(1.0, -1.0 - yb)
      let fall = (2.0 * fall_h / 900.0).sqrt()
      if age < swell {
        let u = age / swell
        let len = if u < 0.35 { 1 } else if u < 0.75 { 2 } else { 3 }
        for j in 0..<len { vfx_paint(field, palette, vfx_status_x(x, sw, sh), vfx_status_y(yb + j.to_double(), ground, sw, sh), if j == len - 1 { 1 } else { 2 }, if j == len - 1 { 2 } else { 1 }, 0) }
        if len == 3 { vfx_paint(field, palette, vfx_status_x(x - 1.0, sw, sh), vfx_status_y(yb + 2.0, ground, sw, sh), 0, 1, 0) }
        vfx_paint(field, palette, vfx_status_x(x, sw, sh), vfx_status_y(yb + len.to_double() - 2.0, ground, sw, sh), if u > 0.5 { 4 } else { 3 }, 3, 0)
      } else if age < swell + fall {
        let f = age - swell
        let y = yb + 2.0 + 450.0 * f * f
        let tail = vfx_status_max(1.0, (vfx_status_min(5.0, 900.0 * f * 0.012)).round())
        vfx_status_line(field, palette, x, y - tail, x, y - 1.0, sw, ground, sh, if big { 2 } else { 1 }, 1, 0)
        vfx_paint(field, palette, vfx_status_x(x, sw, sh), vfx_status_y(y, ground, sw, sh), if big { 4 } else { 3 }, 3, 0)
        if big {
          vfx_paint(field, palette, vfx_status_x(x + 1.0, sw, sh), vfx_status_y(y, ground, sw, sh), 3, 2, 0)
          vfx_paint(field, palette, vfx_status_x(x, sw, sh), vfx_status_y(y + 1.0, ground, sw, sh), 2, 1, 0)
          vfx_paint(field, palette, vfx_status_x(x + 1.0, sw, sh), vfx_status_y(y + 1.0, ground, sw, sh), 1, 2, 0)
        }
      } else {
        let age2 = age - swell - fall
        if age2 >= 0.0 && age2 <= 2.04 {
          let spread = vfx_smooth(age2 / 0.1)
          let hw = (if big { 2.2 } else { 1.4 }) * (0.5 + 0.5 * spread)
          let fade = 1.0 - vfx_smooth((age2 - 1.54) / 0.5)
          let dry = if age2 < 0.35 { 3 } else if age2 < 1.0 { 2 } else { 1 }
          for xx in (x - hw).floor().to_int()..=(x + hw).ceil().to_int() {
            vfx_status_blend(field, palette, xx.to_double(), -1.0, sw, ground, sh, fade, seed + xx, if (xx.to_double() + 0.5 - x).abs() > hw * 0.75 { dry - 1 } else { dry }, if dry >= 3 { 2 } else { 1 }, 0)
          }
          if age2 < 0.4 {
            for j in 0..<(if big { 3 } else { 2 }) {
              let vx = (if j % 2 == 1 { 1.0 } else { -1.0 }) * (18.0 + 24.0 * vfx_hash(j, seed + k))
              let vy = -(40.0 + 40.0 * vfx_hash(j, seed + k + 1))
              let dy = vy * age2 + 450.0 * age2 * age2
              if dy <= 0.0 { vfx_paint(field, palette, vfx_status_x(x + vx * age2, sw, sh), vfx_status_y(-1.0 + dy, ground, sw, sh), if j % 2 == 0 { 2 } else { 3 }, 1, 0) }
            }
          }
        }
      }
    }
  }
  let ph = time % 1.2
  if ph < 0.5 {
    for j in 0..<7 {
      let tt = ph - j.to_double() * 0.012
      if tt <= 0.0 { continue }
      let vx = -1.0 * (18.0 + 42.0 * vfx_hash(j, seed + 7))
      let vy = -(15.0 + 50.0 * vfx_hash(j, seed + 8))
      let x = (lx - 12).to_double() + vfx_status_travel(vx, 0.0, 1.2, tt)
      let y = (ly - 38).to_double() + vfx_status_travel(vy, 720.0, 0.6, tt)
      if y < -1.0 { vfx_status_line(field, palette, x, y, x - vx * 0.02, y - (vy + 720.0 * tt) * 0.02, sw, ground, sh, if j % 3 == 0 { 1 } else { 2 }, 2, 0) }
    }
  }
}

fn vfx_status_hearts(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, ground : Double, sw : Int32, sh : Int32, seed : Int32, back : Bool) -> Unit {
  let heart5 = FixedArray::from_array([".#.#.", "#####", "#####", ".###.", "..#.."])
  let heart7 = FixedArray::from_array([".##.##.", "#######", "#######", ".#####.", "..###..", "...#..."])
  for i in 0..<12 {
    if (i % 3 == 0) != back { continue }
    let life = 1.3 + vfx_hash(i, seed + 4) * 0.6
    let born = vfx_hash(i, seed + 5) * 2.4
    let age = vfx_wrap((time - born) / 2.4) * 2.4
    if age > life { continue }
    let u = age / life
    let side = if vfx_hash(i, seed + 6) < 0.5 { -1.0 } else { 1.0 }
    let ph = vfx_hash(i, seed + 7) * vfx_status_tau
    let big = vfx_hash(i, seed + 8) < 0.3
    let x = side * (4.0 + vfx_hash(i, seed + 9) * 11.0) + @math.sin(age * 4.0 + ph) * 2.2
    let y = (8.0 + vfx_hash(i, seed + 10) * 22.0) - age * (14.0 + vfx_hash(i, seed + 11) * 8.0)
    let k = vfx_clamp(u * 6.0, 0.0, 1.0)
    if u > 0.88 {
      let q = (u - 0.88) / 0.12
      for arm in 0..<4 { let an = arm.to_double() * 1.5707963267948966; let d = (2.0 * (1.0 - q)).round().to_int(); if d > 0 { vfx_status_line(field, palette, x, y, x + @math.cos(an) * d.to_double(), y + @math.sin(an) * d.to_double(), sw, ground, sh, if back { 2 } else { 3 }, 2, 0) } }
    } else {
      vfx_status_icon_rows(field, palette, if big { heart7 } else { heart5 }, 1, 4, x, y, sw, ground, sh, if back { 2 } else { 3 }, k, seed + i)
      if !back { vfx_paint(field, palette, vfx_status_x(x - (if big { 2.0 } else { 1.0 }), sw, sh), vfx_status_y(y - 1.0, ground, sw, sh), 4, 4, 40) }
    }
    vfx_status_glow(field, x, y, 6.0, sw, ground, sh, (((if back { 0.12 } else { 0.22 }) * k) * 255.0).to_int())
  }}

fn vfx_status_charmed(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let sw = 60
  let sh = 76
  let ground = 68.0
  vfx_scene_backdrop(field, palette, seed, 2, vfx_status_y(0.0, ground, sw, sh))
  let ph = time % 1.2
  let th = @math.exp(-@math.pow((ph - 0.04) / 0.07, 2.0)) + 0.6 * @math.exp(-@math.pow((ph - 0.26) / 0.07, 2.0))
  vfx_status_glow(field, 0.0, -8.0, 26.0 + 8.0 * th, sw, ground, sh, ((0.16 + 0.22 * th) * 255.0).to_int())
  vfx_status_hearts(field, palette, time, ground, sw, sh, seed, true)
  vfx_status_actor(field, palette, sw, ground, sh, 3)
  for eye in [(13, 3), (15, 3)] {
    for dy in 0..<2 { vfx_paint(field, palette, vfx_status_x((eye.0 - 12).to_double(), sw, sh), vfx_status_y((eye.1 + dy - 38).to_double(), ground, sw, sh), 3, if dy == 0 { 3 } else { 2 }, 0) }
    vfx_paint(field, palette, vfx_status_x((eye.0 - 12).to_double(), sw, sh), vfx_status_y((eye.1 + 1 - 38).to_double(), ground, sw, sh), 4, 4, 60)
    let out = if eye.0 < 12 { -1 } else { 1 }
    let bx = if out < 0 { eye.0 - 1 } else { eye.0 }
    for dx in 0..<2 { vfx_paint(field, palette, vfx_status_x((bx + dx - 12).to_double(), sw, sh), vfx_status_y((eye.1 + 2 - 38).to_double(), ground, sw, sh), 3, 3, 0) }
  }
  vfx_status_hearts(field, palette, time, ground, sw, sh, seed, false)
  let scale = 5.6 * (1.0 + 0.24 * th)
  vfx_status_icon_shape(field, palette, fn(dx : Int32, dy : Int32) -> Bool { vfx_status_shaped_heart(scale, 0.0, -48.0, dx, dy) }, 9, 0.0, -48.0, sw, ground, sh, 3, 1.0, seed)
  for ring in 0..<2 {
    let t0 = if ring == 0 { 0.04 } else { 0.26 }
    let kk = if ring == 0 { 1.0 } else { 0.6 }
    let u = (ph - t0) / 0.5
    if u < 0.0 || u > 1.0 { continue }
    let s1 = 5.6 * (1.25 + 1.3 * u)
    vfx_status_icon_shape(field, palette, fn(dx : Int32, dy : Int32) -> Bool {
      let ax = dx.to_double() + 0.5
      let ay = dy.to_double() + 0.5 + 48.0
      vfx_status_heart(ax / s1, ay / s1) && !vfx_status_heart(ax / (s1 - 1.3), ay / (s1 - 1.3))
    }, (s1 * 1.2).ceil().to_int() + 1, 0.0, -48.0, sw, ground, sh, 4, (1.0 - u) * kk * 1.3, seed + ring)
  }
  vfx_paint(field, palette, vfx_status_x(-(scale * 0.55).round(), sw, sh), vfx_status_y(-48.0 - (scale * 0.45).round(), ground, sw, sh), 5, 4, 80)
  vfx_status_glow(field, 0.0, -48.0, 12.0 + 6.0 * th, sw, ground, sh, ((0.3 + 0.4 * th) * 255.0).to_int())
  for i in 0..<8 {
    let life = 0.3 + vfx_hash(i, seed + 2) * 0.2
    let age = vfx_wrap(time / 2.4 + vfx_hash(i, seed + 3)) * life
    if age > life { continue }
    let u = age / life
    let an = vfx_hash(i, seed + 12) * vfx_status_tau
    let d = 8.0 + vfx_hash(i, seed + 13) * 7.0
    let x = @math.cos(an) * d
    let y = -48.0 + @math.sin(an) * d * 0.8
    let arm = (1.6 * @math.sin(3.141592653589793 * u)).round().to_int()
    if arm > 0 { vfx_status_line(field, palette, x - arm.to_double(), y, x + arm.to_double(), y, sw, ground, sh, 4, 3, 0); vfx_status_line(field, palette, x, y - arm.to_double(), x, y + arm.to_double(), sw, ground, sh, 4, 3, 0) }
  }}

fn vfx_status_confused(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let sw = 60
  let sh = 78
  let ground = 70.0
  vfx_scene_backdrop(field, palette, seed, 3, vfx_status_y(0.0, ground, sw, sh))
  vfx_status_glow(field, 0.0, -7.0, 16.0, sw, ground, sh, 56)
  vfx_status_actor(field, palette, sw, ground, sh, 3)
  let look = if (time / 2.4 * 6.0).floor().to_int() % 2 == 1 { 1 } else { -1 }
  for eye in [(13, 3), (15, 3)] {
    for dy in 0..<2 { vfx_paint(field, palette, vfx_status_x((eye.0 - 12).to_double(), sw, sh), vfx_status_y((eye.1 + dy - 38).to_double(), ground, sw, sh), 0, 0, 0) }
    vfx_paint(field, palette, vfx_status_x((eye.0 + (if look < 0 { 0 } else { 1 }) - 12).to_double(), sw, sh), vfx_status_y((eye.1 - 38).to_double(), ground, sw, sh), 5, 4, 80)
  }
  let rot = time / 2.4 * vfx_status_tau * 2.0
  let breathe = 1.0 + 0.08 * @math.sin(time / 2.4 * vfx_status_tau * 4.0)
  let at = fn(u : Double) -> (Double, Double) { let th = u * 1.8 * vfx_status_tau - rot; let r = (0.8 + 6.6 * u) * breathe; (@math.cos(th) * r, -45.0 + @math.sin(th) * r * 0.9) }
  let mut last = at(0.0)
  for i in 1..=72 {
    let u = i.to_double() / 72.0
    let p = at(u)
    if u > 0.45 { vfx_status_line(field, palette, last.0 + 0.5, last.1 + 0.7, p.0 + 0.5, p.1 + 0.7, sw, ground, sh, 1, 1, 0) }
    let stop = if u > 0.88 { 4 } else if u > 0.62 { 3 } else if u > 0.30 { 2 } else { 1 }
    vfx_status_line(field, palette, last.0, last.1, p.0, p.1, sw, ground, sh, 3, stop, if i % 6 == 0 { 25 } else { 0 })
    last = p
  }
  let questions = FixedArray::from_array([
    FixedArray::from_array([".###.", "#...#", "....#", "...#.", "..#..", ".....", "..#.."]),
    FixedArray::from_array([".####.", "##..##", "....##", "...##.", "..##..", "..##..", "......", "..##..", "..##.."]),
    FixedArray::from_array([".#####.", "##...##", "##...##", ".....##", "....##.", "...##..", "...##..", ".......", "...##..", "...##.."]),
  ])
  let marks : FixedArray[(Double, Double, Double, Int32)] = FixedArray::from_array([(-12.0, -43.0, 0.0, 2), (12.0, -46.0, 0.8, 1), (1.0, -55.0, 1.6, 2)])
  for m in marks {
    let age = vfx_wrap((time - m.2) / 2.4) * 2.4
    if age > 1.9 { continue }
    let u = age / 1.9
    let pop = vfx_status_out_back(vfx_clamp(age / 0.16, 0.0, 1.0), 3.0)
    let out = vfx_clamp((u - 0.82) / 0.18, 0.0, 1.0)
    let size = vfx_status_max(0.0, m.3.to_double() * pop * (1.0 - out) + (if pop > 1.1 { 1.0 } else { 0.0 })).round().to_int()
    if pop < 0.3 || size == 0 { continue }
    let x = m.0 + @math.sin(age * 3.3 + m.2) * 0.8
    let y = m.1 + @math.sin(age * 5.0 + m.2 * 3.0) * 1.6 - age * 2.0
    if age < 0.2 {
      let k = age / 0.2
      for j in 0..<8 { let an = j.to_double() / 8.0 * vfx_status_tau + 0.2; let d0 = 4.0 + 7.0 * k; let d1 = d0 + 3.0 * (1.0 - k); vfx_status_line(field, palette, x + @math.cos(an) * d0, y + @math.sin(an) * d0, x + @math.cos(an) * d1, y + @math.sin(an) * d1, sw, ground, sh, 4, 3, 0) }
    }
    let idx = if size > 2 { 2 } else { size }
    vfx_status_icon_rows(field, palette, questions[idx], if size == 0 { 1 } else { size }, 7, x, y, sw, ground, sh, 4, 1.0 - out, seed + size)
    vfx_status_glow(field, x, y, 10.0 + size.to_double() * 2.0, sw, ground, sh, ((0.28 * (1.0 - out)) * 255.0).to_int())
  }
  for i in 0..<10 {
    let life = 0.35 + vfx_hash(i, seed + 2) * 0.25
    let age = vfx_wrap(time / 2.4 + vfx_hash(i, seed + 3)) * life
    if age > life { continue }
    let u = age / life
    let th = vfx_hash(i, seed + 12) * vfx_status_tau
    let d = 6.0 + age * (12.0 + vfx_hash(i, seed + 13) * 10.0)
    let x = @math.cos(th) * d
    let y = -45.0 + @math.sin(th) * d * 0.8
    if @math.sin(3.141592653589793 * u) > 0.6 && vfx_hash(i, seed + 14) < 0.5 { vfx_paint(field, palette, vfx_status_x(x, sw, sh), vfx_status_y(y, ground, sw, sh), 4, 4, 30) }
    else { vfx_status_blend(field, palette, x, y, sw, ground, sh, 1.2 - u, seed + i, 4, if u < 0.5 { 4 } else { 3 }, 0) }
  }
}

///|
fn vfx_fx_status(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, phase : Double, seed : Int32, variant : Int32) -> Unit {
  let v = if variant < 0 { 0 } else { variant % 13 }
  if v == 0 { vfx_status_bleeding(field, palette, time, phase, seed) }
  else if v == 1 { vfx_status_burning(field, palette, time, phase, seed) }
  else if v == 2 { vfx_status_charmed(field, palette, time, phase, seed) }
  else if v == 3 { vfx_status_confused(field, palette, time, phase, seed) }
  else if v == 4 { vfx_status_cursed(field, palette, time, phase, seed) }
  else if v == 5 { vfx_status_frozen(field, palette, time, phase, seed) }
  else if v == 6 { vfx_status_haste(field, palette, time, phase, seed) }
  else if v == 7 { vfx_status_petrified(field, palette, time, phase, seed) }
  else if v == 8 { vfx_status_poisoned(field, palette, time, phase, seed) }
  else if v == 9 { vfx_status_rage(field, palette, time, phase, seed) }
  else if v == 10 { vfx_status_sleep(field, palette, time, phase, seed) }
  else if v == 11 { vfx_status_slowed(field, palette, time, phase, seed) }
  else { vfx_status_stunned(field, palette, time, phase, seed) }

}
