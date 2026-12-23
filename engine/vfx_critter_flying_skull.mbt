///|
/// Flying skull: cracked cranium, socket glow, chattering jaw, crown fire, breath and embers.
fn vfx_critter_flying_skull(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32, variant : Int32) -> Unit {
  let tau = 6.283185307179586
  let d = 2.4
  let wrap_time = fn(t : Double) -> Double { let u = t % d; if u < 0.0 { u + d } else { u } }
  let clamp = fn(v : Double, lo : Double, hi : Double) -> Double { if v < lo { lo } else if v > hi { hi } else { v } }
  let maximum = fn(a : Double, b : Double) -> Double { if a > b { a } else { b } }
  let minimum = fn(a : Double, b : Double) -> Double { if a < b { a } else { b } }
  let t = wrap_time(time + (seed - 1).to_double() * 0.618 * d)
  let at_x = fn(tt : Double) -> Double { 3.0 * @math.sin(tt / d * tau) }
  let at_y = fn(tt : Double) -> Double { -40.0 + 3.0 * @math.sin(tt / d * 2.0 * tau + 0.5) }
  let vx = fn(tt : Double) -> Double { 3.0 * tau * @math.cos(tt / d * tau) / d }
  let vy = fn(tt : Double) -> Double { 6.0 * tau * @math.cos(tt / d * 2.0 * tau + 0.5) / d }
  let noise = fn(tt : Double, cycles : Int32, off : Double, n : Int32) -> Double {
    let p = (tt / d * cycles.to_double() + off) * tau
    @math.sin(p + vfx_hash(n, seed + 5) * tau) * 0.58 + @math.sin(p * 2.0 + vfx_hash(n, seed + 9) * tau) * 0.28 + @math.sin(p * 3.0 + off * 0.37) * 0.14
  }
  let flick = 0.74 + 0.16 * noise(t, 18, 0.0, 1) + 0.1 * noise(t, 46, 0.0, 2)
  let cx = field.width / 2
  let floor_y = field.height - 16
  let sx = at_x(t)
  let sy = at_y(t)
  let base_x = cx + sx.to_int()
  let base_y = floor_y + sy.to_int()
  vfx_scene_backdrop(field, palette, seed, variant, floor_y)
  vfx_scene_shadow(field, palette, base_x, floor_y, 9)
  for x in -30..<31 {
    if x % 6 != 0 { continue }
    vfx_light(field, base_x + x, floor_y - 1, 20, ((0.15 * flick * (1.0 - x.to_double().abs() / 40.0)) * 160.0).to_int())
  }
  let burst = fn(tt : Double, a : Double, b : Double) -> Double { if tt <= a || tt >= b { 0.0 } else { (@math.sin(@math.PI * (tt - a) / (b - a))).sqrt() } }
  let chatter = maximum(0.0, @math.sin(t / d * tau * 22.0))
  let gape = burst(t, 1.95, 2.3)
  let jaw = (maximum(chatter * 2.4 * maximum(burst(t, 0.15, 0.75), burst(t, 1.3, 1.95)), gape * 3.4)).to_int()
  let lean = clamp(-vx(t) / 60.0, -0.8, 0.8)
  let stretch = clamp(vy(t) / 90.0, -0.3, 0.45)
  let in_cranium = fn(x : Double, y : Double) -> Bool { (x / 11.0) * (x / 11.0) + ((y + 6.0) / 10.5) * ((y + 6.0) / 10.5) <= 1.0 }
  let face_half = fn(y : Double) -> Double { 10.2 + (7.2 - 10.2) * (y + 3.0) / 9.5 }
  let in_skull = fn(x : Double, y : Double) -> Bool { in_cranium(x, y) || (y >= -3.0 && y <= 6.5 && x.abs() <= face_half(y)) }
  let brow_y = fn(x : Double) -> Double { -6.6 + (8.5 - x.abs()) * 0.3 }
  let in_socket = fn(x : Double, y : Double) -> Bool { ((x.abs() - 5.1) / 3.3) * ((x.abs() - 5.1) / 3.3) + ((y + 2.9) / 3.3) * ((y + 2.9) / 3.3) <= 1.0 && y > brow_y(x) }
  let top_y = fn(x : Double) -> Double { -6.0 - 10.5 * (maximum(0.0, 1.0 - (x / 11.0) * (x / 11.0))).sqrt() }
  let in_jaw = fn(x : Double, y : Double, jy : Double) -> Bool {
    let v = y - jy
    let width = 7.4 - v * 0.45 - (if v > 4.0 { (v - 4.0) * 1.2 } else { 0.0 })
    v >= 0.0 && v <= 5.5 && x.abs() <= width
  }
  let occupied = FixedArray::make(32 * 44, false)
  let skull_mat = FixedArray::make(32 * 44, 0)
  let skull_stop = FixedArray::make(32 * 44, 0)
  let put = fn(x : Int32, y : Int32, mat : Int32, stop : Int32, light : Int32) -> Unit {
    if x < -15 || x > 15 || y < -22 || y > 21 { return }
    occupied[(y + 22) * 32 + x + 15] = true
    skull_mat[(y + 22) * 32 + x + 15] = mat
    skull_stop[(y + 22) * 32 + x + 15] = stop
    vfx_paint(field, palette, base_x + x, base_y + y, mat, stop, light)
  }
  for y in -17..<9 {
    for x in -12..<13 {
      let xx = x.to_double() + 0.5
      let yy = y.to_double() + 0.5
      if !in_skull(xx, yy) { continue }
      let lit = fn(px : Double, py : Double, k : Double) -> Bool { in_skull(-4.0 + (px + 4.0) / k, -15.0 + (py + 15.0) / k) }
      let mut mat = if lit(xx, yy, 0.45) { 3 } else if lit(xx, yy, 0.74) { 2 } else { 2 }
      let mut stop = if lit(xx, yy, 0.45) { 3 } else if lit(xx, yy, 0.74) { 4 } else { 2 }
      if xx.abs() > 8.2 && yy > -7.0 && yy < -1.0 { mat = 2; stop = if xx < 0.0 { 2 } else { 1 } }
      if !in_skull(xx + 2.0, yy + 2.2) || (xx > 0.0 && !in_skull(xx + 2.6, yy)) { stop = 1 }
      if !in_skull(xx + 1.0, yy + 1.2) && yy > 2.0 { stop = 0 }
      if !in_skull(xx, yy - 1.5) { mat = 1; stop = if xx.abs() < 7.0 { 3 } else { 4 } }
      else if !in_skull(xx, yy - 2.5) && xx.abs() < 6.0 { mat = 1; stop = 4 }
      if yy > brow_y(xx) - 1.2 && yy < brow_y(xx) + 0.4 && xx.abs() > 1.6 && xx.abs() < 8.6 { mat = 2; stop = if xx < 0.0 { 4 } else { 2 } }
      if xx.abs() > 6.2 && xx.abs() < 9.2 && yy > 0.0 && yy < 2.0 { mat = if xx < 0.0 { 3 } else { 2 }; stop = if xx < 0.0 { 3 } else { 2 } }
      if yy > 6.0 {
        if xx.abs() > 6.4 { continue }
        let cell_x = x
        let gap = cell_x == -6 || cell_x == -3 || cell_x == 2 || cell_x == 5
        mat = if gap { 1 } else { 3 }
        stop = if gap { 0 } else if yy < 7.0 { if xx < 0.0 { 3 } else { 4 } } else if cell_x == -1 || cell_x == 0 { 2 } else { 4 }
      }
      put(x, y, mat, stop, 0)
    }
  }
  // Hollow sockets, lower ember rims, triangular nose and the winding crack.
  for y in -7..<2 {
    for x in -9..<10 {
      if !in_socket(x.to_double() + 0.5, y.to_double() + 0.5) { continue }
      if !in_socket(x.to_double() + 0.5, y.to_double() + 1.8) { put(x, y, 5, 1, 25) }
      else { put(x, y, 0, 0, 0) }
    }
  }
  for point in [(-1, 1), (0, 1), (-2, 2), (-1, 2), (0, 2), (1, 2), (-2, 3), (1, 3)] { put(point.0, point.1, if point.1 == 3 { 1 } else { 0 }, if point.1 == 3 { 0 } else { 0 }, 0) }
  put(-1, 3, 1, 1, 0); put(0, 3, 1, 1, 0)
  for point in [(4, -16), (4, -15), (5, -14), (5, -13), (4, -12), (5, -11), (6, -10), (6, -9)] { put(point.0, point.1, 1, 0, 0); put(point.0 - 1, point.1, 3, 3, 0) }
  put(7, -7, 1, 0, 0); put(8, -6, 1, 0, 0)
  let jy = 8.0 + jaw.to_double()
  for y in 4..<((jy + 6.0).to_int() + 1) {
    for x in -8..<9 {
      let yy = y.to_double() + 0.5
      let ax = x.to_double() + 0.5
      let aa = ax.abs()
      if aa > 6.6 && aa < 8.1 && yy > 4.0 && yy < jy + 2.0 { put(x, y, 2, if ax < 0.0 { 2 } else { 1 }, 0); continue }
      if yy < jy || yy > jy + 5.5 { continue }
      let v = yy - jy
      let width = 7.4 - v * 0.45 - (if v > 4.0 { (v - 4.0) * 1.2 } else { 0.0 })
      if aa > width { continue }
      if v < 1.5 {
        if aa > 6.0 { put(x, y, 2, if ax < 0.0 { 4 } else { 3 }, 0) }
        else {
          let gap = x == -5 || x == -2 || x == 1 || x == 4
          put(x, y, if gap { 1 } else { 3 }, if gap { 0 } else if v < 1.0 { 3 } else { 4 }, 0)
        }
      } else if !in_jaw(ax + 1.6, yy + 1.6, jy) { put(x, y, 1, 0, 0) }
      else { put(x, y, 2, if v < 2.5 { if ax < 0.0 { 4 } else { 3 } } else { 2 }, 0) }
    }
  }
  if jaw > 0 {
    for y in 8..<(8 + jaw) {
      for x in -6..<6 { put(x, y, 0, if y == 7 + jaw { 1 } else { 0 }, 0) }
    }
  }
  let edge_source = FixedArray::make(occupied.length(), false)
  for i in 0..<edge_source.length() { edge_source[i] = occupied[i] }
  for y in -21..<22 {
    for x in -15..<16 {
      if edge_source[(y + 22) * 32 + x + 15] { continue }
      let edge = (x > -15 && edge_source[(y + 22) * 32 + x + 14]) || (x < 15 && edge_source[(y + 22) * 32 + x + 16]) || (y > -22 && edge_source[(y + 21) * 32 + x + 15]) || (y < 21 && edge_source[(y + 23) * 32 + x + 15])
      if edge {
        let above = y > -22 && edge_source[(y + 21) * 32 + x + 15]
        put(x, y, 0, if above { 3 } else { 2 }, 0)
      }
    }
  }
  // Crown tongues: tall central flames, temple tongues and smaller front licks.
  let tongues = FixedArray::make(24, (0.0, 0.0, 0.0, 0.0, 0, false))
  let mut count = 0
  for x in -10..<11 {
    if x % 2 != 0 { continue }
    tongues[count] = (x.to_double(), top_y(x.to_double()) + 3.0, 13.0 + 13.0 * (1.0 - (x.to_double() / 11.0) * (x.to_double() / 11.0)), 2.3 + vfx_hash(x + 20, seed + 3) * 0.8, 37 + x * 3 + seed * 11, false)
    count += 1
  }
  for side in [-1, 1] { tongues[count] = (side.to_double() * 11.0, -5.0, 10.0, 1.8, 61 + side * 13 + seed * 5, false); count += 1 }
  for x in -5..<6 {
    if x % 2 == 0 { continue }
    tongues[count] = (x.to_double(), top_y(x.to_double()) + 1.5, 5.0 + 3.0 * vfx_hash(x * 4 + 20, seed + 5), 1.6, 91 + x * 5 + seed * 7, true)
    count += 1
  }
  let tongue_height = fn(f : (Double, Double, Double, Double, Int32, Bool)) -> Double {
    let leap = maximum(0.0, noise(t, 6, f.4.to_double() * 3.1, 70) - 0.55) * 1.6
    (f.2 + 0.25 * f.2 * noise(t, 8, f.4.to_double() * 1.7, 5) + f.2 * leap) * (0.9 + 0.1 * flick)
  }
  let lick = fn(f : (Double, Double, Double, Double, Int32, Bool)) -> Double { noise(t, 5, f.4.to_double(), 40) * 2.0 + lean * tongue_height(f) * 0.9 - clamp(f.0 * 0.25, -2.0, 2.0) }
  // Draw the rear flames first, from the cool outer tongues to the hot heart.
  for front in [false] {
    let mut layer = 0
    while layer < 4 {
      let mut k = 0
      while k < count {
        let f = tongues[k]
        if f.5 != front { k += 1; continue }
        let scale = [1.0, 0.76, 0.54, 0.30][layer]
        let flame_mat = [4, 4, 5, 5][layer]
        let flame_stop = [1, 2, 2, 4][layer]
        let height = tongue_height(f) * scale * (1.0 + stretch)
        let width = f.3 * scale * (1.0 - 0.25 * lean.abs())
        let sway = lick(f) * (if front { 0.6 } else { 1.0 })
        let mut row = 0
        while row.to_double() <= height {
          let u = row.to_double() / maximum(1.0, height)
          let taper = @math.pow(1.0 - u, 0.85) * minimum(1.0, (row.to_double() + 1.5) / 3.5)
          let half = width * taper + noise(t, 12, row.to_double() * 0.45, f.4) * 0.35
          let center = base_x.to_double() + f.0 + sway * u * u * scale + noise(t, 8, row.to_double() * 0.2, f.4 + 7) * u * 0.7
          if half >= 0.3 {
            for px in (center - half).to_int()..<((center + half).to_int() + 1) {
              vfx_paint_dither(field, palette, px, base_y + f.1.to_int() - row, flame_mat, flame_stop, 0.92, seed + f.4 * 17 + row + px, if layer < 2 { 35 } else { 0 })
            }
          }
          row += 1
        }
        k += 1
      }
      layer += 1
    }
  }
  // Smoke behind the skull: cooling, expanding puffs born at historical crown positions.
  for i in 0..<15 {
    let life = 1.7 + vfx_hash(i, seed + 117) * 0.8
    let age = ((t / d * 15.0 + vfx_hash(i, seed + 119)) % 1.0) * life
    let past = wrap_time(t - age)
    let x0 = at_x(past) + vfx_hash(i, seed + 127) * 12.0 - 6.0
    let y0 = at_y(past) - 22.0 - vfx_hash(i, seed + 131) * 8.0
    let x = x0 + (vfx_hash(i, seed + 137) * 10.0 - 5.0) * age
    let y = y0 - (16.0 + vfx_hash(i, seed + 139) * 10.0) * age - 6.0 * age * age
    let fade = clamp((life - age) * 2.0, 0.0, 1.0)
    vfx_disc(field, palette, (cx.to_double() + x + @math.sin(age * 1.3 + i.to_double()) * 3.0 * age).to_int(), (floor_y.to_double() + y).to_int(), 2.8 + vfx_hash(i, seed + 149) * 1.6, fade * 0.42, seed + i, 5, 0)
  }
  // Re-lay the skull after the rear fire and smoke, restoring every authored pixel.
  for y in -21..<22 {
    for x in -15..<16 {
      if !occupied[(y + 22) * 32 + x + 15] { continue }
      let mat = skull_mat[(y + 22) * 32 + x + 15]
      vfx_paint(field, palette, base_x + x, base_y + y, mat, skull_stop[(y + 22) * 32 + x + 15], if mat == 4 { 60 } else { 0 })
    }
  }
  // Burning eyes, two-by-two embers with a brighter upper pixel when they flare.
  for side in [-1, 1] {
    let ex = base_x + side * 5 - 1
    let ey = base_y - 3
    let flare = 0.75 + 0.25 * noise(t, 30, side.to_double() * 9.0, 12)
    vfx_paint(field, palette, ex, ey, 5, 4, 150); vfx_paint(field, palette, ex + 1, ey, 5, 3, 100)
    vfx_paint(field, palette, ex, ey + 1, 5, 2, 50); vfx_paint(field, palette, ex + 1, ey + 1, 4, 4, 35)
    if flare > 0.8 { vfx_paint(field, palette, ex, ey - 1, 4, 4, 80); vfx_paint(field, palette, ex + 1, ey - 1, 4, 3, 80) }
    vfx_light(field, ex + 1, ey + 1, 6, (45.0 * flare).to_int())
    vfx_light(field, ex + 1, ey, 3, (50.0 * flare).to_int())
  }
  if jaw > 0 { vfx_light(field, base_x, base_y + 8 + jaw / 2, 4 + jaw * 2, jaw * 15) }
  // Nine cooling breath puffs released at the end of the second chatter burst.
  for i in 0..<9 {
    let born = 1.98 + i.to_double() * 0.03
    let age = wrap_time(t - born)
    let life = 0.25 + vfx_hash(i, seed + 151) * 0.2
    if age >= life { continue }
    let k = 1.0 - age / life
    let x0 = at_x(born) + vfx_hash(i, seed + 157) * 6.0 - 3.0
    let y0 = at_y(born) + 11.0
    let x = x0 + (vfx_hash(i, seed + 163) * 44.0 - 22.0) * age
    let y = y0 + (40.0 + vfx_hash(i, seed + 167) * 35.0) * age - 35.0 * age * age
    let radius = (1.1 + vfx_hash(i, seed + 173)) * (0.55 + 0.45 * clamp(age * 7.0, 0.0, 1.0)) * (1.0 - age * 0.55)
    vfx_disc(field, palette, (cx.to_double() + x - radius * 0.16).to_int(), (floor_y.to_double() + y - radius * 0.22).to_int(), radius * 0.78, clamp(k * 3.0, 0.0, 1.0) * 0.9, seed + i, 4, if k < 0.45 { 2 } else { 3 })
    if k > 0.4 { vfx_disc(field, palette, (cx.to_double() + x).to_int(), (floor_y.to_double() + y - radius * 0.9).to_int(), radius * 0.42, 0.85, seed + i + 19, 5, 4) }
  }
  // Front flame licks, detached flame blobs and rising embers.
  for i in 0..<18 {
    let life = 0.26
    let age = ((t / d * 18.0 + vfx_hash(i, seed + 179)) % 1.0) * life
    let past = wrap_time(t - age)
    let fx = vfx_hash(i, seed + 181) * 20.0 - 10.0
    let x0 = at_x(past) + fx
    let y0 = at_y(past) + top_y(fx) - (4.0 + vfx_hash(i, seed + 191) * 12.0) * (1.0 - fx.abs() / 14.0)
    let k = 1.0 - age / life
    let radius = (0.9 + vfx_hash(i, seed + 193) * 0.8) * (0.4 + 0.6 * k)
    vfx_disc(field, palette, (cx.to_double() + x0 + (vfx_hash(i, seed + 197) * 6.0 - 3.0) * age).to_int(), (floor_y.to_double() + y0 - (12.0 + vfx_hash(i, seed + 199) * 8.0) * age).to_int(), radius + 0.6, 0.9, seed + i, 4, 3)
  }
  for i in 0..<40 {
    let life = 0.18 + vfx_hash(i, seed + 211) * 0.18
    let age = ((t / d * 40.0 + vfx_hash(i, seed + 223)) % 1.0) * life
    let past = wrap_time(t - age)
    let angle = if vfx_hash(i, seed + 227) < 0.3 { (if vfx_hash(i, seed + 229) < 0.5 { -1.0 } else { 1.0 }) * (0.9 + vfx_hash(i, seed + 233) * 0.55) } else { vfx_hash(i, seed + 239) * 1.6 - 0.8 }
    let x0 = at_x(past) + @math.sin(angle) * 10.5
    let y0 = at_y(past) - 6.0 - @math.cos(angle) * 10.0 - (if angle.abs() > 0.8 { 0.0 } else { 2.0 + vfx_hash(i, seed + 241) * 8.0 })
    let x = x0 + (vfx_hash(i, seed + 251) * 12.0 - 6.0 + @math.sin(angle) * 6.0) * age
    let y = y0 - (18.0 + vfx_hash(i, seed + 257) * 16.0) * age - 47.5 * age * age
    let k = 1.0 - age / life
    vfx_disc(field, palette, (cx.to_double() + x).to_int(), (floor_y.to_double() + y).to_int(), 1.0 + vfx_hash(i, seed + 263) * 1.2, clamp(k * 4.0, 0.0, 1.0) * 0.8, seed + i, 4, if k < 0.5 { 2 } else { 3 })
  }
  for i in 0..<24 {
    let life = 1.0 + vfx_hash(i, seed + 269) * 1.4
    let age = ((t / d * 24.0 + vfx_hash(i, seed + 271)) % 1.0) * life
    let past = wrap_time(t - age)
    let x0 = at_x(past) + vfx_hash(i, seed + 277) * 22.0 - 11.0
    let y0 = at_y(past) - (6.0 + vfx_hash(i, seed + 281) * 18.0)
    let x = x0 + (vfx_hash(i, seed + 283) * 44.0 - 22.0) * age + @math.sin(age * 2.3 + i.to_double()) * 4.0 * clamp(age, 0.0, 1.0)
    let y = y0 - (25.0 + vfx_hash(i, seed + 293) * 45.0) * age - 10.0 * age * age
    let size = if vfx_hash(i, seed + 307) < 0.3 { 2 } else { 1 }
    vfx_paint_dither(field, palette, (cx.to_double() + x).to_int(), (floor_y.to_double() + y).to_int(), 4, 2, clamp((life - age) * 3.0, 0.0, 1.0), seed + i, 100)
    if size == 2 { vfx_paint(field, palette, (cx.to_double() + x).to_int(), (floor_y.to_double() + y).to_int() - 1, 5, 2, 80) }
  }
  // Sparks pop from the crown, fall and bounce along the floor.
  for i in 0..<5 {
    let life = 0.9 + vfx_hash(i, seed + 311) * 0.5
    let age = ((t / d * 5.0 + vfx_hash(i, seed + 313)) % 1.0) * life
    let past = wrap_time(t - age)
    let mut px = at_x(past) + vfx_hash(i, seed + 317) * 12.0 - 6.0
    let mut py = at_y(past) - (10.0 + vfx_hash(i, seed + 331) * 8.0)
    let mut vvx = vfx_hash(i, seed + 337) * 56.0 - 28.0
    let mut vvy = -(50.0 + vfx_hash(i, seed + 347) * 60.0)
    let mut remaining = age
    let mut hops = 0
    while hops < 6 {
      let landing = (-vvy + (maximum(0.0, vvy * vvy + 2.0 * 430.0 * (-0.5 - py))).sqrt()) / 430.0
      if remaining < landing { px += vvx * remaining; py += vvy * remaining + 215.0 * remaining * remaining; remaining = 0.0; break }
      px += vvx * landing
      remaining -= landing
      py = -0.5
      vvy = -(vvy + 430.0 * landing) * 0.42
      vvx *= 0.7
      hops += 1
      if vvy.abs() < 25.0 { remaining = 0.0; break }
    }
    vfx_paint(field, palette, (cx.to_double() + px).to_int(), (floor_y.to_double() + py).to_int(), 5, 4, 120)
  }
  // Small front licks pass over the brow after the skull, as in the reference.
  let mut front_layer = 0
  while front_layer < 4 {
    let mut k = 0
    while k < count {
      let f = tongues[k]
      if f.5 {
        let scale = [1.0, 0.76, 0.54, 0.30][front_layer]
        let flame_mat = [4, 4, 5, 5][front_layer]
        let flame_stop = [1, 2, 2, 4][front_layer]
        let height = tongue_height(f) * scale * (1.0 + stretch)
        let width = f.3 * scale
        let sway = lick(f) * 0.6
        let mut row = 0
        while row.to_double() <= height {
          let u = row.to_double() / maximum(1.0, height)
          let half = width * @math.pow(1.0 - u, 0.85) * minimum(1.0, (row.to_double() + 1.5) / 3.5) + noise(t, 12, row.to_double() * 0.45, f.4) * 0.35
          let center = base_x.to_double() + f.0 + sway * u * u * scale + noise(t, 8, row.to_double() * 0.2, f.4 + 7) * u * 0.7
          if half >= 0.3 {
            for px in (center - half).to_int()..<((center + half).to_int() + 1) {
              vfx_paint_dither(field, palette, px, base_y + f.1.to_int() - row, flame_mat, flame_stop, 0.92, seed + f.4 * 17 + row + px, if front_layer < 2 { 35 } else { 0 })
            }
          }
          row += 1
        }
      }
      k += 1
    }
    front_layer += 1
  }
  let brightness = 0.92 + 0.08 * @math.sin(t / d * tau * 2.0)
  vfx_light(field, base_x + (lean * 4.0).to_int(), base_y - 20, (74.0 * brightness * (0.9 + 0.1 * flick)).to_int(), (48.0 * flick).to_int())
  vfx_light(field, base_x, base_y - 21, 24, (30.0 * flick).to_int())
  vfx_light(field, base_x, base_y - 15, 9, 20)
}
