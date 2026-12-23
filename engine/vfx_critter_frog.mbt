///|
/// Frog: throat sac, blinking golden eyes, folded/airborne legs, fly snap, dust and grit.
fn vfx_critter_frog(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32, variant : Int32) -> Unit {
  let tau = 6.283185307179586
  let d = 2.6
  let wrap_time = fn(t : Double) -> Double { let u = t % d; if u < 0.0 { u + d } else { u } }
  let clamp = fn(v : Double, lo : Double, hi : Double) -> Double { if v < lo { lo } else if v > hi { hi } else { v } }
  let minimum = fn(a : Double, b : Double) -> Double { if a < b { a } else { b } }
  let t = wrap_time(time + (seed - 1).to_double() * 0.618 * d)
  let g = 1000.0
  let t_up = 1.2
  let t_land = 1.62
  let hop = g * (t_land - t_up) * (t_land - t_up) / 8.0
  let mut by = 0.0
  let mut rot = 0.0
  let mut sq = 0.0
  let mut leg = 0.0
  let mut throat = 0.0
  let mut shut = false
  let age = wrap_time(t - t_land)
  for burst in [(0.05, 0.45, 1.0), (0.5, 0.85, 1.0), (1.75, 1.95, 0.6)] {
    if t > burst.0 && t < burst.1 { throat = @math.pow(@math.sin(@math.PI * (t - burst.0) / (burst.1 - burst.0)), 0.7) * burst.2 }
  }
  if t > 0.88 && t < 0.95 { shut = true }
  let air = t >= t_up && t < t_land
  if t >= 0.95 && t < t_up {
    let u = clamp((t - 0.95) / (t_up - 0.95), 0.0, 1.0)
    let smooth = u * u * (3.0 - 2.0 * u)
    sq = -0.18 * smooth
    rot = -0.12 * smooth
  } else if air {
    let q = (t - t_up) / (t_land - t_up)
    by = -hop * 4.0 * q * (1.0 - q)
    rot = 0.42 + (-0.25 - 0.42) * q
    sq = (0.18 + (0.02 - 0.18) * clamp(q * 2.0, 0.0, 1.0))
    leg = if q < 0.75 { 1.0 } else { 1.0 - (q - 0.75) / 0.25 }
  } else {
    sq = -0.24 * @math.exp(-age * 6.5) * @math.cos(age * 2.4 * tau)
    rot = -0.08 * @math.exp(-age * 6.0)
  }
  let cx = field.width / 2
  let floor_y = field.height - 18
  vfx_scene_backdrop(field, palette, seed, variant, floor_y)
  let height = clamp(-by / hop, 0.0, 1.0)
  vfx_scene_shadow(field, palette, cx, floor_y, (13.0 * (1.0 - 0.35 * height)).to_int())
  let cs = @math.cos(rot)
  let sn = @math.sin(rot)
  let sx = 1.0 - sq * 0.6
  let sy = 1.0 + sq
  let in_body = fn(x : Double, y : Double) -> Bool {
    ((x + 1.0) / 12.0) * ((x + 1.0) / 12.0) + ((y + 7.0) / 6.8) * ((y + 7.0) / 6.8) <= 1.0 ||
      ((x - 6.0) / 7.0) * ((x - 6.0) / 7.0) + ((y + 8.6) / 5.4) * ((y + 8.6) / 5.4) <= 1.0
  }
  let in_eye = fn(x : Double, y : Double) -> Bool { (x - 5.5) * (x - 5.5) + (y + 13.2) * (y + 13.2) <= 12.96 }
  let occupied = FixedArray::make(46 * 40, false)
  let put = fn(x : Int32, y : Int32, mat : Int32, stop : Int32, light : Int32, alpha : Double) -> Unit {
    if x < -22 || x > 22 || y < -26 || y > 13 { return }
    occupied[(y + 26) * 46 + x + 22] = true
    vfx_paint_dither(field, palette, cx + x, floor_y + by.to_int() + y, mat, stop, alpha, seed + x * 31 + y * 17, light)
  }
  for y in -24..<3 {
    for x in -17..<18 {
      let dx = x.to_double()
      let dy = y.to_double() + 0.5 + 7.0
      let u = (dx * cs + dy * sn) / sx
      let v = (-dx * sn + dy * cs) / sy - 7.0
      if !in_body(u, v) && !in_eye(u, v) { continue }
      let mut mat = 2
      let mut stop = 3
      if in_eye(u, v) {
        let distance = ((u - 5.5) * (u - 5.5) + (v + 13.2) * (v + 13.2)).sqrt()
        if shut { mat = if v < -13.2 { 3 } else { 2 }; stop = if v < -13.2 { 4 } else { 3 } }
        else if (v + 13.0).abs() < 0.7 && (u - 6.0).abs() < 1.8 { mat = 0; stop = 0 }
        else if u < 4.7 && v < -14.0 { mat = 0; stop = 1 }
        else { mat = if distance < 2.7 { 2 } else { 1 }; stop = if distance < 2.7 { 2 } else { 0 } }
      } else if v > -5.0 && u > -6.0 {
        if v > -3.0 { mat = 3; stop = 3 } else { mat = 4; stop = 3 }
      } else {
        let mut spot = false
        for mark in [(-5.0, -10.0, 1.6), (0.0, -11.5, 1.3), (-8.0, -7.0, 1.2), (3.0, -12.5, 0.9)] {
          if ((u - mark.0) * (u - mark.0) + (v - mark.1) * (v - mark.1)).sqrt() < mark.2 { spot = true }
        }
        let top_lit = in_body(-4.0 + (u + 4.0) / 0.5, -13.0 + (v + 13.0) / 0.5)
        let mid_lit = in_body(-4.0 + (u + 4.0) / 0.8, -13.0 + (v + 13.0) / 0.8)
        if spot { mat = 1; stop = 2 }
        else if !in_body(u + 2.0, v + 2.4) { mat = 1; stop = 2 }
        else if top_lit { mat = 4; stop = 4 }
        else if mid_lit { mat = 3; stop = 4 }
      }
      put(x, y, mat, stop, 0, 1.0)
    }
  }
  // Folded hind thigh and long webbed foot, or the straight leap kick.
  let mut ex = -3.0
  let mut ey = -0.5
  if leg < 0.5 {
    ex = 4.0
    for y in -8..<1 {
      for x in -13..<-1 {
        let nx = (x.to_double() + 7.5) / 5.0
        let ny = (y.to_double() + 4.5 - (1.0 - sy) * 3.0) / 3.6
        if nx * nx + ny * ny > 1.0 { continue }
        let thigh_lit = nx * -0.6 + ny * -0.8 > 0.35
        let thigh_mat = if thigh_lit { 3 } else if ny > 0.4 { 1 } else { 2 }
        let thigh_stop = if thigh_lit { 4 } else if ny > 0.4 { 2 } else { 3 }
        put(x, y, thigh_mat, thigh_stop, 0, 1.0)
      }
    }
    for points in [[(-4.0, -1.5), (-9.0, -1.0), (-3.0, -0.5), (4.0, -0.5)]] {
      let mut k = 1
      while k < points.length() {
        let a0 = points[k - 1]
        let b0 = points[k]
        let length = ((b0.0 - a0.0) * (b0.0 - a0.0) + (b0.1 - a0.1) * (b0.1 - a0.1)).sqrt()
        let mut step = 0
        while step.to_double() <= length * 2.0 {
          let u = step.to_double() / (length * 2.0)
          let lx = a0.0 + (b0.0 - a0.0) * u
          let ly = a0.1 + (b0.1 - a0.1) * u
          let radius = 2.0 + (0.7 - 2.0) * (k.to_double() - 1.0 + u) / 3.0
          for yy in (ly - radius).to_int()..<((ly + radius).to_int() + 1) {
            for xx in (lx - radius).to_int()..<((lx + radius).to_int() + 1) {
              let dd = ((xx.to_double() - lx) * (xx.to_double() - lx) + (yy.to_double() - ly) * (yy.to_double() - ly)).sqrt() / radius
              if dd <= 1.0 { put(xx, yy, if dd > 0.55 { 1 } else if k.to_double() - 1.0 + u > 2.0 { 2 } else { 3 }, if dd > 0.55 { 2 } else { 4 }, 0, 1.0) }
            }
          }
          step += 1
        }
        k += 1
      }
    }
  } else {
    ex = -8.0 - 10.0 * leg
    ey = 4.0 + 6.0 * leg
    for points in [[(-6.0, -5.0), (-10.0, 0.0), (ex, ey), (ex - 5.0, ey + 2.0)]] {
      let mut k = 1
      while k < points.length() {
        let a0 = points[k - 1]
        let b0 = points[k]
        let length = ((b0.0 - a0.0) * (b0.0 - a0.0) + (b0.1 - a0.1) * (b0.1 - a0.1)).sqrt()
        let mut step = 0
        while step.to_double() <= length * 2.0 {
          let u = step.to_double() / (length * 2.0)
          let lx = a0.0 + (b0.0 - a0.0) * u
          let ly = a0.1 + (b0.1 - a0.1) * u
          let radius = 2.0 + (0.7 - 2.0) * (k.to_double() - 1.0 + u) / 3.0
          for yy in (ly - radius).to_int()..<((ly + radius).to_int() + 1) {
            for xx in (lx - radius).to_int()..<((lx + radius).to_int() + 1) {
              let dd = ((xx.to_double() - lx) * (xx.to_double() - lx) + (yy.to_double() - ly) * (yy.to_double() - ly)).sqrt() / radius
              if dd <= 1.0 { put(xx, yy, if dd > 0.55 { 1 } else if k.to_double() - 1.0 + u > 2.0 { 2 } else { 3 }, if dd > 0.55 { 2 } else { 4 }, 0, 1.0) }
            }
          }
          step += 1
        }
        k += 1
      }
    }
  }
  for toe in [-1, 0, 1] {
    vfx_line(field, palette, cx + ex.to_int(), floor_y + by.to_int() + ey.to_int(), cx + (ex - 5.0 + toe.to_double() * 1.6).to_int(), floor_y + by.to_int() + ey.to_int() + 3, 2, 3, 0)
  }
  if !shut {
    let gx = 4.6
    let gy = -14.4
    let xx = (gx * cs - (gy + 7.0) * sn).to_int()
    let yy = ((gx * sn + (gy + 7.0) * cs - 7.0)).to_int()
    put(xx, yy, 0, 1, 100, 1.0)
  }
  for u in 3..<12 {
    let v = -7.8 + (u.to_double() - 3.0) * 0.05
    let xx = (u.to_double() * sx * cs - (v + 7.0) * sy * sn).to_int()
    let yy = (u.to_double() * sx * sn + (v + 7.0) * sy * cs - 7.0).to_int()
    put(xx, yy, 0, 0, 0, 1.0)
  }
  let fl_y = if air { -1 } else { 0 }
  vfx_line(field, palette, cx + 7, floor_y + by.to_int() - 4, cx + 8, floor_y + by.to_int() + fl_y, 2, 3, 0)
  put(9, fl_y, 2, 3, 0, 1.0); put(7, fl_y, 2, 3, 0, 1.0)
  if throat > 0.05 {
    let radius = 0.8 + 2.8 * throat
    let throat_x = 7.0
    let throat_y = -5.2 + radius * 0.25
    for y in (throat_y - radius).to_int()..<((throat_y + radius).to_int() + 1) {
      for x in (throat_x - radius * 1.1).to_int()..<((throat_x + radius * 1.1).to_int() + 1) {
        let nx = (x.to_double() - throat_x) / (radius * 1.1)
        let ny = (y.to_double() - throat_y) / radius
        if nx * nx + ny * ny > 1.0 { continue }
        put(x, y, if nx * -0.6 + ny * -0.8 > 0.55 { 4 } else { 3 }, if nx * -0.6 + ny * -0.8 > 0.55 { 3 } else { 2 }, 0, 0.9)
      }
    }
    put((throat_x - radius * 0.4).to_int(), (throat_y - radius * 0.45).to_int(), 4, 2, 90, 0.9)
  }
  let edge_source = FixedArray::make(occupied.length(), false)
  for i in 0..<occupied.length() { edge_source[i] = occupied[i] }
  for y in -25..<14 {
    for x in -22..<23 {
      if edge_source[(y + 26) * 46 + x + 22] { continue }
      let edge = (x > -22 && edge_source[(y + 26) * 46 + x + 21]) || (x < 22 && edge_source[(y + 26) * 46 + x + 23]) || (y > -26 && edge_source[(y + 25) * 46 + x + 22]) || (y < 13 && edge_source[(y + 27) * 46 + x + 22])
      if edge { put(x, y, 0, 0, 0, 1.0) }
    }
  }
  // Fly: an orbiting home loop, hidden at the snap, then a cubic return from off-screen.
  let fly = fn(tt : Double) -> (Double, Double)? {
    if tt > 1.4 && tt < 1.95 { return None }
    let aa = tt / d * tau * 3.0
    let home_x = 16.0 + 6.0 * @math.sin(aa)
    let home_y = -40.0 + 3.0 * @math.sin(2.0 * aa)
    let inn = wrap_time(tt - 1.95)
    if inn < 0.45 {
      let u = 1.0 - (1.0 - inn / 0.45) * (1.0 - inn / 0.45) * (1.0 - inn / 0.45)
      Some((-52.0 + (home_x + 52.0) * u, -46.0 + (home_y + 46.0) * u + @math.sin(inn * 30.0) * 1.5))
    } else { Some((home_x, home_y)) }
  }
  let ts = (t - 1.4 + 0.06) / 0.14
  if ts > 0.0 && ts < 1.0 {
    let target = fly(1.399)
    if target is Some(f) {
      let e = @math.sin(@math.PI * ts)
      let x1 = 11.0 + (f.0 - 11.0) * e
      let y1 = by - 8.0 + (f.1 - (by - 8.0)) * e
      let mx = cx + 11
      let my = floor_y + (by - 8.0).to_int()
      vfx_line(field, palette, mx, my, (cx.to_double() + x1).to_int(), (floor_y.to_double() + y1).to_int(), 5, 0, 0)
      vfx_line(field, palette, mx, my + 1, (cx.to_double() + x1).to_int(), (floor_y.to_double() + y1).to_int() + 1, 5, 1, 0)
      vfx_disc(field, palette, (cx.to_double() + x1).to_int(), (floor_y.to_double() + y1).to_int(), 1.4, 1.0, seed, 5, 0)
    }
  }
  let current_fly = fly(t)
  if current_fly is Some(f) {
    let flap = @math.sin(t * 90.0) > 0.0
    let fx = cx + f.0.to_int()
    let fy = floor_y + f.1.to_int()
    vfx_paint(field, palette, fx, fy, 0, 2, 0); vfx_paint(field, palette, fx + 1, fy, 0, 2, 0)
    vfx_paint_dither(field, palette, fx, fy - (if flap { 1 } else { 0 }), 4, 1, 0.8, seed + fx, 40)
    vfx_paint_dither(field, palette, fx + 1, fy - (if flap { 0 } else { 1 }), 4, 1, 0.8, seed + fx + 1, 40)
    vfx_light(field, fx, fy, 3, 15)
  }
  // Dust puffs at take-off and landing, plus ballistic grit skipping along the floor.
  for burst in [(t_up, 7, 0.6), (t_land, 18, 1.0)] {
    let dust_age = wrap_time(t - burst.0)
    for i in 0..<(burst.1) {
      let life = (0.6 + vfx_hash(i, seed + burst.0.to_int() * 100 + 71) * 0.5) * burst.2
      if dust_age > life { continue }
      let sign = if vfx_hash(i, seed + 73) < 0.5 { -1.0 } else { 1.0 }
      let speed = (24.0 + vfx_hash(i, seed + 79) * 46.0) * burst.2
      let x = sign * (7.0 + speed / 3.5 * (1.0 - @math.exp(-dust_age * 3.5)))
      let y = -1.5 - (1.0 + vfx_hash(i, seed + 83) * 4.0) * dust_age
      let radius = (2.2 + vfx_hash(i, seed + 89) * 2.0) * (0.65 + 0.35 * burst.2)
      vfx_disc(field, palette, cx + x.to_int(), floor_y + y.to_int(), radius, clamp((life - dust_age) * 4.0, 0.0, 1.0) * 0.45, seed + i, 1, 1)
    }
    if burst.2 == 1.0 && dust_age < 0.7 {
      for i in 0..<8 {
        let x0 = vfx_hash(i, seed + 97) * 16.0 - 8.0
        let vx = vfx_hash(i, seed + 101) * 80.0 - 40.0
        let vy = -(30.0 + vfx_hash(i, seed + 103) * 40.0)
        let land = (-vy + (vy * vy + 2.0 * 700.0 * (-0.5 + 1.0)).sqrt()) / 700.0
        let px = x0 + vx * minimum(dust_age, land)
        let py = if dust_age < land { -1.0 + vy * dust_age + 350.0 * dust_age * dust_age } else { -0.5 }
        vfx_paint(field, palette, cx + px.to_int(), floor_y + py.to_int(), 5, if i % 2 == 0 { 2 } else { 3 }, 0)
      }
    }
  }
}
