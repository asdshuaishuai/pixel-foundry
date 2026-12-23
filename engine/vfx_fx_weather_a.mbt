///| Source-faithful weather loops: aurora, blizzard, blossoms, clouds, leaves and fireflies.
priv struct VfxWeatherView { sw : Int32; sh : Int32; ox : Int32; oy : Int32 }

///|
fn vfx_weather_view(sw : Int32, sh : Int32, ox : Int32, oy : Int32) -> VfxWeatherView { { sw, sh, ox, oy } }

///|

fn vfx_weather_wrap_mod(x : Double, m : Double) -> Double { x - (x / m).floor() * m }

///|
fn vfx_weather_wrap_int(x : Int32, m : Int32) -> Int32 { if x >= 0 && x < m { x } else { ((x % m) + m) % m } }

///|
fn vfx_weather_seg(x : Double, a : Double, b : Double) -> Double { vfx_clamp((x - a) / (b - a), 0.0, 1.0) }

///|
fn vfx_weather_smooth(a : Double, b : Double, x : Double) -> Double { let u = vfx_weather_seg(x, a, b); u * u * (3.0 - 2.0 * u) }

///|

fn vfx_weather_round(x : Double) -> Int32 { x.round().to_int() }

///|
fn vfx_weather_clamp_i(value : Int32, low : Int32, high : Int32) -> Int32 { if value < low { low } else if value > high { high } else { value } }

///|

fn vfx_weather_rand4(a : Int32, b : Int32, c : Int32, d : Int32) -> Double { vfx_hash(a + b * 131 + c * 6571, d) }

///|
fn vfx_weather_noise2(x : Double, y : Double, seed : Int32) -> Double { let ix = x.floor().to_int(); let iy = y.floor().to_int(); let fx = x - ix.to_double(); let fy = y - iy.to_double(); let ux = fx * fx * (3.0 - 2.0 * fx); let uy = fy * fy * (3.0 - 2.0 * fy); let a = vfx_hash(ix + iy * 131, seed); let b = vfx_hash(ix + 1 + iy * 131, seed); let c = vfx_hash(ix + (iy + 1) * 131, seed); let d = vfx_hash(ix + 1 + (iy + 1) * 131, seed); let top = a + (b - a) * ux; (top + ((c + (d - c) * ux) - top) * uy) * 2.0 - 1.0 }

///|
fn vfx_weather_loop_noise(phase : Double, radius : Double, seed : Int32) -> Double { let a = phase * 6.283185307179586; vfx_weather_noise2(@math.cos(a) * radius + 50.0, @math.sin(a) * radius + 50.0, seed) }

///|

let g_vfx_weather_cells0 : FixedArray[Int32] = FixedArray::from_array([4, 8, 16, 32])
let g_vfx_weather_cells1 : FixedArray[Int32] = FixedArray::from_array([8, 16, 32])
let g_vfx_weather_cells2 : FixedArray[Int32] = FixedArray::from_array([4, 8, 16])
let g_vfx_weather_cs0 : FixedArray[Double] = FixedArray::from_array([64.0, 32.0, 16.0, 8.0])
let g_vfx_weather_cs1 : FixedArray[Double] = FixedArray::from_array([32.0, 16.0, 8.0])
let g_vfx_weather_cs2 : FixedArray[Double] = FixedArray::from_array([64.0, 32.0, 16.0])
let g_vfx_weather_rows0 : FixedArray[Int32] = FixedArray::from_array([2, 4, 8, 16])
let g_vfx_weather_rows1 : FixedArray[Int32] = FixedArray::from_array([4, 8, 16])
let g_vfx_weather_rows2 : FixedArray[Int32] = FixedArray::from_array([2, 4, 8])
let g_vfx_weather_cardinal : FixedArray[(Int32, Int32)] = FixedArray::from_array([(1, 0), (-1, 0), (0, 1), (0, -1)])
let g_vfx_weather_diagonal : FixedArray[(Int32, Int32)] = FixedArray::from_array([(1, 1), (1, -1), (-1, 1), (-1, -1)])
let g_vfx_weather_corner2 : FixedArray[(Int32, Int32)] = FixedArray::from_array([(2, 2), (2, -2), (-2, 2), (-2, -2)])
let g_vfx_weather_depth_scales : FixedArray[Double] = FixedArray::from_array([0.5, 0.8, 1.0])
let g_vfx_weather_nubs : FixedArray[Int32] = FixedArray::make(2, 0)
let g_vfx_weather_puffs : FixedArray[(Double, Double, Double)] = FixedArray::make(12, (0.0, 0.0, 0.0))
let g_vfx_weather_flies : FixedArray[(Double, Double, Int32, Double)] = FixedArray::make(32, (0.0, 0.0, 0, 0.0))
let g_vfx_weather_pools : FixedArray[(Double, Double, Int32)] = FixedArray::make(5, (0.0, 0.0, 0))
let g_vfx_weather_aurora_curtains : FixedArray[(Double, Double, Double, Double, Double, Double, Double, Double, Double, Double, Double, Double)] = FixedArray::from_array([(-132.0, -0.08, 8.0, 210.0, 14.0, 150.0, 40.0, 0.6, -210.0, 210.0, 1.6, 0.35), (-88.0, 0.22, 13.0, 250.0, 19.0, 165.0, 82.0, 1.5, -195.0, 180.0, 2.4, 0.0), (-38.0, -0.05, 5.0, 150.0, 10.0, 110.0, 20.0, 0.45, -210.0, 210.0, 1.4, 0.0)])
let g_vfx_weather_blizzard_layers : FixedArray[(Int32, Int32, Int32, Double, Double, Double, Double, Int32, Int32, Int32)] = FixedArray::from_array([(240, 3, 4, 2.0, 4.0, 10.0, 40.0, 3, 4, 5), (130, 4, 5, 5.0, 8.0, 20.0, 60.0, 4, 5, 6), (34, 6, 7, 10.0, 16.0, 30.0, 70.0, 4, 6, 7)])
let g_vfx_weather_cloud_layers : FixedArray[(Int32, Double, Double, Double, Double, Double, Double, Double, Double, Double, Int32, Int32, Int32, Int32, Double)] = FixedArray::from_array([(7, 40.0, 70.0, 6.0, 11.0, -150.0, -110.0, 3.0, 8.0, 11.0, 2, 3, 4, 5, 0.7), (6, 60.0, 100.0, 9.0, 15.0, -120.0, -70.0, 6.0, 8.0, 11.0, 1, 2, 4, 6, 0.88), (5, 90.0, 140.0, 12.0, 20.0, -80.0, -30.0, 10.0, 9.0, 12.0, 1, 2, 3, 6, 1.0)])

///|
priv struct VfxWeatherColumnScratch {
  mut a : FixedArray[Double]
  mut b : FixedArray[Double]
  mut c : FixedArray[Double]
}

///|
let g_vfx_weather_columns : VfxWeatherColumnScratch = {
  a: FixedArray::make(0, 0.0),
  b: FixedArray::make(0, 0.0),
  c: FixedArray::make(0, 0.0),
}

///|
fn vfx_weather_column_scratch(field : CreatureField) -> (FixedArray[Double], FixedArray[Double], FixedArray[Double]) {
  if g_vfx_weather_columns.a.length() != field.width {
    g_vfx_weather_columns.a = FixedArray::make(field.width, 0.0)
    g_vfx_weather_columns.b = FixedArray::make(field.width, 0.0)
    g_vfx_weather_columns.c = FixedArray::make(field.width, 0.0)
  }
  (g_vfx_weather_columns.a, g_vfx_weather_columns.b, g_vfx_weather_columns.c)
}

///|
/// Single-cell value-hash lookup for the weather fBm field. Inlines
/// rand4 -> vfx_hash -> indexed_art_hash and keeps the arithmetic order and the
/// final normalization identical to the original helper chain.
fn vfx_weather_cell(ix : Int32, iy : Int32, seed_scaled : Int32, n : Int32) -> Double {
  let index = ix + iy * 131 + seed_scaled
  let mut value = index * 374761393 + n * 1442695041
  value = (value ^ (value >> 13)) * 1274126177
  value = value ^ (value >> 16)
  (value & 0x7FFFFFFF).to_double() / 2147483647.0
}

fn vfx_weather_field(u : Double, v : Double, seed : Int32, mode : Int32) -> Double {
  let cells = if mode == 0 { g_vfx_weather_cells0 } else if mode == 1 { g_vfx_weather_cells1 } else { g_vfx_weather_cells2 }
  let cs_tab = if mode == 0 { g_vfx_weather_cs0 } else if mode == 1 { g_vfx_weather_cs1 } else { g_vfx_weather_cs2 }
  let rows_tab = if mode == 0 { g_vfx_weather_rows0 } else if mode == 1 { g_vfx_weather_rows1 } else { g_vfx_weather_rows2 }
  let seed_scaled = seed * 6571
  let mut sum = 0.0
  let mut total = 0.0
  let mut amp = 0.5
  let uu = vfx_weather_wrap_mod(u, 256.0)
  let vv = vfx_weather_wrap_mod(v, 128.0)
  let mut oi = 0
  while oi < cells.length() {
    let n = cells[oi]
    let cs = cs_tab[oi]
    let rows_i = rows_tab[oi]
    let rows = rows_i.to_double()
    let gx = uu / cs
    let gy = vv / 128.0 * rows
    let ix = gx.floor().to_int()
    let iy = gy.floor().to_int()
    let fx = gx - ix.to_double()
    let fy = gy - iy.to_double()
    let sx = fx * fx * (3.0 - 2.0 * fx)
    let sy = fy * fy * (3.0 - 2.0 * fy)
    let ix0 = vfx_weather_wrap_int(ix, n)
    let ix1 = vfx_weather_wrap_int(ix + 1, n)
    let iy0 = vfx_weather_wrap_int(iy, rows_i)
    let iy1 = vfx_weather_wrap_int(iy + 1, rows_i)
    let a00 = vfx_weather_cell(ix0, iy0, seed_scaled, n)
    let a10 = vfx_weather_cell(ix1, iy0, seed_scaled, n)
    let a01 = vfx_weather_cell(ix0, iy1, seed_scaled, n)
    let a11 = vfx_weather_cell(ix1, iy1, seed_scaled, n)
    let top = a00 + (a10 - a00) * sx
    let bot = a01 + (a11 - a01) * sx
    sum += (top + (bot - top) * sy) * amp
    total += amp
    amp *= 0.5
    oi += 1
  }
  sum / total
}

///|
fn vfx_weather_xy(v : VfxWeatherView, x : Double, y : Double) -> (Int32, Int32) { (vfx_weather_round((x.floor().to_int() + v.ox).to_double() * vfx_target_w().to_double() / v.sw.to_double()), vfx_weather_round((y.floor().to_int() + v.oy).to_double() * vfx_target_h().to_double() / v.sh.to_double())) }

///|
fn vfx_weather_each(field : CreatureField, v : VfxWeatherView, x0 : Double, y0 : Double, x1 : Double, y1 : Double, draw : (Double, Double, Int32, Int32) -> Unit) -> Unit {
  let tw = field.width.to_double()
  let th = field.height.to_double()
  let ax = vfx_weather_clamp_i(((x0 + v.ox.to_double()) * tw / v.sw.to_double()).floor().to_int(), 0, field.width - 1)
  let bx = vfx_weather_clamp_i(((x1 + v.ox.to_double()) * tw / v.sw.to_double()).ceil().to_int(), 0, field.width - 1)
  let ay = vfx_weather_clamp_i(((y0 + v.oy.to_double()) * th / v.sh.to_double()).floor().to_int(), 0, field.height - 1)
  let by = vfx_weather_clamp_i(((y1 + v.oy.to_double()) * th / v.sh.to_double()).ceil().to_int(), 0, field.height - 1)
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
let g_vfx_weather_stops5 : FixedArray[Int32] = FixedArray::from_array([0, 1, 2, 3, 4, 4, 4, 4, 4])
let g_vfx_weather_stops6 : FixedArray[Int32] = FixedArray::from_array([0, 1, 2, 2, 3, 4, 4, 4, 4])
let g_vfx_weather_stops7 : FixedArray[Int32] = FixedArray::from_array([0, 1, 1, 2, 3, 3, 4, 4, 4])
let g_vfx_weather_stops8 : FixedArray[Int32] = FixedArray::from_array([0, 1, 1, 2, 2, 3, 3, 4, 4])

///|
fn vfx_weather_stop(i : Int32, steps : Int32) -> Int32 {
  if i >= 0 && i < 9 {
    if steps == 5 { g_vfx_weather_stops5[i] }
    else if steps == 6 { g_vfx_weather_stops6[i] }
    else if steps == 7 { g_vfx_weather_stops7[i] }
    else if steps == 8 { g_vfx_weather_stops8[i] }
    else { vfx_weather_clamp_i(vfx_weather_round(i.to_double() * 4.0 / (steps.to_double() - 1.0)), 0, 4) }
  } else {
    vfx_weather_clamp_i(vfx_weather_round(i.to_double() * 4.0 / (steps.to_double() - 1.0)), 0, 4)
  }
}

///|
fn vfx_weather_dot(field : CreatureField, palette : FixedArray[FixedArray[Int32]], v : VfxWeatherView, x : Double, y : Double, material : Int32, index : Int32, steps : Int32, alpha : Double, seed : Int32, light : Int32) -> Unit {
  let stop = vfx_weather_stop(index, steps)
  if !vfx_hd_target() {
    let (sx, sy) = vfx_weather_xy(v, x, y)
    vfx_paint_dither(field, palette, sx, sy, material, stop, alpha, seed, light)
    return
  }
  let tx = vfx_weather_round((x.floor().to_int() + v.ox).to_double() * VFX_WIDTH.to_double() / v.sw.to_double())
  let ty = vfx_weather_round((y.floor().to_int() + v.oy).to_double() * VFX_HEIGHT.to_double() / v.sh.to_double())
  vfx_paint_dither_block_hd(field, palette, tx, ty, material, stop, alpha, light)
}

///|
fn vfx_weather_line(field : CreatureField, palette : FixedArray[FixedArray[Int32]], v : VfxWeatherView, x0 : Double, y0 : Double, x1 : Double, y1 : Double, material : Int32, index : Int32, steps : Int32, light : Int32) -> Unit {
  let stop = vfx_weather_stop(index, steps)
  if !vfx_hd_target() {
    let (ax, ay) = vfx_weather_xy(v, x0, y0)
    let (bx, by) = vfx_weather_xy(v, x1, y1)
    vfx_line(field, palette, ax, ay, bx, by, material, stop, light)
    return
  }
  let ax = vfx_weather_round((x0.floor().to_int() + v.ox).to_double() * VFX_WIDTH.to_double() / v.sw.to_double())
  let ay = vfx_weather_round((y0.floor().to_int() + v.oy).to_double() * VFX_HEIGHT.to_double() / v.sh.to_double())
  let bx = vfx_weather_round((x1.floor().to_int() + v.ox).to_double() * VFX_WIDTH.to_double() / v.sw.to_double())
  let by = vfx_weather_round((y1.floor().to_int() + v.oy).to_double() * VFX_HEIGHT.to_double() / v.sh.to_double())
  vfx_paint_line_hd(field, palette, ax, ay, bx, by, material, stop, light)
}

///|

fn vfx_weather_bayer(x : Int32, y : Int32) -> Double { vfx_bayer(x, y) }

///|
fn vfx_weather_trips(t : Double, duration : Double, count : Int32, seed : Int32, m0 : Int32, m1 : Int32, emit : (Double, Int32, Int32, Int32) -> Unit) -> Unit { for i in (0)..<(count) { let m = m0 + (vfx_weather_rand4(seed, i, 72, 1) * (m1 - m0 + 1).to_double()).floor().to_int(); let s = t / duration * m.to_double() + vfx_weather_rand4(seed, i, 71, 2); let k = s.floor().to_int(); emit(s - k.to_double(), k, m, i) } }

///|
fn vfx_weather_sparkle(field : CreatureField, palette : FixedArray[FixedArray[Int32]], v : VfxWeatherView, x : Double, y : Double, arm : Double, material : Int32, index : Int32, steps : Int32, cool : Int32, strength : Double, seed : Int32) -> Unit { let n = arm.round().to_int(); if n < 1 { return }; let xx = x.floor().to_int(); let yy = y.floor().to_int(); for d in (1)..=(n) { let ci = if d.to_double() > n.to_double() * 0.6 { cool } else { index }; for p in g_vfx_weather_cardinal { let (dx, dy) = p; vfx_weather_dot(field, palette, v, (xx + dx * d).to_double(), (yy + dy * d).to_double(), material, ci, steps, 1.0, seed, 25) } }; if n >= 3 { for p in g_vfx_weather_diagonal { let (dx, dy) = p; vfx_weather_dot(field, palette, v, (xx + dx).to_double(), (yy + dy).to_double(), material, index, steps, 1.0, seed, 15) } }; if n >= 6 { for p in g_vfx_weather_corner2 { let (dx, dy) = p; vfx_weather_dot(field, palette, v, (xx + dx).to_double(), (yy + dy).to_double(), material, cool, steps, 1.0, seed, 10) } }; vfx_weather_dot(field, palette, v, xx.to_double(), yy.to_double(), material, steps - 1, steps, 1.0, seed, 70); let (sx, sy) = vfx_weather_xy(v, x, y); vfx_light(field, sx, sy, 4 + n * 2, (strength * 120.0).to_int()) }

///|
fn vfx_weather_petal(field : CreatureField, palette : FixedArray[FixedArray[Int32]], v : VfxWeatherView, x : Double, y : Double, len : Double, ang : Double, flip : Double, alpha : Double, seed : Int32) -> Unit { let fs = 0.3 + 0.7 * flip.abs(); let back = flip < -0.2; let c = @math.cos(ang); let s = @math.sin(ang); let e = len + 1.0; vfx_weather_each(field, v, x - e, y - e, x + e, y + e, fn(px, py, sx, sy) -> Unit { let dx = px - x; let dy = py - y; let u = (dx * c + dy * s) / len; let vv = (-dx * s + dy * c) / (len * fs); if u < -1.0 || u > 1.0 { return }; let hw = 0.55 * (1.0 - u * u).sqrt() * (1.0 + 0.35 * u); if vv.abs() > hw || (u > 0.7 && vv.abs() < 0.12) { return }; let ci = if u > 0.45 && vv < 0.1 { if back { 3 } else { 5 } } else if u < -0.45 { if back { 1 } else { 2 } } else if vv < 0.0 { if back { 3 } else { 4 } } else { if back { 2 } else { 3 } }; vfx_paint_dither(field, palette, sx, sy, 0, vfx_weather_stop(ci, 6), alpha, sx * 71 + sy * 37 + seed, if ci >= 4 { 20 } else { 0 }) }) }

///|
fn vfx_weather_leaf(field : CreatureField, palette : FixedArray[FixedArray[Int32]], v : VfxWeatherView, x : Double, y : Double, size : Double, ang : Double, flip : Double, shape : Int32, material : Int32, alpha : Double, seed : Int32) -> Unit { let back = flip < -0.25; let fs = 0.35 + 0.65 * flip.abs(); let c = @math.cos(ang); let s = @math.sin(ang); let ll = size; let ww = size * 0.9; let ext = size + 1.5; vfx_weather_each(field, v, x - ext, y - ext, x + ext, y + ext, fn(px, py, sx, sy) -> Unit { let dx = px - x; let dy = py - y; let u = (dx * c + dy * s) / ll; let vv = (-dx * s + dy * c) / (ww * fs); if u < -1.25 || u > 1.1 { return }; let d = if shape == 0 { if u.abs() >= 1.0 { 9.0 } else { vv * vv / (0.36 * (1.0 - u * u) * (1.15 - 0.3 * u)) } } else if shape == 1 { let r = (u * u + vv * vv * 1.21).sqrt(); let a = @math.atan2(vv, u); r / (0.62 + 0.38 * @math.pow(@math.cos(2.5 * a).abs(), 1.5)) } else { if u.abs() >= 1.0 { 9.0 } else { vv * vv / (0.16 * (1.0 - u * u)) } }; if u < -0.92 && (vv * ww * fs).abs() < 0.5 { vfx_paint_dither(field, palette, sx, sy, material, 0, alpha, sx * 71 + sy * 37, 0); return }; if d > 1.32 { return }; let ci = if d > 1.0 { 0 } else if (vv * ww * fs).abs() < 0.45 && u > -0.9 && u < 0.75 { if back { 2 } else { 1 } } else if vv < -0.15 { if back { 3 } else { 4 } } else if vv < 0.35 { if back { 2 } else { 3 } } else { if back { 1 } else { 2 } }; vfx_paint_dither(field, palette, sx, sy, material, vfx_weather_stop(ci, 6), alpha, sx * 71 + sy * 37 + seed, if ci >= 4 { 20 } else { 0 }) }) }

///|
fn vfx_weather_blur(src : FixedArray[Double], dst : FixedArray[Double], tmp : FixedArray[Double], radius : Int32) -> Unit { let w = vfx_target_w(); let h = vfx_target_h(); let n = 2 * radius + 1; let n_d = n.to_double(); for y in (0)..<(h) { let mut acc = 0.0; let o = y * w; for x in (-radius)..<(w + radius) { if x + radius < w { acc += src[o + (if w - 1 < x + radius { w - 1 } else { x + radius })] }; if x - radius - 1 >= 0 { acc -= src[o + x - radius - 1] }; if x >= 0 && x < w { tmp[o + x] = acc / n_d } } }; for x in (0)..<(w) { let mut acc = 0.0; for y in (-radius)..<(h + radius) { if y + radius < h { acc += tmp[(if h - 1 < y + radius { h - 1 } else { y + radius }) * w + x] }; if y - radius - 1 >= 0 { acc -= tmp[(y - radius - 1) * w + x] }; if y >= 0 && y < h { dst[y * w + x] = acc / n_d } } } }

///|
/// Reusable per-target aura buffers: aurora accumulates into intensity/hue and
/// blur/tmp are fully overwritten by the separable blur. Reusing them avoids
/// allocating four target-sized double arrays on every frame.
priv struct VfxWeatherScratch {
  mut intensity : FixedArray[Double]
  mut hue : FixedArray[Double]
  mut blur : FixedArray[Double]
  mut tmp : FixedArray[Double]
}

///|
let g_vfx_weather_scratch : VfxWeatherScratch = {
  intensity: FixedArray::make(0, 0.0),
  hue: FixedArray::make(0, 0.0),
  blur: FixedArray::make(0, 0.0),
  tmp: FixedArray::make(0, 0.0),
}

///|
fn vfx_weather_aurora_arrays(cells : Int32) -> (FixedArray[Double], FixedArray[Double], FixedArray[Double], FixedArray[Double]) {
  let scratch = g_vfx_weather_scratch
  if scratch.intensity.length() != cells {
    scratch.intensity = FixedArray::make(cells, 0.0)
    scratch.hue = FixedArray::make(cells, 0.0)
    scratch.blur = FixedArray::make(cells, 0.0)
    scratch.tmp = FixedArray::make(cells, 0.0)
  } else {
    for i in 0..<cells {
      scratch.intensity[i] = 0.0
      scratch.hue[i] = 0.0
    }
  }
  (scratch.intensity, scratch.hue, scratch.blur, scratch.tmp)
}

///|
fn vfx_weather_aurora(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let v = vfx_weather_view(320, 180, 160, 180); let tau = 6.283185307179586; let s = seed; for i in (0)..<(150) { let x = -160.0 + vfx_weather_rand4(s, i, 1, 1) * 320.0; let y = -180.0 + vfx_weather_rand4(s, i, 2, 2) * 175.0; let r = vfx_weather_rand4(s, i, 3, 3); let c = 1 + (vfx_weather_rand4(s, i, 4, 4) * 4.0).floor().to_int(); let tw = 0.5 + 0.5 * @math.sin(tau * c.to_double() * time / 12.0 + vfx_weather_rand4(s, i, 5, 5) * tau); if r < 0.6 { vfx_weather_dot(field, palette, v, x, y, 1, 3, 7, 0.35 + 0.5 * tw, seed + i, 10) } else if r < 0.95 { vfx_weather_dot(field, palette, v, x, y, 1, if r < 0.9 { 5 } else { 6 }, 7, 1.0, seed + i, 25) } else { vfx_weather_sparkle(field, palette, v, x, y, 1.0 + (tw * 2.0).round(), 1, 5, 7, 4, 0.35 * tw, seed + i) } }
  let tw = vfx_target_w(); let th = vfx_target_h(); let cells = tw * th; let (intensity, hue, blur, tmp) = vfx_weather_aurora_arrays(cells); let breath = 0.75 + 0.25 * @math.sin(time / 12.0 * tau - 1.2); let curtains = g_vfx_weather_aurora_curtains; let phase = time / 12.0 * tau; let phase2 = time / 12.0 * tau * 2.0; let phase7 = time / 12.0 * tau * 7.0; let drift_a = 512.0 * time / 12.0; let drift_b = 512.0 * time / 12.0 * 0.7; let drift_c = 256.0 * time / 12.0; let curtain_stop = vfx_weather_stop(5, 7)
  for n in (0)..<(curtains.length()) { let (cy, slope, amp, lam, fold, flam, height, kk, s0, s1, rip, hue0) = curtains[n]; let mut p1 = 0.0; let mut p2 = 0.0; let mut lastx = -999.0; let mut s = s0; while s < s1 { let x = s + fold * @math.sin(tau * s / flam + phase + n.to_double() * 2.0) + 5.0 * @math.sin(tau * s / 64.0 + phase2 + n.to_double()); let hem = cy + slope * s + amp * @math.sin(tau * s / lam + phase + n.to_double() * 1.7) + rip * @math.sin(tau * s / 23.0 - phase7 + n.to_double()); let env = vfx_weather_smooth(s0, s0 + 60.0, s) * (1.0 - vfx_weather_smooth(s1 - 70.0, s1, s)); let r1 = vfx_clamp((vfx_weather_field(s * 5.0 - drift_a + n.to_double() * 40.0, 10.0 + n.to_double() * 30.0, seed * 5 + 1, 1) - 0.38) * 3.2, 0.0, 1.0); let r2 = vfx_clamp((vfx_weather_field(s * 4.3 + drift_b + n.to_double() * 90.0, 50.0 + n.to_double() * 13.0, seed * 5 + 1, 1) - 0.35) * 3.0, 0.0, 1.0); let patch = vfx_weather_field(s * 0.7 + drift_c + n.to_double() * 17.0, 80.0 + n.to_double() * 9.0, seed * 5 + 1, 1); let k = kk * env * breath * (0.2 + 0.8 * r1) * (0.3 + 1.4 * (if 0.0 > patch - 0.3 { 0.0 } else { patch - 0.3 })); let h = height * (0.45 + 0.75 * r2) * (0.75 + 0.5 * patch); if p1 > 0.75 && p1 >= p2 && p1 >= r1 && (x - lastx).abs() > 2.0 && k > 0.25 { let nn = (h * 0.9).round().to_int(); for j in (1)..<(nn) { let u = j.to_double() / nn.to_double(); let (sx, sy) = vfx_weather_xy(v, x, hem - 1.0 - j.to_double()); vfx_paint_dither(field, palette, sx, sy, if u < 0.6 { 0 } else { 1 }, curtain_stop, (if 0.85 < k * 0.9 { 0.85 } else { k * 0.9 }) * @math.pow(1.0 - u, 1.3), sx * 71 + sy * 37, 25) }; vfx_weather_dot(field, palette, v, x, hem - 1.0, 0, 6, 7, 1.0, seed + n, 55); lastx = x }; p2 = p1; p1 = r1; if k >= 0.01 { let xi = vfx_weather_round((x + 160.0) * tw.to_double() / 320.0); let fr = ((x + 160.0) * tw.to_double() / 320.0 - xi.to_double()) * 2.0; let topy = (if 0.0 > (hem - h + 180.0) * th.to_double() / 180.0 { 0.0 } else { (hem - h + 180.0) * th.to_double() / 180.0 }).floor().to_int(); let boty = (if (th - 1).to_double() < (hem + 180.0) * th.to_double() / 180.0 { (th - 1).to_double() } else { (hem + 180.0) * th.to_double() / 180.0 }).floor().to_int() + 2; let boty = if boty > th - 1 { th - 1 } else { boty }; let inv = 1.0 / h; let wk = k * (tw.to_double() / VFX_WIDTH.to_double()); let mut yy = topy; while yy <= boty { let local_pts = (yy.to_double() + 0.5) * 180.0 / th.to_double() - 180.0; let vv = (hem - local_pts - 0.5) * inv; let pr = if vv >= 0.0 { if vv < 0.035 { 2.6 } else if vv < 0.22 { 1.15 - vv } else { @math.pow(1.0 - vv, 1.5) * 0.9 } } else { (if 0.0 > 0.45 + vv * h * 0.16 { 0.0 } else { 0.45 + vv * h * 0.16 }) }; if pr > 0.0 && xi >= 0 && xi < tw { let hv = vfx_clamp(vv + hue0, 0.0, 1.0); let k0 = wk * 0.5 * (1.0 - fr / 2.0); let k1 = wk * 0.5 * fr / 2.0; let o = yy * tw + xi; intensity[o] += k0 * pr; hue[o] += k0 * pr * hv; if xi + 1 < tw { intensity[o + 1] += k1 * pr; hue[o + 1] += k1 * pr * hv } }; yy += 1 } }; s += 1.0 } }
  vfx_weather_blur(intensity, blur, tmp, 2); for sy in (0)..<(th) { for sx in (0)..<(tw) { let o = sy * tw + sx; let raw = intensity[o]; let bl = blur[o]; let mut k = if bl > 0.015 { (if 0.4 < bl * 0.6 { 0.4 } else { bl * 0.6 }) } else { 0.0 }; if raw >= 0.03 { let e = raw * 1.5 / (1.0 + raw * 1.5); let vv = hue[o] / raw; let th = if e > 0.45 { vfx_bayer(sx, sy) * 0.06 } else { 0.0 }; let mut lv = if e > 0.86 + th { 6 } else if e > 0.72 + th { 5 } else if e > 0.56 + th { 4 } else if e > 0.4 + th { 3 } else if e > 0.24 { 2 } else { 1 }; if vv > 0.35 { lv = (if lv < 5 { lv } else { 5 }) }; let material = if vv < 0.3 { 0 } else if vv < 0.5 { 0 } else { 1 }; if lv >= 3 { vfx_paint_dither(field, palette, sx, sy, material, vfx_weather_stop(lv, 7), vfx_clamp((e - 0.3) * 2.2, 0.0, 1.0), sx * 71 + sy * 37, 0) }; k += e * (if lv >= 3 { 0.28 } else { 0.72 }) }; vfx_light(field, sx, sy, 1, (k * 70.0).to_int()) } }
  let (sx, sy) = vfx_weather_xy(v, 0.0, -54.0); vfx_light(field, sx, sy, 54, 45)
}

///|
fn vfx_weather_blizzard(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let v = vfx_weather_view(320, 180, 160, 170); let t = time; let tau = 6.283185307179586; let s = seed; let gust = fn(x : Double) -> Double { 0.5 + 0.5 * @math.sin(tau * ((x + 160.0) / 400.0 - 2.0 * t / 8.0) + 0.8) }; let bank = fn(x : Double) -> Double { -2.0 + 1.2 * @math.sin(x * 0.05 + 2.0) + 0.8 * @math.sin(x * 0.15 + 1.0) }
  let (gust_col, wv_col, u_col) = vfx_weather_column_scratch(field)
  for near in [false, true] {
    let shift = 256.0 * (if near { 3.0 } else { 2.0 }) * t / 8.0
    let y0 = if near { -110.0 } else { -170.0 }
    let near_add = if near { 2.0 } else { 0.0 }
    let sy_scale = if near { 4.5 } else { 3.2 }
    let near_seed = s * 3 + 7 + (if near { 1 } else { 0 })
    let near_bias = if near { 0.58 } else { 0.54 }
    let phase = tau * t / 8.0
    // gust/wv/field-u depend only on the target column, never on y.
    for sx in (0)..<(field.width) {
      let i = sx.to_double() * 2.0 - 160.0
      gust_col[sx] = gust(i)
      wv_col[sx] = 5.0 * @math.sin((i - 160.0) * 0.021 - phase + near_add)
      u_col[sx] = (i - 160.0) * 0.16 - shift
    }
    vfx_weather_each(field, v, -160.0, y0, 160.0, 4.0, fn(_x, y, sx, sy) -> Unit { let g = gust_col[sx]; let wv = wv_col[sx]; let n = vfx_weather_field(u_col[sx], (y + wv) * sy_scale + 40.0, near_seed, 0); let d = (n - near_bias) * 2.2 * (0.35 + g) * (if near { vfx_weather_smooth(-110.0, -40.0, y) } else { 1.0 }); if near { if d > 0.02 { vfx_paint_dither(field, palette, sx, sy, 0, vfx_weather_stop(6, 8), (if 0.5 < d { 0.5 } else { d }), sx * 71 + sy * 37, if d > 0.05 { (d * 20.0).to_int() } else { 0 }) } } else { vfx_paint_dither(field, palette, sx, sy, 0, if d > 0.08 { vfx_weather_stop(5, 8) } else { vfx_weather_stop(3, 8) }, 0.3 + 0.12 * g + (if 0.42 < (if 0.0 > d { 0.0 } else { d }) { 0.42 } else { (if 0.0 > d { 0.0 } else { d }) }), sx * 71 + sy * 37, if d > 0.05 { (d * 20.0).to_int() } else { 0 }) } })
  }
  let layers = g_vfx_weather_blizzard_layers
  for l in (0)..<(layers.length()) { let (n, m0, m1, l0, l1, d0, d1, c0, c1, c2) = layers[l]; vfx_weather_trips(t, 8.0, n, s * 17 + l, m0, m1, fn(u, k, m, i) -> Unit { let j = vfx_weather_wrap_int(k, m); let r = fn(q : Int32) -> Double { vfx_weather_rand4(s * 17 + l, i, j, q) }; let drop = d0 + r(3) * (d1 - d0); let x = -190.0 + 380.0 * u; let y = -178.0 + r(1) * 182.0 + drop * u + 3.0 * @math.sin(u * tau * (1.0 + r(5)) + r(6) * 6.0); if y > bank(x) - 1.0 { return }; let g = gust(x); if l != 2 && r(7) > 0.45 + 0.75 * g { return }; let ll = (l0 + r(2) * (l1 - l0)) * (0.7 + 0.6 * g); let dx = 380.0 / (8.0 / m.to_double()); let dy = drop / (8.0 / m.to_double()); let len = (dx * dx + dy * dy).sqrt(); let ux = dx / len; let uy = dy / len; vfx_weather_line(field, palette, v, x - ux * ll, y - uy * ll, x - ux * ll * 0.45, y - uy * ll * 0.45, 0, c0, 8, 0); vfx_weather_line(field, palette, v, x - ux * ll * 0.45, y - uy * ll * 0.45, x - ux, y - uy, 0, c1, 8, 10); vfx_weather_dot(field, palette, v, x, y, 0, if g > 0.6 && l == 2 { 7 } else { c2 }, 8, 1.0, seed + i, if l == 2 { 25 } else { 10 }) }) }
  let bank_col = wv_col
  let snow_gust_col = u_col
  for sx in (0)..<(field.width) {
    let x = (sx.to_double() + 0.5) * 320.0 / field.width.to_double() - 160.0
    bank_col[sx] = bank(x)
    snow_gust_col[sx] = 0.4 + gust(x)
  }
  let snow_drift = 1024.0 * t / 8.0
  vfx_weather_each(field, v, -160.0, -16.0, 160.0, 9.0, fn(x, y, sx, sy) -> Unit { let top = bank_col[sx]; let d = y - top; if d >= 0.0 { vfx_paint(field, palette, sx, sy, 0, if d < 1.0 { 4 } else if d < 2.0 { vfx_weather_stop(6, 8) } else if d < 4.0 { vfx_weather_stop(5, 8) } else { vfx_weather_stop(4, 8) }, if d < 1.0 { 45 } else { 10 }); return }; if y < -14.0 { return }; let n = vfx_weather_field(x * 0.5 - snow_drift, y * 3.0 + 9.0, s * 5 + 1, 0); let sp = (n - 0.5) * 3.0 * vfx_weather_smooth(-14.0, -1.0, y) * snow_gust_col[sx]; if sp > 0.02 { vfx_paint_dither(field, palette, sx, sy, 0, vfx_weather_stop(6, 8), (if 0.55 < sp { 0.55 } else { sp }), sx * 71 + sy * 37, 15) } })
  vfx_weather_trips(t, 8.0, 40, s * 23, 8, 10, fn(u, k, m, i) -> Unit { let j = vfx_weather_wrap_int(k, m); let x = -175.0 + 350.0 * u; let y = bank(x) - 1.0 - vfx_weather_rand4(s, i, j, 1) * 6.0 * @math.sin(u * 9.0 + i.to_double()).abs(); vfx_weather_dot(field, palette, v, x, y, 0, if vfx_weather_rand4(s, i, j, 2) < 0.5 { 7 } else { 6 }, 8, 1.0, seed + i, 25); vfx_weather_dot(field, palette, v, x - 1.0, y, 0, 5, 8, 1.0, seed + i, 10) })
  let (sx, sy) = vfx_weather_xy(v, 0.0, -2.0); vfx_light(field, sx, sy, 40, 55)
}

///|
fn vfx_weather_cherry(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let v = vfx_weather_view(320, 180, 160, 170); let t = time; let tau = 6.283185307179586; let s = seed; let gust = fn(tt : Double) -> Double { 22.0 * @math.sin(tau * tt / 10.0 + 0.4) + 7.0 * @math.sin(tau * 2.0 * tt / 10.0 - 1.0) }
  vfx_weather_each(field, v, -160.0, -170.0, 160.0, 9.0, fn(_x, y, sx, sy) -> Unit { let k = (y + 170.0) / 180.0; vfx_paint_dither(field, palette, sx, sy, 0, if k < 0.35 { 0 } else if k < 0.7 { 1 } else { 2 }, 0.3 + 0.12 * k, sx * 71 + sy * 37, 0) })
  for i in (0)..<(46) { let x = -164.0 + vfx_weather_rand4(s, i, 71, 1) * 328.0; let y = 1.0 + (vfx_weather_rand4(s, i, 72, 2) * 3.0).floor() * 2.0; vfx_weather_petal(field, palette, v, x, y, 2.6 + vfx_weather_rand4(s, i, 73, 3), (vfx_weather_rand4(s, i, 74, 4) - 0.5) * 1.2, 0.5, 1.0, seed + i) }
  for near in [false, true] { let n = if near { 54 } else { 90 }; vfx_weather_trips(t, 10.0, n, s * 7 + (if near { 1 } else { 0 }), 1, 2, fn(u, k, m, i) -> Unit { let j = vfx_weather_wrap_int(k, m); let r = fn(q : Int32) -> Double { vfx_weather_rand4(s * 7 + (if near { 1 } else { 0 }), i, j, q) }; let dur = 10.0 / m.to_double(); let tf = dur * 0.84; let a = (if u * dur < tf { u * dur } else { tf }); let rest = u * dur - tf; let born = t - u * dur; let x0 = -200.0 + r(1) * 330.0; let y0 = -184.0; let vy = ((if near { 2.0 } else { 0.0 }) + 1.0 - y0) / tf; let vx = 9.0 + r(2) * 10.0; let rho = (if near { 3.0 } else { 2.0 }) + r(3) * 3.0; let w = 2.2 + r(4) * 2.8; let ph = r(5) * tau; let gk = if near { 1.0 } else { 0.6 }; let at = fn(aa : Double) -> (Double, Double) { (x0 + vx * aa + (gust(born + aa) - gust(born)) * gk + rho * @math.cos(w * aa + ph), y0 + vy * aa + rho * 0.6 * @math.sin(w * aa + ph)) }; let len = (if near { 3.6 } else { 2.6 }) + r(6) * 1.1; if rest > 0.0 { let (x, y) = at(tf); let fade = 1.0 - rest / (dur - tf); if fade > 0.15 { vfx_weather_petal(field, palette, v, x, y, len * (0.35 + 0.65 * fade), (r(7) - 0.5) * 1.2, 0.5, 1.0, seed + i) }; return }; let (x, y) = at(a); let flip = @math.cos(r(8) * tau + a * (3.0 + r(9) * 5.0)); let ang = r(10) * tau + a * (r(11) - 0.5) * 3.0; vfx_weather_petal(field, palette, v, x, y, len, ang, flip, 1.0, seed + i); if flip > 0.9 { vfx_weather_dot(field, palette, v, x, y - 1.0, 0, 5, 6, 1.0, seed + i, 55) } }) }
  vfx_weather_trips(t, 10.0, 7, s * 31, 1, 1, fn(u, k, m, i) -> Unit { let _ = (k, m); let r = fn(q : Int32) -> Double { vfx_weather_rand4(s * 31, i, q, 1) }; if u > 0.9 { return }; let y = -190.0 + 193.0 * (if 1.0 < u / 0.9 { 1.0 } else { u / 0.9 }); let born = t - u * 10.0; let x = -190.0 + r(1) * 330.0 + 14.0 * u + (gust(t) - gust(born)) + 6.0 * @math.sin(u * tau * 2.0 + r(2) * 6.0); let rot = r(3) * tau + u * 10.0 * (r(4) - 0.5) * 2.0; let rr = 3.6 + r(5) * 1.2; for p in (0)..<(5) { let a = rot + p.to_double() * tau / 5.0; vfx_weather_petal(field, palette, v, x + @math.cos(a) * rr * 0.75, y + @math.sin(a) * rr * 0.75, rr * 0.7, a, 1.0, 1.0, seed + i) }; vfx_weather_dot(field, palette, v, x, y, 0, 5, 6, 1.0, seed + i, 65) })
  let (sx, sy) = vfx_weather_xy(v, 0.0, 74.0); vfx_light(field, sx, sy, 34, 20)
}

///|
fn vfx_weather_clouds(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let v = vfx_weather_view(320, 180, 160, 180); let t = time; let tau = 6.283185307179586; let s = seed; let mx = 92.0; let my = -128.0; let mr = 12.0
  vfx_weather_each(field, v, mx - mr - 1.0, my - mr - 1.0, mx + mr + 1.0, my + mr + 1.0, fn(x, y, sx, sy) -> Unit { let dx = x - mx; let dy = y - my; let d = (dx * dx + dy * dy).sqrt() / mr; if d > 1.0 { return }; let sea = (dx + 4.0) * (dx + 4.0) + (dy + 2.0) * (dy + 2.0) < 14.0 || (dx - 3.0) * (dx - 3.0) + (dy - 4.0) * (dy - 4.0) < 9.0 || (dx - 5.0) * (dx - 5.0) + (dy + 5.0) * (dy + 5.0) < 4.0; let ci = if d > 0.86 { if dx + dy < 0.0 { 6 } else { 7 } } else if sea { 5 } else if d < 0.5 && dx + dy < 0.0 { 7 } else { 7 }; vfx_paint(field, palette, sx, sy, 0, vfx_weather_stop(ci, 8), if ci == 7 { 45 } else { 20 }) })
  let layers = g_vfx_weather_cloud_layers
  for j in (0)..<(layers.length()) { let (n, w0, w1, h0, h1, y0, y1, drift, life0, life1, t0, t1, t2, t3, alpha) = layers[j]; for i in (0)..<(n) { let r = fn(q : Int32) -> Double { vfx_weather_rand4(s, j * 100 + i, q, 1) }; let life = life0 + r(1) * (life1 - life0); let age = vfx_weather_wrap_mod(t - r(2) * 12.0, 12.0); if age >= life { continue }; let u = age / life; let grow = (if 1.0 < u * 4.0 { 1.0 } else { u * 4.0 }) * (if 1.0 < (1.0 - u) * 4.0 { 1.0 } else { (1.0 - u) * 4.0 }); let w = (w0 + r(3) * (w1 - w0)) * (0.6 + 0.4 * grow); let x0 = -200.0 + r(4) * 330.0 + drift * age; let base = y0 + r(5) * (y1 - y0); let h = (h0 + r(6) * (h1 - h0)) * grow; if h < 1.5 { continue }; let pn = 4 + (r(7) * 4.0).floor().to_int(); let puffs = g_vfx_weather_puffs; let mut puff_count = 0; for k in (0)..<(pn) { let f = (k.to_double() + 0.5) / pn.to_double(); let rr = h * (0.5 + 0.35 * @math.sin(3.141592653589793 * f)) * (0.75 + 0.5 * r(10 + k)) * (1.0 + 0.06 * @math.sin(tau * t / 12.0 + k.to_double() + i.to_double())); puffs[puff_count] = (x0 + w * (f - 0.5) + (r(20 + k) - 0.5) * 6.0, base - rr * 0.3 - r(30 + k) * h * 0.15, rr); puff_count += 1 }; for k in (0)..<(1 + (r(8) * 3.0).floor().to_int()) { let f = 0.3 + r(40 + k) * 0.4; let rr = h * (0.75 + 0.35 * r(50 + k)) * (1.0 + 0.05 * @math.sin(tau * t / 12.0 + k.to_double() * 2.0 + i.to_double())); puffs[puff_count] = (x0 + w * (f - 0.5), base - h * 0.55 - rr * 0.2, rr); puff_count += 1 }; let x1 = x0 - w * 0.5 - h; let x2 = x0 + w * 0.5 + h; vfx_weather_each(field, v, x1, base - h * 2.0, x2, base + 6.0, fn(x, _y, sx, sy) -> Unit { let mut top = 1.0e9; let mut top2 = 1.0e9; for p in 0..<puff_count { let (px, py, rr) = puffs[p]; let dx = x - px; if dx * dx >= rr * rr { continue }; let yy = py - (rr * rr - dx * dx).sqrt(); if yy < top { top2 = top; top = yy } else if yy < top2 { top2 = yy } }; if top > 1.0e8 { return }; let end = (if x - x1 < x2 - x { x - x1 } else { x2 - x }) / h; let bot = base + 1.5 + @math.sin(x * 0.21 + i.to_double()) * 0.8 - (if end < 1.0 { (1.0 - end) * 4.0 } else { 0.0 }); if bot <= top { return }; let height = bot - top; let inner = if top2 - top > 2.5 && top2 < bot - 2.0 { top2.floor().to_int() } else { -999 }; let th = vfx_weather_bayer(sx, sy) * 0.12; let cloud_alpha = alpha * (if 1.0 < grow * 1.5 { 1.0 } else { grow * 1.5 }); for yy in (top.floor().to_int())..<(bot.floor().to_int()) { let d = yy.to_double() + 0.5 - top; let q = d / height; let md = ((x - mx) * (x - mx) + (yy.to_double() - my) * (yy.to_double() - my)).sqrt(); let mut ci = if d < 1.0 { t3 } else if q < 0.25 + th { t2 } else if q < 0.62 + th { t1 } else { t0 }; if yy == inner { ci = (if ci > t2 { ci } else { t2 }) }; if bot - yy.to_double() - 0.5 < 1.0 && q > 0.5 { ci = (if 0 > t0 - 1 { 0 } else { t0 - 1 }) }; if md < 46.0 && (d < 2.0 || yy == inner || q < 0.3) { ci += if md < 24.0 { 2 } else { 1 } }; vfx_paint_dither(field, palette, sx, sy, 0, vfx_weather_stop((if 7 < ci { 7 } else { ci }), 8), cloud_alpha, sx * 71 + sy * 37, if d < 1.0 && md < 46.0 { ((1.0 - md / 46.0) * 90.0).to_int() } else { 0 }) } }) } }
  let (sx, sy) = vfx_weather_xy(v, mx, my); vfx_light(field, sx, sy, 40, 65)
}

///|
fn vfx_weather_leaves(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let v = vfx_weather_view(320, 180, 160, 170); let t = time; let tau = 6.283185307179586; let s = seed; let gust = fn(tt : Double) -> Double { 16.0 * @math.sin(tau * tt / 10.0 - 1.2) + 5.0 * @math.sin(tau * 3.0 * tt / 10.0) }; let hc = fn(th : Double) -> Double { let k = ((th + 1.5707963267948966) / 3.141592653589793).floor().to_int(); 2.0 * k.to_double() + 1.0 + @math.sin(th - k.to_double() * 3.141592653589793) }
  vfx_weather_each(field, v, -160.0, -170.0, 160.0, 9.0, fn(_x, y, sx, sy) -> Unit { let k = (y + 170.0) / 180.0; vfx_paint_dither(field, palette, sx, sy, 0, if k < 0.4 { 0 } else if k < 0.75 { 1 } else { 2 }, 0.32 + 0.1 * k, sx * 71 + sy * 37, 0) }); for i in (0)..<(64) { let x = -164.0 + vfx_weather_rand4(s, i, 91, 1) * 328.0; let y = -1.0 + (vfx_weather_rand4(s, i, 92, 2) * 4.0).floor() * 2.0; let mat = (vfx_weather_rand4(s, i, 93, 3) * 3.0).floor().to_int(); vfx_weather_leaf(field, palette, v, x, y, 3.6 + vfx_weather_rand4(s, i, 94, 4) * 1.8, (vfx_weather_rand4(s, i, 95, 5) - 0.5) * 0.7, 0.45 + vfx_weather_rand4(s, i, 96, 6) * 0.25, (vfx_weather_rand4(s, i, 97, 7) * 3.0).floor().to_int(), mat, 1.0, seed + i) }
  for front in [false, true] { vfx_weather_trips(t, 10.0, 62, s * 19, 2, 3, fn(u, k, m, i) -> Unit { let j = vfx_weather_wrap_int(k, m); let r = fn(q : Int32) -> Double { vfx_weather_rand4(s * 19, i, j, q) }; let near = r(1) < 0.35; if near != front { return }; let dur = 10.0 / m.to_double(); let tf = dur * 0.72; let a = (if u * dur < tf { u * dur } else { tf }); let rest = u * dur - tf; let w = 1.7 + r(2) * 1.2; let ph0 = r(3) * tau; let amp = (if near { 14.0 } else { 8.0 }) + r(4) * 10.0; let x0 = -180.0 + r(5) * 340.0; let y0 = -186.0; let path = fn(aa : Double) -> Double { 0.45 * aa + 0.9 * (hc(w * aa + ph0) - hc(ph0)) / w }; let vy = (1.0 - y0) / path(tf); let born = t - u * dur; let xat = fn(aa : Double) -> Double { x0 + 7.0 * aa + @math.sin(w * aa + ph0) * amp + (gust(born + aa) - gust(born)) * (if near { 1.0 } else { 0.7 }) }; let size = (if near { 5.8 } else { 4.2 }) + r(6) * 1.6; let shape = (r(7) * 3.0).floor().to_int(); let mat = (r(8) * 3.0).floor().to_int(); if rest > 0.0 { vfx_weather_leaf(field, palette, v, xat(tf), 0.0, size, (r(9) - 0.5) * 0.5, 0.42, shape, mat, 1.0 - rest / (dur - tf), seed + i); return }; let x = xat(a); let y = y0 + vy * path(a); let tilt = @math.cos(w * a + ph0) * 0.75 + (if near { 0.0 } else { 0.3 }); let flip = @math.cos(r(10) * tau + a * (if r(11) < 0.3 { 5.0 } else { 1.2 })); vfx_weather_leaf(field, palette, v, x, y, size, tilt, flip, shape, mat, 1.0, seed + i); if flip > 0.86 { vfx_weather_dot(field, palette, v, x - @math.cos(tilt) * size * 0.3, y - @math.sin(tilt) * size * 0.3 - 1.0, mat, 5, 6, 1.0, seed + i, 45) } }) }
}

///|
fn vfx_weather_fireflies(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let v = vfx_weather_view(320, 180, 160, 170); let t = time; let tau = 6.283185307179586; let s = seed
  vfx_weather_each(field, v, -160.0, -170.0, 160.0, 9.0, fn(_x, y, sx, sy) -> Unit { let k = (y + 170.0) / 180.0; vfx_paint_dither(field, palette, sx, sy, 1, if k < 0.5 { 0 } else { 1 }, 0.48 + 0.14 * k, sx * 71 + sy * 37, 0) })
  let fly = fn(i : Int32) -> (Double, Double, Int32, Double) { let r = fn(q : Int32) -> Double { vfx_weather_rand4(s, i, q, 1) }; let depth = if i < 14 { 0 } else if i < 26 { 1 } else { 2 }; let k = g_vfx_weather_depth_scales[depth]; let cx = -150.0 + r(1) * 300.0; let cy = -16.0 - r(2) * (if depth == 2 { 70.0 } else { 130.0 }); let ax = (14.0 + r(3) * 26.0) * k; let ay = (8.0 + r(4) * 14.0) * k; let n1 = 1 + (r(5) * 2.0).floor().to_int(); let n2 = 1 + (r(6) * 3.0).floor().to_int(); let pos = fn(tt : Double) -> (Double, Double) { (cx + ax * @math.sin(tau * n1.to_double() * tt / 12.0 + r(7) * tau) + 10.0 * k * vfx_weather_loop_noise(tt / 12.0, 1.5, i * 3), cy + ay * @math.sin(tau * n2.to_double() * tt / 12.0 + r(8) * tau) + 6.0 * k * vfx_weather_loop_noise(tt / 12.0, 1.5, i * 3 + 1)) }; let per = 12.0 / (3 + (r(9) * 4.0).floor().to_int()).to_double(); let u = vfx_weather_wrap_mod(t / per + r(10), 1.0); let pulse = fn(vv : Double) -> Double { if vv < 0.06 { vv / 0.06 } else if vv < 0.14 { 1.0 } else if vv < 0.4 { 1.0 - (vv - 0.14) / 0.26 } else { 0.0 } }; let two = r(11) < 0.35; let glow = (if pulse(u) > (if two { pulse(u - 0.22) * 0.8 } else { 0.0 }) { pulse(u) } else { if two { pulse(u - 0.22) * 0.8 } else { 0.0 } }); let (x, y) = pos(t); (x, y, depth, glow) }
  let flies = g_vfx_weather_flies; for i in (0)..<(32) { flies[i] = fly(i) }; for front in [false, true] { let n = if front { 150 } else { 230 }; for i in (0)..<(n) { let r = fn(q : Int32) -> Double { vfx_weather_rand4(s * 3 + (if front { 1 } else { 0 }), i, q, 1) }; let x = -162.0 + (i.to_double() + r(1)) * 324.0 / n.to_double(); let h = (if front { 4.0 } else { 5.0 }) + r(2) * (if front { 8.0 } else { 11.0 }) + (if r(3) < 0.1 { 6.0 } else { 0.0 }); let base = (if front { 9.0 } else { 2.0 }) - r(4) * 3.0; let sway = (1.2 + r(5)) * @math.sin(tau * 2.0 * t / 12.0 - x * 0.03 + r(6)) + 0.6 * @math.sin(tau * 5.0 * t / 12.0 + x * 0.07); let tone = if front { 1 + (r(7) * 3.0).floor().to_int() } else { 1 + (r(7) * 2.0).floor().to_int() }; let mut tip = 0.0; for f in flies { let (fx, fy, depth, g) = f; if g <= 0.25 || depth == 0 { continue }; let d = ((fx - (x + sway)) * (fx - (x + sway)) + (fy - (base - h)) * (fy - (base - h))).sqrt(); if d < 28.0 { tip = (if tip > g * (1.0 - d / 28.0) { tip } else { g * (1.0 - d / 28.0) }) } }; for rr in (0)..<(h.to_int()) { let u = rr.to_double() / h; let ci = if u > 0.8 && tip > 0.2 { if tip > 0.55 && u > 0.9 { 3 } else { 2 } } else if u > 0.7 { (if 5 < tone + 1 { 5 } else { tone + 1 }) } else { tone }; vfx_weather_dot(field, palette, v, x + sway * u * u, base - rr.to_double(), 1, ci, 6, 1.0, seed + i, if ci >= 3 { 15 } else { 0 }) } } }
  for f in flies { let (x, y, depth, g) = f; if (depth == 2) != true { continue }; if depth == 0 { if g < 0.08 { continue }; vfx_weather_dot(field, palette, v, x, y, 0, if g > 0.6 { 4 } else { 3 }, 6, (if 1.0 < g * 1.6 { 1.0 } else { g * 1.6 }), seed + depth, (g * 70.0).to_int()) } else if depth == 1 { vfx_weather_dot(field, palette, v, x, y, 0, if g > 0.5 { 5 } else if g > 0.15 { 3 } else { 1 }, 6, 1.0, seed + depth, (g * 80.0).to_int()) } else { if g > 0.3 { for j in (1)..=(4) { let (tx, ty) = (x - @math.sin(j.to_double() * 0.7 + t * 2.0) * j.to_double(), y + j.to_double()); vfx_weather_dot(field, palette, v, tx, ty, 0, 2, 6, (g - 0.3) * (1.0 - j.to_double() / 5.0) * 1.3, seed + j, 10) } }; let dir = if @math.sin(t * 2.0 + y) >= 0.0 { 1.0 } else { -1.0 }; vfx_weather_dot(field, palette, v, x + dir, y, 0, 0, 6, 1.0, seed, 0); vfx_weather_dot(field, palette, v, x + dir * 2.0, y, 0, 0, 6, 1.0, seed, 0); vfx_weather_dot(field, palette, v, x, y, 0, if g > 0.3 { 5 } else { 1 }, 6, 1.0, seed, (g * 90.0).to_int()); let (sx, sy) = vfx_weather_xy(v, x, y); vfx_light(field, sx, sy, 28, (g * 110.0).to_int()) } }
  let (sx, sy) = vfx_weather_xy(v, 0.0, -18.0); vfx_light(field, sx, sy, 30, 35)
}

///|
fn vfx_fx_weather(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, phase : Double, seed : Int32, variant : Int32) -> Unit {
  let v = if variant < 0 { 0 } else { variant % 12 }
  if v == 0 { vfx_weather_aurora(field, palette, time, phase, seed) }
  else if v == 1 { vfx_weather_blizzard(field, palette, time, phase, seed) }
  else if v == 2 { vfx_weather_cherry(field, palette, time, phase, seed) }
  else if v == 3 { vfx_weather_clouds(field, palette, time, phase, seed) }
  else if v == 4 { vfx_weather_leaves(field, palette, time, phase, seed) }
  else if v == 5 { vfx_weather_fireflies(field, palette, time, phase, seed) }
  else if v == 6 { vfx_weather_fog(field, palette, time, phase, seed) }
  else if v == 7 { vfx_weather_god_rays(field, palette, time, phase, seed) }
  else if v == 8 { vfx_weather_rain(field, palette, time, phase, seed) }
  else if v == 9 { vfx_weather_shooting_stars(field, palette, time, phase, seed) }
  else if v == 10 { vfx_weather_snow(field, palette, time, phase, seed) }
  else { vfx_weather_storm(field, palette, time, phase, seed) }
}
