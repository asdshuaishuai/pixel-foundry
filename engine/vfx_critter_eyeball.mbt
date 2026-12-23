///| Pixelfx eyeball: wet sclera, branching veins, snapping iris and swaying nerve.
fn vfx_critter_eyeball(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32, variant : Int32) -> Unit {
  let tau = 6.283185307179586
  let duration = 3.2
  let radius = 11
  let hover = 48
  let wrap = fn(value : Double) -> Double { ((value % duration) + duration) % duration }
  let t = wrap(time + (seed - 1).to_double() * 0.618 * duration)
  let at = fn(tt : Double) -> (Double, Double) {
    let a = wrap(tt) / duration * tau
    (1.5 * @math.sin(a), -hover.to_double() - 3.0 * @math.sin(a * 2.0 + 0.4))
  }
  vfx_scene_backdrop(field, palette, seed, variant, 112)
  let (center_x, center_y) = at(t)
  let cx = (80.0 + center_x).round().to_int()
  let cy = (104.0 + center_y).round().to_int()
  vfx_scene_shadow(field, palette, cx, 110, 10)
  for x in -26..=26 {
    let alpha = 0.15 * (1.0 - x.to_double().abs() / 34.0)
    for yy in 104..=112 {
      vfx_paint_dither(field, palette, cx + x, yy, 3, 3, alpha * (1.0 - (yy - 104).to_double() / 10.0), seed + x, 25)
    }
  }
  let look = fn(tt : Double) -> (Double, Double) {
    let keys : Array[(Double, Double, Double)] = [
      (0.0, 0.0, 0.0), (0.55, 4.2, -1.2), (1.15, -4.4, 0.8),
      (1.95, 1.2, 3.4), (2.5, -2.0, -3.4), (3.0, 0.0, 0.0),
    ]
    let mut i = keys.length() - 1
    while i > 0 && tt < keys[i].0 { i -= 1 }
    let previous = keys[(i + keys.length() - 1) % keys.length()]
    let current = keys[i]
    let u = vfx_clamp((tt - current.0) / 0.08, 0.0, 1.0)
    let v = u - 1.0
    let back = 1.0 + 3.2 * v * v * v + 2.2 * v * v
    (previous.1 + (current.1 - previous.1) * back,
      previous.2 + (current.2 - previous.2) * back)
  }
  let lid = fn(tt : Double) -> Double {
    if tt > 1.74 && tt < 1.92 { @math.sin(@math.PI * (tt - 1.74) / 0.18) } else { 0.0 }
  }
  // The nerve is painted behind the eye, tapering and lagging the bobbing body.
  let nerve = FixedArray::make(field.width * field.height, -1)
  for i in 0..=40 {
    let s = i.to_double() * 0.5
    let (bx, by) = at(t - s * 0.035)
    let sway = 2.6 * @math.pow(s / 20.0, 1.3) * @math.sin(t / duration * tau * 2.0 - s * 0.16)
    let tube_x = bx + 1.0 + sway
    let tube_y = by + radius.to_double() - 2.0 + s
    let tube_r = 2.0 + (0.6 - 2.0) * s / 20.0
    let world_x = 80.0 + tube_x
    let world_y = 104.0 + tube_y
    let radius_safe = if 0.6 >= tube_r { 0.6 } else { tube_r }
    let yy_start = world_y.floor().to_int() - 2
    let yy_end = world_y.ceil().to_int() + 2
    let xx_start = world_x.floor().to_int() - 3
    let xx_end = world_x.ceil().to_int() + 3
    for yy in yy_start..=yy_end {
      for xx in xx_start..=xx_end {
        let v = (xx.to_double() - world_x) / radius_safe
        if v.abs() > 1.0 || (yy.to_double() - world_y).abs() > 0.5 { continue }
        if xx < 0 || yy < 0 || xx >= field.width || yy >= field.height { continue }
        let color = if v < -0.35 { 1 * 5 + 4 } else if v < 0.4 { 1 * 5 + 3 } else { 1 * 5 + 2 }
        nerve[yy * field.width + xx] = color
      }
    }
  }
  let nerve_source = FixedArray::make(field.width * field.height, -1)
  for i in 0..<nerve_source.length() { nerve_source[i] = nerve[i] }
  for yy in 0..<field.height {
    for xx in 0..<field.width {
      let index = yy * field.width + xx
      if nerve_source[index] != -1 { continue }
      let edge = (xx > 0 && nerve_source[index - 1] != -1) || (xx + 1 < field.width && nerve_source[index + 1] != -1) ||
        (yy > 0 && nerve_source[index - field.width] != -1) || (yy + 1 < field.height && nerve_source[index + field.width] != -1)
      if edge { nerve[index] = 1 * 5 }
    }
  }
  for yy in 0..<field.height {
    for xx in 0..<field.width {
      let color = nerve[yy * field.width + xx]
      if color == -1 { continue }
      vfx_paint(field, palette, xx, yy, color / 5, color % 5, if color / 5 == 4 { 35 } else { 0 })
    }
  }
  // Seven seeded vein paths, each wandering inward from the sclera rim.
  let veins : Array[Array[Double]] = []
  for i in 0..<7 {
    let mut angle = i.to_double() / 7.0 * tau + (vfx_hash(i * 5, seed + 77) * 0.6 - 0.3)
    let mut distance = radius.to_double() - 0.5
    let path : Array[Double] = [@math.cos(angle) * distance, @math.sin(angle) * distance]
    for _ in 0..<4 {
      angle += vfx_hash(i * 23 + path.length(), seed + 79) * 0.7 - 0.35
      distance -= 1.2 + vfx_hash(i * 29 + path.length(), seed + 83) * 0.9
      path.push(@math.cos(angle) * distance)
      path.push(@math.sin(angle) * distance)
    }
    veins.push(path)
  }
  let (look_x, look_y) = look(t)
  let blink = lid(t)
  let eye = FixedArray::make(39 * 41, -1)
  let put = fn(x : Int32, y : Int32, color : Int32) -> Unit {
    let ix = x + 19
    let iy = y + 20
    if ix >= 0 && ix < 39 && iy >= 0 && iy < 41 { eye[iy * 39 + ix] = color }
  }
  let pixel_line = fn(x0 : Double, y0 : Double, x1 : Double, y1 : Double, color : Int32) -> Unit {
    let steps = ((if (x1 - x0).abs() >=  (y1 - y0).abs() { (x1 - x0).abs() } else {  (y1 - y0).abs() }) * 2.0).to_int() + 1
    for i in 0..<steps {
      let u = i.to_double() / (steps - 1).to_double()
      put((x0 + (x1 - x0) * u).floor().to_int(), (y0 + (y1 - y0) * u).floor().to_int(), color)
    }
  }
  let lit = fn(x : Double, y : Double, k : Double) -> Bool {
    ((-4.0 + (x + 4.0) / k) * (-4.0 + (x + 4.0) / k) +
      (-4.5 + (y + 4.5) / k) * (-4.5 + (y + 4.5) / k)).sqrt() <= radius.to_double()
  }
  // Wet sphere: pink shadow outside the upper-left reflected light.
  for py in -radius..<radius {
    for px in -radius..<radius {
      let x = px.to_double() + 0.5
      let y = py.to_double() + 0.5
      if (x * x + y * y).sqrt() > radius.to_double() { continue }
      let shadow = ((x + 2.0) * (x + 2.0) + (y + 2.2) * (y + 2.2)).sqrt() > radius.to_double()
      let color = if shadow { 2 * 5 + 2 } else if lit(x, y, 0.5) { 4 * 5 + 4 }
        else if lit(x, y, 0.8) { 4 * 5 + 2 } else { 3 * 5 + 2 }
      put(px, py, color)
    }
  }
  for path in veins {
    for k in 1..<(path.length() / 2) {
      let x0 = path[(k - 1) * 2]
      let y0 = path[(k - 1) * 2 + 1]
      let x1 = path[k * 2]
      let y1 = path[k * 2 + 1]
      let shift_x0 = look_x * 0.35 * (1.0 - (x0 * x0 + y0 * y0).sqrt() / radius.to_double())
      let shift_y0 = look_y * 0.35 * (1.0 - (x0 * x0 + y0 * y0).sqrt() / radius.to_double())
      let shift_x1 = look_x * 0.35 * (1.0 - (x1 * x1 + y1 * y1).sqrt() / radius.to_double())
      let shift_y1 = look_y * 0.35 * (1.0 - (x1 * x1 + y1 * y1).sqrt() / radius.to_double())
      pixel_line(x0 + shift_x0, y0 + shift_y0, x1 + shift_x1, y1 + shift_y1,
        if k < 2 { 3 * 5 + 0 } else { 3 * 5 + 1 })
    }
  }
  // Iris foreshortening, radial fibers, limbal ring and breathing pupil.
  let iris_radius = 5.6
  let foreshorten_x = 1.0 - 0.32 * @math.pow(look_x.abs() / radius.to_double(), 1.4) * 3.0
  let foreshorten_y = 1.0 - 0.32 * @math.pow(look_y.abs() / radius.to_double(), 1.4) * 3.0
  let pupil_radius = 1.8 + 0.35 * @math.sin(t / duration * tau * 2.0)
  for py in (look_y - iris_radius - 1.0).floor().to_int()..=(look_y + iris_radius + 1.0).ceil().to_int() {
    for px in (look_x - iris_radius - 1.0).floor().to_int()..=(look_x + iris_radius + 1.0).ceil().to_int() {
      let x = px.to_double() + 0.5
      let y = py.to_double() + 0.5
      let dx = (x - look_x) / (iris_radius * foreshorten_x)
      let dy = (y - look_y) / (iris_radius * foreshorten_y)
      let distance = (dx * dx + dy * dy).sqrt()
      if distance > 1.0 || (x * x + y * y).sqrt() > radius.to_double() - 0.5 { continue }
      let pupil_distance = (((x - look_x) / foreshorten_x) * ((x - look_x) / foreshorten_x) +
        ((y - look_y) / foreshorten_y) * ((y - look_y) / foreshorten_y)).sqrt()
      let color = if pupil_distance < pupil_radius { 1 * 5 } else if distance > 0.86 { 5 * 5 }
        else {
          let angle = @math.atan2(dy, dx)
          let streak = @math.sin(angle * 9.0 + distance * 4.0) > 0.5
          if distance < 0.5 { if streak { 5 * 5 + 4 } else { 5 * 5 + 3 } }
          else if distance < 0.7 { if streak { 5 * 5 + 3 } else { 5 * 5 + 2 } }
          else { if streak { 5 * 5 + 2 } else { 5 * 5 + 1 } }
        }
      put(px, py, color)
    }
  }
  if blink < 0.5 {
    put(-4, -5, 4 * 5 + 4)
    put(-3, -5, 4 * 5 + 4)
    put(-4, -4, 4 * 5 + 4)
    put(1, -2, 4 * 5 + 4)
  }
  // Fleshy lids have curved rims and sweep together during the blink.
  let up = -radius.to_double() + 3.0 + (radius.to_double() * 0.42 - (-radius.to_double() + 3.0)) * blink
  let down = radius.to_double() - 2.2 + (radius.to_double() * 0.42 - (radius.to_double() - 2.2)) * blink
  let flesh_lit = fn(x : Double, y : Double, k : Double) -> Bool {
    ((-4.0 + (x + 4.0) / k) * (-4.0 + (x + 4.0) / k) +
      (-5.0 + (y + 5.0) / k) * (-5.0 + (y + 5.0) / k)).sqrt() <= radius.to_double() + 0.6
  }
  for py in (-radius - 1)..=(radius + 1) {
    for px in (-radius - 1)..=(radius + 1) {
      let x = px.to_double() + 0.5
      let y = py.to_double() + 0.5
      if (x * x + y * y).sqrt() > radius.to_double() + 0.6 { continue }
      let upper_edge = up + 1.8 * (x / radius.to_double()) * (x / radius.to_double())
      let lower_edge = down - 1.4 * (x / radius.to_double()) * (x / radius.to_double())
      if y >= upper_edge && y <= lower_edge { continue }
      let shadow = ((x + 2.0) * (x + 2.0) + (y + 2.2) * (y + 2.2)).sqrt() > radius.to_double() + 0.6
      let tone = if shadow { 1 * 5 + 1 } else if flesh_lit(x, y, 0.55) { 2 * 5 + 0 }
        else if flesh_lit(x, y, 0.85) { 1 * 5 + 3 } else { 1 * 5 + 2 }
      let color = if y < upper_edge {
          if y > upper_edge - 1.2 { 1 * 5 } else { tone }
        } else {
          if y < lower_edge + 1.1 { 1 * 5 } else if tone == 2 * 5 + 2 { 1 * 5 + 3 } else { tone }
        }
      put(px, py, color)
    }
  }
  let source = FixedArray::make(eye.length(), -1)
  for i in 0..<source.length() { source[i] = eye[i] }
  let filled = fn(x : Int32, y : Int32) -> Bool {
    let ix = x + 19
    let iy = y + 20
    ix >= 0 && ix < 39 && iy >= 0 && iy < 41 && source[iy * 39 + ix] != -1
  }
  for yy in -20..<20 {
    for xx in -19..<19 {
      if filled(xx, yy) { continue }
      if filled(xx - 1, yy) || filled(xx + 1, yy) || filled(xx, yy - 1) || filled(xx, yy + 1) { put(xx, yy, 1 * 5) }
    }
  }
  for yy in 0..<41 {
    for xx in 0..<39 {
      let color = eye[yy * 39 + xx]
      if color == -1 { continue }
      vfx_paint(field, palette, cx + xx - 19, cy + yy - 20, color / 5, color % 5,
        if color / 5 == 3 { 35 } else if color / 5 == 4 { 45 } else { 0 })
    }
  }
  let key_times = [0.0, 0.55, 1.15, 1.95, 2.5, 3.0]
  let mut snap = 0.0
  for key in key_times {
    let distance = (wrap(t - key + duration / 2.0) - duration / 2.0).abs()
    snap = (if snap >=  1.0 - distance / 0.2 { snap } else {  1.0 - distance / 0.2 })
  }
  let open = 1.0 - blink
  // The halo uses additive light; translucent color stays underneath the sprite.
  vfx_light(field, cx + look_x.round().to_int(), cy + look_y.round().to_int(), 15, ((0.5 + 0.3 * snap) * open * 160.0).to_int())
  vfx_light(field, cx + look_x.round().to_int(), cy + look_y.round().to_int(), 5, (open * 100.0).to_int())
  vfx_light(field, cx, cy, 28, 45)
  // Eight motes wheel on a tilted orbit, with short streaks and eye occlusion.
  for i in 0..<8 {
    let speed = (if i % 2 == 1 { 1.0 } else { -1.0 }) * (if i % 3 == 0 { 2.0 } else { 1.0 })
    let angle0 = i.to_double() * tau / 8.0
    let orbit = 19.0 + (i % 3).to_double() * 2.0
    let mut previous_x = 0.0
    let mut previous_y = 0.0
    let mut previous_on = false
    for step in 0..<6 {
      let k = 5 - step
      let angle = t / duration * tau * speed + angle0 - speed * k.to_double() * 0.035
      let z = @math.sin(angle)
      let x = center_x + @math.cos(angle) * orbit
      let y = center_y + z * 5.0 - @math.cos(angle) * 3.0
      let hidden = z < 0.0 && ((x - center_x) * (x - center_x) + (y - center_y) * (y - center_y)).sqrt() < radius.to_double() + 1.0
      if hidden {
        previous_on = false
        continue
      }
      let world_x = (80.0 + x).round().to_int()
      let world_y = (104.0 + y).round().to_int()
      if previous_on && k > 0 {
        let alpha = 0.4 + (5 - k).to_double() * 0.12
        let steps = ((if (world_x - (80.0 + previous_x).round().to_int()).abs().to_double() >=
          (world_y - (104.0 + previous_y).round().to_int()).abs().to_double() { (world_x - (80.0 + previous_x).round().to_int()).abs().to_double() } else {
          (world_y - (104.0 + previous_y).round().to_int()).abs().to_double() }) * 2.0).to_int() + 1
        for sample in 0..<steps {
          let u = sample.to_double() / (steps - 1).to_double()
          let px = (80.0 + previous_x + (x - previous_x) * u).round().to_int()
          let py = (104.0 + previous_y + (y - previous_y) * u).round().to_int()
          vfx_paint_dither(field, palette, px, py, 5, 1, alpha, seed + sample, 45)
        }
      }
      if k == 0 {
        vfx_paint(field, palette, world_x, world_y, 5, if z > 0.0 { 4 } else { 3 }, 80)
        vfx_light(field, world_x, world_y, 5, 115)
      }
      previous_x = x
      previous_y = y
      previous_on = true
    }
  }
}
