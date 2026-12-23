///| Pixelfx bat: four skeletal wing poses, figure-eight flight and moonlit dust.
fn vfx_critter_bat(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32, variant : Int32) -> Unit {
  let tau = 6.283185307179586
  let duration = 2.4
  let wrap = fn(value : Double) -> Double { ((value % duration) + duration) % duration }
  let t = wrap(time + (seed - 1).to_double() * 0.618 * duration)
  vfx_scene_sky(field, palette, seed, variant)
  let cx = 80
  let cy = 56
  let at = fn(tt : Double) -> (Double, Double) {
    let a = wrap(tt) / duration * tau
    (22.0 * @math.sin(a), 7.0 * @math.sin(a * 2.0))
  }
  let frame_at = fn(tt : Double) -> Int32 {
    let u = wrap(wrap(tt) / duration * 6.0) * 4.0
    u.to_int() % 4
  }
  let arm = [-58.0, -18.0, 28.0, -42.0]
  let arm_len = [8.0, 9.0, 8.0, 6.0]
  let lift = [1.0, 0.0, -2.0, -1.0]
  let fingers : Array[Array[Double]] = [
    [-112.0, -76.0, -38.0], [-40.0, -12.0, 16.0],
    [50.0, 72.0, 94.0], [-66.0, -38.0, -10.0],
  ]
  let finger_len : Array[Array[Double]] = [
    [9.0, 11.0, 9.0], [10.0, 11.0, 9.0],
    [9.0, 10.0, 8.0], [7.0, 8.0, 6.0],
  ]
  let rad = fn(degrees : Double) -> Double { degrees * @math.PI / 180.0 }
  // Flat polygon followed by wrist and the three finger tips, in local_phase pixels.
  let wing = fn(fi : Int32, side : Int32) -> (Array[Double], Double, Double, Array[Double]) {
    let s = side.to_double()
    let shx = s * 2.5
    let shy = -2.0
    let ar = rad(arm[fi])
    let wx = shx + s * @math.cos(ar) * arm_len[fi]
    let wy = shy + @math.sin(ar) * arm_len[fi]
    let tips : Array[Double] = []
    for i in 0..<3 {
      let a = rad(fingers[fi][i])
      tips.push(wx + s * @math.cos(a) * finger_len[fi][i])
      tips.push(wy + @math.sin(a) * finger_len[fi][i])
    }
    let hipx = s * 2.0
    let hipy = 3.5
    let p01x = (tips[0] + tips[2]) * 0.5 + (wx - (tips[0] + tips[2]) * 0.5) * 0.22
    let p01y = (tips[1] + tips[3]) * 0.5 + (wy - (tips[1] + tips[3]) * 0.5) * 0.22
    let p12x = (tips[2] + tips[4]) * 0.5 + (wx - (tips[2] + tips[4]) * 0.5) * 0.22
    let p12y = (tips[3] + tips[5]) * 0.5 + (wy - (tips[3] + tips[5]) * 0.5) * 0.22
    let p2hx = (tips[4] + hipx) * 0.5 + (wx - (tips[4] + hipx) * 0.5) * 0.62
    let p2hy = (tips[5] + hipy) * 0.5 + (wy - (tips[5] + hipy) * 0.5) * 0.62
    let poly = [shx, shy, wx, wy, tips[0], tips[1], p01x, p01y,
      tips[2], tips[3], p12x, p12y, tips[4], tips[5], p2hx, p2hy, hipx, hipy]
    (poly, wx, wy, tips)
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
      if (yi > y) != (yj > y) && x < (xj - xi) * (y - yi) / (yj - yi) + xi {
        inside = !inside
      }
      j = i
      i += 1
    }
    inside
  }
  let glow_line = fn(x0 : Double, y0 : Double, x1 : Double, y1 : Double, radius : Double, material : Int32, stop : Int32, alpha : Double) -> Unit {
    let steps = ((if (x1 - x0).abs() >=  (y1 - y0).abs() { (x1 - x0).abs() } else {  (y1 - y0).abs() }) * 2.0).to_int() + 1
    for i in 0..<steps {
      let u = i.to_double() / (steps - 1).to_double()
      let x = (x0 + (x1 - x0) * u).to_int()
      let y = (y0 + (y1 - y0) * u).to_int()
      for py in (y - radius.to_int())..=(y + radius.to_int()) {
        for px in (x - radius.to_int())..=(x + radius.to_int()) {
          let d = ((px - x).to_double() * (px - x).to_double() + (py - y).to_double() * (py - y).to_double()).sqrt()
          if d <= radius {
            let a = alpha * (1.0 - d / (radius + 0.5))
            vfx_paint_dither(field, palette, cx + px, cy + py, material, stop, a, seed + i * 7, 35)
          }
        }
      }
    }
  }
  // Red eye-light trails the preceding sixteen samples of the flight path.
  for k in 2..=16 {
    let a = at(t - (k - 1).to_double() * 0.022)
    let b = at(t - k.to_double() * 0.022)
    let alpha = 0.16 * (1.0 - k.to_double() / 17.0)
    for ex in [-1.5, 1.5] {
      glow_line(a.0 + ex, a.1 - 0.5, b.0 + ex, b.1 - 0.5, 2.6, 5, 0, alpha)
    }
  }
  // Loop-safe moonlit dust: nine independent motes with twinkle and soft halos.
  for i in 0..<9 {
    let life = duration
    let age = wrap(t - vfx_hash(i, seed + 1) * life)
    let px = (vfx_hash(i, seed + 3) * 100.0 - 50.0 +
      @math.sin(age * 1.1 + vfx_hash(i, seed + 5) * tau) * 3.0).to_int()
    let py = (vfx_hash(i, seed + 7) * 68.0 - 34.0 +
      age * (vfx_hash(i, seed + 9) * 5.0 - 2.0)).to_int()
    let tw = @math.sin(age * 2.6 + vfx_hash(i, seed + 11) * tau)
    let alpha = (if 1.0 <=  (if age * 2.0 <=  (life - age) * 2.0 { age * 2.0 } else {  (life - age) * 2.0 }) { 1.0 } else {  (if age * 2.0 <=  (life - age) * 2.0 { age * 2.0 } else {  (life - age) * 2.0 }) }) * (0.4 + 0.5 * tw)
    vfx_paint_dither(field, palette, cx + px, cy + py, if tw > 0.7 { 4 } else { 5 }, if tw > 0.7 { 4 } else { 3 }, alpha, seed + i, 45)
    if tw > 0.5 {
      for yy in (cy + py - 3)..=(cy + py + 3) {
        for xx in (cx + px - 3)..=(cx + px + 3) {
          let d2 = (xx - cx - px) * (xx - cx - px) + (yy - cy - py) * (yy - cy - py)
          if d2 <= 9 {
            vfx_paint_dither(field, palette, xx, yy, 5, 3, 0.2 * alpha * (1.0 - d2.to_double() / 10.0), seed + xx + yy, 20)
          }
        }
      }
    }
  }
  // Local indexed sprite. Color is material * 5 + stop; alpha is quantized on commit.
  let sprite = FixedArray::make(53 * 49, -1)
  let alphas = FixedArray::make(53 * 49, 1.0)
  let put = fn(x : Int32, y : Int32, color : Int32, alpha : Double) -> Unit {
    let ix = x + 26
    let iy = y + 24
    if ix >= 0 && ix < 53 && iy >= 0 && iy < 49 {
      let index = iy * 53 + ix
      sprite[index] = color
      alphas[index] = alpha
    }
  }
  let pixel_line = fn(x0 : Double, y0 : Double, x1 : Double, y1 : Double, color : Int32) -> Unit {
    let steps = ((if (x1 - x0).abs() >=  (y1 - y0).abs() { (x1 - x0).abs() } else {  (y1 - y0).abs() }) * 2.0).to_int() + 1
    for i in 0..<steps {
      let u = i.to_double() / (steps - 1).to_double()
      put((x0 + (x1 - x0) * u).floor().to_int(), (y0 + (y1 - y0) * u).floor().to_int(), color, 1.0)
    }
  }
  let draw_bat = fn(fi : Int32, fade : Double, offset_x : Int32, offset_y : Int32) -> Unit {
    sprite.fill(-1)
    alphas.fill(fade)
    for side in [-1, 1] {
      let (poly, wx, wy, tips) = wing(fi, side)
      let shx = poly[0]
      let shy = poly[1]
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
          let sx = x.to_double() + 0.5
          let sy = y.to_double() + 0.5
          if !in_poly(poly, sx, sy) { continue }
          let near = ((sx - shx) * (sx - shx) + (sy - shy) * (sy - shy)).sqrt()
          let dx = tips[0] - wx
          let dy = tips[1] - wy
          let length = (dx * dx + dy * dy).sqrt()
          let lead = ((sx - wx) * dy - (sy - wy) * dx).abs() / length
          let color = if lead < 1.2 && arm[fi] < 20.0 { 2 * 5 + 3 } else if near < 4.5 { 1 * 5 } else { 2 * 5 }
          put(x, y, color, fade)
        }
      }
      pixel_line(shx, shy, wx, wy, 4 * 5 + 3)
      for i in 0..<3 {
        let tip_color = fn(u : Double) -> Int32 { if u < 0.6 { 4 * 5 + 3 } else { 2 * 5 + 3 } }
        let steps = ((if (tips[i * 2] - wx).abs() >=  (tips[i * 2 + 1] - wy).abs() { (tips[i * 2] - wx).abs() } else {  (tips[i * 2 + 1] - wy).abs() }) * 2.0).to_int() + 1
        for k in 0..<steps {
          let u = k.to_double() / (steps - 1).to_double()
          put((wx + (tips[i * 2] - wx) * u).floor().to_int(), (wy + (tips[i * 2 + 1] - wy) * u).floor().to_int(), tip_color(u), fade)
        }
      }
      put(wx.floor().to_int(), wy.floor().to_int() - 1, 5 * 5 + 3, fade)
    }
    // Fur-lit elliptical body, pale belly, ears and pink inner ears.
    for y in -5..=5 {
      for x in -4..=4 {
        let nx = (x.to_double() + 0.5) / 3.8
        let ny = (y.to_double() + 0.5 - 0.5) / 4.8
        if nx * nx + ny * ny > 1.0 { continue }
        let color = if nx * -0.6 + ny * -0.8 > 0.45 { 4 * 5 + 3 }
          else if nx * 0.6 + ny * 0.8 > 0.55 { 2 * 5 }
          else if ny > 0.1 && nx.abs() < 0.5 { 4 * 5 + 3 } else { 2 * 5 + 3 }
        put(x, y, color, fade)
      }
    }
    for side in [-1, 1] {
      let ear = [side.to_double() * 0.6, -3.5, side.to_double() * 3.6, -9.5,
        side.to_double() * 3.8, -3.0]
      let min_x = -4
      let max_x = 4
      for y in -10..=-3 {
        for x in min_x..=max_x {
          if in_poly(ear, x.to_double() + 0.5, y.to_double() + 0.5) {
            put(x, y, if side < 0 { 4 * 5 + 3 } else { 2 * 5 + 3 }, fade)
          }
        }
      }
      pixel_line(side.to_double() * 2.6, -4.0, side.to_double() * 3.2, -7.5, 5 * 5 + 3)
    }
    put(-2, -1, 5 * 5 + 1, fade)
    put(1, -1, 5 * 5 + 1, fade)
    put(-1, 0, 1 * 5, fade)
    put(0, 0, 1 * 5, fade)
    put(-1, 1, 4 * 5 + 4, fade)
    put(0, 1, 4 * 5 + 4, fade)
    put(-2, 5, 2 * 5 + 3, fade)
    put(1, 5, 2 * 5 + 3, fade)
    // Four-neighbour contour, matching Grid.outline.
    let source = FixedArray::make(53 * 49, -1)
    for i in 0..<source.length() { source[i] = sprite[i] }
    let filled = fn(xx : Int32, yy : Int32) -> Bool {
      let ix = xx + 26
      let iy = yy + 24
      ix >= 0 && ix < 53 && iy >= 0 && iy < 49 && source[iy * 53 + ix] != -1
    }
    for y in -24..<24 {
      for x in -26..<26 {
        let index = (y + 24) * 53 + x + 26
        if source[index] != -1 { continue }
        if filled(x - 1, y) || filled(x + 1, y) || filled(x, y - 1) || filled(x, y + 1) {
          put(x, y, 0, fade)
        }
      }
    }
    for y in 0..<49 {
      for x in 0..<53 {
        let index = y * 53 + x
        let color = sprite[index]
        if color == -1 { continue }
        let output_color = if fade < 1.0 { 2 * 5 + 2 } else { color }
        vfx_paint_dither(field, palette, cx + offset_x + x - 26, cy + offset_y + y - 24,
          output_color / 5, output_color % 5, alphas[index], seed + index, if output_color / 5 == 5 { 70 } else { 0 })
      }
    }
  }
  let fi = frame_at(t)
  let (sx, sy) = at(t)
  let x = sx.round().to_int()
  let y = (sy + lift[fi]).round().to_int()
  if fi == 2 {
    draw_bat(1, 0.35, x, (sy - lift[1] + lift[2]).round().to_int())
  }
  draw_bat(fi, 1.0, x, y)
  // Soft moonlight, red eye halos, warm catchlights and two timed glints.
  for yy in (cy + y - 16)..=(cy + y + 4) {
    for xx in (cx + x - 13)..=(cx + x + 3) {
      let d2 = (xx - cx - x + 3) * (xx - cx - x + 3) + (yy - cy - y + 6) * (yy - cy - y + 6)
      if d2 < 100 {
        let ix = xx - cx - x + 26
        let iy = yy - cy - y + 24
        let occupied = ix >= 0 && ix < 53 && iy >= 0 && iy < 49 && sprite[iy * 53 + ix] != -1
        if !occupied {
          vfx_paint_dither(field, palette, xx, yy, 5, 3, 0.12 * (1.0 - d2.to_double() / 100.0), seed + xx, 30)
        }
      }
    }
  }
  vfx_light(field, cx + x - 3, cy + y - 6, 10, 30)
  for ex in [-1.5, 1.5] {
    vfx_light(field, cx + x + ex.to_int(), cy + y, 7, 150)
    vfx_light(field, cx + x + ex.to_int(), cy + y, 3, 100)
  }
  vfx_light(field, cx + x, cy + y, 22, 60)
  for g0 in [0.3, 1.5] {
    let k = wrap(t - g0) / 0.24
    if k < 1.0 {
      let radius = 1.0 + 2.5 * @math.sin(@math.PI * k)
      let alpha = 0.4 * @math.sin(@math.PI * k)
      let gx = cx + x - 2
      let gy = cy + y - 1
      for i in 0..<4 {
        let d = (radius * i.to_double() / 3.0).to_int()
        vfx_paint_dither(field, palette, gx - d, gy, 4, 4, alpha, seed + i, 90)
        vfx_paint_dither(field, palette, gx + d, gy, 4, 4, alpha, seed + i, 90)
        vfx_paint_dither(field, palette, gx, gy - d, 5, 3, alpha, seed + i, 90)
        vfx_paint_dither(field, palette, gx, gy + d, 5, 3, alpha, seed + i, 90)
      }
    }
  }
}
