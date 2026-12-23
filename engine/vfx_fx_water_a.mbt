///| Source-faithful water recipes, sampled from Pixelfx source space to 160x120.
priv struct VfxWaterView {
  sw : Int32
  sh : Int32
  ox : Int32
  oy : Int32
}

///|
fn vfx_water_view(sw : Int32, sh : Int32, ox : Int32, oy : Int32) -> VfxWaterView { { sw, sh, ox, oy } }

///|
fn vfx_water_wrap(x : Double) -> Double { x - x.floor() }

///|
fn vfx_water_wrap_mod(x : Double, m : Double) -> Double { x - (x / m).floor() * m }

///|
fn vfx_water_seg(x : Double, a : Double, b : Double) -> Double { vfx_clamp((x - a) / (b - a), 0.0, 1.0) }

///|
fn vfx_water_smooth(a : Double, b : Double, x : Double) -> Double { let u = vfx_water_seg(x, a, b); u * u * (3.0 - 2.0 * u) }

///|
fn vfx_water_out_cubic(x : Double) -> Double { 1.0 - @math.pow(1.0 - vfx_clamp(x, 0.0, 1.0), 3.0) }

///|
fn vfx_water_in_quad(x : Double) -> Double { let u = vfx_clamp(x, 0.0, 1.0); u * u }

///|
fn vfx_water_round(x : Double) -> Int32 { if x < 0.0 { (x - 0.5).to_int() } else { (x + 0.5).to_int() } }

///|
fn vfx_water_clamp_i(value : Int32, low : Int32, high : Int32) -> Int32 { if value < low { low } else if value > high { high } else { value } }

///|
fn vfx_water_rand(a : Int32, b : Int32, c : Int32) -> Double { vfx_hash(a + b * 131, c) }

///|
fn vfx_water_rand4(a : Int32, b : Int32, c : Int32, d : Int32) -> Double { vfx_hash(a + b * 131 + c * 6571, d) }

///|
fn vfx_water_noise(x : Double, seed : Int32) -> Double {
  let i = x.floor().to_int(); let f = x - i.to_double(); let u = f * f * (3.0 - 2.0 * f)
  let a = vfx_hash(i, seed); let b = vfx_hash(i + 1, seed)
  (a + (b - a) * u) * 2.0 - 1.0
}

///|
fn vfx_water_noise2(x : Double, y : Double, seed : Int32) -> Double {
  let ix = x.floor().to_int(); let iy = y.floor().to_int(); let fx = x - ix.to_double(); let fy = y - iy.to_double()
  let ux = fx * fx * (3.0 - 2.0 * fx); let uy = fy * fy * (3.0 - 2.0 * fy)
  let a = vfx_hash(ix + iy * 131, seed); let b = vfx_hash(ix + 1 + iy * 131, seed)
  let c = vfx_hash(ix + (iy + 1) * 131, seed); let d = vfx_hash(ix + 1 + (iy + 1) * 131, seed)
  let top = a + (b - a) * ux
  (top + ((c + (d - c) * ux) - top) * uy) * 2.0 - 1.0
}

///|
fn vfx_water_tile(x : Double, y : Double, px : Int32, py : Int32, seed : Int32) -> Double {
  let ix = x.floor().to_int(); let iy = y.floor().to_int(); let fx = x - ix.to_double(); let fy = y - iy.to_double()
  let ux = fx * fx * (3.0 - 2.0 * fx); let uy = fy * fy * (3.0 - 2.0 * fy)
  let x0 = if px > 0 { ((ix % px) + px) % px } else { ix }; let x1 = if px > 0 { (((ix + 1) % px) + px) % px } else { ix + 1 }
  let y0 = if py > 0 { ((iy % py) + py) % py } else { iy }; let y1 = if py > 0 { (((iy + 1) % py) + py) % py } else { iy + 1 }
  let a = vfx_hash(x0 + y0 * 131, seed); let b = vfx_hash(x1 + y0 * 131, seed)
  let c = vfx_hash(x0 + y1 * 131, seed); let d = vfx_hash(x1 + y1 * 131, seed)
  let top = a + (b - a) * ux
  (top + ((c + (d - c) * ux) - top) * uy) * 2.0 - 1.0
}

///|
fn vfx_water_xy(v : VfxWaterView, x : Double, y : Double) -> (Int32, Int32) {
  (vfx_water_round((x.floor().to_int() + v.ox).to_double() * vfx_target_w().to_double() / v.sw.to_double()), vfx_water_round((y.floor().to_int() + v.oy).to_double() * vfx_target_h().to_double() / v.sh.to_double()))
}

///|
fn vfx_water_each(field : CreatureField, v : VfxWaterView, x0 : Double, y0 : Double, x1 : Double, y1 : Double, draw : (Double, Double, Int32, Int32) -> Unit) -> Unit {
  let tw = field.width.to_double()
  let th = field.height.to_double()
  let ax = (if 0 > (((x0 + v.ox.to_double()) * tw / v.sw.to_double()).floor().to_int()) { 0 } else { ((x0 + v.ox.to_double()) * tw / v.sw.to_double()).floor().to_int() })
  let bx = (if field.width - 1 < (((x1 + v.ox.to_double()) * tw / v.sw.to_double()).ceil().to_int()) { field.width - 1 } else { ((x1 + v.ox.to_double()) * tw / v.sw.to_double()).ceil().to_int() })
  let ay = (if 0 > (((y0 + v.oy.to_double()) * th / v.sh.to_double()).floor().to_int()) { 0 } else { ((y0 + v.oy.to_double()) * th / v.sh.to_double()).floor().to_int() })
  let by = (if field.height - 1 < (((y1 + v.oy.to_double()) * th / v.sh.to_double()).ceil().to_int()) { field.height - 1 } else { ((y1 + v.oy.to_double()) * th / v.sh.to_double()).ceil().to_int() })
  let (xs, ys) = vfx_sample_grid(field, v.sw, v.sh, v.ox, v.oy)
  for sy in (ay)..=(by) {
    let y = ys[sy]
    for sx in (ax)..=(bx) {
      let x = xs[sx]
      draw(x, y, sx, sy)
    }
  }
}

///|

let g_vfx_water_stops : FixedArray[Int32] = FixedArray::from_array([0, 1, 1, 2, 2, 3, 3, 4, 4])
let g_vfx_water_stone_stops : FixedArray[Int32] = FixedArray::from_array([0, 1, 2, 2, 3, 4, 4, 4, 4])
let g_vfx_water_geyser_levels : FixedArray[Int32] = FixedArray::from_array([7, 6, 5, 4, 3])
let g_vfx_water_jet_levels : FixedArray[Int32] = FixedArray::from_array([7, 6, 5, 4])
let g_vfx_water_rain_ages : FixedArray[Double] = FixedArray::make(8, 0.0)
let g_vfx_water_rain_qx : FixedArray[Double] = FixedArray::make(8, 0.0)
let g_vfx_water_rain_qz : FixedArray[Double] = FixedArray::make(8, 0.0)
let g_vfx_water_rain_radii : FixedArray[Double] = FixedArray::make(8, 0.0)
let g_vfx_water_rain_powers : FixedArray[Double] = FixedArray::make(8, 0.0)
let g_vfx_water_rain_widths : FixedArray[Double] = FixedArray::make(8, 0.0)
let g_vfx_water_ripple_ages : FixedArray[Double] = FixedArray::make(4, 0.0)
let g_vfx_water_ripple_radii : FixedArray[Double] = FixedArray::make(4, 0.0)
let g_vfx_water_ripple_powers : FixedArray[Double] = FixedArray::make(4, 0.0)
let g_vfx_water_ripple_widths : FixedArray[Double] = FixedArray::make(4, 0.0)
let g_vfx_water_bubble_rocks : FixedArray[(Double, Double, Double)] = FixedArray::from_array([(-9.0, -1.5, 2.4), (-4.0, -1.0, 1.8), (3.5, -1.2, 2.2), (9.0, -1.4, 2.6), (0.0, -0.6, 1.4), (-12.5, -0.8, 1.6)])
let g_vfx_water_geyser_events : FixedArray[(Double, Double)] = FixedArray::from_array([(0.46, 7.0), (0.72, 12.0), (0.92, 9.0), (1.04, 15.0), (3.45, 15.0), (3.85, 8.0)])
let g_vfx_water_drip_pairs : FixedArray[(Double, Double)] = FixedArray::from_array([(-26.0, 70.0), (24.0, 64.0), (-6.0, 90.0)])

///|
priv struct VfxWaterColumnScratch {
  mut width : Int32
  mut a : FixedArray[Double]
  mut b : FixedArray[Double]
  mut c : FixedArray[Double]
  mut d : FixedArray[Double]
  mut e : FixedArray[Double]
  mut f : FixedArray[Double]
  mut g : FixedArray[Double]
  mut h : FixedArray[Double]
  mut active : FixedArray[Bool]
}

///|
let g_vfx_water_columns : VfxWaterColumnScratch = {
  width: 0,
  a: FixedArray::make(0, 0.0),
  b: FixedArray::make(0, 0.0),
  c: FixedArray::make(0, 0.0),
  d: FixedArray::make(0, 0.0),
  e: FixedArray::make(0, 0.0),
  f: FixedArray::make(0, 0.0),
  g: FixedArray::make(0, 0.0),
  h: FixedArray::make(0, 0.0),
  active: FixedArray::make(0, false),
}

///|
fn vfx_water_columns(field : CreatureField) -> VfxWaterColumnScratch {
  let columns = g_vfx_water_columns
  if columns.width != field.width {
    columns.width = field.width
    columns.a = FixedArray::make(field.width, 0.0)
    columns.b = FixedArray::make(field.width, 0.0)
    columns.c = FixedArray::make(field.width, 0.0)
    columns.d = FixedArray::make(field.width, 0.0)
    columns.e = FixedArray::make(field.width, 0.0)
    columns.f = FixedArray::make(field.width, 0.0)
    columns.g = FixedArray::make(field.width, 0.0)
    columns.h = FixedArray::make(field.width, 0.0)
    columns.active = FixedArray::make(field.width, false)
  }
  columns
}

///|
fn vfx_water_stop(i : Int32) -> Int32 {
  if i >= 0 && i < 9 { g_vfx_water_stops[i] }
  else { vfx_water_clamp_i(vfx_water_round(i.to_double() * 4.0 / 7.0), 0, 4) }
}

///|
fn vfx_water_stone_stop(i : Int32) -> Int32 {
  if i >= 0 && i < 9 { g_vfx_water_stone_stops[i] }
  else { vfx_water_clamp_i(vfx_water_round(i.to_double() * 4.0 / 5.0), 0, 4) }
}

///|
fn vfx_water_dot(field : CreatureField, palette : FixedArray[FixedArray[Int32]], v : VfxWaterView, x : Double, y : Double, material : Int32, stop : Int32, alpha : Double, seed : Int32, light : Int32) -> Unit {
  if !vfx_hd_target() {
    let (sx, sy) = vfx_water_xy(v, x, y); vfx_paint_dither(field, palette, sx, sy, material, stop, alpha, seed, light)
    return
  }
  let tx = vfx_water_round((x.floor().to_int() + v.ox).to_double() * VFX_WIDTH.to_double() / v.sw.to_double())
  let ty = vfx_water_round((y.floor().to_int() + v.oy).to_double() * VFX_HEIGHT.to_double() / v.sh.to_double())
  vfx_paint_dither_block_hd(field, palette, tx, ty, material, stop, alpha, light)
}

///|
fn vfx_water_line(field : CreatureField, palette : FixedArray[FixedArray[Int32]], v : VfxWaterView, x0 : Double, y0 : Double, x1 : Double, y1 : Double, material : Int32, stop : Int32, light : Int32) -> Unit {
  if !vfx_hd_target() {
    let (ax, ay) = vfx_water_xy(v, x0, y0); let (bx, by) = vfx_water_xy(v, x1, y1); vfx_line(field, palette, ax, ay, bx, by, material, stop, light)
    return
  }
  let ax = vfx_water_round((x0.floor().to_int() + v.ox).to_double() * VFX_WIDTH.to_double() / v.sw.to_double())
  let ay = vfx_water_round((y0.floor().to_int() + v.oy).to_double() * VFX_HEIGHT.to_double() / v.sh.to_double())
  let bx = vfx_water_round((x1.floor().to_int() + v.ox).to_double() * VFX_WIDTH.to_double() / v.sw.to_double())
  let by = vfx_water_round((y1.floor().to_int() + v.oy).to_double() * VFX_HEIGHT.to_double() / v.sh.to_double())
  vfx_paint_line_hd(field, palette, ax, ay, bx, by, material, stop, light)
}

///|
fn vfx_water_disc(field : CreatureField, palette : FixedArray[FixedArray[Int32]], v : VfxWaterView, cx : Double, cy : Double, radius : Double, coverage : Double, seed : Int32, material : Int32, stop : Int32, light : Int32) -> Unit {
  if radius < 0.5 { vfx_water_dot(field, palette, v, cx, cy, material, stop, coverage, seed, light); return }
  let r2 = radius * radius
  vfx_water_each(field, v, cx - radius, cy - radius, cx + radius, cy + radius, fn(x, y, sx, sy) -> Unit {
    let dx = x - cx; let dy = y - cy; if dx * dx + dy * dy <= r2 { vfx_paint_dither(field, palette, sx, sy, material, stop, coverage, sx * 71 + sy * 37 + seed, light) }
  })
}

///|


fn vfx_water_cycle(t : Double, period : Double, count : Int32, seed : Int32, life0 : Double, life1 : Double, emit : (Double, Double, Int32) -> Unit) -> Unit {
  for i in (0)..<(count) { let born = vfx_water_rand(i, seed, 911) * period; let life = life0 + (life1 - life0) * vfx_water_rand(i, seed, 917); let age = vfx_water_wrap_mod(t - born, period); if age < life { emit(age, life, i) } }
}

///|
fn vfx_water_bead(field : CreatureField, palette : FixedArray[FixedArray[Int32]], v : VfxWaterView, x : Double, y : Double, vx : Double, vy : Double, size : Int32, alpha : Double) -> Unit {
  let speed = (vx * vx + vy * vy).sqrt(); let sp = if speed < 0.001 { 1.0 } else { speed }; let ux = vx / sp; let uy = vy / sp; let tail = (if 5.0 < sp * 0.011 { 5.0 } else { sp * 0.011 })
  if tail >= 1.0 { let c = if tail < 2.0 { 2 } else if size > 1 { 5 } else { 4 }; vfx_water_line(field, palette, v, x - ux * (tail + 1.0), y - uy * (tail + 1.0), x - ux * 1.2, y - uy * 1.2, 0, vfx_water_stop(c), 0) }
  if size >= 3 {
    vfx_water_disc(field, palette, v, x, y, 1.75, alpha, 1, 0, vfx_water_stop(4), 0); vfx_water_disc(field, palette, v, x - 0.25, y - 0.25, 1.15, alpha, 2, 0, vfx_water_stop(6), 0); vfx_water_dot(field, palette, v, x - 0.7, y - 0.7, 0, 4, alpha, 3, 40)
  } else if size >= 2 {
    let (sx, sy) = vfx_water_xy(v, x, y); vfx_paint(field, palette, sx, sy, 0, 4, 35); vfx_paint(field, palette, sx + 1, sy, 0, vfx_water_stop(6), 15); vfx_paint(field, palette, sx, sy + 1, 0, vfx_water_stop(5), 8); vfx_paint(field, palette, sx + 1, sy + 1, 0, vfx_water_stop(4), 0)
  } else { vfx_water_dot(field, palette, v, x, y, 0, vfx_water_stop(if sp > 160.0 { 6 } else { 5 }), alpha, 4, 10) }
}

///|
fn vfx_water_ring(field : CreatureField, palette : FixedArray[FixedArray[Int32]], v : VfxWaterView, cx : Double, cy : Double, radius : Double, sy : Double, strength : Double, seed : Int32, crests : Int32, gap : Double, half : Int32, hot : Bool, glint : Double, wob : Double) -> Unit {
  if strength <= 0.02 || radius < 0.5 { return }
  let seed_13 = seed.to_double() * 13.1; let seed_7 = seed.to_double() * 7.7; let seed_wob = seed.to_double() * 1.9
  for j in (0)..<(crests) {
    let j_d = j.to_double(); let j_noise = j_d * 5.3
    let rr = radius - j.to_double() * gap; if rr < 0.6 { break }
    let kj = strength * (1.0 - j_d * 0.42); let circ = rr * 6.283185307179586 * 1.3; let m = (if 6 > circ.ceil().to_int() { 6 } else { circ.ceil().to_int() }); let need = 1.15 - 2.3 * (if 1.0 < kj * 1.25 { 1.0 } else { kj * 1.25 })
    for i in (0)..<(m) {
      let a = i.to_double() * 6.283185307179586 / m.to_double(); let s = @math.sin(a); let near = s > 0.0
      if (half > 0 && !near) || (half < 0 && near) { continue }
      let n = vfx_water_noise(a * 4.7 + seed_13 + j_noise, seed) * 0.65 + vfx_water_noise(a * 11.3 + seed_7, seed + 3) * 0.35
      if n < need { continue }
      let lit = kj * (if near { 1.0 } else { 0.7 }) * (0.88 - 0.12 * @math.cos(a)); let ci = if hot && near && j == 0 { 7 } else if lit > 0.7 { 6 } else if lit > 0.38 { 5 } else { 4 }
      let ra = if wob != 0.0 { rr + wob * vfx_water_noise(a * 2.6 + seed_wob + j_d, seed + 11) } else { rr }
      let x = cx + @math.cos(a) * ra; let y = cy + s * ra * sy; vfx_water_dot(field, palette, v, x, y, 0, vfx_water_stop(ci), 1.0, seed + i, 0)
      if j == 0 { let (sx, sy2) = vfx_water_xy(v, x, y); vfx_light(field, sx, sy2, 2, (lit * 90.0).to_int()) }
    }
  }
  if glint > 0.0 && half >= 0 { let x = cx + @math.cos(2.05) * radius; let y = cy + @math.sin(2.05) * radius * sy; vfx_water_dot(field, palette, v, x, y, 0, 4, 1.0, seed, 0); let (sx, sy2) = vfx_water_xy(v, x, y); vfx_light(field, sx, sy2, 3 + (glint * 2.0).to_int(), (glint * 100.0).to_int()) }
}

///|
fn vfx_water_billow(field : CreatureField, palette : FixedArray[FixedArray[Int32]], v : VfxWaterView, x : Double, y : Double, radius : Double, alpha : Double) -> Unit {
  if radius < 0.9 { vfx_water_dot(field, palette, v, x, y, 0, vfx_water_stop(6), alpha, 1, 0); return }
  vfx_water_disc(field, palette, v, x + radius * 0.12, y + radius * 0.2, radius, alpha, 2, 0, vfx_water_stop(4), 0)
  vfx_water_disc(field, palette, v, x, y, radius * 0.84, alpha, 3, 0, vfx_water_stop(6), 0)
  if radius > 1.6 { vfx_water_disc(field, palette, v, x - radius * 0.3, y - radius * 0.32, radius * 0.46, alpha, 4, 0, 4, 25) }
}

///|
fn vfx_water_lace(field : CreatureField, palette : FixedArray[FixedArray[Int32]], v : VfxWaterView, cx : Double, cy : Double, rx : Double, ry : Double, strength : Double, t : Double, seed : Int32) -> Unit {
  if strength <= 0.01 || rx < 1.0 { return }; let sy = ry / rx; let seed_a = seed.to_double() * 7.13; let seed_b = seed.to_double() * 3.1
  vfx_water_each(field, v, cx - rx, cy - ry, cx + rx, cy + ry, fn(x, y, sx, sy2) -> Unit {
    let dx = (x - cx) / rx; let dy = (y - cy) / ry; let d = dx * dx + dy * dy; if d > 1.0 { return }
    let u = (x - cx) * 0.36; let vv = ((y - cy) / sy) * 0.36
    let n = vfx_water_noise2(u + seed_a, vv - t * 0.35, seed); let m = vfx_water_noise2(u * 2.2 - t * 0.3, vv * 2.2 + seed_b, seed + 9)
    let net = 1.0 - n.abs() * 4.6 + m * 0.3; let need = 1.02 - strength * (1.15 - d * 0.9)
    if net >= need { vfx_paint(field, palette, sx, sy2, 0, if net > need + 0.4 { 4 } else { vfx_water_stop(6) }, if net > need + 0.4 { 45 } else { 15 }) }
  })
}

///|
fn vfx_water_bubbles(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, phase : Double, seed : Int32) -> Unit {
  let v = vfx_water_view(104, 112, 52, 104); let tau = 6.283185307179586; let ph = phase
  let columns = vfx_water_columns(field); let (xs, ys) = vfx_sample_grid(field, v.sw, v.sh, v.ox, v.oy); let _ = ys
  for sx in (0)..<(field.width) { let x = xs[sx]; columns.a[sx] = -92.0 + @math.sin(x * 0.13 + ph * tau * 2.0) * 1.1 + @math.sin(x * 0.051 - ph * tau) * 1.3; columns.b[sx] = 1.0 - vfx_water_smooth(34.0, 48.0, x.abs()) }
  vfx_water_each(field, v, -48.0, -94.0, 48.0, 0.0, fn(x, y, sx, sy) -> Unit {
    let surface = columns.a[sx]; if y < surface { return }
    let edge = columns.b[sx]; let depth = (y + 92.0) / 92.0; let alpha = (0.22 + 0.22 * depth) * edge
    let u = x + (y + 92.0) * 0.32; let s = (if 0.0 > (@math.sin(u * 0.16 + ph * tau) * 0.6 + @math.sin(u * 0.07 - ph * tau + 1.0) * 0.4 - 0.35) / 0.65 { 0.0 } else { (@math.sin(u * 0.16 + ph * tau) * 0.6 + @math.sin(u * 0.07 - ph * tau + 1.0) * 0.4 - 0.35) / 0.65 })
    vfx_paint_dither(field, palette, sx, sy, 0, 1, alpha, sx * 71 + sy * 37, ((s * (1.0 - depth * 0.7) * edge) * 50.0).to_int())
  })
  for i in (0)..<(26) { let x = -42.0 + vfx_water_rand(i, seed + 7, 1) * 84.0 + @math.sin(ph * tau + vfx_water_rand(i, seed + 7, 2) * tau) * 3.0; let y = -86.0 + vfx_water_wrap_mod(vfx_water_rand(i, seed + 7, 3) * 86.0 + ph * 86.0, 86.0); let u = x + (y + 92.0) * 0.32; let s = (if 0.0 > (@math.sin(u * 0.16 + ph * tau) * 0.6 + @math.sin(u * 0.07 - ph * tau + 1.0) * 0.4 - 0.35) / 0.65 { 0.0 } else { (@math.sin(u * 0.16 + ph * tau) * 0.6 + @math.sin(u * 0.07 - ph * tau + 1.0) * 0.4 - 0.35) / 0.65 }); let tw = @math.sin(ph * tau * 3.0 + vfx_water_rand(i, seed + 7, 4) * tau); if tw >= -0.3 || s >= 0.2 { vfx_water_dot(field, palette, v, x, y, 0, if s > 0.4 { 4 } else if tw > 0.6 { vfx_water_stop(5) } else { vfx_water_stop(4) }, 1.0, seed + i, if s > 0.4 { 30 } else { 0 }) } }
  vfx_water_cycle(time, 4.0, 46, seed, 2.2, 3.4, fn(age, _life, i) -> Unit {
    let m = if i % 3 == 0 { -5.0 } else if i % 3 == 1 { 1.0 } else { 6.0 }; let r0 = if vfx_water_rand(i, seed, 1) < 0.7 { 0.5 + vfx_water_rand(i, seed, 2) * 0.9 } else { 1.6 + vfx_water_rand(i, seed, 3) }; let vy = 30.0 + 9.0 * r0 + (vfx_water_rand(i, seed, 4) * 8.0 - 4.0)
    let wf = 3.0 + vfx_water_rand(i, seed, 5) * 3.0; let wa = 0.8 + r0 * 1.2; let ph0 = vfx_water_rand(i, seed, 6) * tau; let drift = vfx_water_rand(i, seed, 7) * 8.0 - 4.0
    let y = -2.0 - vy * age; let k = vfx_clamp(-y / 92.0, 0.0, 1.0); let x = m + drift * k + @math.sin(age * wf + ph0) * wa * k; let r = r0 * (1.0 + 0.45 * k); let q = 0.12 * @math.sin(age * wf * 2.0 + ph0) * (if 1.0 < r0 / 2.0 { 1.0 } else { r0 / 2.0 }); let surface = -92.0 + @math.sin(x * 0.13 + ph * tau * 2.0) * 1.1 + @math.sin(x * 0.051 - ph * tau) * 1.3
    let u = x + (y + 92.0) * 0.32; let s = (if 0.0 > (@math.sin(u * 0.16 + ph * tau) * 0.6 + @math.sin(u * 0.07 - ph * tau + 1.0) * 0.4 - 0.35) / 0.65 { 0.0 } else { (@math.sin(u * 0.16 + ph * tau) * 0.6 + @math.sin(u * 0.07 - ph * tau + 1.0) * 0.4 - 0.35) / 0.65 })
    if y > surface + r {
      if r < 0.9 { vfx_water_dot(field, palette, v, x, y, 0, if s > 0.3 { 4 } else { vfx_water_stop(5) }, 1.0, seed + i, 0) } else if r < 1.5 { let (sx, sy) = vfx_water_xy(v, x, y); vfx_paint(field, palette, sx, sy, 0, 4, 35); vfx_paint(field, palette, sx + 1, sy, 0, vfx_water_stop(6), 15); vfx_paint(field, palette, sx, sy + 1, 0, vfx_water_stop(5), 8); vfx_paint(field, palette, sx + 1, sy + 1, 0, vfx_water_stop(4), 0) } else {
        let rx = r * (1.0 + q); let ry = r * (1.0 - q)
        vfx_water_each(field, v, x - rx - 1.0, y - ry - 1.0, x + rx + 1.0, y + ry + 1.0, fn(px, py, sx, sy) -> Unit { let dx = (px - x) / rx; let dy = (py - y) / ry; let d = (dx * dx + dy * dy).sqrt() * r; if d <= r + 0.5 { let l = (-dx - dy) / 1.4142135623730951 / (if 0.01 > d / r { 0.01 } else { d / r }); if d > r - 0.6 { vfx_paint(field, palette, sx, sy, 0, if l > 0.45 { vfx_water_stop(6) } else if l < -0.55 { vfx_water_stop(3) } else { vfx_water_stop(4) }, if l > 0.45 { 25 } else { 0 }) } else { vfx_paint_dither(field, palette, sx, sy, 0, vfx_water_stop(5), 0.16 + 0.2 * s, sx * 71 + sy * 37, 0) } } })
        vfx_water_dot(field, palette, v, x - rx * 0.45, y - ry * 0.45, 0, 4, 1.0, seed + i, 55); if r >= 2.5 { vfx_water_dot(field, palette, v, x - rx * 0.45 + 1.0, y - ry * 0.45, 0, vfx_water_stop(6), 1.0, seed + i, 20) }; if r >= 2.0 { vfx_water_dot(field, palette, v, x + rx * 0.5, y + ry * 0.5, 0, vfx_water_stop(6), 1.0, seed + i, 15) }
      }
    } else {
      let since = (surface + r - y) / vy
      if since < 0.12 && r >= 1.4 { let mut a = 3.141592653589793; while a <= tau + 0.01 { vfx_water_dot(field, palette, v, x + @math.cos(a) * r, surface + @math.sin(a) * r * 0.9, 0, vfx_water_stop(6), 1.0, seed + i, 10); a += 0.4 / r }; vfx_water_dot(field, palette, v, x - r * 0.4, surface - r * 0.6, 0, 4, 1.0, seed + i, 40) }
      else if since < (if r >= 1.4 { 0.32 } else { 0.2 }) { let k = vfx_clamp((since - (if r >= 1.4 { 0.12 } else { 0.0 })) / 0.2, 0.0, 1.0); let w = (if 1.0 > r + 1.0 + k * 4.0 { 1.0 } else { r + 1.0 + k * 4.0 }); let mut a = 0.0; while a < 3.141592653589793 { if @math.sin(a) > 0.15 { vfx_water_dot(field, palette, v, x + @math.cos(a) * w, surface + @math.sin(a) * w * 0.3, 0, if k < 0.4 { 4 } else { vfx_water_stop(5) }, 1.2 - k, seed + i, 0) }; a += 0.5 / w } }
    }
  })
  for x in (-48)..<(48) { let y = -92.0 + @math.sin((x.to_double() + 0.5) * 0.13 + ph * tau * 2.0) * 1.1 + @math.sin((x.to_double() + 0.5) * 0.051 - ph * tau) * 1.3; let e = 1.0 - vfx_water_smooth(36.0, 48.0, (x.to_double() + 0.5).abs()); let glint = @math.sin((x.to_double() + 0.5) * 0.37 - ph * tau * 3.0) * @math.sin((x.to_double() + 0.5) * 0.13 + ph * tau) > 0.55; vfx_water_dot(field, palette, v, x.to_double() + 0.5, y, 0, if glint { 4 } else { vfx_water_stop(5) }, e * 1.3, seed + x, 0); vfx_water_dot(field, palette, v, x.to_double() + 0.5, y + 1.0, 0, vfx_water_stop(3), e * 1.3, seed + x, 0) }
  let rocks = g_vfx_water_bubble_rocks
  for rock in rocks { let (x, y, r) = rock; vfx_water_each(field, v, x - r - 1.0, y - r - 1.0, x + r + 1.0, y + r + 1.0, fn(px, py, sx, sy) -> Unit { let dx = px - x; let dy = py - y; let d = (dx * dx * 1.21 + dy * dy).sqrt(); if d <= r + 0.7 && py <= 0.0 { vfx_paint(field, palette, sx, sy, 1, if d > r { vfx_water_stone_stop(0) } else if dx + dy < -r * 0.6 { vfx_water_stone_stop(5) } else if dx + dy < r * 0.3 { vfx_water_stone_stop(3) } else { vfx_water_stone_stop(2) }, 0) } }) }
  for m in [-5, 1, 6] { vfx_water_dot(field, palette, v, m.to_double(), -1.0, 1, vfx_water_stone_stop(0), 1.0, seed, 0) }
}

///|
fn vfx_water_drip(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let v = vfx_water_view(72, 88, 36, 78); let h = 62.0; let sy = 0.28; let g = 760.0; let land = 0.78 + (2.0 * h / g).sqrt()
  vfx_water_each(field, v, -20.0, -20.0 * sy, 20.0, 20.0 * sy, fn(x, y, sx, sy2) -> Unit { let d = (x / 20.0) * (x / 20.0) + (y / (20.0 * sy)) * (y / (20.0 * sy)); if d <= 1.0 { vfx_paint_dither(field, palette, sx, sy2, 0, 1, 0.72 * (if 1.0 < (1.0 - d) * 5.0 { 1.0 } else { (1.0 - d) * 5.0 }), sx * 71 + sy2 * 37, 0) } })
  let u = time - land; if u >= 0.0 && u < 0.75 { vfx_water_ring(field, palette, v, 0.0, 0.0, 2.0 + 17.0 * vfx_water_out_cubic(u / 0.75), sy, 1.1 * (1.0 - u / 0.75), seed + 1, 2, 2.5, -1, u < 0.08, 0.0, 0.4) }
  let vv = u - 0.26; if vv >= 0.0 && vv < 0.5 { vfx_water_ring(field, palette, v, 0.0, 0.0, 1.5 + 9.0 * vfx_water_out_cubic(vv / 0.5), sy, 0.9 * (1.0 - vv / 0.5), seed + 2, 1, 3.0, -1, vv < 0.06, 0.0, 0.0) }
  let top = -h - 14.0; let columns = vfx_water_columns(field); let (xs, ys) = vfx_sample_grid(field, v.sw, v.sh, v.ox, v.oy); let _ = ys
  for sx in (0)..<(field.width) { let x = xs[sx]; let under = top + 7.0 + @math.sin(x * 0.45) * 1.2 + @math.sin(x * 1.3 + 1.0) * 0.6 - (x + 4.0).abs() * 0.12; let cone = -h - x.abs() * 1.25; columns.a[sx] = under; columns.b[sx] = cone; columns.c[sx] = if under > (if cone < -h { cone } else { -h }) { under } else { (if cone < -h { cone } else { -h }) }; columns.d[sx] = if x < 0.0 { 24.0 } else { 22.0 } }
  vfx_water_each(field, v, -24.0, -h - 14.0, 22.0, -h + 0.5, fn(x, y, sx, sy2) -> Unit {
    let under = columns.a[sx]; let bottom = columns.c[sx]; let span = columns.d[sx]
    if y > bottom || x.abs() > span - (if 0.0 > top + 3.0 - y { 0.0 } else { top + 3.0 - y }) * 4.0 { return }; let rim = y > bottom - 1.0 || x.abs() > span - 1.0; let lx = (x + 24.0) / 46.0; let q = (y - top) / 14.0
    let mut stop = if rim { 0 } else if q < 0.25 { 1 } else if y > under && x.abs() < 6.0 { if x < 0.0 { 4 } else { 2 } } else if lx < 0.3 { 4 } else if lx < 0.62 { 3 } else { 2 }; if !rim && (x - 9.0 - (y - top) * 0.4).abs() < 0.5 && q > 0.3 && q < 0.7 { stop = 0 }; vfx_paint(field, palette, sx, sy2, 1, vfx_water_stone_stop(stop), 0)
  })
  for y in (-69)..<(-62) { vfx_water_dot(field, palette, v, -1.0, y.to_double(), 0, if y > -65 { vfx_water_stop(5) } else { vfx_water_stop(3) }, 1.0, seed, 0) }; vfx_water_dot(field, palette, v, -1.0, -64.0, 0, 4, 1.0, seed, 45)
  if time < 0.78 { let k = time / 0.78; let r = 0.7 + 2.3 * vfx_water_in_quad(k); let wob = 0.15 * @math.sin(time * 26.0) * k; let neck = vfx_water_smooth(0.82, 1.0, k) * 2.5; let cy = -h + r + neck; if neck > 0.2 { vfx_water_line(field, palette, v, 0.0, -h, 0.0, cy - r, 0, vfx_water_stop(5), 0) }
    vfx_water_each(field, v, -r - 1.0, cy - r - 1.0, r + 1.0, cy + r + 1.0, fn(x, y, sx, sy2) -> Unit { let dx = x / (r * (1.0 - wob)); let dy = (y - cy) / (r * (1.0 + wob) + 0.3 * k); let d = (dx * dx + dy * dy).sqrt(); if d <= 1.0 { let a = @math.atan2(dy, dx); let ci = if d > 0.72 { if @math.cos(a) < 0.0 && @math.sin(a) < 0.3 { 5 } else { 3 } } else if d < 0.35 && @math.cos(a) > 0.0 { 6 } else { 4 }; vfx_paint(field, palette, sx, sy2, 0, vfx_water_stop(ci), if ci >= 5 { 30 } else { 0 }) } }); if r > 1.0 { vfx_water_dot(field, palette, v, -r * 0.4, cy - r * 0.45, 0, 4, 1.0, seed, 60) }
  } else { let s = (time - 0.78) / 0.15; if s < 1.0 { vfx_water_each(field, v, -2.0, -h - 2.0, 2.0, -h + 2.0, fn(x, y, sx, sy2) -> Unit { let dx = x / (1.2 * (1.0 - s * 0.6)); let dy = (y + h - 0.8) / (1.0 + @math.sin(s * 3.141592653589793) * 0.8); if dx * dx + dy * dy <= 1.0 { vfx_paint(field, palette, sx, sy2, 0, vfx_water_stop(4), 15) } }) } }
  let f = time - 0.78; if f > 0.0 && time < land { let y = -h + 3.0 + 0.5 * g * f * f; vfx_water_bead(field, palette, v, 0.0, y, 0.0, g * f, 3, 1.0) }
  if u >= 0.0 { vfx_water_ring(field, palette, v, 0.0, 0.0, 2.0 + 17.0 * vfx_water_out_cubic(u / 0.75), sy, 1.1 * (1.0 - u / 0.75), seed + 1, 2, 2.5, 1, u < 0.08, if u < 0.5 { 1.0 - u * 2.0 } else { 0.0 }, 0.4)
    if u < 0.06 { vfx_water_dot(field, palette, v, 0.0, 0.0, 0, 4, 1.0, seed, 70); vfx_water_dot(field, palette, v, -1.0, 0.0, 0, vfx_water_stop(6), 1.0, seed, 20); vfx_water_dot(field, palette, v, 1.0, 0.0, 0, vfx_water_stop(6), 1.0, seed, 20) }
    for pair in g_vfx_water_drip_pairs { let (vx, vh) = pair; let hh = vh * u - 0.5 * g * u * u; if hh > 0.0 && u < 0.3 { vfx_water_dot(field, palette, v, vx * u, -hh, 0, if u < 0.1 { 4 } else { vfx_water_stop(6) }, 1.0, seed, 25) } }
    let rb = u - 0.06; let hh = 52.0 * rb - 0.5 * g * 0.5 * rb * rb * 2.0; if rb > 0.0 && hh > 0.0 { vfx_water_line(field, palette, v, 0.0, -1.0, 0.0, -hh + 1.0, 0, vfx_water_stop(5), 10); vfx_water_disc(field, palette, v, 0.0, -hh, 1.1, 1.0, seed, 0, vfx_water_stop(6), 20); vfx_water_dot(field, palette, v, 0.0, -hh - 1.0, 0, 4, 1.0, seed, 45) }
    let v2 = u - 0.26; if v2 >= 0.0 && v2 < 0.5 { vfx_water_ring(field, palette, v, 0.0, 0.0, 1.5 + 9.0 * vfx_water_out_cubic(v2 / 0.5), sy, 0.9 * (1.0 - v2 / 0.5), seed + 2, 1, 3.0, 1, v2 < 0.06, 0.0, 0.0) }
  }
  let (sx, sy2) = vfx_water_xy(v, 0.0, 0.0); vfx_light(field, sx, sy2, 26, 35)
}

///|
fn vfx_water_fountain(field : CreatureField, palette : FixedArray[FixedArray[Int32]], _time : Double, phase : Double, seed : Int32) -> Unit {
  let v = vfx_water_view(120, 104, 60, 96); let tau = 6.283185307179586; let ph = phase; let sy = 0.34; let g = 600.0; let by = -36.0 * sy; let level = 8.8
  let in_ell = fn(x : Double, y : Double, rx : Double, cy : Double) -> Bool { (x / rx) * (x / rx) + ((y - cy) / (rx * sy)) * ((y - cy) / (rx * sy)) <= 1.0 }
  let basin = fn(half : Int32) -> Unit { let cy = by - 10.0; let ry = 36.0 * sy
    vfx_water_each(field, v, -37.0, cy - ry - 1.0, 37.0, 1.0, fn(x, y, sx, sy2) -> Unit {
      if in_ell(x, y, 36.0, cy) { if in_ell(x, y, 29.5, cy) { return }; let near = y > cy; if near != (half > 0) { return }; let outer = !in_ell(x, y - 1.0, 36.0, cy) || !in_ell(x, y + 1.0, 36.0, cy) || !in_ell(x - 1.0, y, 36.0, cy) || !in_ell(x + 1.0, y, 36.0, cy); let inner = in_ell(x, y - 1.0, 29.5, cy) || in_ell(x, y + 1.0, 29.5, cy) || in_ell(x - 1.0, y, 29.5, cy) || in_ell(x + 1.0, y, 29.5, cy); let a = @math.atan2((y - cy) / ry, x / 36.0); let lit = -@math.cos(a) * 0.65 - @math.sin(a) * 0.45; let stop = if outer { 0 } else if inner { if y < cy { 2 } else { 1 } } else if lit > 0.4 { 5 } else if lit > -0.05 { 4 } else if lit > -0.45 { 3 } else { 2 }; vfx_paint(field, palette, sx, sy2, 1, vfx_water_stone_stop(stop), 0); return }
      if half < 0 || x.abs() >= 36.0 { return }; let dx = x / 36.0; let top = cy + (1.0 - dx * dx).sqrt() * ry; let base = top + 10.0; if y < top || y > base { return }; let u = @math.asin(vfx_clamp(dx, -1.0, 1.0)) * 36.0 * 0.62; let row = y - top; let course = if row > 5.0 { 1 } else { 0 }; let joint = vfx_water_wrap((u + 40.0 + course.to_double() * 4.5) / 9.0) < 0.1; let mut stop = if y > base - 1.0 || x.abs() > 35.0 || row < 1.0 { 0 } else if joint || (row - 5.0).abs() < 0.5 { 1 } else if dx < -0.4 { 4 } else if dx < 0.3 { 3 } else { 2 }; if row >= 1.0 && row < 2.0 && !joint { stop = if dx < 0.0 { 2 } else { 1 } }; vfx_paint(field, palette, sx, sy2, 1, vfx_water_stone_stop(stop), 0)
    }) }
  basin(-1)
  vfx_water_each(field, v, -30.0, by - level - 10.0, 30.0, by - level + 10.0, fn(x, y, sx, sy2) -> Unit { let rx = 29.5; let ry = rx * sy; let cy = by - level; let dx = x / rx; let dy = (y - cy) / ry; let d = dx * dx + dy * dy; if d > 1.0 { return }; let alpha = if dy < -0.55 { 0.8 } else { 0.85 }; vfx_paint_dither(field, palette, sx, sy2, 0, if dy < -0.55 { vfx_water_stop(3) } else { 1 }, alpha, sx * 71 + sy2 * 37, 0); let u = x * 0.25 + 1.6 * @math.sin(y * 0.6 + ph * tau); let w = y * 0.7 + 1.6 * @math.sin(x * 0.14 - ph * tau * 2.0); let f = (if 0.0 > 1.0 - (@math.sin(u) + @math.sin(w)).abs() * 2.6 { 0.0 } else { 1.0 - (@math.sin(u) + @math.sin(w)).abs() * 2.6 }) * (1.0 - d); if f > 0.35 { vfx_light(field, sx, sy2, 2, (f * 75.0).to_int()) } })
  let arc = fn(ai : Int32, back : Bool) -> Unit { let a = (ai.to_double() + 0.5) * tau / 12.0 + (vfx_water_rand(ai, seed, 1) - 0.5) * 0.25; let vr = 38.0 + 14.0 * vfx_water_rand(ai, seed, 2); let vh = 30.0 + 26.0 * vfx_water_rand(ai, seed, 3); let tl = (vh + (vh * vh + 2.0 * g * (54.0 - level)).sqrt()) / g; let ca = @math.cos(a); let sa = @math.sin(a)
    let along = fn(tt : Double) -> (Double, Double, Double) { let r = vr * tt; let h = 54.0 + vh * tt - 0.5 * g * tt * tt; (ca * r, by + sa * r * sy - h, h) }
    let mut prev = (0.0, 0.0); let mut first = true; let mut k = 0
    while k <= (tl / 0.012).to_int() { let tt = k.to_double() * 0.012; let (x, y, _) = along(tt); let u = tt / tl; if !first && u < 0.66 { let ci = if back { if u < 0.25 { 5 } else { 4 } } else if u < 0.2 { 7 } else if u < 0.45 { 6 } else { 5 }; vfx_water_line(field, palette, v, prev.0, prev.1, x, y, 0, vfx_water_stop(ci), 0) }; prev = (x, y); first = false; k += 1 }
    for j in (0)..<(6) { let u = vfx_water_wrap(ph * 2.0 + j.to_double() / 6.0) * 0.42 + 0.58; let tt = u * tl; let (x, y, _) = along(tt); let vy = (vh - g * tt) * -1.0 + sa * vr * sy; vfx_water_bead(field, palette, v, x, y, ca * vr, vy, if back { 1 } else if j % 3 == 0 { 2 } else { 1 }, if back { 0.65 } else { 1.0 }) }
    let gg = vfx_water_wrap(ph * 4.0 + a) * 0.6; let (gx, gy, _) = along(gg * tl); vfx_water_dot(field, palette, v, gx, gy, 0, 4, 1.0, seed + ai, if back { 15 } else { 55 })
  }
  for i in (0)..<(12) { let a = (i.to_double() + 0.5) * tau / 12.0 + (vfx_water_rand(i, seed, 1) - 0.5) * 0.25; if @math.sin(a) < 0.0 { arc(i, true) } }
  vfx_water_each(field, v, -3.5, by - 16.0, 3.5, by - level + 0.5, fn(x, y, sx, sy2) -> Unit { let w = if y < by - 14.0 { 3.4 } else { 2.2 }; if x.abs() > w { return }; let stop = if x.abs() > w - 0.8 || y < by - 15.5 { 0 } else if x < -0.6 { 4 } else if x < 0.8 { 3 } else { 2 }; vfx_paint(field, palette, sx, sy2, 1, vfx_water_stone_stop(stop), 0) })
  vfx_water_each(field, v, -3.0, by - 55.0, 3.0, by - 16.0, fn(x, y, sx, sy2) -> Unit { let q = (by - 16.0 - y) / 38.0; let sway = @math.sin(ph * tau * 2.0 + q * 5.0) * 0.5 * q; let w = 1.3 + 0.5 * q + 0.3 * @math.sin(ph * tau * 3.0 + y * 0.4); let qq = (x - sway) / w; if qq.abs() > 1.0 { return }; let n = vfx_water_tile(x * 0.9, y * 0.15 + ph * 16.0, 0, 16, seed); vfx_paint(field, palette, sx, sy2, 0, if qq < -0.4 { vfx_water_stop(6) } else if qq < 0.35 { if n > -0.3 { 4 } else { vfx_water_stop(6) } } else { vfx_water_stop(5) }, if qq < 0.35 { 35 } else { 10 }) })
  vfx_water_disc(field, palette, v, 0.0, by - 55.0, 2.4, 1.0, seed, 0, vfx_water_stop(6), 30); vfx_water_disc(field, palette, v, -0.4, by - 55.5, 1.4, 1.0, seed, 0, 4, 65)
  for i in (0)..<(12) { let a = (i.to_double() + 0.5) * tau / 12.0 + (vfx_water_rand(i, seed, 1) - 0.5) * 0.25; if @math.sin(a) >= 0.0 { arc(i, false) } }
  for i in (0)..<(12) { let a = (i.to_double() + 0.5) * tau / 12.0 + (vfx_water_rand(i, seed, 1) - 0.5) * 0.25; let vr = 38.0 + 14.0 * vfx_water_rand(i, seed, 2); let vh = 30.0 + 26.0 * vfx_water_rand(i, seed, 3); let tl = (vh + (vh * vh + 2.0 * g * (54.0 - level)).sqrt()) / g; let r = vr * tl; let x = @math.cos(a) * r; let y = by + @math.sin(a) * r * sy - level; let f = vfx_water_wrap(ph * 2.0 + vfx_water_rand(i, seed + 9, 4)); vfx_water_ring(field, palette, v, x, y, 2.0 + f * 8.0, sy, 0.8 * @math.pow(1.0 - f, 1.3), seed + i, 1, 3.0, 1, false, 0.0, 0.0) }
  basin(1)
  for i in (0)..<(4) { vfx_water_dot(field, palette, v, @math.sin(ph * tau * 3.0 + i.to_double() * 1.7) * 2.5, by - 16.0 - (i % 2).to_double(), 0, if i % 2 == 0 { 4 } else { vfx_water_stop(6) }, 1.0, seed + i, 35) }
  let (sx, sy2) = vfx_water_xy(v, 0.0, by - 36.0); vfx_light(field, sx, sy2, 46, 65)
}

///|
fn vfx_water_geyser(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let v = vfx_water_view(184, 168, 92, 146); let t = time; let tau = 6.283185307179586; let sy = 0.22; let g = 820.0; let hmax = 100.0
  let top = fn(tt : Double) -> Double { if tt < 1.15 || tt > 3.3 { 0.0 } else { hmax * vfx_water_out_cubic((tt - 1.15) / 0.3) * (0.93 + 0.07 * vfx_water_noise(tt * 2.2, seed)) * (1.0 - vfx_water_in_quad((tt - 2.6) / 0.7)) } }
  let head = fn(tt : Double) -> Double { vfx_water_smooth(1.23, 1.45, tt) * (1.0 - vfx_water_smooth(2.7, 3.05, tt)) }
  let pool_r = fn(tt : Double) -> Double { (12.0 + 7.0 * vfx_water_smooth(0.0, 1.0, tt) + 15.0 * vfx_water_out_cubic(vfx_water_seg(tt, 1.15, 2.35))) * (1.0 - 0.25 * vfx_water_smooth(3.3, 4.6, tt)) }
  let pr = pool_r(t); let pk = vfx_water_smooth(0.0, 0.2, t) * (1.0 - vfx_water_smooth(4.0, 4.85, t)); let pry = pr * sy
  if pk > 0.0 { vfx_water_each(field, v, -pr, -pr * sy, pr, pr * sy, fn(x, y, sx, sy2) -> Unit { let dx = x / pr; let dy = y / pry; let d = dx * dx + dy * dy; if d <= 1.0 { vfx_paint_dither(field, palette, sx, sy2, 0, if d < 0.15 { vfx_water_stop(2) } else { 1 }, 0.6 * pk * (if 1.0 < (1.0 - d) * 4.0 { 1.0 } else { (1.0 - d) * 4.0 }), sx * 71 + sy2 * 37, 0); if y < 0.0 && d > 0.78 && d < 0.95 { vfx_light(field, sx, sy2, 2, (pk * 100.0).to_int()) } } }) }
  let h = top(t); let hk = head(t); let thin = vfx_water_smooth(1.15, 1.27, t) * (1.0 - 0.55 * vfx_water_smooth(2.6, 3.3, t))
  if h > 1.0 { vfx_water_each(field, v, -22.0, -h - 2.0, 22.0, 0.0, fn(x, y, sx, sy2) -> Unit { let hh = -y; let qv = hh / h; let sway = vfx_water_noise(t * 1.6 + hh * 0.025, seed + 5) * 2.5 * qv; let rag = vfx_water_noise2(hh * 0.2 - t * 11.0, if x < sway { 3.0 } else { 7.0 }, seed + 6) * (0.5 + 1.8 * qv); let w = (3.6 + 7.5 * @math.pow(qv, 1.8)) * thin + rag; let q = (x - sway) / (if 1.0 > w { 1.0 } else { w }); if q.abs() > 1.0 { return }; let xf = x.floor(); let streak = vfx_water_noise2(xf * 1.618 + 0.3, (hh * 0.08 - t) * 14.0, seed); let body = vfx_water_noise2(((xf + 40.0).floor() / 2.0).floor() * 2.3, (hh * 0.05 - t) * 5.0, seed + 1); let mut lvl = if q.abs() < 0.42 { 0 } else if q.abs() < 0.7 { 1 } else if q.abs() < 0.9 { 2 } else { 3 }; if q > 0.38 { lvl += 1 }; if streak > 0.28 { lvl -= 1 }; if body < -0.4 { lvl += 1 }; let ci = g_vfx_water_geyser_levels[vfx_water_clamp_i(lvl, 0, 4)]; vfx_paint(field, palette, sx, sy2, 0, vfx_water_stop(ci), if ci >= 6 { 45 } else { 10 }) }) }
  if hk > 0.01 && h > 4.0 { for i in (0)..<(16) { let side = if i % 2 == 0 { -1.0 } else { 1.0 }; let x0 = side * (5.0 + 9.0 * vfx_water_rand(i, seed + 20, 1)) * hk; let len = (14.0 + 26.0 * vfx_water_rand(i, seed + 21, 2)) * hk; let speed = 70.0 + 50.0 * vfx_water_rand(i, seed + 22, 3); for j in (0)..<(3) { let f = vfx_water_wrap(t * speed / len + j.to_double() / 3.0 + vfx_water_rand(i, seed + 23, 4)); let y0 = -h + 2.0 + f * len; let x = x0 + side * f * f * 6.0; if f < 0.85 { vfx_water_line(field, palette, v, x, y0, x + side * 0.6, y0 + 1.0 + 4.0 * f * (1.0 - f) * 2.0, 0, vfx_water_stop(if f < 0.4 { 6 } else if f < 0.7 { 5 } else { 4 }), 0) } } }
    for i in (0)..<(12) { let a = i.to_double() * tau / 12.0 + t * (if i % 2 == 0 { -1.1 } else { 1.3 }); let z = @math.sin(a); if (z < 0.0) != (i < 6) { continue }; let rho = (3.0 + 7.0 * vfx_water_rand(i, seed, 5)) * hk; let x = @math.cos(a) * rho * 1.25 + vfx_water_noise(t * 3.0 + i.to_double(), seed + 8) * 2.5; let y = -h + z * rho * 0.45 + (rho / 10.0) * 4.0 - 4.0 * (1.0 - rho / (10.0 * hk)) + vfx_water_noise(t * 3.0 + i.to_double() + 50.0, seed + 9) * 2.5; let r = (2.0 + 2.6 * vfx_water_rand(i, seed + 2, 6) + 0.7 * @math.sin(t * 7.0 + i.to_double())) * hk; vfx_water_billow(field, palette, v, x, y, r, 1.0) }
  }
  for event in g_vfx_water_geyser_events { let (born, hs) = event; if t >= born && t < born + 0.2 && h < 1.0 { let sp = hs * @math.sin(3.141592653589793 * vfx_clamp((t - born) / 0.2, 0.0, 1.0)); if sp > 1.0 { vfx_water_each(field, v, -2.0, -sp - 1.0, 2.0, 0.0, fn(x, y, sx, sy2) -> Unit { let q = x / (1.0 + 0.8 * (1.0 + y / sp)); if q.abs() <= 1.0 { vfx_paint(field, palette, sx, sy2, 0, if q < -0.3 { vfx_water_stop(6) } else if q < 0.35 { 4 } else { vfx_water_stop(5) }, 25) } }); vfx_water_disc(field, palette, v, 0.0, -sp, 1.3, 1.0, seed, 0, vfx_water_stop(6), 25) } } }
  let emit = fn(born : Double, count : Int32, salt : Int32, mode : Int32) -> Unit { for i in (0)..<(count) { let age = t - born - vfx_water_rand(i, seed + salt, 7) * (if mode == 0 { 0.12 } else { 0.25 }); if age <= 0.0 || age > 2.5 { continue }; let a = vfx_water_rand(i, seed + salt, 8) * tau; let vv = if mode == 0 { 30.0 + 90.0 * vfx_water_rand(i, seed + salt, 9) } else { 15.0 + 65.0 * vfx_water_rand(i, seed + salt, 9) }; let h0 = if mode == 0 { 2.0 + 8.0 * vfx_water_rand(i, seed + salt, 10) } else { h + vfx_water_rand(i, seed + salt, 10) * 12.0 - 8.0 }; let vh = if mode == 0 { 180.0 + 220.0 * vfx_water_rand(i, seed + salt, 11) } else { -40.0 + 100.0 * vfx_water_rand(i, seed + salt, 11) }; let drag = 0.35; let ex = (1.0 - @math.exp(-drag * age)) / drag; let x = @math.cos(a) * vv * ex; let z = @math.sin(a) * vv * ex; let vy = (vh + g / drag) * @math.exp(-drag * age * 0.5) - g / drag; let hh = h0 + (vh + g / drag) * (1.0 - @math.exp(-drag * age * 0.5)) / (drag * 0.5) - g * age / drag; if hh > 0.0 { vfx_water_bead(field, palette, v, x, z * sy - hh, @math.cos(a) * vv * @math.exp(-drag * age), @math.sin(a) * vv * sy * @math.exp(-drag * age) - vy, 1 + i % 3, 1.0) } else if age < 2.0 { vfx_water_ring(field, palette, v, x, z * sy, 1.0 + age * 5.0, sy, 0.7 * (1.0 - age / 2.0), seed + i, 1, 3.0, 0, false, 0.0, 0.0) } } }
  emit(1.15, 44, 30, 0); emit(2.72, 40, 40, 1)
  let (sx, sy2) = vfx_water_xy(v, 0.0, -h * 0.5); vfx_light(field, sx, sy2, 42, ((vfx_water_geyser_blast(t) * 150.0)).to_int())
}

///|
fn vfx_water_geyser_blast(t : Double) -> Double { vfx_water_smooth(1.15, 1.27, t) * (1.0 - vfx_water_smooth(2.6, 3.3, t)) }

///|
fn vfx_water_rain_splash(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, phase : Double, seed : Int32) -> Unit {
  let v = vfx_water_view(176, 80, 88, 50); let d = 2.4; let tau = 6.283185307179586; let sy = 0.3; let g = 640.0; let rx = 92.0; let ry = rx * sy
  let age_of = fn(i : Int32, tt : Double) -> Double { let t0 = (i.to_double() + 0.25 * vfx_water_rand(i, seed + 2, 1)) / 8.0 * d; vfx_water_wrap_mod(tt - t0, d) }
  let ring_r = fn(a : Double) -> Double { 3.0 + 34.0 * @math.pow(a / 1.8, 0.7) }
  let ring_k = fn(a : Double) -> Double { if a < 1.8 { 1.3 * @math.pow(1.0 - a / 1.8, 1.3) * (if 1.0 < a / 0.06 { 1.0 } else { a / 0.06 }) } else { 0.0 } }
  let crown_h = fn(a : Double, h : Double) -> Double { if a < 0.3 { h * @math.pow(@math.sin(3.141592653589793 * vfx_clamp(a / 0.3, 0.0, 1.0)), 0.8) } else { 0.0 } }
  let crown_r = fn(a : Double) -> Double { 1.5 + 4.5 * vfx_clamp(a / 0.3, 0.0, 1.0).sqrt() }
  for i in (0)..<(8) {
    let a = age_of(i, time)
    g_vfx_water_rain_ages[i] = a
    g_vfx_water_rain_qx[i] = (vfx_water_rand(i, seed, 2) - 0.5) * 120.0
    g_vfx_water_rain_qz[i] = (vfx_water_rand(i, seed + 1, 3) - 0.5) * 50.0
    g_vfx_water_rain_radii[i] = ring_r(a)
    g_vfx_water_rain_powers[i] = ring_k(a)
    g_vfx_water_rain_widths[i] = 3.6 + a * 3.0
  }
  vfx_water_each(field, v, -88.0, -ry, 88.0, ry, fn(x, y, sx, sy2) -> Unit { let dd = (x / rx) * (x / rx) + (y / ry) * (y / ry); if dd > 1.0 { return }; let edge = (if 1.0 < (1.0 - dd) * 6.0 { 1.0 } else { (1.0 - dd) * 6.0 }); let far = (y + ry) / (2.0 * ry); let zy = y / sy; let mut h = 0.0
    for i in (0)..<(8) { let a = g_vfx_water_rain_ages[i]; if a >= 1.8 { continue }; let qx = g_vfx_water_rain_qx[i]; let qz = g_vfx_water_rain_qz[i]; let rr = g_vfx_water_rain_radii[i]; let kk = g_vfx_water_rain_powers[i]; let dx = x - qx; if dx > rr + 10.0 || dx < -rr - 10.0 { continue }; let dy = zy - qz; let dist = ((dx * dx + dy * dy).sqrt() - rr).abs(); let w = g_vfx_water_rain_widths[i]; if dist > 2.0 * w { continue }; h += kk * @math.cos(dist * 1.1) * @math.exp(-@math.pow(dist / w, 2.0)) }
    vfx_paint_dither(field, palette, sx, sy2, 0, 0, (0.62 + 0.2 * far) * edge, sx * 71 + sy2 * 37, 0); if far < 0.45 { vfx_paint_dither(field, palette, sx, sy2, 0, vfx_water_stop(2), 0.3 * (1.0 - far / 0.45) * edge, sx * 71 + sy2 * 37, 0) }; if h > 0.24 { vfx_paint_dither(field, palette, sx, sy2, 0, if h > 0.75 { vfx_water_stop(5) } else { vfx_water_stop(4) }, (if 0.95 < (h - 0.24) * 2.2 { 0.95 } else { (h - 0.24) * 2.2 }) * edge, sx * 71 + sy2 * 37, 0) } else if h < -0.4 { vfx_paint_dither(field, palette, sx, sy2, 0, 0, (if 0.85 < (-h - 0.4) * 1.8 { 0.85 } else { (-h - 0.4) * 1.8 }) * edge, sx * 71 + sy2 * 37, 0) }
    let lamp = 34.0; if x >= lamp - 14.0 && x <= lamp + 14.0 { let dashw = (1.5 + far * 4.0) * (0.35 + 0.65 * (0.5 + 0.5 * @math.sin(sy2.to_double() * 1.73 + phase * tau * 3.0 + @math.sin(sy2.to_double() * 0.61) * 3.0))); let lx = (x - lamp - @math.sin(y * 0.8 + phase * tau * 2.0) * 1.4).abs(); if lx < dashw { let k = (1.0 - lx / dashw) * edge; vfx_paint(field, palette, sx, sy2, 0, if k > 0.72 { 4 } else if k > 0.35 { vfx_water_stop(6) } else { vfx_water_stop(5) }, (k * 50.0).to_int()) } }
  })
  for i in (0)..<(8) { let a = g_vfx_water_rain_ages[i]; let hh = 10.0 + 4.0 * vfx_water_rand(i, seed + 3, 4); let jj = 7.0 + 4.0 * vfx_water_rand(i, seed + 4, 5); let spin = vfx_water_rand(i, seed + 5, 6) * tau; let x = (vfx_water_rand(i, seed, 7) - 0.5) * 120.0; let z = (vfx_water_rand(i, seed + 1, 8) - 0.5) * 50.0; let cy = z * sy; let pre = d - a
    if pre < 0.14 && cy - pre * 520.0 - 10.0 > -48.0 { let y = cy - pre * 520.0; vfx_water_line(field, palette, v, x, y - 10.0, x, y - 4.0, 0, vfx_water_stop(4), 0); vfx_water_line(field, palette, v, x, y - 4.0, x, y, 0, vfx_water_stop(6), 15) }
    if a < 0.05 { vfx_water_dot(field, palette, v, x, cy, 0, 4, 1.0, seed + i, 80) }
    for back in [true, false] { let ch = crown_h(a, hh); if ch < 1.0 { continue }; let r0 = crown_r(a); for f in (0)..<(10) { let ang = spin + f.to_double() * tau / 10.0; let s = @math.sin(ang); if (s < 0.0) != back { continue }; let tip = ch * (0.75 + 0.25 * vfx_water_rand4(i, f, 7, seed)); let lean = 0.35 * tip; let x0 = x + @math.cos(ang) * r0; let y0 = cy + s * r0 * sy; let x1 = x + @math.cos(ang) * (r0 + lean); let y1 = cy + s * (r0 + lean) * sy - tip; vfx_water_line(field, palette, v, x0, y0, x1, y1, 0, if back { vfx_water_stop(5) } else if f % 3 == 0 { 4 } else { vfx_water_stop(6) }, if back { 5 } else { 30 }); if a > 0.08 && a < 0.17 { vfx_water_dot(field, palette, v, x1, y1 - 1.0, 0, if back { vfx_water_stop(5) } else { 4 }, 1.0, seed + i, 45) } } }
    if a > 0.16 && a < 0.8 { for f in (0)..<(10) { if f % 2 != 0 { continue }; let ang = spin + f.to_double() * tau / 10.0; let tip = crown_h(0.16, hh) * (0.75 + 0.25 * vfx_water_rand4(i, f, 7, seed)); let r0 = crown_r(0.16) + tip * 0.35; let vv = 22.0 + 18.0 * vfx_water_rand4(i, f, 8, seed); let vh = 40.0 + 30.0 * vfx_water_rand4(i, f, 9, seed); let tt = a - 0.16; let hh2 = tip + vh * tt - 0.5 * g * tt * tt; let bx = x + @math.cos(ang) * (r0 + vv * tt); let bz = z + @math.sin(ang) * (r0 + vv * tt); let by = bz * sy; if hh2 > 0.0 { vfx_water_bead(field, palette, v, bx, by - hh2, @math.cos(ang) * vv, -(vh - g * tt) + @math.sin(ang) * vv * sy, if vfx_water_rand4(i, f, 10, seed) < 0.4 { 2 } else { 1 }, 1.0) } } }
    let jh = if a > 0.26 && a < 0.56 { jj * @math.sin(3.141592653589793 * (a - 0.26) / 0.3) } else { 0.0 }; if jh > 0.8 { vfx_water_line(field, palette, v, x, cy - 1.0, x, cy - jh, 0, vfx_water_stop(6), 25); if a < 0.41 { vfx_water_disc(field, palette, v, x, cy - jh - 0.5, 1.2, 1.0, seed + i, 0, vfx_water_stop(6), 25) } }
    let ba = a - 0.41; let bh = jj + 1.0 + 24.0 * ba - 0.5 * g * ba * ba; if ba > 0.0 && bh > 0.0 { vfx_water_disc(field, palette, v, x, cy - bh, 1.1, 1.0, seed + i, 0, vfx_water_stop(6), 20); vfx_water_dot(field, palette, v, x, cy - bh - 1.0, 0, 4, 1.0, seed + i, 45) }
    if a < 1.8 { vfx_water_ring(field, palette, v, x, cy, g_vfx_water_rain_radii[i], sy, 0.75 * g_vfx_water_rain_powers[i], seed + i, 1, 3.0, 1, a < 0.1, 0.0, 0.5 + a) }
  }
  let (sx, sy2) = vfx_water_xy(v, 34.0, -6.0); vfx_light(field, sx, sy2, 30, 40)
}

///|
fn vfx_water_ripples(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let v = vfx_water_view(136, 52, 68, 30); let d = 2.0; let sy = 0.26; let patch = 64.0
  let radius = fn(a : Double) -> Double { 2.0 + 58.0 * vfx_water_out_cubic(a / 2.0) }; let power = fn(a : Double) -> Double { @math.pow(1.0 - a / 2.0, 1.5) * (if 1.0 < a / 0.08 { 1.0 } else { a / 0.08 }) }
  let mut ripple_count = 0
  for k in (0)..<(4) {
    let a = vfx_water_wrap_mod(time - k.to_double() * 0.5, d)
    if a < 2.0 {
      g_vfx_water_ripple_ages[ripple_count] = a
      g_vfx_water_ripple_radii[ripple_count] = radius(a)
      g_vfx_water_ripple_powers[ripple_count] = power(a)
      g_vfx_water_ripple_widths[ripple_count] = 3.0 + a * 2.2
      ripple_count += 1
    }
  }
  vfx_water_each(field, v, -patch, -patch * sy, patch, patch * sy, fn(x, y, sx, sy2) -> Unit { let r = (x * x + (y / sy) * (y / sy)).sqrt(); let e = r / patch; if e > 1.0 { return }; let edge = 1.0 - vfx_water_smooth(0.6, 1.0, e); vfx_paint_dither(field, palette, sx, sy2, 0, 1, 0.55 * edge, sx * 71 + sy2 * 37, 0); let mut slope = 0.0; for ri in 0..<ripple_count { let rr = g_vfx_water_ripple_radii[ri]; let k = g_vfx_water_ripple_powers[ri]; let w = g_vfx_water_ripple_widths[ri]; let dist = r - rr; if dist > 2.2 * w || dist < -2.2 * w { continue }; slope += k * @math.exp(-@math.pow(dist / w, 2.0)) * -@math.sin(dist * 1.15) * 1.15 }; let face = slope * (-(x * -0.55 + (y / sy) * -0.84)) / (if 1.0 > r { 1.0 } else { r }); if face > 0.18 { vfx_paint_dither(field, palette, sx, sy2, 0, if face > 0.6 { vfx_water_stop(5) } else { vfx_water_stop(4) }, (if 0.9 < (face - 0.18) * 2.2 { 0.9 } else { (face - 0.18) * 2.2 }) * edge, sx * 71 + sy2 * 37, 0) } else if face < -0.25 { vfx_paint_dither(field, palette, sx, sy2, 0, 0, (if 0.8 < (-face - 0.25) * 2.0 { 0.8 } else { (-face - 0.25) * 2.0 }) * edge, sx * 71 + sy2 * 37, 0) } })
  for half in [-1, 1] { for ri in 0..<ripple_count { let a = g_vfx_water_ripple_ages[ri]; vfx_water_ring(field, palette, v, 0.0, 0.0, g_vfx_water_ripple_radii[ri], sy, 0.85 * g_vfx_water_ripple_powers[ri], seed + a.to_int(), 2, 3.0 + a * 1.4, half, a < 0.14, if half > 0 && a > 0.1 { g_vfx_water_ripple_powers[ri] } else { 0.0 }, 0.4 + a * 1.1) } }
  for ri in 0..<ripple_count { let a = g_vfx_water_ripple_ages[ri]; if a < 0.08 { vfx_water_dot(field, palette, v, 0.0, 0.0, 0, 4, 1.0, seed, 80); vfx_water_dot(field, palette, v, -1.0, 0.0, 0, vfx_water_stop(6), 1.0, seed, 20); vfx_water_dot(field, palette, v, 1.0, 0.0, 0, vfx_water_stop(6), 1.0, seed, 20) }; let b = a - 0.04; let h = 90.0 * b - 350.0 * b * b; if b > 0.0 && h > 0.0 { vfx_water_dot(field, palette, v, 0.0, -h, 0, 4, 1.0, seed, 55); vfx_water_dot(field, palette, v, 0.0, -h + 1.0, 0, vfx_water_stop(5), 1.0, seed, 20) } }
  let (sx, sy2) = vfx_water_xy(v, 0.0, 0.0); vfx_light(field, sx, sy2, 40, 35)
}

///|
fn vfx_fx_water(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, phase : Double, seed : Int32, variant : Int32) -> Unit {
  let v = if variant < 0 { 0 } else { variant % 12 }
  if v == 0 { vfx_water_bubbles(field, palette, time, phase, seed) }
  else if v == 1 { vfx_water_drip(field, palette, time, phase, seed) }
  else if v == 2 { vfx_water_fountain(field, palette, time, phase, seed) }
  else if v == 3 { vfx_water_geyser(field, palette, time, phase, seed) }
  else if v == 4 { vfx_water_rain_splash(field, palette, time, phase, seed) }
  else if v == 5 { vfx_water_ripples(field, palette, time, phase, seed) }
  else if v == 6 { vfx_water_splash(field, palette, time, phase, seed) }
  else if v == 7 { vfx_water_jet(field, palette, time, phase, seed) }
  else if v == 8 { vfx_water_orb(field, palette, time, phase, seed) }
  else if v == 9 { vfx_water_waterfall(field, palette, time, phase, seed) }
  else if v == 10 { vfx_water_wave(field, palette, time, phase, seed) }
  else { vfx_water_whirlpool(field, palette, time, phase, seed, variant) }
}
