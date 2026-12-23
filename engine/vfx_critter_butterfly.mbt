///| Pixelfx butterfly: foreshortened veined wings and a trail of wing dust.
fn vfx_critter_butterfly(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32, variant : Int32) -> Unit {
  let tau = 6.283185307179586
  let duration = 3.2
  let wrap = fn(value : Double) -> Double { ((value % duration) + duration) % duration }
  let t = wrap(time + (seed - 1).to_double() * 0.618 * duration)
  vfx_scene_sky(field, palette, seed, variant)
  let cx = 80
  let cy = 53
  let fore : Array[Double] = [0, -1, 3, -6, 8, -11, 13, -12.5, 16.5, -10.5, 16.5, -6, 13, -1.5, 7, 1, 2, 1.5]
  let hind : Array[Double] = [0, 1, 6, 1.5, 11, 4, 12.5, 8.5, 10.5, 12.5, 6.5, 13.5, 3, 11, 0.5, 6]
  let bursts : Array[(Double, Double)] = [(0.0, 0.95), (1.5, 2.55)]
  let flapping = fn(tt : Double) -> Bool {
    let local_phase = wrap(tt)
    let mut active = false
    for burst in bursts {
      if local_phase >= burst.0 && local_phase < burst.1 { active = true }
    }
    active
  }
  let fold = fn(tt : Double) -> Double {
    let local_phase = wrap(tt)
    for burst in bursts {
      if local_phase >= burst.0 && local_phase < burst.1 {
        let n = ((burst.1 - burst.0) * 6.3).round()
        let ph = (local_phase - burst.0) / (burst.1 - burst.0) * n
        return 0.14 + 0.86 * (0.5 + 0.5 * @math.cos(ph * tau))
      }
    }
    1.0
  }
  let at = fn(tt : Double) -> (Double, Double, Double) {
    let local_phase = wrap(tt)
    let a = local_phase / duration * tau
    let mut lift = 0.0
    for burst in bursts {
      let u = (local_phase - burst.0) / (burst.1 - burst.0)
      if u > 0.0 && u < 1.0 { lift -= 3.0 * @math.sin(@math.PI * u) }
    }
    (30.0 * @math.sin(a) + 6.0 * @math.sin(a * 3.0),
      12.0 * @math.sin(a * 2.0 + 0.4) + lift, @math.cos(a))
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
  let edge_distance = fn(poly : Array[Double], x : Double, y : Double) -> Double {
    let mut nearest = 1000.0
    let n = poly.length() / 2
    for i in 0..<n {
      let j = (i + n - 1) % n
      let ax = poly[j * 2]
      let ay = poly[j * 2 + 1]
      let dx = poly[i * 2] - ax
      let dy = poly[i * 2 + 1] - ay
      let length2 = dx * dx + dy * dy
      let u = vfx_clamp(((x - ax) * dx + (y - ay) * dy) / length2, 0.0, 1.0)
      let px = ax + dx * u - x
      let py = ay + dy * u - y
      nearest = (if nearest <=  (px * px + py * py).sqrt() { nearest } else {  (px * px + py * py).sqrt() })
    }
    nearest
  }
  let fore_spots : Array[Double] = [13.2, -10.2, 15.2, -8.4, 14.6, -5.6, 11.6, -11.4]
  // Encoded indexed color for a point on an unfolded wing.
  let wing_color = fn(is_hind : Bool, u : Double, v : Double) -> Int32 {
    let poly = if is_hind { hind } else { fore }
    let edge = edge_distance(poly, u, v)
    let radius = (u * u + v * v).sqrt()
    let angle = @math.atan2(v, u)
    let dark = 1 * 5
    if edge < 1.0 { return dark }
    if !is_hind {
      if u - v * 0.45 > 14.2 || (radius > 12.5 && v < -4.0) {
        for i in 0..<4 {
          let dx = u - fore_spots[i * 2]
          let dy = v - fore_spots[i * 2 + 1]
          if (dx * dx + dy * dy).sqrt() < 0.9 { return 4 * 5 + 4 }
        }
        return dark
      }
    } else {
      if edge < 2.0 && radius > 8.0 {
        return if @math.sin(angle * 10.0) > 0.5 { 4 * 5 + 3 } else { 1 * 5 + 2 }
      }
      let dx = u - 7.6
      let dy = v - 9.4
      let spot = (dx * dx + dy * dy).sqrt()
      if spot < 0.7 { return 4 * 5 + 4 }
      if spot < 1.4 { return dark }
      if spot < 2.2 { return 5 * 5 + 2 }
    }
    let veins = if is_hind { [0.5, 1.0, 1.45] } else { [-1.2, -0.75, -0.3] }
    for vein in veins {
      if (angle - vein).abs() * radius < 0.45 && radius > 3.5 { return 1 * 5 + 2 }
    }
    if radius < 3.0 { return 2 * 5 + 2 }
    if radius < 6.0 { return 3 * 5 + 2 }
    if !is_hind && edge < 2.4 && v < -3.0 { return 4 * 5 + 3 }
    4 * 5 + 2
  }
  // Wing dust is born on the wandering path and falls with quadratic acceleration.
  let life_for = fn(i : Int32) -> Double { 1.0 + vfx_hash(i, seed * 7 + 1) * 0.8 }
  for i in 0..<56 {
    let life = life_for(i)
    let age = wrap(t - vfx_hash(i, seed * 7 + 3) * life)
    let born = wrap(t - age)
    if !flapping(born) && vfx_hash(i, seed * 7 + 5) < 0.45 { continue }
    let birth = at(born)
    let k = age / life
    let x = (cx.to_double() + birth.0 + (vfx_hash(i, seed * 7 + 7) * 18.0 - 9.0) + @math.sin(age * 3.0 + i.to_double()) * 1.5).to_int()
    let y = (cy.to_double() + birth.1 + (vfx_hash(i, seed * 7 + 9) * 12.0 - 4.0) + 7.0 * age + 3.0 * age * age).to_int()
    let twinkle = 0.5 + 0.5 * @math.sin(age * 11.0 + i.to_double() * 2.1)
    let alpha = (if 1.0 <=  k * 8.0 { 1.0 } else {  k * 8.0 }) * (1.0 - k) * 1.2
    let material = if twinkle > 0.7 { 4 } else if vfx_hash(i, seed * 7 + 11) < 0.3 { 5 } else { 4 }
    let stop = if twinkle > 0.7 { 4 } else if vfx_hash(i, seed * 7 + 11) < 0.3 { 2 } else { 3 }
    vfx_paint_dither(field, palette, x, y, material, stop, alpha, seed + i * 3, 60)
    if twinkle > 0.35 {
      for yy in (y - 6)..=(y + 6) {
        for xx in (x - 6)..=(x + 6) {
          let d2 = (xx - x) * (xx - x) + (yy - y) * (yy - y)
          if d2 <= 36 {
            vfx_paint_dither(field, palette, xx, yy, 4, 3, 0.5 * alpha * twinkle * (1.0 - d2.to_double() / 37.0), seed + xx, 20)
          }
        }
      }
    }
    if i % 9 == 0 && twinkle > 0.85 && k < 0.5 {
      for ray in 0..<4 {
        let d = ray * 2
        vfx_paint_dither(field, palette, x - d, y, 4, 4, 0.3 * alpha, seed + ray, 90)
        vfx_paint_dither(field, palette, x + d, y, 4, 4, 0.3 * alpha, seed + ray, 90)
        vfx_paint_dither(field, palette, x, y - d, 4, 4, 0.3 * alpha, seed + ray, 90)
        vfx_paint_dither(field, palette, x, y + d, 4, 4, 0.3 * alpha, seed + ray, 90)
      }
    }
  }
  let openness = fold(t)
  let (sx, sy, _) = at(t)
  let offset_x = sx.round().to_int()
  let offset_y = sy.round().to_int()
  let sprite = FixedArray::make(45 * 41, -1)
  let put = fn(x : Int32, y : Int32, color : Int32) -> Unit {
    let ix = x + 22
    let iy = y + 20
    if ix >= 0 && ix < 45 && iy >= 0 && iy < 41 { sprite[iy * 45 + ix] = color }
  }
  // Fold is horizontal compression around the root, preserving the wing pattern.
  for side in [-1, 1] {
    for is_hind in [true, false] {
      let poly = if is_hind { hind } else { fore }
      for py in -15..=16 {
        for px in -20..=20 {
          let x = px.to_double() + 0.5
          let yy = py.to_double() + 0.5
          if (if x < 0.0 { -1 } else { 1 }) != side { continue }
          let u = (x.abs() - 1.0) / openness
          let v = yy
          if u < 0.0 || !in_poly(poly, u, v) { continue }
          let mut color = wing_color(is_hind, u, v)
          if openness < 0.5 && color != 1 * 5 {
            if color / 5 == 5 { color = 5 * 5 + 1 }
            else if color / 5 == 4 { color = 3 * 5 + 2 }
            else { color = 1 * 5 + 1 }
          }
          put(px, py, color)
        }
      }
    }
  }
  let pixel_line = fn(x0 : Double, y0 : Double, x1 : Double, y1 : Double, color : Int32) -> Unit {
    let steps = ((if (x1 - x0).abs() >=  (y1 - y0).abs() { (x1 - x0).abs() } else {  (y1 - y0).abs() }) * 2.0).to_int() + 1
    for i in 0..<steps {
      let u = i.to_double() / (steps - 1).to_double()
      put((x0 + (x1 - x0) * u).floor().to_int(), (y0 + (y1 - y0) * u).floor().to_int(), color)
    }
  }
  // Thorax, segmented abdomen, head and curled antennae with bright tips.
  for py in -3..=3 {
    for px in -2..=2 {
      let nx = (px.to_double() + 0.5) / 1.6
      let ny = (py.to_double() + 0.5 - 0.5) / 2.6
      if nx * nx + ny * ny <= 1.0 {
        put(px, py, if nx + ny < -0.4 { 3 * 5 + 2 } else { 1 * 5 + 2 })
      }
    }
  }
  for yy in 3..<10 {
    put(-1, yy, if yy < 6 { 2 * 5 + 2 } else { 1 * 5 + 2 })
    if yy < 8 { put(0, yy, 1 * 5 + 2) }
  }
  put(-1, -3, 3 * 5 + 2)
  put(0, -3, 2 * 5 + 2)
  put(-1, -4, 2 * 5 + 2)
  put(0, -4, 1 * 5 + 2)
  for side in [-1, 1] {
    let tipx = side * 4 - (if side > 0 { 0 } else { 1 })
    pixel_line(if side > 0 { 0.0 } else { -1.0 }, -5.0, tipx.to_double(), -9.5, 2 * 5 + 2)
    put(tipx, -10, 4 * 5 + 4)
  }
  let source = FixedArray::make(sprite.length(), -1)
  for i in 0..<source.length() { source[i] = sprite[i] }
  let filled = fn(x : Int32, y : Int32) -> Bool {
    let ix = x + 22
    let iy = y + 20
    ix >= 0 && ix < 45 && iy >= 0 && iy < 41 && source[iy * 45 + ix] != -1
  }
  for yy in -20..<20 {
    for xx in -22..<22 {
      if filled(xx, yy) { continue }
      if filled(xx - 1, yy) || filled(xx + 1, yy) || filled(xx, yy - 1) || filled(xx, yy + 1) { put(xx, yy, 1 * 5) }
    }
  }
  for yy in 0..<41 {
    for xx in 0..<45 {
      let color = sprite[yy * 45 + xx]
      if color == -1 { continue }
      vfx_paint_dither(field, palette, cx + offset_x + xx - 22, cy + offset_y + yy - 20,
        color / 5, color % 5, 1.0, seed + xx, if color / 5 == 4 { 55 } else { 0 })
    }
  }
  // Wing shine strengthens as the wings open.
  let outer_alpha = 0.16 + 0.14 * openness
  let inner_alpha = 0.12 + 0.1 * openness
  // Wing shine is additive light only; painting it as bright colour turns the
  // ordered dither into confetti instead of a soft luminous volume.
  vfx_light(field, cx + offset_x, cy + offset_y, 38, (outer_alpha * 160.0).to_int())
  vfx_light(field, cx + offset_x, cy + offset_y, 12, (inner_alpha * 180.0).to_int())
}
