///|
/// Sheet ghost: scalloped trailing hem, flutter arms, glancing eyes, ooh mouth and motes.
fn vfx_critter_ghost(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32, variant : Int32) -> Unit {
  let tau = 6.283185307179586
  let d = 2.4
  let wrap_time = fn(t : Double) -> Double { let u = t % d; if u < 0.0 { u + d } else { u } }
  let clamp = fn(v : Double, lo : Double, hi : Double) -> Double { if v < lo { lo } else if v > hi { hi } else { v } }
  let maximum = fn(a : Double, b : Double) -> Double { if a > b { a } else { b } }
  let t = wrap_time(time + (seed - 1).to_double() * 0.618 * d)
  let hover = 14.0
  let at_x = fn(tt : Double) -> Double { 4.0 * @math.sin(tt / d * tau) }
  let at_y = fn(tt : Double) -> Double { -hover - 3.0 * @math.sin(tt / d * 2.0 * tau + 0.8) }
  let sx = at_x(t)
  let sy = at_y(t)
  let lag = at_x(t - 0.3) - sx
  let cx = field.width / 2
  let floor_y = field.height - 20
  vfx_scene_backdrop(field, palette, seed, variant, floor_y)
  let height = clamp((-sy - 8.0) / 16.0, 0.0, 1.0)
  let shadow_radius = (11.0 - 3.0 * height).to_int()
  vfx_scene_shadow(field, palette, cx + sx.to_int(), floor_y, shadow_radius)
  for x in -24..<25 {
    if x % 6 != 0 { continue }
    vfx_light(field, cx + sx.to_int() + x, floor_y - 1, 16, ((0.14 * (1.0 - x.to_double().abs() / 34.0) * (1.0 - 0.4 * height)) * 150.0).to_int())
  }
  let r = 10.5
  let top = 2.0 * r + 9.0
  let nl = 4
  let hw = r + 2.2
  let lw = 2.0 * hw / nl.to_double()
  let ph = t / d * tau * 2.0
  let off = fn(h : Double) -> Double { lag * @math.pow(1.0 - clamp(h / top, 0.0, 1.0), 1.4) }
  let half_w = fn(h : Double) -> Double {
    if h > top || h < -1.0 { -1.0 }
    else if h > top - r { (maximum(0.0, r * r - (h - (top - r)) * (h - (top - r)))).sqrt() }
    else { (r + 2.2) + (r - (r + 2.2)) * @math.pow(h / (top - r), 0.7) }
  }
  let lobe_d = fn(x : Double) -> Double {
    let j = clamp((x + hw) / lw, 0.0, nl.to_double() - 1.0).to_int()
    let u = (x - (-hw + (j.to_double() + 0.5) * lw)) / (lw / 2.0)
    (2.2 + 1.1 * @math.sin(ph - j.to_double() * 1.5)) * (maximum(0.0, 1.0 - u * u)).sqrt()
  }
  let inside = fn(x : Double, y : Double) -> Bool {
    let h = -y
    let xx = x - off(h)
    if h < 0.0 && -h > lobe_d(xx) { return false }
    let width = half_w(maximum(0.0, h))
    width >= 0.0 && xx.abs() <= width
  }
  let arm = fn(x : Double, y : Double) -> Bool {
    for side in [-1, 1] {
      let ax = side.to_double() * (r + 1.2) + off(13.0)
      let ay = -13.0 + 1.6 * @math.sin(ph + side.to_double() * 1.3)
      if (x - ax) * (x - ax) / 9.0 + (y - ay) * (y - ay) / 4.84 <= 1.0 { return true }
    }
    false
  }
  let any = fn(x : Double, y : Double) -> Bool { inside(x, y) || arm(x, y) }
  let occupied = FixedArray::make(42 * 48, false)
  let base_x = cx + sx.to_int()
  let base_y = (field.height.to_double() * 0.72 + sy).to_int()
  let put = fn(x : Int32, y : Int32, mat : Int32, stop : Int32, light : Int32, alpha : Double) -> Unit {
    if x < -20 || x > 20 || y < -32 || y > 14 { return }
    occupied[(y + 32) * 42 + x + 20] = true
    vfx_paint_dither(field, palette, base_x + x, base_y + y, mat, stop, alpha, seed + x * 17 + y * 131, light)
  }
  for y in ((-top).to_int() - 2)..<5 {
    for x in -19..<20 {
      let xx = x.to_double() + 0.5
      let yy = y.to_double() + 0.5
      if !any(xx, yy) { continue }
      let h = -yy
      let sheet_x = xx - off(h)
      let lit = any(-9.0 + (xx + 9.0) / 0.62, (-top - 1.0) + (yy + top + 1.0) / 0.62)
      let mut mat = if lit { 4 } else { 3 }
      if !any(xx + 2.4, yy + 1.8) { mat = 2 }
      if !any(xx + 1.2, yy + 1.0) && sheet_x > 2.0 { mat = 1 }
      if h > top - r - 2.0 && sheet_x < 1.0 && !any(xx - 1.5, yy - 1.5) && any(xx - 0.6, yy - 0.6) { mat = 5 }
      let mut cap = 4
      if h < 1.0 {
        let lobe = lobe_d(sheet_x)
        let j = clamp((sheet_x + hw) / lw, 0.0, nl.to_double() - 1.0).to_int()
        let u = (sheet_x - (-hw + (j.to_double() + 0.5) * lw)) / (lw / 2.0)
        if u > 0.1 || -h > lobe - 1.2 { cap = 2 }
      }
      if h < 7.0 && h >= -0.5 {
        for j in 1..<(nl) {
          let crease = -hw + j.to_double() * lw + 0.6 * @math.sin(ph - j.to_double())
          let width = (7.0 - h) * 0.09
          if (sheet_x - crease).abs() <= width + 0.3 { cap = 2 }
          else if crease - sheet_x > width + 0.3 && crease - sheet_x < width + 1.3 && mat == 3 { mat = 4 }
        }
      }
      put(x, y, mat, if mat > cap { cap } else { mat }, 0, if h < 2.0 { 0.86 } else { 0.95 })
    }
  }
  // Face: four-pixel eyes with shifting pupils, a blink and a tiny ooh.
  let look = if t < 0.7 { 0 } else if t < 1.3 { 1 } else if t < 1.9 { -1 } else { 0 }
  let blink = t > 1.95 && t < 2.03
  let ey = (-top + r - 1.0).to_int()
  for side in [-1, 1] {
    let ex = side * 4 - (if side > 0 { 1 } else { 0 }) + look
    if blink {
      put(ex, ey + 2, 1, 1, 0, 1.0); put(ex + 1, ey + 2, 1, 1, 0, 1.0)
    } else {
      for k in 0..<4 { put(ex, ey + k, 1, 0, 0, 1.0); put(ex + 1, ey + k, 1, 0, 0, 1.0) }
      put(ex + (if look < 0 { 0 } else { 1 }), ey, 1, 2, 15, 1.0)
    }
  }
  let mo = 0.5 + 0.5 * @math.sin(t / d * tau * 2.0)
  let my = ey + 6
  put(look - 1, my, 1, 1, 0, 1.0); put(look, my, 1, 1, 0, 1.0)
  if mo > 0.4 { put(look - 1, my + 1, 1, 0, 0, 1.0); put(look, my + 1, 1, 0, 0, 1.0) }
  let edge_source = FixedArray::make(occupied.length(), false)
  for i in 0..<occupied.length() { edge_source[i] = occupied[i] }
  for y in -31..<15 {
    for x in -20..<21 {
      if edge_source[(y + 32) * 42 + x + 20] { continue }
      let edge = (x > -20 && edge_source[(y + 32) * 42 + x + 19]) || (x < 20 && edge_source[(y + 32) * 42 + x + 21]) || (y > -32 && edge_source[(y + 31) * 42 + x + 20]) || (y < 14 && edge_source[(y + 33) * 42 + x + 20])
      if edge {
        let below = y < 14 && edge_source[(y + 33) * 42 + x + 20]
        put(x, y, 1, if below { 2 } else { 1 }, 0, 0.95)
      }
    }
  }
  // Hem motes: sink, drift sideways, twinkle and fade.
  for i in 0..<12 {
    let life = 1.0 + vfx_hash(i, seed + 37) * 0.7
    let age = ((t / d * 12.0 + vfx_hash(i, seed + 41)) % 1.0) * life
    let k = age / life
    let past = at_x(wrap_time(t - age))
    let x0 = past + (vfx_hash(i, seed + 43) * 20.0 - 10.0)
    let y0 = at_y(wrap_time(t - age)) + 1.5
    let x = (base_x.to_double() + x0 + @math.sin(age * 2.2 + i.to_double()) * 2.4).to_int()
    let y = (base_y.to_double() + y0 + (5.0 + vfx_hash(i, seed + 47) * 6.0) * age - 3.0 * age * age).to_int()
    let alpha = clamp(k * 6.0, 0.0, 1.0) * clamp((1.0 - k) * 2.2, 0.0, 1.0)
    let tw = 0.6 + 0.4 * @math.sin(age * 8.0 + i.to_double() * 1.7)
    vfx_paint_dither(field, palette, x, y, if tw > 0.8 { 5 } else { 4 }, 4, alpha, seed + i * 61 + x, 45)
    if vfx_hash(i, seed + 53) < 0.3 { vfx_paint_dither(field, palette, x, y - 1, 3, 3, alpha * 0.7, seed + i * 67 + y, 10) }
    vfx_light(field, x, y, 7, (0.42 * alpha * tw * 100.0).to_int())
  }
  vfx_light(field, cx + sx.to_int(), (base_y.to_double() - top * 0.55).to_int(), 54, 38)
  vfx_light(field, cx + sx.to_int() - 3, (base_y.to_double() - top * 0.72).to_int(), 14, 18)
}
