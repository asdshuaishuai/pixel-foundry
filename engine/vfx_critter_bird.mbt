///| Pixelfx songbird: interpolated wing keys, braking tail and drifting feather.
fn vfx_critter_bird(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32, variant : Int32) -> Unit {
  let tau = 6.283185307179586
  let duration = 2.4
  let wrap = fn(value : Double) -> Double { ((value % duration) + duration) % duration }
  let t = wrap(time + (seed - 1).to_double() * 0.618 * duration)
  vfx_scene_sky(field, palette, seed, variant)
  let cx = 80
  let cy = 56
  let poses : Array[Array[Double]] = [
    [0, 0, -1, -8, -5, -15, -8, -13.5, -10.5, -10.5, -11, -7, -9, -3, -6, 1],
    [0, 0, -3, -2.5, -9, -2.5, -10.5, -0.5, -10, 1.2, -8.5, 2, -7, 2.2, -5, 2],
    [0, 0, -1, 6, -3.5, 12, -6, 11, -7.5, 8.5, -8, 6, -7, 3, -5, 2],
    [0, 0, -3, -4, -10, -5.5, -11, -4, -10, -2.5, -8.5, -1, -7, 0.5, -5, 1.5],
    [0, 0, -2, -5, -7, -10, -10, -9, -12, -6.5, -11.5, -3.5, -9, -1, -6, 1],
  ]
  let ease = fn(value : Double) -> Double { 0.5 - 0.5 * @math.cos(@math.PI * vfx_clamp(value, 0.0, 1.0)) }
  let smooth_range = fn(value : Double, start : Double, finish : Double) -> Double {
    vfx_smooth((value - start) / (finish - start))
  }
  let mix_pose = fn(a : Array[Double], b : Array[Double], u : Double) -> Array[Double] {
    let out : Array[Double] = []
    for i in 0..<a.length() { out.push(a[i] + (b[i] - a[i]) * u) }
    out
  }
  let wing = fn(tt : Double) -> (Array[Double], Bool, Double) {
    let local_phase = wrap(tt)
    if local_phase < 1.5 {
      let u = (local_phase / 1.5 * 4.0) % 1.0
      if u < 0.4 {
        let k = ease(u / 0.4)
        let pts = if k < 0.5 { mix_pose(poses[0], poses[1], k * 2.0) }
          else { mix_pose(poses[1], poses[2], k * 2.0 - 1.0) }
        (pts, true, u)
      } else {
        let k = ease((u - 0.4) / 0.6)
        let pts = if k < 0.5 { mix_pose(poses[2], poses[3], k * 2.0) }
          else { mix_pose(poses[3], poses[0], k * 2.0 - 1.0) }
        (pts, false, u)
      }
    } else {
      let g = (local_phase - 1.5) / (duration - 1.5)
      let into = smooth_range(g, 0.0, 0.15)
      let out = smooth_range(g, 0.85, 1.0)
      (mix_pose(mix_pose(poses[0], poses[4], into), poses[0], out), false, 0.0)
    }
  }
  let lift = fn(tt : Double) -> Double {
    let local_phase = wrap(tt)
    let mut y = 0.0
    for k in 0..<6 {
      let (_, down, _) = wing(local_phase - k.to_double() * 0.02)
      if down { y -= 0.45 }
    }
    if local_phase >= 1.5 { y += 2.2 * @math.sin(@math.PI * (local_phase - 1.5) / (duration - 1.5)) }
    y + 1.2
  }
  let wing_points = fn(pts : Array[Double], far : Bool) -> Array[Double] {
    let out : Array[Double] = []
    for i in 0..<(pts.length() / 2) {
      out.push(1.0 + pts[i * 2] - (if far { 1.0 } else { 0.0 }))
      out.push(-2.0 + pts[i * 2 + 1] * (if far { 0.85 } else { 1.0 }) - (if far { 1.0 } else { 0.0 }))
    }
    out
  }
  let in_poly = fn(poly : Array[Double], x : Double, y : Double) -> Bool {
    let mut inside = false
    let n = poly.length() / 2
    let mut i = 0
    let mut j = n - 1
    while i < n {
      let xi = poly[i * 2]
      let yi = poly[i * 2 + 1]
      let xj = poly[j * 2]
      let yj = poly[j * 2 + 1]
      if (yi > y) != (yj > y) && x < (xj - xi) * (y - yi) / (yj - yi) + xi { inside = !inside }
      j = i
      i += 1
    }
    inside
  }
  let sprite = FixedArray::make(56 * 50, -1)
  let put = fn(x : Int32, y : Int32, color : Int32) -> Unit {
    let ix = x + 28
    let iy = y + 26
    if ix >= 0 && ix < 56 && iy >= 0 && iy < 50 { sprite[iy * 56 + ix] = color }
  }
  let pixel_line = fn(x0 : Double, y0 : Double, x1 : Double, y1 : Double, color : Int32) -> Unit {
    let steps = ((if (x1 - x0).abs() >=  (y1 - y0).abs() { (x1 - x0).abs() } else {  (y1 - y0).abs() }) * 2.0).to_int() + 1
    for i in 0..<steps {
      let u = i.to_double() / (steps - 1).to_double()
      put((x0 + (x1 - x0) * u).floor().to_int(), (y0 + (y1 - y0) * u).floor().to_int(), color)
    }
  }
  let fill_poly = fn(poly : Array[Double], color : Int32) -> Unit {
    let mut min_x = 100
    let mut max_x = -100
    let mut min_y = 100
    let mut max_y = -100
    for i in 0..<(poly.length() / 2) {
      min_x = (if min_x.to_double() <=  poly[i * 2] { min_x.to_double() } else {  poly[i * 2] }).to_int()
      max_x = (if max_x.to_double() >=  poly[i * 2] { max_x.to_double() } else {  poly[i * 2] }).to_int()
      min_y = (if min_y.to_double() <=  poly[i * 2 + 1] { min_y.to_double() } else {  poly[i * 2 + 1] }).to_int()
      max_y = (if max_y.to_double() >=  poly[i * 2 + 1] { max_y.to_double() } else {  poly[i * 2 + 1] }).to_int()
    }
    for y in min_y..=max_y {
      for x in min_x..=max_x {
        if in_poly(poly, x.to_double() + 0.5, y.to_double() + 0.5) { put(x, y, color) }
      }
    }
  }
  let commit = fn(fade : Double, offset_x : Int32, offset_y : Int32, outline : Bool) -> Unit {
    if outline {
      let source = FixedArray::make(sprite.length(), -1)
      for i in 0..<source.length() { source[i] = sprite[i] }
      let filled = fn(x : Int32, y : Int32) -> Bool {
        let ix = x + 28
        let iy = y + 26
        ix >= 0 && ix < 56 && iy >= 0 && iy < 50 && source[iy * 56 + ix] != -1
      }
      for y in -26..<24 {
        for x in -28..<28 {
          if filled(x, y) { continue }
          if filled(x - 1, y) || filled(x + 1, y) || filled(x, y - 1) || filled(x, y + 1) { put(x, y, 0) }
        }
      }
    }
    for y in 0..<50 {
      for x in 0..<56 {
        let color = sprite[y * 56 + x]
        if color == -1 { continue }
        vfx_paint_dither(field, palette, cx + offset_x + x - 28, cy + offset_y + y - 26,
          color / 5, color % 5, fade, seed + x + y * 3, if color / 5 == 4 { 45 } else { 0 })
      }
    }
  }
  let (current, down, beat_u) = wing(t)
  let y = lift(t)
  if down && beat_u > 0.1 {
    let previous = wing(t - 0.05)
    let echo = wing_points(previous.0, false)
    sprite.fill(-1)
    fill_poly(echo, 5 * 5 + 4)
    commit(0.42, 0, lift(t - 0.05).round().to_int(), false)
  }
  sprite.fill(-1)
  // Shadowed far wing sits behind tail, body and near wing.
  fill_poly(wing_points(current, true), 1 * 5)
  let tail_fan = 0.25 + 0.35 * @math.sin(t / duration * tau * 2.0)
  for i in 0..<3 {
    let a = @math.PI + (i - 1).to_double() * tail_fan * 0.5 + 0.1
    let length = 9.0 - (i - 1).abs().to_double()
    let tipx = -7.0 + @math.cos(a) * length
    let tipy = -1.0 + @math.sin(a) * length
    let feather = [-7.0, -2.4, tipx, tipy - 1.2, tipx, tipy + 1.2, -7.0, 0.6]
    fill_poly(feather, if i == 0 { 2 * 5 + 3 } else { 2 * 5 })
  }
  let in_body = fn(x : Double, y : Double) -> Bool {
    ((x + 1.0) / 9.5) * ((x + 1.0) / 9.5) + (y / 5.8) * (y / 5.8) <= 1.0 ||
      (x - 6.5) * (x - 6.5) + (y + 3.0) * (y + 3.0) <= 5.2 * 5.2
  }
  for py in -10..=10 {
    for px in -12..=13 {
      let x = px.to_double() + 0.5
      let yy = py.to_double() + 0.5
      if !in_body(x, yy) { continue }
      let top = !in_body(x, yy - 2.2)
      let under = !in_body(x + 0.5, yy + 1.6)
      let color = if yy > -0.5 && x > -2.5 {
          if under { 5 * 5 + 1 } else if x > 3.0 && yy < 2.0 { 5 * 5 + 3 } else { 5 * 5 + 2 }
        } else if yy > 1.5 {
          if under { 4 * 5 + 3 } else { 4 * 5 + 4 }
        } else if top {
          if x > 2.0 { 4 * 5 + 4 } else { 4 * 5 + 3 }
        } else if yy < -3.5 && x > 3.0 { 4 * 5 + 3 } else { 2 * 5 + 3 }
      put(px, py, color)
    }
  }
  let beak = [10.5, -4.5, 14.5, -3.0, 10.5, -2.0]
  for py in -5..=-2 {
    for px in 10..=14 {
      if in_poly(beak, px.to_double() + 0.5, py.to_double() + 0.5) {
        put(px, py, if py < -3 { 3 * 5 + 0 } else { 3 * 5 + 1 })
      }
    }
  }
  put(8, -4, 0)
  put(8, -5, 5 * 5 + 4)
  put(9, -4, 0)
  pixel_line(5, -7, 9, -6.5, 2 * 5)
  // Lit leading edge and separate flight feathers on the near wing.
  let wp = wing_points(current, false)
  let min_x = -12
  let max_x = 3
  let min_y = -19
  let max_y = 13
  for py in min_y..=max_y {
    for px in min_x..=max_x {
      let x = px.to_double() + 0.5
      let yy = py.to_double() + 0.5
      if !in_poly(wp, x, yy) { continue }
      let mut nearest = 1000.0
      for i in 1..<3 {
        let ax = wp[(i - 1) * 2]
        let ay = wp[(i - 1) * 2 + 1]
        let dx = wp[i * 2] - ax
        let dy = wp[i * 2 + 1] - ay
        let length2 = dx * dx + dy * dy
        let u = vfx_clamp(((x - ax) * dx + (yy - ay) * dy) / length2, 0.0, 1.0)
        let ex = ax + dx * u - x
        let ey = ay + dy * u - yy
        nearest = (if nearest <=  (ex * ex + ey * ey).sqrt() { nearest } else {  (ex * ex + ey * ey).sqrt() })
      }
      put(px, py, if nearest < 1.2 { 4 * 5 + 4 } else if nearest < 3.0 { 4 * 5 + 3 } else { 2 * 5 + 3 })
    }
  }
  for i in 3..<7 {
    pixel_line(wp[2], wp[3], wp[2] + (wp[i * 2] - wp[2]) * 0.92,
      wp[3] + (wp[i * 2 + 1] - wp[3]) * 0.92, 2 * 5)
  }
  commit(1.0, 0, y.round().to_int(), true)
  // A loose feather rocks as it drifts down and left.
  let fa = wrap(t - 0.45)
  if fa < 1.8 {
    let fx = -6.0 - 14.0 * fa - 3.0 * @math.sin(fa * 5.0)
    let fy = 4.0 + 9.0 * fa + 1.5 * @math.cos(fa * 5.0) * fa
    let rock = @math.sin(fa * 5.0) * 0.8
    let alpha = (if 1.0 <=  (1.8 - fa) * 2.0 { 1.0 } else {  (1.8 - fa) * 2.0 })
    for i in -2..=2 {
      let x = (cx.to_double() + fx + i.to_double() * @math.cos(rock)).to_int()
      let yy = (cy.to_double() + y + fy + i.to_double() * @math.sin(rock) * 0.8).to_int()
      vfx_paint_dither(field, palette, x, yy, if i < 0 { 4 } else { 4 }, if i < 0 { 4 } else { 3 }, alpha, seed + i, 30)
    }
    vfx_paint_dither(field, palette, (cx.to_double() + fx + 2.6 * @math.cos(rock)).to_int(),
      (cy.to_double() + y + fy + 2.6 * @math.sin(rock) * 0.8).to_int(), 2, 3, alpha, seed + 17, 0)
  }
  // Additive moonlight preserves the feather and breast pixels beneath it.
  vfx_light(field, cx + 2, (cy.to_double() + y - 6.0).round().to_int(), 16, 30)
}
