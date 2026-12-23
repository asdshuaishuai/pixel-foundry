///| Remaining weather recipes: fog, god rays, rain, shooting stars, snow and storm.
let g_vfx_weather_fog_thresholds : FixedArray[Double] = FixedArray::from_array([0.3, 0.5, 0.7])
let g_vfx_weather_fog_banks : FixedArray[(Double, Double, Double, Double, Double, Double, Int32, Int32, Int32, Int32, Double, Int32)] = FixedArray::from_array([(-84.0, -40.0, -20.0, 1.6, 2.2, 0.24, 2, 3, 4, 5, 16.0, 3), (-62.0, -24.0, -2.0, 1.0667, 2.5, 0.3, 2, 3, 4, 5, 22.0, 2), (-42.0, -8.0, 10.0, 0.8, 2.8, 0.36, 2, 3, 5, 6, 28.0, 1)])
let g_vfx_weather_ray_shafts : FixedArray[(Double, Double, Double, Int32, Double)] = FixedArray::from_array([(-0.27, 0.03, 0.65, 1, 0.006), (-0.17, 0.022, 0.55, 2, 0.005), (-0.07, 0.05, 1.0, 1, 0.008), (0.03, 0.018, 0.6, 3, 0.004), (0.12, 0.042, 0.85, 2, 0.007), (0.23, 0.026, 0.6, 1, 0.005)])
let g_vfx_weather_ray_cc : FixedArray[Double] = FixedArray::make(6, 0.0)
let g_vfx_weather_ray_hh : FixedArray[Double] = FixedArray::make(6, 0.0)
let g_vfx_weather_ray_kk : FixedArray[Double] = FixedArray::make(6, 0.0)
let g_vfx_weather_ray_strand : FixedArray[Double] = FixedArray::make(512, 0.0)
let g_vfx_weather_rain_layers : FixedArray[(Int32, Int32, Int32, Int32, Int32, Int32, Int32, Double, Double, Double, Double)] = FixedArray::from_array([(200, 10, 13, 2, 2, 2, 3, -80.0, -6.0, 0.0, 0.0), (150, 14, 17, 4, 2, 3, 4, -45.0, -2.0, 0.0, 0.0), (96, 19, 23, 7, 3, 4, 5, 0.0, 0.0, 0.0, 1.4), (42, 25, 29, 13, 3, 5, 7, 0.0, 0.0, 2.0, 6.5)])
let g_vfx_weather_meteors : FixedArray[(Double, Double, Double, Double, Double, Double, Double, Bool)] = FixedArray::from_array([(0.5, 60.0, -170.0, 2.45, 260.0, 0.55, 0.6, false), (1.9, -40.0, -176.0, 2.2, 220.0, 0.7, 0.8, false), (3.4, 150.0, -150.0, 2.62, 300.0, 0.45, 0.5, false), (4.6, 130.0, -178.0, 2.35, 240.0, 1.05, 1.4, true), (6.7, -90.0, -168.0, 2.05, 200.0, 0.6, 0.7, false), (7.9, 20.0, -160.0, 2.5, 280.0, 0.5, 0.6, false), (9.2, -10.0, -176.0, 2.28, 230.0, 0.8, 1.0, true)])
let g_vfx_weather_snow_layers : FixedArray[(Int32, Int32, Int32, Double, Double, Double, Double, Double)] = FixedArray::from_array([(230, 1, 2, 1.0, 1.0, 3.0, 3.0, 0.4), (140, 2, 3, 0.8, 3.0, 7.0, 6.0, 0.7), (24, 2, 3, 0.74, 8.0, 15.0, 9.0, 1.0)])
let g_vfx_weather_storm_flash_a : FixedArray[Double] = FixedArray::from_array([1.0, 0.62, 0.95, 0.4, 0.7, 0.22])
let g_vfx_weather_storm_flash_b : FixedArray[Double] = FixedArray::from_array([0.92, 0.5, 0.8, 0.3, 0.12])
let g_vfx_weather_storm_rows : FixedArray[(Double, Double, Int32, Double, Double, Double, Double, Double, Double, Int32, Int32, Int32, Int32, Bool)] = FixedArray::from_array([(-161.0, 3.0, 18, 16.0, 30.0, 0.8, 15.0, 4.0, 7.0, 1, 2, 3, 4, true), (-150.0, 3.0, 22, 10.0, 20.0, 0.85, 10.0, 3.5, 6.5, 1, 2, 3, 5, true), (-140.0, 3.0, 26, 7.0, 14.0, 0.9, 6.0, 3.0, 6.0, 2, 2, 3, 5, false)])

///|
priv struct VfxWeatherStormBumpScratch {
  mut count : Int32
  row : FixedArray[Int32]
  xx : FixedArray[Double]
  rx : FixedArray[Double]
  amp : FixedArray[Double]
}

///|
let g_vfx_weather_storm_bumps : VfxWeatherStormBumpScratch = {
  count: 0,
  row: FixedArray::make(66, 0),
  xx: FixedArray::make(66, 0.0),
  rx: FixedArray::make(66, 0.0),
  amp: FixedArray::make(66, 0.0),
}

///|
priv struct VfxWeatherProfileScratch {
  mut width : Int32
  mut values : FixedArray[Double]
}

///|
let g_vfx_weather_profile_scratch : VfxWeatherProfileScratch = { width: 0, values: FixedArray::make(0, 0.0) }

///|
fn vfx_weather_profile_scratch(field : CreatureField) -> FixedArray[Double] {
  if g_vfx_weather_profile_scratch.width != field.width {
    g_vfx_weather_profile_scratch.width = field.width
    g_vfx_weather_profile_scratch.values = FixedArray::make(field.width, 0.0)
  }
  g_vfx_weather_profile_scratch.values
}

///|
fn vfx_weather_rain_density(x : Double, y : Double, t : Double, s : Int32) -> Double {
  let prof = vfx_weather_smooth(-22.0, -4.0, y) * (1.0 - vfx_weather_smooth(7.0, 10.0, y))
  prof * (0.62 + (vfx_weather_field(x * 0.45 + 256.0 * t / 8.0, y * 4.0 + 30.0, s + 9, 2) - 0.5) * 2.0)
}

fn vfx_weather_fog(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let v = vfx_weather_view(320, 180, 160, 170); let t = time; let tau = 6.283185307179586; let s = seed; let drift_u = 256.0 * t / 12.0; let drift_v = 128.0 * t / 12.0; let wave_phase = tau * t / 12.0; let thresholds = g_vfx_weather_fog_thresholds; let banks = g_vfx_weather_fog_banks
  for n in (0)..<(banks.length()) {
    let (top, base, bot, sx0, sy0, alpha, thin, body, dense, cresti, warp, crest_from) = banks[n]
    let n_f = n.to_double()
    let seed_warp = s * 7 + 11
    let seed_bank = s * 7 + n
    let bot_low = bot - (if bot < 10.0 { 14.0 } else { 4.0 })
    let density = fn(x : Double, y : Double) -> Double {
      let w = vfx_weather_field(x * 0.35 + n_f * 70.0, y * 0.5 + drift_v, seed_warp, 2) - 0.5
      let nn = vfx_clamp((vfx_weather_field(x * sx0 + drift_u + w * warp, (y + 2.0 * @math.sin(wave_phase + (x + 160.0) * 0.006 + n_f * 1.7)) * sy0 + w * 8.0, seed_bank, 0) - 0.5) * 2.6 + 0.5, 0.0, 1.0) - 0.5
      let prof = vfx_weather_smooth(top, base, y) * (1.0 - vfx_weather_smooth(bot_low, bot + 1.0, y))
      if prof <= 0.01 { 0.0 } else { (prof * 0.72 + nn * 0.95) * (0.6 + 0.5 * prof) }
    }
    vfx_weather_each(field, v, -160.0, top - 2.0, 160.0, bot, fn(x, y, sx, sy) -> Unit {
      let f = density(x, y)
      if f <= thresholds[0] { return }
      let th = vfx_weather_bayer(sx, sy) * 0.06
      let band = if f > thresholds[2] + th { 2 } else if f > thresholds[1] + th { 1 } else { 0 }
      let solid = if f > thresholds[2] { 2 } else if f > thresholds[1] { 1 } else { 0 }
      // The crest comparison only exists for solid bands that can reach
      // crest_from; computing `above` earlier wasted 65% of the second field.
      if solid >= crest_from {
        let above = density(x, y - 2.0)
        if above < thresholds[solid] {
          vfx_paint_dither(field, palette, sx, sy, 0, vfx_weather_stop(cresti, 8), alpha * 0.95, sx * 71 + sy * 37, 18)
          return
        }
      }
      let ci = if band == 2 { dense } else if band == 1 { body } else { thin }
      vfx_paint_dither(field, palette, sx, sy, 0, vfx_weather_stop(ci, 8), alpha * (0.55 + 0.25 * band.to_double()), sx * 71 + sy * 37, if band == 2 { 10 + n * 5 } else { 0 })
    })
  }
  vfx_weather_each(field, v, -160.0, -40.0, 160.0, 6.0, fn(x, y, sx, sy) -> Unit { let env = vfx_weather_smooth(-40.0, -30.0, y) * (1.0 - vfx_weather_smooth(-4.0, 6.0, y)); let st = (vfx_weather_field(x * 0.4 + drift_u, y * 6.5 + 30.0, s * 7 + 21, 0) - 0.64) * 3.0 * env; if st > 0.05 { vfx_paint_dither(field, palette, sx, sy, 0, if st > 0.35 { vfx_weather_stop(5, 8) } else { vfx_weather_stop(4, 8) }, (if 0.4 < st { 0.4 } else { st }), sx * 71 + sy * 37, (st * 12.0).to_int()) } })
}

///|
fn vfx_weather_god_rays(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let v = vfx_weather_view(320, 180, 160, 170); let t = time; let tau = 6.283185307179586; let s = seed; let sx0 = -230.0; let sy0 = -300.0; let ax = @math.cos(0.94); let ay = @math.sin(0.94); let nx = -ay; let ny = ax; let shafts = g_vfx_weather_ray_shafts; let shaft_cc = g_vfx_weather_ray_cc; let shaft_hh = g_vfx_weather_ray_hh; let shaft_kk = g_vfx_weather_ray_kk; let ray_phase = tau * t / 10.0; for si in 0..<shafts.length() { let (c, h, k, b, sw) = shafts[si]; let si_d = si.to_double(); shaft_cc[si] = c + sw * @math.sin(ray_phase + si_d * 1.3); shaft_hh[si] = h * (1.0 + 0.15 * @math.sin(tau * b.to_double() * t / 10.0 + si_d)); shaft_kk[si] = k * (0.72 + 0.28 * @math.sin(tau * b.to_double() * t / 10.0 + si_d * 2.1)) }; let strand = g_vfx_weather_ray_strand; let strand_phase = @math.sin(ray_phase) * 2.0; let strand_time = ray_phase; let seed_d = s.to_double(); let seed_d2 = s.to_double() * 2.0; for i in (0)..<(512) { let a = i.to_double() / 512.0; strand[i] = 0.5 + 0.5 * @math.sin(a * 190.0 + strand_phase + seed_d) * @math.sin(a * 77.0 - strand_time + seed_d2) }
  let light_at = fn(x : Double, y : Double) -> Double { let dx = x - sx0; let dy = y - sy0; let r = dx * ax + dy * ay; let ang = (dx * nx + dy * ny) / r; let mut e = 0.0; for si in (0)..<(shafts.length()) { let cc = shaft_cc[si]; let hh = shaft_hh[si]; let kk = shaft_kk[si]; let q = (ang - cc).abs() / hh; if q < 1.0 { e += kk * @math.pow(1.0 - q * q, 1.5) } }; if e <= 0.0 { 0.0 } else { let si = vfx_weather_clamp_i(((ang + 0.36) * 700.0).floor().to_int(), 0, 511); e * vfx_clamp(1.25 - (r - 230.0) / 420.0, 0.0, 1.0) * (0.7 + 0.45 * strand[si]) } }
  vfx_weather_each(field, v, -160.0, -170.0, 160.0, 9.0, fn(x, y, sx, sy) -> Unit { let floor = y > 0.0; let dx = x - sx0; let dy = y - sy0; let r = dx * ax + dy * ay; let ang = (dx * nx + dy * ny) / r; let mut e = 0.0; for si in (0)..<(shafts.length()) { let cc = shaft_cc[si]; let hh = shaft_hh[si]; let kk = shaft_kk[si]; let q = (ang - cc) / hh; if q > -1.0 && q < 1.0 { let w = 1.0 - q * q; e += kk * w * w.sqrt() } }; if e <= 0.0 { vfx_paint_dither(field, palette, sx, sy, 0, 0, if floor { 0.8 } else { 0.66 }, sx * 71 + sy * 37, 0); return }; let fall = vfx_clamp(1.35 - (r - 200.0) / 330.0, 0.0, 1.0); let si = vfx_weather_clamp_i(((ang + 0.36) * 700.0).floor().to_int(), 0, 511); e *= fall * (0.7 + 0.45 * strand[si]) * (if floor { 1.6 } else { 1.0 }); if e < 0.06 { return }; let lv = if e > 1.05 { 6 } else if e > 0.78 { 5 } else if e > 0.52 { 4 } else if e > 0.3 { 3 } else { 2 }; vfx_paint_dither(field, palette, sx, sy, 0, vfx_weather_stop(lv, 7), if floor { 0.85 } else { (if 0.78 < 0.12 + e * 0.5 { 0.78 } else { 0.12 + e * 0.5 }) }, sx * 71 + sy * 37, (e * (if floor { 0.32 } else { 0.26 }) * 255.0).to_int()) })
  for i in (0)..<(160) { let r = fn(q : Int32) -> Double { vfx_weather_rand4(s, i, q, 1) }; let n1 = 1 + (r(1) * 2.0).floor().to_int(); let n2 = 1 + (r(2) * 2.0).floor().to_int(); let x = -170.0 + r(3) * 340.0 + (8.0 + r(4) * 14.0) * @math.sin(tau * n1.to_double() * t / 10.0 + r(5) * tau); let y = -170.0 + r(6) * 172.0 + (6.0 + r(7) * 10.0) * @math.sin(tau * n2.to_double() * t / 10.0 + r(8) * tau) + 4.0 * @math.sin(tau * 3.0 * t / 10.0 + i.to_double()); let e = light_at(x, y); if e < 0.12 { continue }; let big = i < 50 && r(9) < 0.5; let k = (if 1.0 < e { 1.0 } else { e }); vfx_weather_dot(field, palette, v, x, y, 0, if k > 0.6 { 6 } else if k > 0.3 { 5 } else { 4 }, 7, 1.0, seed + i, (k * 80.0).to_int()); if big && k > 0.5 { vfx_weather_dot(field, palette, v, x + 1.0, y, 0, 4, 7, 1.0, seed + i, 20); vfx_weather_dot(field, palette, v, x, y + 1.0, 0, 4, 7, 1.0, seed + i, 20) } }
  let (sx, sy) = vfx_weather_xy(v, -168.0, -178.0); vfx_light(field, sx, sy, 50, 90)
}

///|
fn vfx_weather_crown(field : CreatureField, palette : FixedArray[FixedArray[Int32]], v : VfxWeatherView, x : Double, z : Double, age : Double, size : Double, h : Double, seed : Int32) -> Unit { let life = 0.22 + 0.14 * size; let u = age / life; if u >= 1.0 { return }; let xx = x.round().to_int(); let zz = z.round().to_int(); if age < 0.1 { let up = if age < 0.033 { 1 } else if age < 0.067 { 2 } else { if size > 0.5 { 3 } else { 2 } }; vfx_weather_dot(field, palette, v, xx.to_double(), zz.to_double() - 1.0, 0, if age < 0.05 { 7 } else { 6 }, 8, 1.0, seed, 40); for d in (1)..=((if up < (if size > 0.5 { 3 } else { 1 }) { up } else { if size > 0.5 { 3 } else { 1 } })) { vfx_weather_dot(field, palette, v, (xx - d).to_double(), zz.to_double() - 1.0 - (if d > 1 { d - 1 } else { 0 }).to_double(), 0, if d == 1 { 6 } else { 4 }, 8, 1.0, seed, 20); vfx_weather_dot(field, palette, v, (xx + d).to_double(), zz.to_double() - 1.0 - (if d > 1 { d - 1 } else { 0 }).to_double(), 0, if d == 1 { 6 } else { 4 }, 8, 1.0, seed, 20) } }; if u > 0.15 { let w = (1.0 + (1.5 + 3.5 * size) * u.sqrt()).round().to_int(); let gap = if u > 0.55 { (if 0 > w - 2 { 0 } else { w - 2 }) } else { -1 }; for d in (-w)..=(w) { if d.abs() > gap { vfx_weather_dot(field, palette, v, (xx + d).to_double(), zz.to_double(), 0, if d.abs() >= w - 1 && u < 0.6 { 6 } else { 4 }, 8, 1.0, seed, 15) } } }; let nd = if size > 0.5 { 2 } else { 1 }; for d in (0)..<(nd) { let vx = (vfx_weather_rand4((h * 1.0e6).to_int(), d, 1, seed) - 0.5) * 2.0 * (20.0 + 30.0 * size); let vy = -(50.0 + vfx_weather_rand4((h * 1.0e6).to_int(), d, 2, seed) * 60.0 * (0.4 + size)); let y = zz.to_double() - 1.0 + vy * age + 475.0 * age * age; if y < zz.to_double() - 0.5 && age < 0.3 { vfx_weather_dot(field, palette, v, x + vx * age, y, 0, if age < 0.1 { 7 } else { 6 }, 8, 1.0, seed, 30) } } }

///|
fn vfx_weather_rain(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let v = vfx_weather_view(320, 180, 160, 170); let t = time; let tau = 6.283185307179586; let s = seed; let slant = -0.2; let ux = slant / (slant * slant + 1.0).sqrt(); let uy = 1.0 / (slant * slant + 1.0).sqrt(); let pools = g_vfx_weather_pools; for i in (0)..<(5) { let x = -150.0 + i.to_double() * 66.0 + vfx_weather_rand4(s, i, 61, 1) * 30.0; pools[i] = (x, x + 16.0 + vfx_weather_rand4(s, i, 63, 2) * 26.0, 3 + (vfx_weather_rand4(s, i, 62, 3) * 3.0).floor().to_int()) }
  vfx_weather_each(field, v, -160.0, -170.0, 160.0, -0.5, fn(_x, y, sx, sy) -> Unit { vfx_paint_dither(field, palette, sx, sy, 0, 1, 0.3 + 0.26 * vfx_weather_smooth(-170.0, 0.0, y), sx * 71 + sy * 37, 0) }); vfx_weather_each(field, v, -160.0, 0.0, 160.0, 9.5, fn(x, y, sx, sy) -> Unit { if y < 1.0 { vfx_paint(field, palette, sx, sy, 0, vfx_weather_stop(4, 8), 20); return }; if y < 2.0 { vfx_paint(field, palette, sx, sy, 0, 1, 0); return }; vfx_paint_dither(field, palette, sx, sy, 0, 0, 0.55, sx * 71 + sy * 37, 0); for p in pools { let (x0, x1, yy) = p; if x >= x0 && x < x1 && y.floor().to_int() == yy { let edge = x < x0 + 2.0 || x >= x1 - 2.0; vfx_paint(field, palette, sx, sy, 0, vfx_weather_stop(if edge { 3 } else { 4 }, 8), 15) } } })
  let layers = g_vfx_weather_rain_layers
  for l in (0)..<(layers.length()) { let (n, m0, m1, len, c0, c1, c2, stop0, stop1, z0, z1) = layers[l]; vfx_weather_trips(t, 8.0, n, s * 11 + l, m0, m1, fn(u, k, m, i) -> Unit { let j = vfx_weather_wrap_int(k, m); let r = fn(q : Int32) -> Double { vfx_weather_rand4(s * 11 + l, i, j, q) }; if l < 2 && r(7) > 0.35 + 1.3 * (vfx_weather_field((-166.0 + r(2) * 332.0) * 0.8 + 256.0 * t / 8.0, 9.0 + l.to_double() * 40.0, s + 21, 2) - 0.32) { return }; let end = if l >= 2 { z0 + r(1) * (z1 - z0) } else { stop0 + r(1) * (stop1 - stop0) }; let y0 = -172.0 - len.to_double(); let y = y0 + (end - y0) * u; let x = -166.0 + r(2) * 332.0 - (end - y) * slant; let a = if l >= 2 { 1.0 } else { (if 1.0 < (1.0 - u) * 5.0 { 1.0 } else { (1.0 - u) * 5.0 }) }; if len <= 2 { vfx_weather_dot(field, palette, v, x, y, 0, c2, 8, a, seed + i, 10); vfx_weather_dot(field, palette, v, x - ux, y - uy, 0, c1, 8, a * 0.8, seed + i, 0) } else { vfx_weather_line(field, palette, v, x - ux * len.to_double(), y - uy * len.to_double(), x - ux * len.to_double() * 0.45, y - uy * len.to_double() * 0.45, 0, c0, 8, 0); vfx_weather_line(field, palette, v, x - ux * len.to_double() * 0.45, y - uy * len.to_double() * 0.45, x - ux, y - uy, 0, c1, 8, 10); vfx_weather_dot(field, palette, v, x, y, 0, c2, 8, a, seed + i, if l == 3 { 25 } else { 5 }) }; if l < 2 { return }; let dur = 8.0 / m.to_double(); for back in (1)..<(4) { let age = u * dur + (back - 1).to_double() * dur; if age > 0.7 { break }; let jp = vfx_weather_wrap_int(k - back, m); let z = z0 + vfx_weather_rand4(s * 11 + l, i, jp, 1) * (z1 - z0); let xp = -166.0 + vfx_weather_rand4(s * 11 + l, i, jp, 2) * 332.0; if vfx_weather_rand4(s * 11 + l, i, jp, 5) > (if l == 3 { 1.0 } else { 0.7 }) { continue }; let size = (if l == 2 { 0.15 } else { 0.6 }) + (z - z0) / (z1 - z0) * (if l == 2 { 0.25 } else { 0.4 }); vfx_weather_crown(field, palette, v, xp, z, age, size, vfx_weather_rand4(s * 11 + l, i, jp, 4), seed + i) } }) }
  for i in (0)..<(5) { let p = pools[i]; let (x0, x1, yy) = p; let gx = (x0 + 3.0 + (x1 - x0 - 6.0) * (0.5 + 0.5 * @math.sin(tau * t / 8.0 + i.to_double() * 1.9))).round().to_int(); vfx_weather_dot(field, palette, v, gx.to_double(), yy.to_double(), 0, 6, 8, 1.0, seed + i, 45) }
  vfx_weather_each(field, v, -160.0, -20.0, 160.0, 9.0, fn(x, y, sx, sy) -> Unit { let d = vfx_weather_rain_density(x, y, t, s); if d < 0.28 { return }; let th = vfx_weather_bayer(sx, sy) * 0.06; let crest = d > 0.46 + th && vfx_weather_rain_density(x, y - 1.0, t, s) < 0.43; vfx_paint_dither(field, palette, sx, sy, 0, if crest { vfx_weather_stop(5, 8) } else if d > 0.58 + th { vfx_weather_stop(4, 8) } else { vfx_weather_stop(3, 8) }, if crest { 0.5 } else { vfx_clamp((d - 0.28) * 1.6, 0.0, 1.0) * 0.5 }, sx * 71 + sy * 37, ((d - 0.3) * 25.0).to_int()) })
}

///|
fn vfx_weather_shooting_stars(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let v = vfx_weather_view(320, 180, 160, 180); let t = time; let tau = 6.283185307179586; let s = seed; let meteors = g_vfx_weather_meteors
  vfx_weather_each(field, v, -160.0, -180.0, 160.0, -1.0, fn(x, y, sx, sy) -> Unit { let d = ((y + 110.0) - x * -0.32).abs() / 36.0; if d < 1.0 { let k = (1.0 - d) * (1.0 - d); vfx_light(field, sx, sy, 1, (k * 25.0).to_int()); if vfx_weather_rand4(sx, sy, s, 5) < 0.05 * k { vfx_paint_dither(field, palette, sx, sy, 1, vfx_weather_stop(2, 5), 0.7, sx * 71 + sy * 37, 0) } } }); for i in (0)..<(130) { let x = -160.0 + vfx_weather_rand4(s, i, 1, 1) * 320.0; let y = -180.0 + vfx_weather_rand4(s, i, 2, 2) * 178.0; let r = vfx_weather_rand4(s, i, 3, 3); let c = 1 + (vfx_weather_rand4(s, i, 4, 4) * 4.0).floor().to_int(); let tw = 0.5 + 0.5 * @math.sin(tau * c.to_double() * t / 10.0 + vfx_weather_rand4(s, i, 5, 5) * tau); if r < 0.6 { vfx_weather_dot(field, palette, v, x, y, 1, 3, 5, 0.35 + 0.5 * tw, seed + i, 10) } else if r < 0.94 { vfx_weather_dot(field, palette, v, x, y, 1, if r < 0.8 { 4 } else { 4 }, 5, 1.0, seed + i, 25) } else { vfx_weather_sparkle(field, palette, v, x, y, 1.0 + (tw * 2.0).round(), 1, 4, 5, 3, 0.3 * tw, seed + i) } }
  for i in (0)..<(meteors.length()) { let (t0, x0, y0, a, speed, life, size, flare) = meteors[i]; let age = vfx_weather_wrap_mod(t - t0, 10.0); let end = life + (if flare { 0.5 } else { 0.0 }) + 1.6; if age > end { continue }; let ca = @math.cos(a); let sa = @math.sin(a); let burn = (if age < life { age } else { life }); let hx = x0 + ca * speed * burn; let hy = y0 + sa * speed * burn; let train_k = if age < life { 1.0 } else { 1.0 - (age - life) / (1.6 + (if flare { 0.5 } else { 0.0 })) }; if train_k > 0.0 { let len = speed * burn; let mut d = 0.0; while d < len { let passed = age - d / speed; if passed >= 0.08 { let g = train_k * (if 1.0 < (passed - 0.08) * 4.0 { 1.0 } else { (passed - 0.08) * 4.0 }) * (0.35 + 0.65 * @math.sin(3.141592653589793 * d / len)) * size; let tw = @math.sin(d * 0.09 + passed * 1.7) * (if 4.0 < passed * 3.0 { 4.0 } else { passed * 3.0 }); let x = x0 + ca * d - sa * tw + passed * 4.0; let y = y0 + sa * d + ca * tw; vfx_weather_dot(field, palette, v, x, y, 0, if passed < 0.6 { 2 } else { 1 }, 6, g * 0.75, seed + i, 0) }; d += 2.0 } }; if age > life + (if flare { 0.5 } else { 0.0 }) { continue }; let u = age / life; let k = if age < life { (if 1.0 < u * 6.0 { 1.0 } else { u * 6.0 }) * (if u > 0.75 { 1.0 - (u - 0.75) / 0.25 } else { 1.0 }) } else { 0.0 }; if k > 0.0 { let ll = (24.0 + 40.0 * size) * (if 1.0 < u * 3.0 { 1.0 } else { u * 3.0 }); let mut d = 0.0; while d <= ll { let q = d / ll; let x = hx - ca * d; let y = hy - sa * d; let ci = if q < 0.08 { 5 } else if q < 0.3 { 4 } else if q < 0.55 { 3 } else if q < 0.8 { 2 } else { 1 }; vfx_weather_dot(field, palette, v, x, y, 0, ci, 6, k * (if q < 0.6 { 1.0 } else { (1.0 - q) / 0.4 }), seed + i, 30); d += 0.5 }; vfx_weather_dot(field, palette, v, hx, hy, 0, 5, 6, 1.0, seed + i, 90) }; if !flare || age < life * 0.82 { continue }; let f = (age - life * 0.82) / (life * 0.18 + 0.5); let fx = x0 + ca * speed * life * 0.86; let fy = y0 + sa * speed * life * 0.86; if f < 0.35 { vfx_weather_sparkle(field, palette, v, fx, fy, 9.0 * @math.sin(3.141592653589793 * f / 0.35) + 2.0, 0, 4, 6, 3, 0.6, seed + i) }; for j in (0)..<(7) { let ang = vfx_weather_rand4(s, i, j, 5) * tau; let rr = 5.0 + vfx_weather_rand4(s, i, j, 6) * 16.0; let d0 = vfx_weather_rand4(s, i, j, 7) * 0.3; let g = (f - d0) / 0.45; if g <= 0.0 || g >= 1.0 { continue }; let x = fx + @math.cos(ang) * rr * (0.6 + g * 0.5); let y = fy + @math.sin(ang) * rr * (0.6 + g * 0.5) - g * 3.0; let arm = (2.5 * @math.sin(3.141592653589793 * g)).round().to_int(); if arm >= 1 { vfx_weather_sparkle(field, palette, v, x, y, arm.to_double(), 0, if j % 3 == 0 { 5 } else { 4 }, 6, 3, 0.3 * (1.0 - g), seed + j) } else { vfx_weather_dot(field, palette, v, x, y, 0, 4, 6, 1.0, seed + j, 25) } } }
}

///|
fn vfx_weather_snow(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let v = vfx_weather_view(320, 180, 160, 170); let t = time; let tau = 6.283185307179586; let s = seed; let bank = fn(x : Double) -> Double { -3.0 + 1.6 * @math.sin(x * 0.045 + 1.3) + 1.1 * @math.sin(x * 0.12 + 0.4) + 0.6 * @math.sin(x * 0.31 + 2.0) }; let gust = fn(tt : Double) -> Double { 10.0 * @math.sin(tau * tt / 12.0 + 0.6) + 4.0 * @math.sin(tau * 2.0 * tt / 12.0 + 2.1) }
  vfx_weather_each(field, v, -160.0, -170.0, 160.0, 9.0, fn(_x, y, sx, sy) -> Unit { vfx_paint_dither(field, palette, sx, sy, 0, if y < -60.0 { 1 } else { 2 }, 0.26 + 0.22 * vfx_weather_smooth(-170.0, 0.0, y), sx * 71 + sy * 37, 0) }); let layers = g_vfx_weather_snow_layers
  for l in (0)..<(layers.length()) { let (n, m0, m1, air, sw0, sw1, wind, gusk) = layers[l]; vfx_weather_trips(t, 12.0, n, s * 13 + l, m0, m1, fn(u, k, m, i) -> Unit { let j = vfx_weather_wrap_int(k, m); let r = fn(q : Int32) -> Double { vfx_weather_rand4(s * 13 + l, i, j, q) }; let dur = 12.0 / m.to_double(); let tf = dur * air; let age = (if u * dur < tf { u * dur } else { tf }); let sw = sw0 + r(3) * (sw1 - sw0); let f = 0.25 + r(4) * 0.35; let ph = r(5) * tau; let xat = fn(aa : Double) -> Double { -175.0 + r(2) * 350.0 + wind * aa + (gust(t - u * dur + aa) - gust(t - u * dur)) * gusk + sw * @math.sin(tau * f * aa + ph) }; let x = xat(age); let xl = xat(tf); let y0 = -176.0; let y1 = if l != 0 { bank(xl) - 0.5 } else { -110.0 + r(1) * 106.0 }; let y = y0 + (y1 - y0) * age / tf; let rest = u * dur - tf; if l == 0 { vfx_weather_dot(field, palette, v, x, y, 0, if r(6) < 0.5 { 4 } else { 5 }, 8, (if 1.0 < (1.0 - u) * 6.0 { 1.0 } else { (1.0 - u) * 6.0 }), seed + i, 10); return }; let fade = if rest > 0.0 { 1.0 - rest / (dur - tf) } else { 1.0 }; if l == 1 { if rest > 0.0 { vfx_weather_dot(field, palette, v, xl, y1, 0, 7, 8, fade * 0.9, seed + i, 25); return }; let big = r(6) < 0.3; vfx_weather_dot(field, palette, v, x, y, 0, if big { 7 } else { 7 }, 8, 1.0, seed + i, 30); if big { for p in g_vfx_weather_cardinal { let (dx, dy) = p; vfx_weather_dot(field, palette, v, x + dx.to_double(), y + dy.to_double(), 0, 5, 8, 1.0, seed + i, 15) } } else { vfx_weather_dot(field, palette, v, x + 1.0, y, 0, 6, 8, 1.0, seed + i, 15); vfx_weather_dot(field, palette, v, x, y + 1.0, 0, 6, 8, 1.0, seed + i, 15); vfx_weather_dot(field, palette, v, x + 1.0, y + 1.0, 0, 5, 8, 1.0, seed + i, 10) }; return }; if rest > 0.0 { vfx_weather_dot(field, palette, v, xl - 1.0, y1, 0, 6, 8, fade, seed + i, 20); vfx_weather_dot(field, palette, v, xl, y1, 0, 7, 8, fade, seed + i, 35); vfx_weather_dot(field, palette, v, xl + 1.0, y1, 0, 6, 8, fade, seed + i, 20); return }; let rr = if r(6) < 0.4 { 3 } else if r(6) < 0.8 { 4 } else { 5 }; let turn = (age * (1.5 + r(7) * 2.5) + r(8) * 2.0).floor().to_int() % 2 != 0; let long = if turn { g_vfx_weather_diagonal } else { g_vfx_weather_cardinal }; let short = if turn { g_vfx_weather_cardinal } else { g_vfx_weather_diagonal }; let rad = if turn { rr - 1 } else { rr }; for p in long { let (dx, dy) = p; for d in (1)..=(rad) { vfx_weather_dot(field, palette, v, x + (dx * d).to_double(), y + (dy * d).to_double(), 0, if d == rad { 7 } else { 6 }, 8, 1.0, seed + i, 25) }; let nubs = g_vfx_weather_nubs; let mut nub_count = 0; if turn { if rad >= 3 { nubs[0] = rad - 1; nub_count = 1 } } else if rad >= 5 { nubs[0] = rad - 1; nubs[1] = rad - 2; nub_count = 2 } else if rad >= 4 { nubs[0] = rad - 1; nub_count = 1 }; for ni in 0..<nub_count { let nn = nubs[ni]; let ox = if turn { dx } else { dy }; let oy = if turn { -dy } else { -dx }; vfx_weather_dot(field, palette, v, x + (dx * nn).to_double() + (if turn { 0 } else { ox }).to_double(), y + (dy * nn).to_double() + (if turn { oy } else { oy }).to_double(), 0, 4, 8, 1.0, seed + i, 10) } }; for p in short { let (dx, dy) = p; for d in (1)..=((if turn { 1 } else { (if 1 > rad / 2 { 1 } else { rad / 2 }) })) { vfx_weather_dot(field, palette, v, x + (dx * d).to_double(), y + (dy * d).to_double(), 0, if d == 1 { 6 } else { 5 }, 8, 1.0, seed + i, 15) } }; vfx_weather_dot(field, palette, v, x, y, 0, 7, 8, 1.0, seed + i, 55) }) }
  let (bank_col, bank_col_b, bank_col_c) = vfx_weather_column_scratch(field); let _ = (bank_col_b, bank_col_c); let target_w = field.width.to_double(); for sx in (0)..<(field.width) { let x = (sx.to_double() + 0.5) * v.sw.to_double() / target_w - v.ox.to_double(); bank_col[sx] = bank(x) }
  vfx_weather_each(field, v, -160.0, -7.0, 160.0, 9.0, fn(_x, y, sx, sy) -> Unit { let d = y - bank_col[sx]; if d < 0.0 { return }; vfx_paint(field, palette, sx, sy, 0, if d < 1.0 { 4 } else if d < 2.0 { vfx_weather_stop(7, 8) } else if d < 3.5 { vfx_weather_stop(6, 8) } else if d < 6.0 { vfx_weather_stop(5, 8) } else { vfx_weather_stop(4, 8) }, if d < 1.0 { 45 } else { 15 }) }); for i in (0)..<(18) { let x = -156.0 + vfx_weather_rand4(s, i, 81, 1) * 312.0; let c = 1 + (vfx_weather_rand4(s, i, 82, 2) * 3.0).floor().to_int(); let tw = @math.sin(tau * c.to_double() * t / 12.0 + vfx_weather_rand4(s, i, 83, 3) * tau); if tw < 0.55 { continue }; let y = bank(x).ceil().to_int() + (vfx_weather_rand4(s, i, 84, 4) * 3.0).floor().to_int(); vfx_weather_dot(field, palette, v, x, y.to_double(), 0, 7, 8, 1.0, seed + i, 55) }
}

///|
fn vfx_weather_storm(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let v = vfx_weather_view(320, 180, 160, 170); let t = time; let s = seed; let slant = 0.42; let f1 = g_vfx_weather_storm_flash_a; let f2 = g_vfx_weather_storm_flash_b; let env = fn(tt : Double, t0 : Double, e : FixedArray[Double]) -> Double { let i = ((tt - t0) * 30.0).floor().to_int(); if i >= 0 && i < e.length() { e[i] } else { 0.0 } }; let flash_a = env(t, 3.0, f1); let flash_b = env(t, 3.3, f2); let flash = if flash_a > flash_b { flash_a } else { flash_b }
  vfx_weather_each(field, v, -160.0, -170.0, 160.0, 9.0, fn(x, y, sx, sy) -> Unit { let n = vfx_weather_field((x - y * slant) * 1.9 - 512.0 * t / 10.0, y * 0.16 + 7.0, s + 11, 2); let dens = vfx_clamp(0.45 + (n - 0.5) * 2.6, 0.0, 1.0); vfx_paint_dither(field, palette, sx, sy, 0, if flash > 0.05 { 3 } else { 1 }, 0.4 + 0.38 * dens, sx * 71 + sy * 37, (flash * dens * 55.0).to_int()) })
  let rows = g_vfx_weather_storm_rows
  let profile_w = field.width
  let low_profile = vfx_weather_profile_scratch(field)
  let bumps = g_vfx_weather_storm_bumps
  bumps.count = 0
  for j in 0..<rows.length() {
    let (_, _, n, rx0, rx1, ry, drift, life0, life1, _, _, _, _, _) = rows[j]
    for i in 0..<n {
      let life = life0 + vfx_weather_rand4(s, j, i, 1) * (life1 - life0)
      let age = vfx_weather_wrap_mod(t - vfx_weather_rand4(s, j, i, 2) * 10.0, 10.0)
      if age >= life { continue }
      let u = age / life
      let g = @math.pow(@math.sin(3.141592653589793 * u), 0.6)
      let rx = rx0 + vfx_weather_rand4(s, j, i, 3) * (rx1 - rx0)
      let xx = -200.0 + vfx_weather_rand4(s, j, i, 4) * 400.0 + drift * (age - life / 2.0)
      let bi = bumps.count
      bumps.row[bi] = j
      bumps.xx[bi] = xx
      bumps.rx[bi] = rx
      bumps.amp[bi] = rx * ry * g * (0.6 + 0.4 * vfx_weather_rand4(s, j, i, 5))
      bumps.count += 1
    }
  }
  for sx in 0..<profile_w {
    let x = (sx.to_double() + 0.5) * v.sw.to_double() / profile_w.to_double() - v.ox.to_double()
    let mut low = -170.0
    for j in 0..<rows.length() {
      let (base, wob, _, _, _, _, _, _, _, _, _, _, _, _) = rows[j]
      let mut c = base + 9.0 * @math.exp(-@math.pow((x - 40.0) / 95.0, 2.0)) * (0.4 + j.to_double() * 0.3) - 3.0
      let und = (vfx_weather_field(x * 0.55 + j.to_double() * 91.0, 3.0, s * 3 + 1, 0) + vfx_weather_field(x * 0.55 + j.to_double() * 91.0, 60.0, s * 3 + 1, 0) - 1.0)
      c += 7.0 * und + wob * 2.0 * (vfx_weather_field(x * 1.8 + j.to_double() * 61.0 - 256.0 * t / 10.0 * (0.5 - j.to_double() * 0.1), 20.0 + j.to_double() * 17.0, s * 3 + 1, 0) - 0.5)
      let mut bump = 0.0
      for bi in 0..<bumps.count {
        if bumps.row[bi] != j { continue }
        let dx = (x - bumps.xx[bi]) / bumps.rx[bi]
        if dx * dx < 1.0 {
          let h = bumps.amp[bi] * (1.0 - dx * dx).sqrt()
          if h > bump { bump = h }
        }
      }
      let top = c + bump
      if top > low { low = top }
    }
    low_profile[sx] = low
  }
  vfx_weather_each(field, v, -160.0, -170.0, 160.0, -20.0, fn(_x, y, sx, sy) -> Unit { let low = low_profile[sx]; if y < low { let d = low - y; let ci = if d < 1.0 { 4 } else if d < 5.0 { 3 } else if d < 12.0 { 2 } else { 1 }; vfx_paint(field, palette, sx, sy, if ci <= 3 { 0 } else { 1 }, vfx_weather_stop(ci, 8), if flash > 0.1 { (flash * 80.0).to_int() } else { 10 }) } })
  let ux = slant / (slant * slant + 1.0).sqrt(); let uy = 1.0 / (slant * slant + 1.0).sqrt(); for near in [false, true] { let n = if near { 84 } else { 300 }; vfx_weather_trips(t, 10.0, n, s * 7 + (if near { 2 } else { 1 }), if near { 30 } else { 22 }, if near { 38 } else { 28 }, fn(u, k, m, i) -> Unit { let j = vfx_weather_wrap_int(k, m); let r = fn(q : Int32) -> Double { vfx_weather_rand4(s * 7 + (if near { 2 } else { 1 }), i, j, q) }; let z = if near { 1.0 + r(1) * 4.0 } else { -14.0 - r(1) * 90.0 }; let y = if near { -180.0 + (z + 180.0) * u } else { -176.0 + (z + 176.0) * u }; let x = (if near { -175.0 } else { -170.0 }) + r(2) * (if near { 370.0 } else { 360.0 }) - (z - y) * slant; let ll = if near { 9.0 + r(3) * 5.0 } else { 3.0 + r(3) * 2.0 }; vfx_weather_line(field, palette, v, x - ux * ll, y - uy * ll, x - ux * ll * 0.5, y - uy * ll * 0.5, 0, if near { 4 } else { 4 }, 8, 0); vfx_weather_line(field, palette, v, x - ux * ll * 0.5, y - uy * ll * 0.5, x, y, 0, if near { 6 } else { 5 }, 8, if flash > 0.1 { 35 } else { 10 }) }) }
  if t > 2.62 && t < 4.0 { let reach = -136.0 + 139.0 * @math.pow((((t - 2.62) / 0.38 * 9.0).floor().to_int()).to_double() / 9.0, 1.25); let (paths, _) = vfx_lightning_zigzag(s * 31 + 1, 62.0, -136.0, 52.0, 3.0, 0.26, 0.18, 1.0, 0); if t >= 3.0 { let k = flash; if k > 0.0 { vfx_lightning_stroke(field, palette, vfx_lightning_view(320, 180, 160, 170), paths, k, 1.0, t < 3.04, 1.0, 0.0) } } else { for p in paths { let mut i = 0; while i + 1 < p.xs.length() { if p.ys[i + 1] > reach { break }; vfx_weather_line(field, palette, v, p.xs[i], p.ys[i], p.xs[i + 1], p.ys[i + 1], 1, if p.width >= 1.0 { 2 } else { 1 }, 6, 20); i += 1 } } } }
  vfx_weather_each(field, v, -160.0, 0.0, 160.0, 9.0, fn(x, y, sx, sy) -> Unit { let wet = vfx_weather_field(x * 1.3 + 31.0, y * 9.0, s + 3, 0) > 0.6 - y * 0.006; if y < 1.0 { vfx_paint(field, palette, sx, sy, 0, if vfx_weather_field(x * 2.0, 50.0, s + 3, 0) > 0.5 { 4 } else { 3 }, 20) } else if wet { vfx_paint_dither(field, palette, sx, sy, 1, if flash > 0.06 { 3 } else { 3 }, if flash > 0.06 { vfx_clamp(flash * 1.2, 0.0, 1.0) } else { 0.7 }, sx * 71 + sy * 37, (flash * 60.0).to_int()) } else { vfx_paint_dither(field, palette, sx, sy, 0, 1, 0.5, sx * 71 + sy * 37, 0) } })
  let (sx, sy) = vfx_weather_xy(v, 52.0, -22.0); vfx_light(field, sx, sy, 44, if flash > 0.0 { (flash * 170.0).to_int() } else { 0 })
}
