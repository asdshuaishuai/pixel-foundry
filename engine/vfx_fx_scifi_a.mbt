///| Original indexed MoonBit port of Pixelfx sci-fi recipes, part A.
///| Canonical recipe coordinates stay fixed; the 2x canvas mode scales sparse
///| pixels/lines into blocks and rasters filled geometry at target density.
fn vfx_scifi_material(m : Int32) -> Int32 { let k = if m < 0 { 0 } else if m > 8 { 8 } else { m }; k * 5 / 8 }
fn vfx_scifi_paint(field : CreatureField, palette : FixedArray[FixedArray[Int32]], x : Int32, y : Int32, material : Int32, stop : Int32, light : Int32) -> Unit {
  if vfx_canvas_scale() > 1 { vfx_paint_block_hd(field, palette, x, y, vfx_scifi_material(material), stop, light) }
  else { vfx_paint(field, palette, x, y, vfx_scifi_material(material), stop, light) }
}
fn vfx_scifi_line(field : CreatureField, palette : FixedArray[FixedArray[Int32]], x0 : Int32, y0 : Int32, x1 : Int32, y1 : Int32, material : Int32, stop : Int32, light : Int32) -> Unit {
  if vfx_canvas_scale() > 1 { vfx_paint_line_hd(field, palette, x0, y0, x1, y1, vfx_scifi_material(material), stop, light) }
  else { vfx_line(field, palette, x0, y0, x1, y1, vfx_scifi_material(material), stop, light) }
}
fn vfx_scifi_disc(field : CreatureField, palette : FixedArray[FixedArray[Int32]], x : Int32, y : Int32, radius : Double, coverage : Double, seed : Int32, material : Int32, stop : Int32) -> Unit {
  vfx_disc(field, palette, vfx_canvas_coord(x), vfx_canvas_coord(y), vfx_canvas_radius(radius), coverage, seed, vfx_scifi_material(material), stop)
}
fn vfx_scifi_ring(field : CreatureField, palette : FixedArray[FixedArray[Int32]], x : Int32, y : Int32, radius : Double, coverage : Double, seed : Int32, material : Int32, stop : Int32) -> Unit {
  vfx_ring(field, palette, vfx_canvas_coord(x), vfx_canvas_coord(y), vfx_canvas_radius(radius), coverage, seed, vfx_scifi_material(material), stop)
}
fn vfx_scifi_polygon(field : CreatureField, palette : FixedArray[FixedArray[Int32]], points : FixedArray[Int32], material : Int32, stop : Int32, light : Int32) -> Unit {
  vfx_polygon(field, palette, vfx_canvas_points(points), vfx_scifi_material(material), stop, light)
}
fn vfx_scifi_text(field : CreatureField, palette : FixedArray[FixedArray[Int32]], x : Int32, y : Int32, text : String, scale : Int32, material : Int32, stop : Int32, light : Int32) -> Unit {
  vfx_text(field, palette, vfx_canvas_coord(x), vfx_canvas_coord(y), text, vfx_canvas_coord(scale), vfx_scifi_material(material), stop, light)
}
fn vfx_scifi_max_i(a : Int32, b : Int32) -> Int32 { if a > b { a } else { b } }
fn vfx_scifi_min_i(a : Int32, b : Int32) -> Int32 { if a < b { a } else { b } }
fn vfx_scifi_max(a : Double, b : Double) -> Double { if a > b { a } else { b } }
fn vfx_scifi_min(a : Double, b : Double) -> Double { if a < b { a } else { b } }
fn vfx_scifi_clamp01(x : Double) -> Double { vfx_clamp(x, 0.0, 1.0) }
fn vfx_scifi_seg(t : Double, a : Double, b : Double) -> Double { vfx_scifi_clamp01((t - a) / (b - a)) }
fn vfx_scifi_out3(x : Double) -> Double { let k = vfx_scifi_clamp01(x); 1.0 - (1.0 - k) * (1.0 - k) * (1.0 - k) }
fn vfx_scifi_in2(x : Double) -> Double { let k = vfx_scifi_clamp01(x); k * k }
fn vfx_scifi_expo(x : Double) -> Double { if x >= 1.0 { 1.0 } else if x <= 0.0 { 0.0 } else { 1.0 - @math.pow(2.0, -10.0 * x) } }
fn vfx_scifi_sine(x : Double) -> Double { let k = vfx_scifi_clamp01(x); 0.5 - 0.5 * @math.cos(k * 6.283185307179586) }
fn vfx_scifi_back(x : Double) -> Double { let k = vfx_scifi_clamp01(x) - 1.0; 1.0 + 2.70158 * k * k * k + 1.70158 * k * k }
fn vfx_scifi_since(t : Double, t0 : Double, d : Double) -> Double { let x = (t - t0) % d; if x < 0.0 { x + d } else { x } }
fn vfx_scifi_rand(i : Int32, seed : Int32) -> Double { vfx_hash(i, seed) }
fn vfx_scifi_tau() -> Double { 6.283185307179586 }
fn vfx_scifi_floor() -> Int32 { 112 }
fn vfx_scifi_cy(y : Int32) -> Int32 { vfx_scifi_floor() + y }
fn vfx_scifi_rect(field : CreatureField, palette : FixedArray[FixedArray[Int32]], x0 : Int32, y0 : Int32, x1 : Int32, y1 : Int32, m : Int32, s : Int32, l : Int32) -> Unit {
  for y in y0..=y1 { for x in x0..=x1 { vfx_scifi_paint(field, palette, x, y, m, s, l) } }
}
fn vfx_scifi_panel(field : CreatureField, palette : FixedArray[FixedArray[Int32]], x0 : Int32, y0 : Int32, x1 : Int32, y1 : Int32, m : Int32, s : Int32, l : Int32) -> Unit {
  vfx_scifi_line(field, palette, x0, y0, x1, y0, m, s, l); vfx_scifi_line(field, palette, x1, y0, x1, y1, m, s, l)
  vfx_scifi_line(field, palette, x1, y1, x0, y1, m, s, l); vfx_scifi_line(field, palette, x0, y1, x0, y0, m, s, l)
}
fn vfx_scifi_dot(field : CreatureField, palette : FixedArray[FixedArray[Int32]], x : Double, y : Double, a : Double, seed : Int32, m : Int32, s : Int32, l : Int32) -> Unit {
  let px = x.to_int(); let py = y.to_int(); if vfx_scifi_clamp01(a) > vfx_hash(px * 131 + py * 17, seed) { vfx_scifi_paint(field, palette, px, py, m, s, l) }
}
fn vfx_scifi_ellipse(field : CreatureField, palette : FixedArray[FixedArray[Int32]], cx : Int32, cy : Int32, rx : Int32, ry : Int32, m : Int32, s : Int32, l : Int32) -> Unit {
  if rx <= 0 || ry <= 0 { return }
  let mut px = cx + rx; let mut py = cy
  for i in 1..=64 { let a = i.to_double() * vfx_scifi_tau() / 64.0; let nx = cx + (@math.cos(a) * rx.to_double()).to_int(); let ny = cy + (@math.sin(a) * ry.to_double()).to_int(); vfx_scifi_line(field, palette, px, py, nx, ny, m, s, l); px = nx; py = ny }
}
fn vfx_scifi_arc(field : CreatureField, palette : FixedArray[FixedArray[Int32]], cx : Double, cy : Double, rx : Double, ry : Double, a0 : Double, a1 : Double, near : Bool, m : Int32, s : Int32, l : Int32) -> Unit {
  let n = vfx_scifi_max_i((rx * 8.0 + ry * 8.0).to_int(), 16)
  for i in 0..=n { let a = a0 + (a1 - a0) * i.to_double() / n.to_double(); if ((@math.sin(a) >= 0.0) != near) { continue }; vfx_scifi_paint(field, palette, cx.to_int() + (@math.cos(a) * rx).to_int(), cy.to_int() + (@math.sin(a) * ry).to_int(), m, s, l) }
}
fn vfx_scifi_glint(field : CreatureField, palette : FixedArray[FixedArray[Int32]], x : Int32, y : Int32, r : Int32, m : Int32, l : Int32) -> Unit {
  vfx_scifi_line(field, palette, x - r, y, x + r, y, m, 4, l); vfx_scifi_line(field, palette, x, y - r, x, y + r, m, 4, l)
  vfx_scifi_line(field, palette, x - r / 2, y - r / 2, x + r / 2, y + r / 2, m, 3, l / 2); vfx_scifi_line(field, palette, x + r / 2, y - r / 2, x - r / 2, y + r / 2, m, 3, l / 2)
}
fn vfx_scifi_star(field : CreatureField, palette : FixedArray[FixedArray[Int32]], x : Int32, y : Int32, r : Int32, a : Double, m : Int32, s : Int32, l : Int32) -> Unit {
  let pts : Array[Int32] = []
  for i in 0..<10 { let rr = if i % 2 == 0 { r } else { r * 46 / 100 }; let an = a - 1.5707963267948966 + i.to_double() * 0.6283185307179586; pts.push(x + (@math.cos(an) * rr.to_double()).to_int()); pts.push(y + (@math.sin(an) * rr.to_double()).to_int()) }
  vfx_scifi_polygon(field, palette, FixedArray::from_array(pts), m, s, l)
}
fn vfx_scifi_textc(field : CreatureField, palette : FixedArray[FixedArray[Int32]], cx : Int32, y : Int32, text : String, scale : Int32, m : Int32, s : Int32, l : Int32) -> Unit {
  let z = vfx_scifi_max_i(scale, 1); vfx_scifi_text(field, palette, cx - (text.to_array().length() * 4 - 1) * z / 2, y, text, z, m, s, l)
}
fn vfx_scifi_actor_on(mx : Int32, my : Int32) -> Bool {
  let head = (mx - 12) * (mx - 12) + (my - 5) * (my - 5) <= 36
  let torso = mx >= 7 && mx <= 17 && my >= 9 && my <= 29
  let legs = ((mx >= 8 && mx <= 11) || (mx >= 14 && mx <= 17)) && my >= 29 && my <= 45
  let arms = ((mx >= 4 && mx <= 7) || (mx >= 17 && mx <= 20)) && my >= 12 && my <= 28
  head || torso || legs || arms
}
fn vfx_scifi_actor(field : CreatureField, palette : FixedArray[FixedArray[Int32]], ox : Int32, oy : Int32, m : Int32, s : Int32, l : Int32, split : Int32, tear : Int32, salt : Int32) -> Unit {
  for my in 0..<46 { for mx in 0..<25 { if !vfx_scifi_actor_on(mx, my) { continue }; let dx = if (my + salt) % 13 < 3 { tear } else { 0 }; vfx_scifi_paint(field, palette, ox + mx + dx, oy + my, m, s, l); if split != 0 { vfx_scifi_paint(field, palette, ox + mx + dx - split, oy + my, 2, 2, 0); vfx_scifi_paint(field, palette, ox + mx + dx + split, oy + my, 4, 2, 0) } } }
}
fn vfx_scifi_arc_stroke(field : CreatureField, palette : FixedArray[FixedArray[Int32]], xs : FixedArray[Double], ys : FixedArray[Double], hot : Int32, body : Int32, halo : Int32, strength : Double) -> Unit {
  if strength <= 0.0 { return }
  for i in 1..<xs.length() { let ax = xs[i - 1]; let ay = ys[i - 1]; let bx = xs[i]; let by = ys[i]; let d = ((bx - ax) * (bx - ax) + (by - ay) * (by - ay)).sqrt(); let n = vfx_scifi_max_i((d * 2.0).to_int(), 1)
    for k in 0..=n { let u = k.to_double() / n.to_double(); let x = ax + (bx - ax) * u; let y = ay + (by - ay) * u; if strength > 0.6 { vfx_scifi_dot(field, palette, x - 1, y, 1.0, i, halo, 3, 0); vfx_scifi_dot(field, palette, x + 1, y, 1.0, i, halo, 3, 0) }; vfx_scifi_dot(field, palette, x, y, 1.0, i, body, 3, 20); if strength > 0.3 { vfx_scifi_paint(field, palette, x.to_int(), y.to_int(), hot, 4, 70) } }
  }
}
fn vfx_scifi_bolt(field : CreatureField, palette : FixedArray[FixedArray[Int32]], x0 : Double, y0 : Double, x1 : Double, y1 : Double, seed : Int32, halo : Int32, body : Int32, hot : Int32, strength : Double) -> Unit {
  let (xs, ys) = vfx_bolt_points(x0, y0, x1, y1, seed); vfx_scifi_arc_stroke(field, palette, xs, ys, hot, body, halo, strength)
}
fn vfx_scifi_hoop(field : CreatureField, palette : FixedArray[FixedArray[Int32]], cx : Int32, y : Int32, rx : Int32, near : Bool, pulse : Double) -> Unit {
  let n = vfx_scifi_max_i((rx * 8), 16)
  for i in 0..<n { let a = i.to_double() * vfx_scifi_tau() / n.to_double(); let s = @math.sin(a); if (s >= 0.0) != near { continue }; let x = cx + (@math.cos(a) * rx.to_double()).to_int(); let yy = y + (s * 4.0).to_int(); vfx_scifi_paint(field, palette, x, yy, if near { if s > 0.6 { 4 } else { 3 } } else { 1 }, if near { 3 } else { 1 }, 0); vfx_scifi_paint(field, palette, x, yy + 1, 1, 0, 0); if near && s < 0.3 { vfx_scifi_paint(field, palette, x, yy - 1, if pulse > 0.5 { 5 } else { 3 }, 3, 20) } }
}
fn vfx_scifi_emp(field : CreatureField, palette : FixedArray[FixedArray[Int32]], t : Double, _phase : Double, seed : Int32) -> Unit {
  let pop = 0.42; let grow = 0.32; let strobe = 1.25; let brk = 1.58
  let radius = if t < pop { 0.0 } else { 56.0 * (0.12 + 0.88 * vfx_scifi_expo((t - pop) / grow)) * (1.0 + 0.04 * vfx_scifi_clamp01((t - pop - grow) / 0.8)) }
  let off = t > strobe && t < brk && vfx_scifi_rand((t * 30.0).to_int(), seed) < 0.2 + 0.5 * ((t - strobe) / (brk - strobe))
  let cx = 80; let cy = vfx_scifi_cy(-7)
  if t < pop { let k = t / pop; let r = 1.0 + 3.2 * k * k; let tick = @math.sin(vfx_scifi_tau() * (2.0 * t + 10.0 * t * t)) > 0.0; vfx_scifi_disc(field, palette, cx, cy, r + 1.0, 1.0, seed, 4, 4); vfx_scifi_disc(field, palette, cx, cy, r, 1.0, seed + 1, if tick { 7 } else { 6 }, 4)
    for i in 0..<(1 + (k * 3.0).to_int()) { let a = vfx_scifi_rand(i, seed + (t * 30.0).to_int()) * 3.141592653589793 - 3.141592653589793; let l = r + 2.0 + vfx_scifi_rand(i, seed + 5) * 4.0 * k; vfx_scifi_bolt(field, palette, cx.to_double() + @math.cos(a) * r, cy.to_double() + @math.sin(a) * r, cx.to_double() + @math.cos(a) * l, cy.to_double() + @math.sin(a) * l, seed + i, 2, 5, 6, 0.7) }
    vfx_light(field, cx, cy, 8 + (k * 16.0).to_int(), 60 + (k * 70.0).to_int())
  }
  if radius > 1.0 && t < brk && !off { let rr = radius.to_int(); let ry = vfx_scifi_max((radius * 0.16), 1.0); let slot = (t * 30.0).to_int(); let roll = (t - pop) * 40.0
    for y in (-rr)..=((radius * 0.16).to_int() + 1) { let shift = if vfx_scifi_rand(slot + y * 17, seed) < 0.22 { (vfx_scifi_rand(slot + y * 31, seed + 1) * 7.0).to_int() - 3 } else { 0 }; let mut x = -rr
      while x <= rr { let sx = x - shift; let d = ((sx.to_double() + 0.5) * (sx.to_double() + 0.5) + (if y < 0 { (y.to_double() + 0.5) * (y.to_double() + 0.5) } else { 0.0 })).sqrt() / radius
        if d > 1.0 { if y < 0 && d < 1.0 + 1.4 / radius && (x + y) % 2 == 0 { vfx_scifi_paint(field, palette, cx + x, cy + y, 6, 3, 20) }; x += 1; continue }
        if y >= 0 { let e = (((sx.to_double() + 0.5) / radius) * ((sx.to_double() + 0.5) / radius) + ((y.to_double() + 0.5) / ry) * ((y.to_double() + 0.5) / ry)).sqrt(); if e <= 1.0 && e >= 0.92 && (y > 0) { vfx_scifi_paint(field, palette, cx + x, cy + y, if e > 0.97 { 6 } else { 4 }, 3, 25) } }
        else { let rim = @math.pow(d, 6.0); let pos = (y.to_double() - roll) % 4.0; let line = pos < 0.0 || pos >= 3.0; let p2 = (y.to_double() - roll * 0.5) % 22.0; let band = p2 < 0.0 || p2 >= 18.0
          if d > 0.965 { vfx_scifi_paint(field, palette, cx + x, cy + y, if shift != 0 || ((-y).to_double() > radius * 0.55 && sx < 0) { 7 } else { 6 }, 4, 40) }
          else if d > 0.93 { vfx_scifi_paint(field, palette, cx + x, cy + y, 4, 3, 20) }
          else if shift != 0 { vfx_scifi_paint(field, palette, cx + x, cy + y, if sx.to_double().abs() > radius * 0.8 { 6 } else if (x & 1) != 0 { 6 } else { 5 }, 3, 25) }
          else { let a = 0.06 + 0.42 * rim + (if line { 0.14 + 0.24 * rim } else { 0.0 }) + (if band { 0.16 } else { 0.0 }); vfx_scifi_dot(field, palette, cx.to_double() + x.to_double() + 0.5, cy.to_double() + y.to_double() + 0.5, a, seed + x * 17 + y, if line && band { 6 } else if line { 5 } else if band { 4 } else { 3 }, 3, 0) }
        }; x += 1 }
    }
    for i in 0..<3 { if vfx_scifi_rand(slot * 7 + i, seed + 7) < 0.5 { continue }; let k = vfx_scifi_rand(slot * 11 + i, seed + 8); let a = vfx_scifi_rand(slot * 13 + i, seed + 9) * 3.141592653589793; let d = vfx_scifi_rand(slot * 19 + i, seed + 10) * radius * 0.85; let bx = cx + (@math.cos(a) * d).to_int(); let by = cy - (@math.sin(a) * d).to_int(); vfx_scifi_rect(field, palette, bx, by, bx + 2 + (k * 8.0).to_int(), by + 1 + (k * 4.0).to_int(), if k < 0.2 { 7 } else { 5 }, 3, 35) }
    for a in 0..<9 { let an = 0.15 + a.to_double() * 0.35; vfx_light(field, cx + (@math.cos(an) * radius).to_int(), cy - (@math.sin(an) * radius).to_int(), 8, 20) }
  }
  let age = t - pop
  if age >= 0.0 && age < 0.06 { vfx_scifi_disc(field, palette, cx, cy, 12.0 * (1.0 - age / 0.06) + 3.0, 1.0, seed, 6, 4); vfx_scifi_disc(field, palette, cx, cy, 9.0 * (1.0 - age / 0.06) + 1.0, 1.0, seed, 7, 4) }
  if age >= 0.0 && age < 0.4 { let k = age / 0.4; let rr = (6.0 + 70.0 * vfx_scifi_out3(k)).to_int(); vfx_scifi_ellipse(field, palette, cx, cy, rr, (rr.to_double() * 0.55).to_int(), if k < 0.3 { 7 } else { 5 }, 4, 80) }
  if age >= 0.0 && age < 0.26 { let len = if age < 0.05 { vfx_scifi_back(age / 0.05) } else { 1.0 - (age - 0.05) / 0.26 }; for i in 0..<7 { let a = -3.141592653589793 + i.to_double() * 3.141592653589793 / 6.0 + vfx_scifi_rand(i, seed + 3) * 0.3 - 0.15; let l = (20.0 + 16.0 * vfx_scifi_rand(i, seed + 5)) * vfx_scifi_max(len, 0.15); vfx_scifi_bolt(field, palette, cx.to_double(), cy.to_double(), cx.to_double() + @math.cos(a) * l, vfx_scifi_min((cy.to_double() + @math.sin(a) * l), cy.to_double() - 1.0), seed + i * 19, 3, 6, 7, 1.0 - age / 0.3) } }
  if t >= pop && t < brk { let rr = vfx_scifi_max(radius, 1.0); for i in 0..<2 { let a0 = vfx_scifi_rand(i, (t * 30.0).to_int() + 81) * 2.8 + 0.15; let a1 = a0 + (vfx_scifi_rand(i, seed + 82) - 0.5) * 0.8; vfx_scifi_bolt(field, palette, cx.to_double() + @math.cos(a0) * rr, cy.to_double() - @math.sin(a0) * rr, cx.to_double() + @math.cos(a1) * rr, cy.to_double() - @math.sin(vfx_scifi_max(a1, 0.05)) * rr, seed + i * 37, 2, 5, 6, 0.8) } }
  if t >= brk { let dead_age = t - brk; for i in 0..<70 { let life = 0.4 + vfx_scifi_rand(i, seed + 91) * 0.6; if dead_age > life { continue }; let a = 0.05 + vfx_scifi_rand(i, seed + 92) * 3.04; let d = radius * (0.6 + vfx_scifi_rand(i, seed + 93) * 0.4); let x = cx + (@math.cos(a) * d + @math.cos(a) * (5.0 + vfx_scifi_rand(i, seed + 94) * 20.0) * dead_age).to_int(); let y = vfx_scifi_min_i(cy - (@math.sin(a) * d).to_int() - (vfx_scifi_rand(i, seed + 95) * 20.0 * dead_age + 30.0 * dead_age * dead_age).to_int(), cy); let s = if vfx_scifi_rand(i, seed + 96) < 0.3 { 2 } else { 1 }; if @math.sin(t * 40.0 + vfx_scifi_rand(i, seed + 97) * 9.0) < -0.3 && life - dead_age < 0.6 { continue }; vfx_scifi_rect(field, palette, x, y, x + s - 1, y + s - 1, if life - dead_age > 0.5 { 4 + i % 4 } else { 3 }, 3, 15) }; vfx_light(field, cx, cy - (radius * 0.4).to_int(), (radius * 1.3).to_int(), ((1.0 - vfx_scifi_seg(dead_age, 0.0, 0.3)) * 120.0).to_int()) }
  vfx_light(field, cx, cy, (radius * 1.2).to_int() + 8, if t < pop { 80 } else if t < brk { 130 } else { 20 })
}
fn vfx_scifi_core(field : CreatureField, palette : FixedArray[FixedArray[Int32]], t : Double, phase : Double, seed : Int32) -> Unit {
  let d = 2.4; let cy = vfx_scifi_cy(-36); let cx = 80
  let beats = [(0.05, 1.0, true), (0.25, 0.5, false), (1.25, 1.0, true), (1.45, 0.5, false)]
  let mut pulse = 0.0
  for entry in beats { let (b, k, _) = entry; let a = vfx_scifi_since(t, b, d); let e = if a < 0.03 { a / 0.03 } else { @math.exp(-(a - 0.03) / 0.12) }; pulse = vfx_scifi_max(pulse, k * e) }
  let r0 = 11.0 * (1.0 + 0.14 * pulse); let rad = r0.to_int()
  vfx_scifi_hoop(field, palette, cx, vfx_scifi_cy(-64), 24, false, pulse); vfx_scifi_hoop(field, palette, cx, vfx_scifi_cy(-9), 24, false, pulse)
  for i in 0..<6 { let a = i.to_double() * vfx_scifi_tau() / 6.0 + 0.5235987755982988; let x = cx + (@math.sin(a) * 24.0).to_int(); if @math.cos(a) >= 0.0 { continue }; for y in (-62)..<(-9) { vfx_scifi_paint(field, palette, x - 1, vfx_scifi_cy(y), 3, 3, 20); vfx_scifi_paint(field, palette, x, vfx_scifi_cy(y), 1, 2, 0); vfx_scifi_paint(field, palette, x + 1, vfx_scifi_cy(y), 1, 1, 0) } }
  for y in (-10)..=2 { for x in (-30)..=30 { let top = (x.to_double() / 29.0) * (x.to_double() / 29.0) + ((y.to_double() + 7.0) / 4.0) * ((y.to_double() + 7.0) / 4.0) <= 1.0; let side = x.abs() <= 29 && y > -7 && y <= 0; if !top && !side { continue }; let m = if top { if ((x.to_double() / 29.0) * (x.to_double() / 29.0) + ((y.to_double() + 7.0) / 4.0) * ((y.to_double() + 7.0) / 4.0)) > 0.82 { 0 } else if y < -8 { 5 } else if x < 0 { 4 } else { 3 } } else { if x.abs() > 28 || y == 0 { 0 } else if y == -6 { 4 } else if x < -14 { 3 } else if x > 14 { 1 } else { 2 } }; vfx_scifi_paint(field, palette, cx + x, vfx_scifi_cy(y), m, if m == 0 { 0 } else { 3 }, 0) } }
  for i in 0..<7 { let k = 0.5 + 0.5 * @math.cos(vfx_scifi_tau() * (2.0 * phase - i.to_double() / 7.0)); vfx_scifi_paint(field, palette, cx - 18 + i * 6, vfx_scifi_cy(-3), if k > 0.75 { 7 } else if k > 0.4 { 5 } else { 2 }, 3, 30) }
  for y in (-rad - 2)..=(rad + 2) { for x in (-rad - 2)..=(rad + 2) { let dd = (x.to_double() * x.to_double() + (y - cy + 36).to_double() * (y - cy + 36).to_double()).sqrt() / r0; if dd > 1.1 { continue }; let n = 0.5 + 0.5 * @math.sin((x.to_double() * 0.7 + y.to_double() * 0.9 + phase * 12.0) * 2.0) * @math.cos(y.to_double() * 0.6 - phase * 8.0); let band = (n - 0.5).abs() < 0.05 + 0.05 * pulse; let heat = @math.pow(1.0 - dd, 2.0) + pulse * 0.45; let m = if dd > 1.0 { 2 } else if dd > 0.9 { if y < 38 && x < 5 { 6 } else { 4 } } else if band { if heat > 0.5 { 7 } else if heat > 0.2 { 6 } else { 5 } } else if heat > 0.7 { 6 } else if heat > 0.42 { 5 } else if heat > 0.2 { 3 } else if n > 0.5 { 2 } else { 1 }; vfx_scifi_paint(field, palette, cx + x, vfx_scifi_cy(y - 36), m, if m >= 5 { 4 } else { 3 }, if m >= 6 { 35 } else { 0 }) } }
  let f = (t * 15.0).to_int()
  for i in 0..<3 { let a = i.to_double() * vfx_scifi_tau() / 3.0 + f.to_double() * 0.7 + (vfx_scifi_rand(f + i, seed + 5) - 0.5) * 0.8; vfx_scifi_bolt(field, palette, cx.to_double(), cy.to_double(), cx.to_double() + @math.cos(a) * r0 * 0.88, cy.to_double() + @math.sin(a) * r0 * 0.88, seed + f * 7 + i, 3, 6, 7, 1.0) }
  vfx_scifi_disc(field, palette, cx, cy, 1.8 + pulse * 2.0, 1.0, seed, 7, 4); vfx_scifi_ring(field, palette, cx, cy, 3.0 + pulse * 2.0, 0.9, seed, 6, 3)
  for rg in [(17.0, 1.15, 1.0), (19.0, -0.9, -2.0)] { let (rr, tilt, turns) = rg; let spin = turns * phase * vfx_scifi_tau() + (if turns < 0.0 { 1.0 } else { 0.0 }); let bead = phase * vfx_scifi_tau() * 3.0; for front in [false, true] { let n = (rr * 9.0).to_int(); for i in 0..<n { let a = i.to_double() * vfx_scifi_tau() / n.to_double(); let x = rr * @math.cos(a); let z0 = rr * @math.sin(a); let yy = -z0 * @math.sin(tilt); let z = z0 * @math.cos(tilt); let xx = x * @math.cos(spin) + z * @math.sin(spin); let zz = -x * @math.sin(spin) + z * @math.cos(spin); if (zz >= 0.0) != front { continue }; let u = (a - bead) % vfx_scifi_tau() / vfx_scifi_tau(); let head = u < 0.0 || u > 0.9; vfx_scifi_paint(field, palette, cx + xx.to_int(), cy + yy.to_int(), if head { 7 } else if !front { 3 } else if zz > 0.5 * rr || pulse > 0.6 { 6 } else { 5 }, 3, 25) } } }
  for i in 0..<6 { let a = i.to_double() * vfx_scifi_tau() / 6.0 + 0.5235987755982988; let x = cx + (@math.sin(a) * 24.0).to_int(); if @math.cos(a) < 0.0 { continue }; for y in (-62)..<(-9) { vfx_scifi_paint(field, palette, x - 1, vfx_scifi_cy(y), if pulse > 0.5 { 6 } else { 5 }, 4, 40); vfx_scifi_paint(field, palette, x, vfx_scifi_cy(y), 3, 3, 15); vfx_scifi_paint(field, palette, x + 1, vfx_scifi_cy(y), 1, 2, 0) } }
  vfx_scifi_hoop(field, palette, cx, vfx_scifi_cy(-64), 24, true, pulse); vfx_scifi_hoop(field, palette, cx, vfx_scifi_cy(-9), 24, true, pulse)
  for y in (-71)..=(-64) { for x in (-15)..=15 { let dd = (x.to_double() / 14.5) * (x.to_double() / 14.5) + ((y.to_double() + 64.0) / 6.5) * ((y.to_double() + 64.0) / 6.5); if dd <= 1.0 { let m = if dd > 0.8 { 0 } else if -x.to_double() * 0.05 - (y.to_double() + 64.0) * 0.12 > 0.55 { 5 } else if -x.to_double() * 0.05 - (y.to_double() + 64.0) * 0.12 > 0.3 { 4 } else { 3 }; vfx_scifi_paint(field, palette, cx + x, vfx_scifi_cy(y), m, 3, 10) } } }
  vfx_scifi_paint(field, palette, cx, vfx_scifi_cy(-71), if pulse > 0.4 { 7 } else { 5 }, 4, 80)
  for entry in beats { let (b, _, strong) = entry; if !strong { continue }; let a = vfx_scifi_since(t, b, d); if a > 0.45 { continue }; let q = a / 0.45; let r = 11.0 + 34.0 * vfx_scifi_out3(q); vfx_scifi_ring(field, palette, cx, cy, r, vfx_scifi_max((3.0 * (1.0 - q)), 1.0) / 3.0, seed + b.to_int(), if q < 0.25 { 7 } else if q < 0.5 { 6 } else { 5 }, 4) }
  for i in 0..<24 { let life = vfx_scifi_since(t, vfx_scifi_rand(i, seed + 101) * d, d); if life > 0.65 { continue }; let a = vfx_scifi_rand(i, seed + 102) * vfx_scifi_tau(); let r = 10.0 + life * (30.0 + vfx_scifi_rand(i, seed + 103) * 40.0); vfx_scifi_paint(field, palette, cx + (@math.cos(a) * r).to_int(), cy + (@math.sin(a) * r).to_int(), if (t * 30.0).to_int() % 4 == 0 { 7 } else { 5 }, 3, 25) }
  vfx_light(field, cx, cy, 46, 50 + (pulse * 90.0).to_int()); vfx_light(field, cx, cy, 9, 90 + (pulse * 100.0).to_int())
}
fn vfx_scifi_shield(field : CreatureField, palette : FixedArray[FixedArray[Int32]], t : Double, phase : Double, seed : Int32) -> Unit {
  let d = 2.4; let cx = 80; let cy = vfx_scifi_cy(-4); let r = 44
  let shots = [(0.42, 0.66, 0.62, true), (1.5, 0.95, 0.26, false)]
  for near in [false, true] { for y in (-r)..=8 { for x in (-r)..=r { let u = (x.to_double() + 0.5) / r.to_double(); let vy = -(y.to_double() + 0.5) / r.to_double(); let q = u * u + vy * vy; if q > 1.0 { continue }; let vz = (1.0 - q).sqrt(); let yy = vy * 0.9915 + (if near { 1.0 } else { -1.0 }) * vz * 0.13; if yy < 0.0 { continue }; let zz = -vy * 0.13 + (if near { 1.0 } else { -1.0 }) * vz * 0.9915; let lon = @math.atan2(u, zz); let lat = @math.asin(vfx_scifi_min(yy, 1.0)); let gx = lon * 6.3; let gy = lat * 6.3 * 1.12; let fq = 1.7320508075688772 / 3.0 * gx - gy / 3.0; let fr = 2.0 / 3.0 * gy; let iq = fq.to_int(); let ir = fr.to_int(); let hx = 1.7320508075688772 * (iq.to_double() + ir.to_double() / 2.0); let hy = 1.5 * ir.to_double(); let dx = gx - hx; let dy = gy - hy; let ax = dx.abs(); let e = vfx_scifi_max(vfx_scifi_max(ax, (ax / 2.0 + dy * 0.8660254037844386).abs()), (ax / 2.0 - dy * 0.8660254037844386).abs()) / 0.8660254037844386; let seam = e > 0.93; let rim = 1.0 - vz; let mut hot = 0.0; let mut rp = 0.0
      for sh in shots { let (st, lon0, lat0, big) = sh; let age = vfx_scifi_since(t, st, d); if age >= 1.0 { continue }; let nx = @math.cos(lat0) * @math.sin(lon0); let ny = @math.sin(lat0); let nz = @math.cos(lat0) * @math.cos(lon0); let dot = vfx_clamp((u * nx + yy * ny + zz * nz), -1.0,  1.0); let dist = @math.acos(dot); let f = 0.06 + 3.1 * age; let k = (1.0 - age) * (if big { 1.0 } else { 0.7 }); rp = vfx_scifi_max(rp, @math.exp(-((dist - f) / 0.15) * ((dist - f) / 0.15)) * k); if dist < f { rp = vfx_scifi_max(rp, 0.22 * k * k * (1.0 - dist / f)) }; let hr = if big { 0.3 } else { 0.17 }; if age < 0.55 && dist < hr { hot = vfx_scifi_max(hot, if age < 0.07 && dist < hr * 0.75 { 2.0 } else { @math.pow(1.0 - age / 0.55, 1.5) * (1.1 - 0.6 * dist / hr) }) } }
      let sk = vfx_scifi_seg(phase, 0.72, 0.98); let scan_lat = -0.2 + sk * 2.0; let scan = @math.sin(sk * 3.141592653589793) * @math.exp(-((lat - scan_lat) / 0.09) * ((lat - scan_lat) / 0.09)); let ff = rim * rim
      if !near { if seam { vfx_scifi_paint(field, palette, cx + x, cy + y, if rp > 0.3 { 5 } else { 3 }, 3, 0) } else if vfx_scifi_rand(x * 17 + y, seed) < 0.12 + ff * 0.25 { vfx_scifi_paint(field, palette, cx + x, cy + y, 2, 2, 0) }; continue }
      if rim * r.to_double() < 1.15 { let lit = -u * 0.55 + yy * 0.85; vfx_scifi_paint(field, palette, cx + x, cy + y, if rp > 0.4 || lit > 0.8 { 7 } else if lit > 0.3 { 6 } else { 5 }, 4, 30); continue }
      if hot >= 2.0 { vfx_scifi_paint(field, palette, cx + x, cy + y, if seam { 6 } else { 7 }, 4, 80); continue }
      let ii = 0.12 + 0.5 * ff + 0.08 * @math.sin(lon * 2.3 + lat * 3.0 - phase * vfx_scifi_tau()) + 0.9 * scan + 1.3 * rp + hot; let m = if ii > 0.8 || rp > 0.55 { 7 } else if ii > 0.55 { 6 } else if ii > 0.36 { 5 } else { 4 }; vfx_scifi_paint(field, palette, cx + x, cy + y, m, if m >= 6 { 4 } else { 3 }, if m >= 6 { 40 } else if seam { 8 } else { 0 }) } } }
  for near in [false, true] { vfx_scifi_arc(field, palette, cx.to_double(), cy.to_double() + 4.0, r.to_double() + 1.0, 5.72, 0.0, vfx_scifi_tau(), near, 3, 3, 20); for i in 0..<10 { let a = i.to_double() * vfx_scifi_tau() / 10.0 + 0.31; if (@math.sin(a) >= 0.0) != near { continue }; let k = 0.5 + 0.5 * @math.cos(vfx_scifi_tau() * (2.0 * phase - i.to_double() / 10.0)); let x = cx + (@math.cos(a) * (r.to_double() - 0.5)).to_int(); let y = cy + 4 + (@math.sin(a) * r.to_double() * 0.13).to_int(); vfx_scifi_paint(field, palette, x - 1, y, 2, 2, 0); vfx_scifi_paint(field, palette, x + 1, y, 2, 2, 0); vfx_scifi_paint(field, palette, x, y, if k > 0.6 { 7 } else { 5 }, 4, 40) } }
  for sh in shots { let (st, lon, lat, big) = sh; let age = vfx_scifi_since(t, st, d); let nx = @math.cos(lat) * @math.sin(lon); let ny = @math.sin(lat); let nz = @math.cos(lat) * @math.cos(lon); let hx = cx + (nx * r.to_double()).to_int(); let hy = cy - ((ny * 0.9915 - nz * 0.13) * r.to_double()).to_int(); let tk = (t - (st - 0.1)) / 0.1
    if tk >= 0.0 && tk < 1.0 { let sx = 158.0; let sy = hy.to_double() - 12.0; let ll = ((sx - hx.to_double()) * (sx - hx.to_double()) + (sy - hy.to_double()) * (sy - hy.to_double())).sqrt(); for back in [16, 7, 2] { let d0 = ll * tk - back.to_double(); let d1 = ll * tk - (back - (if back == 16 { 9 } else if back == 7 { 5 } else { 2 })).to_double(); let x0 = sx + (hx.to_double() - sx) * vfx_scifi_max(d0, 0.0) / ll; let y0 = sy + (hy.to_double() - sy) * vfx_scifi_max(d0, 0.0) / ll; let x1 = sx + (hx.to_double() - sx) * vfx_scifi_max(d1, 0.0) / ll; let y1 = sy + (hy.to_double() - sy) * vfx_scifi_max(d1, 0.0) / ll; vfx_scifi_line(field, palette, x0.to_int(), y0.to_int(), x1.to_int(), y1.to_int(), if back == 16 { 3 } else if back == 7 { 1 } else { 7 }, 3, 70) }; vfx_light(field, hx, hy, 12, 140) }
    if big && age < 0.9 { let fade = 1.0 - vfx_scifi_sine((age - 0.35) / 0.55); let reach = vfx_scifi_seg(age, 0.0, 0.09); for i in 0..<5 { let a = i.to_double() * vfx_scifi_tau() / 5.0 + vfx_scifi_rand(i, seed + 120) * 0.6 - 0.3; let x1 = nx + @math.cos(a) * (0.42 + vfx_scifi_rand(i, seed + 121) * 0.38) / @math.cos(lat); let y1 = ny + @math.sin(a) * (0.42 + vfx_scifi_rand(i, seed + 122) * 0.38); let (xs, ys) = vfx_bolt_points(hx.to_double(), hy.to_double(), (cx + (x1 * r.to_double()).to_int()).to_double(), (cy - (y1 * r.to_double()).to_int()).to_double(), seed + i * 31); for j in 1..<xs.length() { if j.to_double() / xs.length().to_double() > reach { break }; vfx_scifi_line(field, palette, xs[j - 1].to_int(), ys[j - 1].to_int(), xs[j].to_int(), ys[j].to_int(), if age < 0.12 { 7 } else if age < 0.3 { 6 } else { 5 }, 4, (fade * 100.0).to_int()) } } }
    if age < 0.14 { let rr = (7.0 * (1.0 - age / 0.14) + 1.0) * (if big { 1.0 } else { 0.6 }); vfx_scifi_glint(field, palette, hx, hy, rr.to_int(), 6, 110) }; vfx_light(field, hx, hy, (if big { 56 } else { 30 }), ((1.0 - vfx_scifi_seg(age, 0.0, 0.45)) * 110.0).to_int()) }
  for i in 0..<30 { let age = vfx_scifi_since(t, 0.42 + vfx_scifi_rand(i, seed + 130) * 1.2, d); if age > 0.55 { continue }; let a = -0.9 + (vfx_scifi_rand(i, seed + 131) - 0.5) * 1.3; let x = cx + 12 + (@math.cos(a) * age * (60.0 + vfx_scifi_rand(i, seed + 132) * 100.0)).to_int(); let y = cy - 12 + (@math.sin(a) * age * (60.0 + vfx_scifi_rand(i, seed + 133) * 100.0)).to_int(); vfx_scifi_paint(field, palette, x, y, if (t * 30.0).to_int() % 3 == 0 { 7 } else { 5 }, 3, 30) }
  vfx_light(field, cx, cy - 18, 58, 35)
}
fn vfx_scifi_glitch(field : CreatureField, palette : FixedArray[FixedArray[Int32]], t : Double, seed : Int32) -> Unit {
  let f = (t * 30.0).to_int() % 72; let bursts = [(9, 16, 0.8), (33, 37, 0.5), (51, 62, 1.0)]; let mut k = 0.0
  for b in bursts { let (a, z, power) = b; if f >= a && f <= z { k = power } }
  let split = if k > 0.0 { ((1.0 + vfx_scifi_rand(f, seed + 1) * 3.0 * k).to_int()) * (if vfx_scifi_rand(f, seed + 2) < 0.5 { -1 } else { 1 }) } else { 0 }
  let ox = 68; let oy = 64; let roll = if k > 0.0 && vfx_scifi_rand(f, seed + 12) < 0.15 { -2 - (vfx_scifi_rand(f, seed + 13) * 2.0).to_int() } else { 0 }
  vfx_scifi_actor(field, palette, ox, oy + roll, 2, 2, 15, split, if k > 0.0 { (vfx_scifi_rand(f, seed + 6) * 12.0).to_int() - 6 } else { 0 }, f)
  for i in 0..<(if k > 0.0 { 2 + (vfx_scifi_rand(f, seed + 20) * 5.0 * k).to_int() } else { 0 }) { let w = 2 + (vfx_scifi_rand(f * 17 + i, seed + 21) * 9.0).to_int(); let h = 1 + (vfx_scifi_rand(f * 19 + i, seed + 22) * 3.0).to_int(); let x = ox - 6 + (vfx_scifi_rand(f * 23 + i, seed + 23) * 37.0).to_int(); let y = oy + (vfx_scifi_rand(f * 29 + i, seed + 24) * 46.0).to_int(); let m = [7, 2, 4, 5, 3][(vfx_scifi_rand(f * 31 + i, seed + 25) * 5.0).to_int()]; vfx_scifi_rect(field, palette, x, y, x + w - 1, y + h - 1, m, 3, 25) }
  for b in bursts { let (a, z, power) = b; let age = (f - a + 72) % 72; if age > z - a + 8 { continue }; for i in 0..<(10.0 * power).to_int() { let life = 4 + (vfx_scifi_rand(a * 41 + i, seed + 140) * 6.0).to_int(); let at = (vfx_scifi_rand(a * 43 + i, seed + 141) * (z - a + 1).to_double()).to_int(); let q = age - at; if q < 0 || q > life || (q > life / 2 && (q & 1) != 0) { continue }; let x = ox + (vfx_scifi_rand(a * 47 + i, seed + 142) * 25.0).to_int() + (if vfx_scifi_rand(a * 53 + i, seed + 143) < 0.5 { -1 } else { 1 }) * q * (1 + (vfx_scifi_rand(a * 59 + i, seed + 144) * 2.0).to_int()); vfx_scifi_paint(field, palette, x, oy + (vfx_scifi_rand(a * 61 + i, seed + 145) * 46.0).to_int() - q / 2, [7, 2, 4][i % 3], 3, 40) } }
  let bar = oy + ((vfx_scifi_phase(t) * 2.0 * 58.0) % 58.0).to_int() - 6
  vfx_scifi_line(field, palette, ox - 2, bar, ox + 27, bar, 4, 2, 15)
  if k > 0.0 { vfx_light(field, ox + 12, oy + 23, 30, 80); vfx_light(field, ox + 12 - split * 4, oy + 23, 18, 25); vfx_light(field, ox + 12 + split * 4, oy + 23, 18, 25) }
}
fn vfx_scifi_phase(t : Double) -> Double { (t % 2.4) / 2.4 }
fn vfx_scifi_holo(field : CreatureField, palette : FixedArray[FixedArray[Int32]], t : Double, phase : Double, seed : Int32) -> Unit {
  let cx = 80; let floor = vfx_scifi_floor(); let glitches = [(0.92, 0.12, 1.0), (2.55, 0.2, 1.4), (3.42, 0.06, 0.7)]; let mut gl = 0.0
  for g in glitches { let (a, len, k) = g; if t >= a && t < a + len { gl = vfx_scifi_max(gl, k) } }
  let frame = (t * 30.0).to_int(); let flick = gl > 0.0 && vfx_scifi_rand(frame, seed) < 0.5; let jolt = if gl > 0.0 { (if vfx_scifi_rand(frame, seed + 2) < 0.5 { -2 } else { 2 }) * gl.to_int() } else { 0 }; let cy = floor - 50 + (1.5 * @math.sin(phase * vfx_scifi_tau() * 2.0)).to_int(); let rad = 16
  for y in (-8)..=2 { for x in (-16)..=16 { let top = (x.to_double() / 15.0) * (x.to_double() / 15.0) + ((y.to_double() + 5.0) / 3.0) * ((y.to_double() + 5.0) / 3.0) <= 1.0; let side = x.abs() <= 15 && y > -5 && y <= 0; if !top && !side { continue }; let m = if top { if (x.to_double() / 15.0) * (x.to_double() / 15.0) + ((y.to_double() + 5.0) / 3.0) * ((y.to_double() + 5.0) / 3.0) > 0.8 { 0 } else if y < -6 { 5 } else { 3 } } else if x.abs() > 14 || y == 0 { 0 } else if y == -4 { 4 } else if x < -6 { 3 } else if x > 6 { 1 } else { 2 }; vfx_scifi_paint(field, palette, cx + x, floor + y, m, 3, 0) } }
  vfx_scifi_ellipse(field, palette, cx, floor - 6, 6, 2, 6, 4, 50)
  for i in 0..<4 { let k = 0.5 + 0.5 * @math.cos(vfx_scifi_tau() * (2.0 * phase - i.to_double() / 4.0)); vfx_scifi_paint(field, palette, cx - 9 + i * 6, floor - 2, if k > 0.7 { 6 } else { 3 }, 3, 30) }
  let top = cy + 20
  for y in top..<(floor - 6) { let v = (y.to_double() - (floor - 6).to_double()) / (top.to_double() - (floor - 6).to_double()); let w = 4.0 + 20.0 * v; let line = ((y.to_double() + t * 24.0) % 5.0 + 5.0) % 5.0 < 1.0; for x in (-w.to_int() - 1)..=(w.to_int() + 1) { let q = (x.to_double() + 0.5).abs() / w; if q > 1.0 || (flick && (y & 1) != 0) { continue }; let tear = if gl > 0.0 && (y + seed) % 11 < 2 { 3 } else { 0 }; if q > 1.0 - 1.0 / w { vfx_scifi_paint(field, palette, cx + x + tear, y, if v < 0.5 { 5 } else { 4 }, 3, 25) } else { vfx_scifi_dot(field, palette, (cx + x + tear).to_double(), y.to_double(), (0.05 + 0.12 * (1.0 - v)) * (1.0 - 0.6 * q * q) + (if line { 0.06 } else { 0.0 }), seed + x * 31 + y, if line { 5 } else { 4 }, 3, 0) } } }
  for i in 0..<56 { let a = i.to_double() * vfx_scifi_tau() / 56.0 - phase * vfx_scifi_tau(); if i % 7 >= 5 || (flick && (top & 1) != 0) { continue }; vfx_scifi_paint(field, palette, cx + jolt + (@math.cos(a) * 20.0).to_int(), top + (@math.sin(a) * 3.0).to_int(), if @math.sin(a) > 0.0 { 6 } else { 4 }, 3, 20) }
  let verts : Array[(Double, Double, Double)] = [(0.0, 1.45, 0.0), (0.0, -1.45, 0.0)]
  for i in 0..<6 { let a = i.to_double() * vfx_scifi_tau() / 6.0; verts.push((@math.cos(a) * 0.9, 0.12, @math.sin(a) * 0.9)) }
  let spin = phase * vfx_scifi_tau(); let tilt = 0.32; let pp : Array[(Double, Double, Double)] = []
  for v in verts { let (x, y, z) = v; let x1 = x * @math.cos(spin) + z * @math.sin(spin); let z1 = -x * @math.sin(spin) + z * @math.cos(spin); let y2 = y * @math.cos(tilt) - z1 * @math.sin(tilt); let z2 = y * @math.sin(tilt) + z1 * @math.cos(tilt); pp.push((cx.to_double() + jolt.to_double() + x1 * rad.to_double(), cy.to_double() - y2 * rad.to_double(), z2)) }
  let scan_y = cy.to_double() + 24.0 - (((phase * 2.0) % 1.0) / 0.8) * 48.0
  for i in 0..<6 { let j = (i + 1) % 6; for face in [(0, 2 + i, 2 + j), (1, 2 + j, 2 + i)] { let (a, b, c) = face; let (ax, ay, az) = pp[a]; let (bx, by, bz) = pp[b]; let (dx, dy, dz) = pp[c]; let nz = (bx - ax) * (dy - ay) - (by - ay) * (dx - ax); if nz >= 0.0 { continue }; let shade = vfx_scifi_clamp01(0.3 + 0.7 * ((az + bz + dz) / 3.0 + 0.5)); let pts = FixedArray::from_array([ax.to_int(), ay.to_int(), bx.to_int(), by.to_int(), dx.to_int(), dy.to_int()]); vfx_scifi_polygon(field, palette, pts, if (ay - scan_y).abs() < 2.0 { 6 } else if shade > 0.6 { 4 } else { 3 }, 3, 20); for yy in vfx_scifi_min_i(vfx_scifi_min_i(ay.to_int(), by.to_int()), dy.to_int())..=vfx_scifi_max_i(vfx_scifi_max_i(ay.to_int(), by.to_int()), dy.to_int()) { if yy % 3 == 0 && (scan_y - yy.to_double()).abs() >= 1.5 && !(flick && (yy & 1) != 0) { let span = vfx_scifi_max_i((rad.to_double() * 2.0 * (1.0 - (yy.to_double() - cy.to_double()).abs() / 30.0)).to_int(), 1); vfx_scifi_line(field, palette, cx - span, yy, cx + span, yy, if shade > 0.6 { 4 } else { 3 }, 2, 0) } } } }
  for i in 0..<6 { let j = (i + 1) % 6; for edge in [(0, 2 + i), (1, 2 + i), (2 + i, 2 + j)] { let (a, b) = edge; let (ax, ay, az) = pp[a]; let (bx, by, bz) = pp[b]; let z = (az + bz) / 2.0; let hot = (ay - scan_y).abs() < 1.5 || (by - scan_y).abs() < 1.5; for k in 0..<48 { let u = k.to_double() / 47.0; let x = ax + (bx - ax) * u; let y = ay + (by - ay) * u; if flick && ((y.to_int() & 1) != 0) { continue }; vfx_scifi_paint(field, palette, x.to_int(), y.to_int(), if z < -0.15 { if hot { 5 } else { 3 } } else if hot { 7 } else if z > 0.4 { 6 } else { 5 }, 3, 20) } } }
  for v in pp { let (x, y, z) = v; if z < -0.15 { continue }; vfx_scifi_paint(field, palette, x.to_int(), y.to_int(), 7, 4, 70) }
  for i in 0..<64 { let a = i.to_double() * vfx_scifi_tau() / 64.0 + phase * vfx_scifi_tau() * 2.0; if (i / 3) % 3 == 2 || (flick && (cy & 1) != 0) { continue }; vfx_scifi_paint(field, palette, cx + jolt + (@math.cos(a) * 25.0).to_int(), cy + 3 + (@math.sin(a) * 4.0).to_int(), if @math.sin(a) > 0.0 { if i % 9 == 0 { 7 } else { 5 } } else { 3 }, 3, 20) }
  vfx_light(field, cx + jolt, cy, 36, if flick { 50 } else { 100 }); vfx_light(field, cx, floor - 2, 24, 45)
}
fn vfx_scifi_jet(field : CreatureField, palette : FixedArray[FixedArray[Int32]], phase : Double, seed : Int32) -> Unit {
  let d = 2.0; let cx = 80; let floor = 82; let dy = (@math.sin(phase * vfx_scifi_tau() * 12.0) * 0.6).to_int(); let len = 26
  for side in [-1, 1] { let x = cx + side * 8; for i in 0..<26 { let born = vfx_scifi_rand(i, seed + side * 13) * d; let age = vfx_scifi_since(phase * d, born, d); if age > 1.6 { continue }; let life = if age < 0.4 { 0.22 + vfx_scifi_rand(i, seed + 21) * 0.18 } else { 1.0 }; let yy = (floor + 15).to_double() + age * (18.0 + vfx_scifi_rand(i, seed + 23) * 20.0); let xx = x.to_double() + @math.sin(age * 2.0 + i.to_double()) * (2.0 + age * 3.0); vfx_scifi_dot(field, palette, xx, yy, vfx_scifi_max((1.0 - age / life), 0.0), seed + i, if age < 0.25 { 6 } else if age < 0.5 { 4 } else { 2 }, 3, 0) }
    for y in 0..=30 { let v = y.to_double() / len.to_double(); let w = 3.4 - 2.8 * v + 1.4 * @math.sin(v * 3.141592653589793) * (if v < 1.0 { 1.0 } else { 0.0 }); let n = 0.5 + 0.5 * @math.sin(y.to_double() * 0.8 - phase * 40.0 + side.to_double()); for xx in (-7)..=7 { let q = xx.to_double().abs() / w + n * 0.45; if v > 1.15 || q > 1.2 { continue }; let heat = (1.0 - v) * 1.15 - q * 0.9 + n * 0.25; let m = if q > 0.95 { if heat > 0.2 { 3 } else { 2 } } else if heat > 0.82 { 7 } else if heat > 0.62 { 6 } else if heat > 0.42 { 5 } else if heat > 0.22 { 4 } else if heat > 0.02 { 3 } else { 2 }; vfx_scifi_paint(field, palette, x + xx, floor + dy + y, m, if m >= 5 { 4 } else { 3 }, if m >= 6 { 35 } else { 0 }) } }
    for i in 0..<3 { let y = dy + 5 + (i.to_double() * 6.5 + @math.sin(phase * vfx_scifi_tau() * 4.0 + i.to_double()) * 0.5).to_int(); let r = (2.2 - i.to_double() * 0.45 + 0.4 * @math.sin(phase * vfx_scifi_tau() * 8.0 + i.to_double() * 2.0)).to_int(); if y > dy + 19 || r < 1 { continue }; for yy in (-r)..=r { for xx in (-r)..=r { if (xx.abs() + yy.abs()) <= r { vfx_scifi_paint(field, palette, x + xx, floor + y + yy, if (xx.abs() + yy.abs()) < r { 7 } else if i == 0 { 6 } else { 5 }, 4, 55) } } } }
    vfx_light(field, x, floor + dy + 2, 9, 110); vfx_light(field, x, floor + dy + 12, 20, 65)
  }
  for side in [-1, 1] { let x = cx + side * 8; for y in (-24 + dy)..=(-3 + dy) { let u = (x + side * 5 - (x + side * 5)).to_double(); let top = -19 + dy; let v = if y < top { (y - top).to_double() / 4.5 } else { 0.0 }; let dd = u * u + v * v; if dd > 1.0 { continue }; let l = -u * 0.8 - v * 0.6; let m = if dd > 0.78 { 0 } else if (y - (-12 + dy)).abs() < 1 { 1 } else if l > 0.55 { 5 } else if l > 0.15 { 4 } else if l > -0.35 { 3 } else { 2 }; vfx_scifi_paint(field, palette, x - 5, vfx_scifi_cy(y), m, 3, 0); vfx_scifi_paint(field, palette, x + 5, vfx_scifi_cy(y), m, 3, 0) }
    for y in (-3)..=0 { let w = 2.0 + (y + 3).to_double() * 0.7; for xx in (-w.to_int() - 1)..=(w.to_int() + 1) { let inner = (xx.to_double() + 0.5).abs() < w - 1.2 && y >= -1; let m = if inner { if y == 0 { 6 } else { 4 } } else if (xx.to_double() + 0.5).abs() > w - 0.6 { 0 } else if xx < 0 { 3 } else { 1 }; vfx_scifi_paint(field, palette, x + xx, floor + y + dy, m, 3, 0) } }
  }
  for y in (-20 + dy)..=(-6 + dy) { vfx_scifi_paint(field, palette, cx - 1, vfx_scifi_cy(y), 1, 2, 0); vfx_scifi_paint(field, palette, cx, vfx_scifi_cy(y), 2, 2, 0); vfx_scifi_paint(field, palette, cx + 1, vfx_scifi_cy(y), 0, 0, 0) }
  vfx_scifi_paint(field, palette, cx, vfx_scifi_cy(-16 + dy), 5, 3, 50)
  for i in 0..<24 { let life = (phase * 3.0 + vfx_scifi_rand(i, seed + 150)) % 1.0; let x = cx + (vfx_scifi_rand(i, seed + 151) * 45.0).to_int() - 22; vfx_scifi_paint(field, palette, x, floor + dy + (life * 32.0).to_int(), if i % 3 == 0 { 7 } else { 4 }, 3, 20) }
  vfx_light(field, cx, 96, 34, 40); vfx_light(field, cx, 92, 30, 45)
}
fn vfx_scifi_dispatch_a(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, phase : Double, seed : Int32, variant : Int32) -> Unit {
  if variant == 0 { vfx_scifi_emp(field, palette, time, phase, seed) }
  else if variant == 1 { vfx_scifi_core(field, palette, time, phase, seed) }
  else if variant == 2 { vfx_scifi_shield(field, palette, time, phase, seed) }
  else if variant == 3 { vfx_scifi_glitch(field, palette, time, seed) }
  else if variant == 4 { vfx_scifi_holo(field, palette, time, phase, seed) }
  else { vfx_scifi_jet(field, palette, phase, seed) }
}
