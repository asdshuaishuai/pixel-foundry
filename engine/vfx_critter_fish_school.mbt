///|
/// Fish school: two depth rows, forked tails, dorsal/pectoral fins, caustics and bubbles.
fn vfx_critter_fish_school(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32, variant : Int32) -> Unit {
  let tau = 6.283185307179586
  let d = 4.8
  let wrap_time = fn(t : Double) -> Double { let u = t % d; if u < 0.0 { u + d } else { u } }
  let clamp = fn(v : Double) -> Double { if v < 0.0 { 0.0 } else if v > 1.0 { 1.0 } else { v } }
  let maximum = fn(a : Double, b : Double) -> Double { if a > b { a } else { b } }
  let t = wrap_time(time + (seed - 1).to_double() * 0.618 * d)
  let a = t / d * tau
  vfx_scene_sky(field, palette, seed, variant)
  let cx = field.width / 2
  let cy = (field.height.to_double() * 0.36).to_int()
  // Three shafts of refracted daylight, behind the school.
  for i in 0..<3 {
    let x0 = [-30, 14, 44][i]
    let ph = [0.0, 2.1, 4.0][i]
    let width = [10, 7, 12][i]
    let sw = @math.sin(a + ph) * 4.0
    for k in -width..<(width + 1) {
      let alpha = 0.05 * (1.0 - k.to_double().abs() / width.to_double())
      for y in 1..<(field.height - 3) {
        let x = cx + x0 + ((k.to_double() + sw * (y.to_double() / field.height.to_double() - 0.5) * 0.7)).to_int()
        if alpha > 0.01 { vfx_paint_dither(field, palette, x, y, 3, 0, alpha, seed + i * 31 + y, 10) }
      }
    }
  }
  // [x, y, scale, back row, phase] from the reference's SCHOOL table.
  let school = FixedArray::from_array([
    (-34, -16, 0.72, true, 0.1), (2, -20, 0.68, true, 0.55), (30, -10, 0.70, true, 0.3),
    (-22, 4, 1.0, false, 0.8), (12, -4, 1.0, false, 0.2), (-40, -2, 0.95, false, 0.45), (26, 14, 0.96, false, 0.65),
  ])
  for back in [true, false] {
    for i in 0..<(school.length()) {
      let f = school[i]
      if f.3 != back { continue }
      let dt = wrap_time(t - (i.to_double() * 0.71 * d) % d)
      let mut dart = 0.0
      if i == 4 {
        if dt < 0.25 { dart = 1.0 - (1.0 - dt / 0.25) * (1.0 - dt / 0.25) * (1.0 - dt / 0.25) }
        else if dt < 1.6 { dart = 0.5 + 0.5 * @math.cos((dt - 0.25) / 1.35 * @math.PI) }
      }
      let px = f.0.to_double() * 0.88 + 3.0 * @math.sin(a + f.4 * tau) + 8.0 * dart
      let py = f.1.to_double() * 0.88 + 1.8 * @math.sin(2.0 * a + f.4 * 5.0)
      let s = f.2 * 0.82
      let l = 15.0 * s
      let h = 8.0 * s
      let beats = if dart > 0.0 { 18 } else { 12 }
      let w = t / d * tau * beats.to_double() + f.4 * tau
      let amp = (1.3 + 1.2 * dart) * s
      let bend = fn(u : Double) -> Double { amp * @math.pow(u, 1.8) * @math.sin(w - 4.0 * u) }
      let profile = fn(u : Double) -> Double { if u < 0.3 { (u / 0.3).sqrt() } else { 1.0 - @math.pow((u - 0.3) / 0.7, 1.5) * 0.72 } }
      let half_h = fn(u : Double) -> Double { h / 2.0 * profile(u) }
      let ox = (cx.to_double() + px).to_int()
      let oy = (cy.to_double() + py).to_int()
      // Local occupancy gives the reference's one-pixel, side-aware outline.
      let occupied = FixedArray::make(36 * 28, false)
      let put = fn(x : Int32, y : Int32, material : Int32, stop : Int32, light : Int32, alpha : Double) -> Unit {
        if x < -18 || x > 17 || y < -14 || y > 13 { return }
        occupied[(y + 14) * 36 + x + 18] = true
        let shade = if back && material != 0 && material != 4 {
          if material == 1 { 2 } else if material == 2 { 2 } else { 2 }
        } else { stop }
        vfx_paint_dither(field, palette, ox + x, oy + y, material, shade, alpha, seed + i * 101 + x * 13 + y, light)
      }
      for x in (-l).to_int()..<1 {
        for y in (-h).to_int()..<(h.to_int() + 1) {
          let xx = x.to_double()
          let yy = y.to_double() + 0.5
          let u = -xx / l
          if u < 0.0 || u > 1.0 { continue }
          let dy = yy - bend(u)
          let hh = half_h(u)
          if dy.abs() > hh { continue }
          let v = dy / hh
          let mut mat = 2
          let mut stop = 3
          if v > -0.12 && v < 0.12 && u > 0.22 && u < 0.92 {
            mat = 5
            stop = if u < 0.3 { 1 } else if v < 0.0 { 2 } else { 1 }
          } else if v < -0.6 {
            if u < 0.5 && v < -0.8 { mat = 3; stop = 4 } else { mat = 2; stop = 1 }
          } else if v < -0.12 { mat = 3; stop = 4 }
          else if v < 0.5 { mat = 3; stop = 2 }
          else if v > 0.86 { mat = 3; stop = 2 }
          put(x, y, mat, stop, 0, 1.0)
        }
      }
      // Forked tail: rotate the five-point silhouette by its swimming angle.
      let tb = bend(1.0)
      let ta = @math.atan(amp * 1.8 * 0.9 * @math.cos(w - 4.0)) * 0.8
      let tl = 6.0 * s
      let hb = half_h(1.0)
      let tail_points = FixedArray::from_array([
        (-0.5, -hb), (tl, -hb - 3.4 * s), (tl * 0.62, 0.0), (tl, hb + 3.4 * s), (-0.5, hb),
      ])
      for x in ((-l - tl).to_int() - 1)..<2 {
        for y in (-h - 4.0 * s).to_int()..<((h + 4.0 * s).to_int() + 1) {
          let mut inside = false
          let mut prev = tail_points.length() - 1
          for k in 0..<(tail_points.length()) {
            let q = tail_points[k]
            let r = tail_points[prev]
            let ax = -(l + q.0 * @math.cos(ta) - q.1 * @math.sin(ta))
            let ay = tb + q.0 * @math.sin(ta) + q.1 * @math.cos(ta)
            let bx = -(l + r.0 * @math.cos(ta) - r.1 * @math.sin(ta))
            let by = tb + r.0 * @math.sin(ta) + r.1 * @math.cos(ta)
            let sy = y.to_double() + 0.5
            if (ay > sy) != (by > sy) && x.to_double() + 0.5 < (bx - ax) * (sy - ay) / (by - ay) + ax { inside = !inside }
            prev = k
          }
          if inside { put(x, y, 3, if y.to_double() < tb - 1.0 { 2 } else { 4 }, 0, 0.88) }
        }
      }
      // Swept dorsal fin with alternating ribs.
      let d0 = 0.34
      let d1 = 0.66
      for x in (-d1 * l).to_int()..<((-d0 * l).to_int() + 1) {
        let u = -x.to_double() / l
        if u < d0 || u > d1 { continue }
        let edge = bend(u) - half_h(u) + 0.5 - (u - d0) / (d1 - d0) * 3.6 * s
        for y in edge.to_int()..<((bend(u) - half_h(u) + 0.5).to_int() + 1) {
          put(x, y, 3, if x % 2 == 0 { 2 } else { 4 }, 0, 0.85)
        }
      }
      let pf = @math.sin(w * 0.5) * 1.2
      put((-0.34 * l).to_int(), (bend(0.34) + 1.5 * s + pf * 0.3).to_int(), 3, 2, 0, 0.85)
      put((-0.34 * l).to_int() - 1, (bend(0.34) + 2.0 * s + pf * 0.6).to_int(), 3, 2, 0, 0.85)
      for gy in -2..<2 { put((-0.26 * l).to_int(), (bend(0.26) + gy.to_double() * s).to_int(), 2, 1, 0, 1.0) }
      let ex = (-0.13 * l - 1.0).to_int()
      let ey = (bend(0.13) - 0.25 * h).to_int()
      put(ex, ey, 0, 0, 0, 1.0); put(ex + 1, ey, 4, 4, 80, 1.0)
      put(ex, ey + 1, 1, 3, 0, 1.0); put(ex + 1, ey + 1, 0, 0, 0, 1.0)
      let edge_source = FixedArray::make(occupied.length(), false)
      for oi in 0..<edge_source.length() { edge_source[oi] = occupied[oi] }
      for y in -13..<14 {
        for x in -18..<18 {
          if edge_source[(y + 14) * 36 + x + 18] { continue }
          let edge = (x > -18 && edge_source[(y + 14) * 36 + x + 17]) || (x < 17 && edge_source[(y + 14) * 36 + x + 19]) || (y > -14 && edge_source[(y + 13) * 36 + x + 18]) || (y < 13 && edge_source[(y + 15) * 36 + x + 18])
          if edge { put(x, y, 0, 0, 0, 1.0) }
        }
      }
    }
  }
  // Mouth bubbles, born from the same moving school positions.
  for i in 0..<9 {
    let life = 1.6 + vfx_hash(i, seed + 17) * 1.0
    let age = ((t / d * 9.0 + vfx_hash(i, seed + 23)) % 1.0) * life
    let fi = i % 7
    let f = school[fi]
    let dt = wrap_time(t - age - (fi.to_double() * 0.71 * d) % d)
    let dart = if fi == 4 && dt < 0.25 { 1.0 - (1.0 - dt / 0.25) * (1.0 - dt / 0.25) * (1.0 - dt / 0.25) } else if fi == 4 && dt < 1.6 { 0.5 + 0.5 * @math.cos((dt - 0.25) / 1.35 * @math.PI) } else { 0.0 }
    let rad = (0.6 + vfx_hash(i, seed + 29) * 1.0) * f.2
    let ph = vfx_hash(i, seed + 31) * tau
    let bx = cx.to_double() + f.0.to_double() + 3.0 * @math.sin(a + f.4 * tau) + 8.0 * dart + 1.0 + @math.sin(age * (4.0 + 2.0 / rad) + ph) * (0.5 + rad * 0.7)
    let by = cy.to_double() + f.1.to_double() + 1.8 * @math.sin(2.0 * a + f.4 * 5.0) - 1.0 - (16.0 + 12.0 * rad) * age
    let alpha = clamp(age * 4.0) * clamp((life - age) * 3.0) * clamp((by + 2.0) / 4.0)
    if by < 2.0 || alpha <= 0.0 { continue }
    for y in (by - rad).to_int()..<((by + rad).to_int() + 1) {
      for x in (bx - rad).to_int()..<((bx + rad).to_int() + 1) {
        let dx = (x.to_double() + 0.5 - bx) / rad
        let dy = (y.to_double() + 0.5 - by) / rad
        let distance = (dx * dx + dy * dy).sqrt()
        if distance <= 1.1 {
          let rim = distance > 0.6
          vfx_paint_dither(field, palette, x, y, if rim { 4 } else { 3 }, if rim { 3 } else { 1 }, alpha, seed + i * 43 + x * 7 + y, if rim { 0 } else { 15 })
        }
      }
    }
    vfx_paint(field, palette, (bx - rad * 0.45).to_int(), (by - rad * 0.45).to_int(), 4, 4, 100)
  }
  // Crossing caustic lines and broad underwater illumination.
  for y in 5..<(field.height - 5) {
    for x in 2..<(field.width - 2) {
      let xx = (x - cx).to_double()
      let yy = (y - cy).to_double()
      let fall = clamp(1.0 - (xx / 64.0) * (xx / 64.0) - (yy / 40.0) * (yy / 40.0)) * (0.6 + 0.4 * clamp(-yy / 40.0 + 0.6))
      if fall <= 0.0 { continue }
      let u = xx * 0.16 + 1.9 * @math.sin(yy * 0.12 + a)
      let v = yy * 0.19 + 1.9 * @math.sin(xx * 0.1 - a)
      let n = @math.sin(u) + @math.sin(v)
      let sh = 0.75 + 0.25 * @math.sin(xx * 0.05 - yy * 0.04 + 2.0 * a)
      let f = maximum(0.0, 1.0 - n.abs() * 5.0) * fall * sh
      if f > 0.55 { vfx_light(field, x, y, 2, (f * 45.0).to_int()) }
      else if f > 0.25 { vfx_light(field, x, y, 1, (f * 20.0).to_int()) }
    }
  }
  vfx_light(field, cx, cy - 8, 74, 35)
  vfx_light(field, cx - 6, cy - 18, 40, 18)
}
