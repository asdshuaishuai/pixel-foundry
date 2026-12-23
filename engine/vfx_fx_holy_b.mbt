///| Holy recipe variants 6-9: pillar, resurrection, smite and sunburst.
#warnings("-unused_value")
let g_vfx_holy_arm_lens : FixedArray[Double] = FixedArray::make(3, 0.0)
let g_vfx_holy_ray_pulses : FixedArray[Double] = FixedArray::make(6, 0.0)
let g_vfx_holy_rays : FixedArray[(Double, Double, Double, Double, Double)] = FixedArray::from_array([(-0.75, 0.1, 0.55, 1.5, 0.0), (-0.45, 0.2, 1.0, 3.5, 1.0), (-0.15, 0.1, 0.55, 1.5, 2.0), (0.15, 0.2, 1.0, 3.5, 3.0), (0.45, 0.1, 0.55, 1.5, 4.0), (0.75, 0.2, 1.0, 3.5, 5.0)])
let g_vfx_holy_quills : FixedArray[(Double, Double, Double, Double, Int32)] = FixedArray::from_array([(0.14, 1.35, 11.0, 2.6, 1), (0.26, 1.12, 14.0, 2.8, 1), (0.38, 0.88, 17.0, 3.0, 1), (0.5, 0.62, 19.0, 3.1, 1), (0.62, 0.35, 21.0, 3.2, 1), (0.72, 0.08, 23.0, 3.3, 1), (0.8, -0.2, 26.0, 3.4, 0), (0.85, -0.45, 29.0, 3.5, 0), (0.9, -0.72, 31.0, 3.6, 0), (0.95, -1.0, 30.0, 3.6, 0), (1.0, -1.3, 26.0, 3.4, 0), (0.22, 1.2, 7.0, 2.2, 2), (0.34, 0.98, 8.0, 2.3, 2), (0.46, 0.75, 9.0, 2.4, 2), (0.58, 0.5, 10.0, 2.5, 2), (0.7, 0.22, 10.0, 2.5, 2), (0.81, -0.1, 11.0, 2.6, 2), (0.92, -0.5, 11.0, 2.6, 2)])
let g_vfx_holy_open_arm : FixedArray[(Double, Double)] = FixedArray::from_array([(0.0, 0.0), (7.0, -9.0), (15.0, -19.0), (20.0, -27.0)])
let g_vfx_holy_fold_arm : FixedArray[(Double, Double)] = FixedArray::from_array([(0.0, 0.0), (2.0, -2.0), (3.0, -3.0), (4.0, -3.0)])
let g_vfx_holy_arm : FixedArray[(Double, Double)] = FixedArray::make(4, (0.0, 0.0))

priv struct VfxHolyPillar {
  cos : Double
  tan : Double
  front : Double
  spread : Double
  shrink : Double
  brightness : Double
  pulse_phase : Double
}

priv struct VfxHolyPillarField {
  pillars : FixedArray[VfxHolyPillar]
  centers : FixedArray[Double]
  half_widths : FixedArray[Double]
  weights : FixedArray[Double]
  active : FixedArray[Bool]
  lift : Double
}

fn vfx_holy_fx_v6(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let m = vfx_holy_fx_map(192, 232, 96, 204); let top = -204.0; let sun = -166.0; let sy = 0.24; let rx = 26.0; let tau = vfx_holy_fx_tau(); let fade = fn(t : Double) -> Double { vfx_holy_fx_smooth((t - 0.3) / 0.1) * (1.0 - vfx_holy_fx_smooth((t - 2.7) / 0.1)) }
  let k = fade(time)
  let geom = if k > 0.0 { vfx_holy_pillar_geometry(seed, time, k, m) } else { vfx_holy_pillar_geometry_empty() }
  if k > 0.0 {
    vfx_holy_pillar_shade_split(field, palette, m, geom)
    for y in top.floor().to_int()..=-1 {
      let dy = -1.0 - y.to_double()
      for i in 0..<7 {
        let pillar = geom.pillars[i]
        let d = dy / pillar.cos
        if d < geom.lift || d < pillar.front - 6.0 { continue }
        let xc = pillar.tan * dy
        let core = pillar.brightness * vfx_holy_pillar_pulse(pillar.pulse_phase, time, d) * k
        if core > 0.55 {
          vfx_holy_fx_dot(field, palette, m, xc, y.to_double(), if core > 1.2 { 8 } else { 6 }, 4, vfx_holy_fx_min(1.0, core / 1.8), 20)
        }
      }
    }
    if time > 0.61 { vfx_holy_fx_glow(field, m, 0.0, -4.0, 20.0, 0.5 * k) }
  }
  let sr = 15.0 * vfx_holy_fx_back_s(vfx_holy_fx_seg(time, 0.02, 0.45), 1.8) * (1.0 - vfx_holy_fx_back_s(vfx_holy_fx_seg(time, 2.45, 2.85), 1.5)); if sr > 0.5 { vfx_holy_fx_glow(field, m, 0.0, sun, vfx_holy_fx_min(32.0, sr * 3.0), 0.5); vfx_holy_fx_glow(field, m, 0.0, sun, sr * 1.4, 0.35); vfx_holy_fx_disc(field, palette, m, 0.0, sun, sr * 0.45, 1.0, 8, 4, 0); vfx_holy_fx_oval(field, palette, m, 0.0, sun, sr * 0.62, sr * 0.62, 0.8, 6, 3, 1.0, 0); vfx_holy_fx_oval(field, palette, m, 0.0, sun, sr, sr, 0.8, 5, 3, 1.0, 0); for j in 0..<16 { let g = time * 0.6 + j.to_double() * tau / 16.0; let l = if j % 2 == 1 { 3.0 } else { 6.0 }; vfx_holy_fx_line(field, palette, m, @math.cos(g) * (sr + 2.0), sun + @math.sin(g) * (sr + 2.0), @math.cos(g) * (sr + 2.0 + l), sun + @math.sin(g) * (sr + 2.0 + l), 6, 3, 1.0, 15) } }; if time > 2.75 && time < 3.05 { vfx_holy_fx_sparkle(field, palette, m, 0.0, sun, 10.0 * (1.0 - (time - 2.75) / 0.3), 8, 5, 0.6) }
  for back in [true, false] { if time >= 0.66 { let u = vfx_holy_fx_seg(time, 0.66, 0.86); let heat = 1.0 - vfx_holy_fx_smooth((time - 2.45) / 0.8); let out = 1.0 - vfx_holy_fx_smooth((time - 2.85) / 0.15); if out > 0.0 { let burnt = fn(g : Double) -> Bool { (vfx_holy_fx_wrap(g - 1.5707963267948966 + 3.141592653589793, tau) - 3.141592653589793).abs() <= u * 3.141592653589793 + 0.01 }; for rad in [(rx, true), (rx * 0.72, false)] { let radius = rad.0; let hot = rad.1; vfx_holy_fx_shade(field, palette, m, -radius - 1.0, -radius * sy - 1.0, radius + 1.0, radius * sy + 1.0, fn(x, y) { let g = @math.atan2(y / sy, x); if (vfx_holy_fx_pillar_ring_distance(x, y, radius, sy) > 0.6) || (@math.sin(g) < 0.0) != back || !burnt(g) { (-1, 0, 0.0, 0) } else { let flick = vfx_holy_fx_rnd((time * 20.0).floor().to_int(), @math.round(g * 40.0).to_int(), 1) < 0.18; let idx = if time < 0.74 || (flick && heat > 0.4) { 8 } else if heat > 0.6 { if hot { 6 } else { 5 } } else if heat > 0.3 { 4 } else if heat > 0.1 { 3 } else { 2 }; let (mt, st) = vfx_holy_fx_role(idx); (mt, st, out, 0) } }) }; for j in 0..<12 { let g = time * 0.35 + j.to_double() * tau / 12.0; if (@math.sin(g) < 0.0) != back || !burnt(g) { continue }; let r0 = rx * 0.78; let r1 = rx * (if j % 3 == 0 { 0.95 } else { 0.88 }); let flick = vfx_holy_fx_rnd((time * 20.0).floor().to_int(), j, 2) < 0.18; let idx = if time < 0.74 || (flick && heat > 0.4) { 8 } else if heat > 0.6 { if j % 2 == 0 { 6 } else { 5 } } else if heat > 0.3 { 4 } else if heat > 0.1 { 3 } else { 2 }; let (mt, st) = vfx_holy_fx_role(idx); vfx_holy_fx_line(field, palette, m, @math.cos(g) * r0, @math.sin(g) * r0 * sy, @math.cos(g) * r1, @math.sin(g) * r1 * sy, mt, st, out, 0) }; if !back { for i in -2..=2 { vfx_holy_fx_glow(field, m, i.to_double() * rx * 0.45, -2.0, 16.0, (0.34 - i.to_double().abs() * 0.05) * out * (0.5 + 0.5 * heat)) }; vfx_holy_fx_glow(field, m, 0.0, -1.0, 10.0, 0.3 * heat * out) } } } }
  for i in 0..<6 { let delay = 0.76 + i.to_double() * 0.16 + vfx_holy_fx_rnd(seed, i, 5) * 0.08; let age = time - delay; let life = 1.4 + vfx_holy_fx_rnd(seed, i, 6) * 0.3; if age < 0.0 || age >= life { continue }; let x = (vfx_holy_fx_rnd(seed, i, 7) * 92.0 - 46.0) + @math.sin(age * 4.0 + i.to_double()) * 3.0; let y = -(100.0 + vfx_holy_fx_rnd(seed, i, 8) * 50.0) + age * (26.0 + vfx_holy_fx_rnd(seed, i, 9) * 10.0); let len = 7.0 + vfx_holy_fx_rnd(seed, i, 10) * 2.0; let wid = 1.9 + vfx_holy_fx_rnd(seed, i, 11) * 0.4; let angle = -0.4 + vfx_holy_fx_rnd(seed, i, 12) * 0.8 + @math.sin(age * 5.0 + i.to_double()) * 0.25; vfx_holy_fx_feather(field, palette, m, x - @math.cos(angle) * len * 0.5, y - @math.sin(angle) * len * 0.5, angle, len, wid, vfx_holy_fx_min(1.0, (life - age) / 0.45), 1, age < 0.06) }
  if k > 0.0 {
    for i in 0..<72 {
      let y = top + vfx_holy_fx_wrap(vfx_holy_fx_rnd(seed, i, 13) * 203.0 + time * (7.0 + vfx_holy_fx_rnd(seed, i, 14) * 11.0), 203.0)
      let x = (vfx_holy_fx_rnd(seed, i, 15) * 160.0 - 80.0) + @math.sin(time * (0.6 + vfx_holy_fx_rnd(seed, i, 16)) + vfx_holy_fx_rnd(seed, i, 17) * tau) * (0.5 + vfx_holy_fx_rnd(seed, i, 18) * 2.0)
      let mut light = 0.0
      let dy = -1.0 - y
      for j in 0..<7 {
        let pillar = geom.pillars[j]
        let d = dy / pillar.cos
        if d < geom.lift || d < pillar.front { continue }
        let xc = pillar.tan * dy
        let hw = (1.4 + d * pillar.spread) * pillar.shrink / 2.0 / pillar.cos
        let v = (x - xc) / hw
        if v.abs() < 1.0 { light += (1.0 - v * v) * pillar.brightness }
      }
      light *= k
      if light >= 0.2 { vfx_holy_fx_dot(field, palette, m, x, y, if light > 0.7 { 8 } else { 6 }, 3, vfx_holy_fx_min(1.0, light * 1.3), (light * 40.0).to_int()) }
    }
  }
  vfx_holy_fx_glow(field, m, 0.0, -30.0, 64.0, 0.85 * (1.0 - vfx_holy_fx_smooth((time - 0.66) / 0.5))); if time > 0.64 && time < 0.91 { vfx_holy_fx_sparkle(field, palette, m, 0.0, -3.0, 12.0 * (1.0 - (time - 0.64) / 0.27), 8, 5, 0.7) }; if time > 2.45 && time < 2.65 { vfx_holy_fx_sparkle(field, palette, m, 0.0, -3.0, 8.0 * (1.0 - (time - 2.45) / 0.2), 8, 5, 0.5) }
}

fn vfx_holy_pillar_zero() -> VfxHolyPillar {
  { cos: 1.0, tan: 0.0, front: 0.0, spread: 0.0, shrink: 1.0, brightness: 0.0, pulse_phase: 0.0 }
}

///|
priv struct VfxHolyPillarScratch {
  mut rows : Int32
  mut pillars : FixedArray[VfxHolyPillar]
  mut centers : FixedArray[Double]
  mut half_widths : FixedArray[Double]
  mut weights : FixedArray[Double]
  mut active : FixedArray[Bool]
}

///|
let g_vfx_holy_pillar_scratch : VfxHolyPillarScratch = {
  rows: 0,
  pillars: FixedArray::make(0, vfx_holy_pillar_zero()),
  centers: FixedArray::make(0, 0.0),
  half_widths: FixedArray::make(0, 0.0),
  weights: FixedArray::make(0, 0.0),
  active: FixedArray::make(0, false),
}

///|
fn vfx_holy_pillar_arrays(rows : Int32) -> (FixedArray[VfxHolyPillar], FixedArray[Double], FixedArray[Double], FixedArray[Double], FixedArray[Bool]) {
  if g_vfx_holy_pillar_scratch.rows != rows {
    g_vfx_holy_pillar_scratch.rows = rows
    g_vfx_holy_pillar_scratch.pillars = FixedArray::make(7, vfx_holy_pillar_zero())
    g_vfx_holy_pillar_scratch.centers = FixedArray::make(rows * 7, 0.0)
    g_vfx_holy_pillar_scratch.half_widths = FixedArray::make(rows * 7, 0.0)
    g_vfx_holy_pillar_scratch.weights = FixedArray::make(rows * 7, 0.0)
    g_vfx_holy_pillar_scratch.active = FixedArray::make(rows * 7, false)
  } else {
    for i in 0..<(rows * 7) { g_vfx_holy_pillar_scratch.active[i] = false }
  }
  (g_vfx_holy_pillar_scratch.pillars, g_vfx_holy_pillar_scratch.centers, g_vfx_holy_pillar_scratch.half_widths, g_vfx_holy_pillar_scratch.weights, g_vfx_holy_pillar_scratch.active)
}

///|
let g_vfx_holy_pillar_empty : VfxHolyPillarField = {
  pillars: FixedArray::make(0, vfx_holy_pillar_zero()),
  centers: FixedArray::make(0, 0.0),
  half_widths: FixedArray::make(0, 0.0),
  weights: FixedArray::make(0, 0.0),
  active: FixedArray::make(0, false),
  lift: 0.0,
}

///|
fn vfx_holy_pillar_geometry_empty() -> VfxHolyPillarField { g_vfx_holy_pillar_empty }

fn vfx_holy_pillar_pulse(phase : Double, time : Double, d : Double) -> Double {
  if time < 0.66 || time > 2.45 {
    1.0
  } else {
    let dd = 203.0 * (1.0 - vfx_holy_fx_fract((time - 0.66) / 0.6 + phase))
    1.0 + 0.9 * @math.exp(-@math.pow((d - dd) / 12.0, 2.0))
  }
}

// v6-only geometry cache. The shared vfx_holy_fx_shade stays untouched; this
// preserves its source-cell sampling and arithmetic order while moving all
// per-frame angle/front/width work out of the pixel and particle loops.
fn vfx_holy_pillar_geometry(seed : Int32, time : Double, fade : Double, m : VfxHolyFxMap) -> VfxHolyPillarField {
  let mid = 3.0
  let (pillars, centers, half_widths, weights, active) = vfx_holy_pillar_arrays(m.sh)
  for i in 0..<7 {
    let off = i.to_double() - mid
    let far = off.abs() / mid
    let th = off * (0.4 / mid) + (vfx_holy_fx_rnd(seed, i, 1) * 0.04 - 0.02)
    let open = vfx_holy_fx_back_s(vfx_holy_fx_seg(time, 0.3 + far * 0.1, 0.72 + far * 0.1), 1.5)
    let fold = vfx_holy_fx_sine(vfx_holy_fx_seg(time, 2.05 - far * 0.1, 2.45))
    let angle = th * open * (1.0 - fold)
    let front = 203.0 * (1.0 - vfx_holy_fx_in2(vfx_holy_fx_seg(time, 0.3 + far * 0.06, 0.66 + far * 0.06)))
    let spread = (0.05 + vfx_holy_fx_rnd(seed, i, 2) * 0.035) * (1.0 - far * 0.25)
    let shrink = 1.0 - 0.75 * vfx_holy_fx_smooth((time - 2.45) / 0.3)
    let brightness = (1.0 - off.abs() / mid * 0.35) * (0.8 + vfx_holy_fx_rnd(seed, i, 3) * 0.2)
    pillars[i] = {
      cos: @math.cos(angle),
      tan: @math.tan(angle),
      front,
      spread,
      shrink,
      brightness,
      pulse_phase: vfx_holy_fx_rnd(seed, i, 4),
    }
  }
  let lift = 203.0 * vfx_holy_fx_in2(vfx_holy_fx_seg(time, 2.5, 2.75))
  for sy in 0..<m.sh {
    let y = sy.to_double() + 0.5 - m.oy.to_double()
    let dy = -1.0 - y
    for i in 0..<7 {
      let pillar = pillars[i]
      let d = dy / pillar.cos
      let offset = sy * 7 + i
      if d < lift || d < pillar.front - 6.0 { continue }
      centers[offset] = pillar.tan * dy
      half_widths[offset] = (1.4 + d * pillar.spread) * pillar.shrink / 2.0 / pillar.cos
      let soft = vfx_holy_fx_smooth((d - (pillar.front - 6.0)) / 10.0) * vfx_holy_fx_smooth((d - lift) / 6.0)
      let pulse = vfx_holy_pillar_pulse(pillar.pulse_phase, time, d)
      weights[offset] = pillar.brightness * pulse * soft * fade
      active[offset] = true
    }
  }
  { pillars, centers, half_widths, weights, active, lift }
}

// The legacy light emission used alpha=0 and was rejected by vfx_holy_fx_put.
// Keep the colour scan and its exact pillar accumulation order only.
fn vfx_holy_pillar_shade_split(field : CreatureField, palette : FixedArray[FixedArray[Int32]], m : VfxHolyFxMap, geom : VfxHolyPillarField) -> Unit {
  let target_w = field.width
  let target_h = field.height
  let mut tx0 = vfx_holy_fx_scaled(m.ox.to_double() - 80.0, m.sw, target_w)
  let mut tx1 = vfx_holy_fx_scaled(m.ox.to_double() + 80.0, m.sw, target_w)
  let mut ty0 = vfx_holy_fx_scaled(m.oy.to_double() - 204.0, m.sh, target_h)
  let mut ty1 = vfx_holy_fx_scaled(m.oy.to_double() - 1.0, m.sh, target_h)
  if tx0 > tx1 { let t = tx0; tx0 = tx1; tx1 = t }
  if ty0 > ty1 { let t = ty0; ty0 = ty1; ty1 = t }
  tx0 = if tx0 < 0 { 0 } else if tx0 > target_w - 1 { target_w - 1 } else { tx0 }
  tx1 = if tx1 < 0 { 0 } else if tx1 > target_w - 1 { target_w - 1 } else { tx1 }
  ty0 = if ty0 < 0 { 0 } else if ty0 > target_h - 1 { target_h - 1 } else { ty0 }
  ty1 = if ty1 < 0 { 0 } else if ty1 > target_h - 1 { target_h - 1 } else { ty1 }
  let (material, stop) = vfx_holy_fx_role(6)
  let projection = vfx_fx_projection(field, m.sw, m.sh)
  let ox_d = m.ox.to_double()
  for ty in ty0..=ty1 {
    let sy = projection.sy[ty]
    for tx in tx0..=tx1 {
      let sx = projection.sx[tx]
      let x = projection.sx_center[tx] - ox_d
      let mut i0 = 0.0
      let row = sy * 7
      for i in 0..<7 {
        let offset = row + i
        if !geom.active[offset] { continue }
        let v = (x - geom.centers[offset]) / geom.half_widths[offset]
        if v.abs() < 1.0 { i0 += geom.weights[offset] * @math.pow(1.0 - v * v, 1.3) }
      }
      if i0 < 0.02 {
        vfx_holy_fx_put(field, palette, tx, ty, sx, sy, -1, 0, 0.0, 0)
      } else {
        vfx_holy_fx_put(field, palette, tx, ty, sx, sy, material, stop, vfx_holy_fx_min(0.6, i0 * 0.38), 0)
      }
    }
  }
}

fn vfx_holy_fx_v7(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let m = vfx_holy_fx_map(192, 160, 96, 140); let tau = vfx_holy_fx_tau(); let top = -140.0; let pour = 0.34; let cl0 = 0.5; let cl1 = 1.15; let w0 = 1.1; let h0 = 1.24; let h1 = 1.5; let b0 = 1.95; let b1 = 2.25; let b2 = 2.37; let b3 = 2.8; let sc = 2.95; let (mask, min_x, min_y, max_x, max_y) = vfx_holy_fx_mask(field); let actor_top = min_y.to_double() - vfx_holy_fx_ty(m, m.oy).to_double(); let shaft_k = fn(t : Double) -> Double { vfx_holy_fx_smooth(t / 0.12) * (1.0 - vfx_holy_fx_smooth((t - 3.0) / 0.75)) }; let shaft_w = fn(t : Double) -> Double { (0.4 + 0.6 * vfx_holy_fx_out3(t / 0.6)) * (1.0 - 0.88 * vfx_holy_fx_in3(vfx_holy_fx_seg(t, 2.9, 3.6))) }; let shaft_w_time = shaft_w(time); let half_w = fn(y : Double, _t : Double) -> Double { (8.0 + 17.0 * (y - top) / -top) * shaft_w_time }; let climb_y = fn(t : Double) -> Double { 1.0 + (actor_top - 3.0) * vfx_holy_fx_sine(vfx_holy_fx_seg(t, cl0, cl1)) };
  let rays = g_vfx_holy_rays; let sk = shaft_k(time); let ray_pulses = g_vfx_holy_ray_pulses; for ri in 0..<rays.length() { let (_, _, _, f, ph) = rays[ri]; ray_pulses[ri] = 0.72 + 0.28 * @math.sin(time * f + ph) }; if sk > 0.0 { let front = top + (1.0 - top) * vfx_holy_fx_in2(vfx_holy_fx_seg(time, 0.0, pour)); let w0v = half_w(0.0, time) * 1.3; vfx_holy_fx_shade(field, palette, m, -w0v - 1.0, top, w0v + 1.0, vfx_holy_fx_min(front, 0.5), fn(x, y) { let w = (8.0 + 17.0 * (y - top) / -top) * shaft_w_time; let q = x / w; if q < -1.5 || q > 1.5 { (-1, 0, 0.0, 0) } else { let mut i0 = 0.35 * vfx_holy_fx_max(0.0, 1.0 - q * q); for ri in 0..<rays.length() { let (o, ww, b, _, _) = rays[ri]; i0 += b * @math.exp(-@math.pow((q - o) / ww, 2.0)) * ray_pulses[ri] }; i0 *= sk * (0.75 + 0.25 * vfx_holy_fx_smooth((y - top) / -top)) * vfx_holy_fx_smooth((front - y) / 10.0); if i0 <= 0.01 { (-1, 0, 0.0, 0) } else { let (mt, st) = vfx_holy_fx_role(6); (mt, st, i0 * 0.24, 0) } } });  for r in [rays[1], rays[4]] { let (o, _, b, _, ph) = r; for y in top.floor().to_int()..=vfx_holy_fx_min_i(front.floor().to_int(), -1) { let pulse = 0.5 + 0.5 * @math.sin(y.to_double() * 0.13 - time * 11.0 + ph); vfx_holy_fx_dot(field, palette, m, o * half_w(y.to_double(), time), y.to_double(), if pulse > 0.8 { 8 } else { 6 }, 3, sk * b * (0.15 + 0.55 * pulse) * vfx_holy_fx_smooth((front - y.to_double()) / 10.0), 0) } }; if time < pour + 0.05 && front > top + 14.0 { let fy = vfx_holy_fx_min(front, 0.0); vfx_holy_fx_glow(field, m, 0.0, fy, 14.0, 0.7 * sk); for dy in -6..=0 { vfx_holy_fx_dot(field, palette, m, 0.0, fy + dy.to_double(), if dy > -3 { 8 } else { 6 }, 4, 1.0 + dy.to_double() / 7.0, 0) } } }
  let pool_k = sk * vfx_holy_fx_smooth((time - pour + 0.05) / 0.15); if pool_k > 0.0 { let w = half_w(0.0, time) * 1.25; vfx_holy_fx_glow(field, m, 0.0, -2.0, w * 1.6, 0.3 * pool_k); for y in 0..=3 { for x in (-w).floor().to_int()..=(w).ceil().to_int() { let u = (x.to_double() / w) * (x.to_double() / w) + y.to_double() * y.to_double() / 16.0; if u >= 1.0 { continue }; let us = u.sqrt(); let idx = if us < 0.3 { if y != 0 { 5 } else { 8 } } else if us < 0.6 { 5 } else if us < 0.85 { 4 } else { 3 }; let (mt, st) = vfx_holy_fx_role(idx); vfx_holy_fx_dot(field, palette, m, x.to_double(), y.to_double(), mt, st, pool_k * (if y == 0 { (1.0 - u).sqrt() * 1.2 } else { (1.0 - u) * 0.9 }), 0) } } }
  let quills = g_vfx_holy_quills; let open_arm = g_vfx_holy_open_arm; let fold_arm = g_vfx_holy_fold_arm;  let beat = fn(t : Double) -> Double { if t < b0 { 0.0 } else if t < b1 { -0.34 * vfx_holy_fx_sine(vfx_holy_fx_seg(t, b0, b1)) } else if t < b2 { -0.34 + 1.0 * vfx_holy_fx_in2(vfx_holy_fx_seg(t, b1, b2)) } else { 0.66 * (1.0 - vfx_holy_fx_back_s(vfx_holy_fx_seg(t, b2, b3), 1.3)) } }
  for side in [-1, 1] { let oa = vfx_holy_fx_back_s(vfx_holy_fx_seg(time, w0, w0 + 0.4), 1.6); let rot = beat(time); let cr = @math.cos(rot); let sr = @math.sin(rot); let arm = g_vfx_holy_arm; for i in 0..<4 { let x = fold_arm[i].0 + (open_arm[i].0 - fold_arm[i].0) * oa; let y = fold_arm[i].1 + (open_arm[i].1 - fold_arm[i].1) * oa; arm[i] = (side.to_double() * (4.0 + x * cr - y * sr), -20.0 + x * sr + y * cr) }; let mut arm_total = 0.0; for i in 1..<arm.length() { let l = ((arm[i].0 - arm[i - 1].0) * (arm[i].0 - arm[i - 1].0) + (arm[i].1 - arm[i - 1].1) * (arm[i].1 - arm[i - 1].1)).sqrt(); g_vfx_holy_arm_lens[i - 1] = l; arm_total += l }; let along = fn(s : Double) -> (Double, Double) { let mut d = s * arm_total; for i in 0..<3 { let len = g_vfx_holy_arm_lens[i]; if d <= len || i == 2 { let f = if len > 0.0 { vfx_clamp(d / len, 0.0, 1.0) } else { 0.0 }; return (arm[i].0 + (arm[i + 1].0 - arm[i].0) * f, arm[i].1 + (arm[i + 1].1 - arm[i].1) * f) } else { d -= len } }; arm[3] }; let a0 = vfx_holy_fx_smooth((time - w0) / 0.1); if a0 <= 0.0 { continue }; for pass in [0, 1] { for i in 0..<quills.length() { let (s, ang, len, wid, kind) = quills[i]; if (if pass == 0 { kind == 2 } else { kind != 2 }) { continue }; let off = sc + (1.0 - s) * 0.2 + vfx_holy_fx_rnd(seed, i, 1) * 0.04; if time >= off + 0.05 { continue }; let open = if kind == 0 { 0.06 + (s - 0.8) * 0.45 } else if kind == 1 { s * 0.06 } else { 0.03 + s * 0.05 }; let of = vfx_holy_fx_back_s(vfx_holy_fx_seg(time, w0 + open, w0 + open + 0.42), 2.0); let (bx0, by0) = along(s); let bx = bx0; let by = by0; let angle = (if kind == 2 { 1.45 + (i % 6).to_double() * 0.04 } else { ang }) * (1.0 - of) + ang * of + rot; let angle2 = if side > 0 { angle } else { 3.141592653589793 - angle }; let length = len * (0.3 + 0.7 * of); let hot = time < w0 + open + 0.07 || time >= off; vfx_holy_fx_feather(field, palette, m, bx - @math.cos(angle2) * length * 0.5, by - @math.sin(angle2) * length * 0.5, angle2, length, wid, a0, side, hot) } }; if oa > 0.5 { for i in 1..<arm.length() { vfx_holy_fx_line(field, palette, m, arm[i - 1].0, arm[i - 1].1 + 1.0, arm[i].0, arm[i].1 + 1.0, 5, 3, a0, 10); vfx_holy_fx_line(field, palette, m, arm[i - 1].0, arm[i - 1].1, arm[i].0, arm[i].1, 8, 4, a0, 35) } }; vfx_holy_fx_glow(field, m, side.to_double() * 28.0, -36.0, 38.0, 0.26 * a0) }
  let form = vfx_holy_fx_out3(vfx_holy_fx_seg(time, h0, h1)); let hk = 1.0 - vfx_holy_fx_smooth((time - 3.35) / 0.55); if form > 0.0 && hk > 0.0 { let white = time >= h1 && time < h1 + 0.06; let gl = (time - h1) * 4.2 + 1.5707963267948966; for j in 0..<96 { let g = j.to_double() * tau / 96.0; let from_front = (vfx_holy_fx_wrap(g - 1.5707963267948966 + 3.141592653589793, tau) - 3.141592653589793).abs(); if from_front > form * 3.141592653589793 + 0.02 { continue }; let x = @math.cos(g) * 9.5 * (0.9 + 0.1 * form); let y = -47.0 + @math.sin(g) * 2.6; let near = @math.sin(g) >= 0.0; let dg = (vfx_holy_fx_wrap(g - gl + 3.141592653589793, tau) - 3.141592653589793).abs(); let hot = white || dg < 0.22 || from_front > form * 3.141592653589793 - 0.3; if near { vfx_holy_fx_dot(field, palette, m, x, y, if hot { 8 } else { 6 }, 3, hk, 0); vfx_holy_fx_dot(field, palette, m, x, y + 1.0, if hot { 6 } else { 4 }, 3, hk, 0) } else { vfx_holy_fx_dot(field, palette, m, x, y, if hot { 6 } else { 5 }, 3, hk * 0.9, 0) } }; vfx_holy_fx_glow(field, m, 0.0, -47.0, 20.0, 0.4 * hk * form); vfx_holy_fx_glow(field, m, 0.0, -46.0, 9.0, 0.2 * hk * form); if time > h1 && @math.sin(gl) > 0.2 { vfx_holy_fx_sparkle(field, palette, m, @math.cos(gl) * 9.5, -47.0 + @math.sin(gl) * 2.6 + 0.5, 2.0 + 2.0 * @math.sin(gl), 6, 4, 0.35 * hk) }; if time >= h1 && time < h1 + 0.3 { vfx_holy_fx_sparkle(field, palette, m, 0.0, -44.0, 7.0 * (1.0 - (time - h1) / 0.3), 8, 5, 0.6) } }
  if max_x >= min_x && time < cl1 + 0.6 { let ly = climb_y(time); let target_y = vfx_holy_fx_ty(m, m.oy + ly.floor().to_int()); for y in min_y..=max_y { for x in min_x..=max_x { if !vfx_holy_fx_mask_at(mask, field, x, y) { continue }; let o = y * field.width + x; let l = vfx_holy_fx_luma(field.rgba[o]); let d = y.to_double() - target_y.to_double(); let idx = if time < cl1 { if d < -0.5 { if l > 0.6 { 1 } else { 0 } } else if d < 0.5 { 8 } else if d < 1.5 { 6 } else { 5 } } else if time - cl1 < 0.06 { 8 } else { 5 }; let (mt, st) = vfx_holy_fx_role(idx); vfx_paint(field, palette, x, y, mt, st, if time < cl1 { 70 } else { 45 }) } } }
  if time > pour && time < pour + 0.4 { let u = vfx_holy_fx_seg(time, pour, pour + 0.4); vfx_holy_fx_band(field, palette, m, 0.0, 0.0, 4.0 + 32.0 * vfx_holy_fx_out3(u), 0.18, 2.5 * (1.0 - u) + 0.5, 1.1 - u, time < pour + 0.06, true, false); vfx_holy_fx_band(field, palette, m, 0.0, 0.0, 4.0 + 32.0 * vfx_holy_fx_out3(u), 0.18, 2.5 * (1.0 - u) + 0.5, 1.1 - u, time < pour + 0.06, false, true) }; if time > b2 - 0.03 && time < b2 + 0.45 { let u = vfx_holy_fx_seg(time, b2 - 0.03, b2 + 0.45); let fx = 10.0 + 70.0 * vfx_holy_fx_out3(u); for side in [-1, 1] { for d in 0..<12 { vfx_holy_fx_dot(field, palette, m, side.to_double() * (fx - d.to_double()), 0.0, if d < 2 { 8 } else if d < 5 { 6 } else { 4 }, 3, (1.0 - u) * (1.0 - d.to_double() / 12.0) * 1.3, 0) } } }; if time >= cl1 && time < cl1 + 0.22 { vfx_holy_fx_flare(field, palette, m, 0.0, actor_top - 1.0, 22.0 * (1.0 - (time - cl1) / 0.22), 1.0 - (time - cl1) / 0.22) }
  for i in 0..<34 { let life = 0.5 + vfx_holy_fx_rnd(seed + 80, i, 1) * 0.6; let born = vfx_holy_fx_rnd(seed + 80, i, 2) * 3.2; let age = time - born; if age < 0.0 || age >= life { continue }; let y = top + vfx_holy_fx_wrap(vfx_holy_fx_rnd(seed + 80, i, 3) * -top + time * (4.0 + vfx_holy_fx_rnd(seed + 80, i, 4) * 7.0), -top); let w = (8.0 + 17.0 * (y - top) / -top) * shaft_w_time; let x = (vfx_holy_fx_rnd(seed + 80, i, 5) * 2.0 - 1.0) * w + @math.sin(time * (0.6 + vfx_holy_fx_rnd(seed + 80, i, 6)) + vfx_holy_fx_rnd(seed + 80, i, 7) * tau) * (0.6 + vfx_holy_fx_rnd(seed + 80, i, 8) * 1.8); let mut light = 0.35 * vfx_holy_fx_max(0.0, 1.0 - (x / w) * (x / w)); for ri in 0..<rays.length() { let (o, ww, b, _, _) = rays[ri]; light += b * @math.exp(-@math.pow((x / w - o) / ww, 2.0)) * ray_pulses[ri] }; light *= sk; if light > 0.25 { vfx_holy_fx_dot(field, palette, m, x, y, if light > 0.75 { 8 } else if light > 0.5 { 6 } else { 5 }, 3, vfx_holy_fx_min(1.0, light * 1.4), (light * 50.0).to_int()) } }
  for i in 0..<18 { let life = 0.8 + vfx_holy_fx_rnd(seed + 81, i, 1) * 0.6; let age = time - sc - vfx_holy_fx_rnd(seed + 81, i, 2) * 0.4; if age < 0.0 || age >= life { continue }; let side = if i % 2 == 0 { -1.0 } else { 1.0 }; let x = side * (10.0 + vfx_holy_fx_rnd(seed + 81, i, 3) * 30.0) + @math.sin(age * 4.0 + i.to_double()) * 4.0; let y = -30.0 - vfx_holy_fx_rnd(seed + 81, i, 4) * 50.0 + age * (14.0 + vfx_holy_fx_rnd(seed + 81, i, 5) * 18.0); let len = 9.0 + vfx_holy_fx_rnd(seed + 81, i, 6) * 3.0; let angle = side * 0.8 + @math.sin(age * 5.0 + i.to_double()) * 0.4; vfx_holy_fx_feather(field, palette, m, x - @math.cos(angle) * len * 0.5, y - @math.sin(angle) * len * 0.5, angle, len, 2.2 + vfx_holy_fx_rnd(seed + 81, i, 7) * 0.6, 1.0 - age / life, 1, age < 0.06) }; vfx_holy_fx_glow(field, m, 0.0, -34.0, 76.0, 0.14 * vfx_holy_fx_smooth((time - w0) / 0.2) * (1.0 - vfx_holy_fx_smooth((time - sc) / 0.3)))
}
fn vfx_holy_fx_v8(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let m = vfx_holy_fx_map(224, 176, 112, 148); let top = -148.0; let sy = 0.38; let mark = 0.42; let hit = 0.54; let cracks : Array[(FixedArray[Double], FixedArray[Double], FixedArray[Double], FixedArray[Double], Double, Double)] = []
  for i in 0..<7 { let a = 0.12 + i.to_double() * (3.141592653589793 - 0.24) / 6.0 + (vfx_holy_fx_rnd(seed, i, 1) * 0.24 - 0.12); let l = (30.0 + vfx_holy_fx_rnd(seed, i, 2) * 24.0) * (if @math.sin(a).abs() > 0.7 { 0.6 } else { 1.0 }); let (xs, ys) = vfx_bolt_points(0.0, 0.0, @math.cos(a) * l, @math.sin(a) * l, seed + i * 31); let mid = xs.length() / 2; let (fx, fy) = vfx_bolt_points(xs[mid], ys[mid] * sy, xs[mid] + @math.cos(a + 0.7) * l * 0.35, ys[mid] * sy + @math.sin(a + 0.7) * l * 0.35 * sy, seed + i * 31 + 1); cracks.push((xs, ys, fx, fy, l, 1.6 + vfx_holy_fx_rnd(seed, i, 3) * 0.5)) }
  let crack = fn() -> Unit { if time < hit { return }; let grow = vfx_holy_fx_out3(vfx_holy_fx_seg(time, hit, hit + 0.1)); for c in cracks { let (xs, ys, fx, fy, l, cool) = c; for path in 0..<2 { let px = if path == 0 { xs } else { fx }; let py = if path == 0 { ys } else { fy }; let n = vfx_holy_fx_max(1.0, @math.round((px.length() - 1).to_double() * grow)).to_int(); for i in 0..<n { let x0 = px[i]; let y0 = py[i] * sy; let x1 = px[i + 1]; let y1 = py[i + 1] * sy; let d = (x0 * x0 + (y0 / sy) * (y0 / sy)).sqrt() / l; let heat = vfx_clamp(1.0 - (time - hit) / cool - d * 0.5, 0.0, 1.0); if heat <= 0.0 { continue }; let idx = if heat > 0.85 { 8 } else if heat > 0.65 { 6 } else if heat > 0.45 { 5 } else if heat > 0.3 { 4 } else if heat > 0.18 { 3 } else { 2 }; let (mt, st) = vfx_holy_fx_role(idx); vfx_holy_fx_line(field, palette, m, x0, y0, x1, y1, mt, st, if heat < 0.12 { heat / 0.12 } else { 1.0 }, 0); if d < 0.45 && path == 0 { vfx_holy_fx_line(field, palette, m, x0, y0 + 1.0, x1, y1 + 1.0, if heat > 0.5 { 4 } else { 2 }, 2, 1.0, 0) }; if i % 2 == 0 { vfx_holy_fx_glow(field, m, x0, y0, 10.0, 0.45 * heat) } } }; let h = vfx_clamp(1.0 - (time - hit) / 1.6, 0.0, 1.0); if h > 0.0 { vfx_holy_fx_oval(field, palette, m, 0.0, 0.0, 5.0, 1.6, 0.8, if h > 0.6 { 8 } else if h > 0.3 { 5 } else { 3 }, 3, vfx_holy_fx_min(1.0, h * 3.0), 0); vfx_holy_fx_glow(field, m, 0.0, 0.0, 18.0, 0.45 * h) } } }
  crack(); if time < hit { let u = vfx_holy_fx_seg(time, 0.0, mark); let k = vfx_holy_fx_smooth(time / 0.08); let spin = time * 3.0; let rr = 26.0 - 18.0 * vfx_holy_fx_sine(u); vfx_holy_fx_oval(field, palette, m, 0.0, 0.0, rr, rr * sy, 0.8, if @math.sin(spin * 4.0) > 0.0 { 8 } else { 5 }, 3, k * (0.65 + 0.35 * @math.sin(time * 40.0)), 0); vfx_holy_fx_oval(field, palette, m, 0.0, 1.0, rr, rr * sy, 0.8, 3, 2, k * 0.6, 0); let l = (3.0 + 8.0 * vfx_holy_fx_back_s(time / 0.2, 2.0)) * (if time > mark { 1.0 + 0.6 * vfx_holy_fx_seg(time, mark, hit) } else { 1.0 }); for i in 0..<4 { let a = spin * 0.3 + i.to_double() * 3.141592653589793 / 2.0; let len = if i % 2 == 1 { l * 0.6 } else { l }; vfx_holy_fx_line(field, palette, m, 0.0, -2.0, @math.cos(a) * len, -2.0 + @math.sin(a) * len, 8, 4, 1.0, 30) }; vfx_holy_fx_dot(field, palette, m, 0.0, -2.0, 8, 4, 1.0, 50); vfx_holy_fx_glow(field, m, 0.0, -2.0, 14.0 + 10.0 * u, 0.5 * k); vfx_holy_fx_glow_line(field, m, 0.0, top + 6.0, 0.0, -2.0, 5.0, 0.12 * u) }
  if time >= mark && time < hit + 0.06 { let y1 = if time >= hit { 0.0 } else { top - 6.0 + (0.0 - top + 6.0) * vfx_holy_fx_in3(vfx_holy_fx_seg(time, mark, hit)) }; let y0 = vfx_holy_fx_max(top + 5.0, y1 - 44.0 * (if time >= hit { 1.0 - (time - hit) / 0.06 } else { 1.0 })); if y1 >= top + 12.0 { for d in [-5.0, -2.0, 2.0, 5.0] { if y0 > top + 2.0 { vfx_holy_fx_line(field, palette, m, d, vfx_holy_fx_max(top, y0 - 70.0), d, y0, 4, 2, 0.7, 5) } }; if time >= hit || y1 - 3.0 > y0 { vfx_holy_fx_line(field, palette, m, 0.0, y0, 0.0, y1 - 3.0, 8, 4, 1.0, 90) }; vfx_holy_fx_line(field, palette, m, 0.0, y1 - 6.0, 0.0, y1 - 1.0, 8, 4, 1.0, 120); vfx_holy_fx_glow_line(field, m, 0.0, y0 + 10.0, 0.0, y1, 16.0, 0.6); vfx_holy_fx_glow(field, m, 0.0, y1 - 4.0, vfx_holy_fx_min(22.0, y1 - top - 6.0), 0.5) } }
  let ai = vfx_holy_fx_seg(time, hit + 0.04, hit + 0.55); if time > hit + 0.04 && ai < 1.0 { vfx_holy_fx_line(field, palette, m, 0.0, top + 4.0, 0.0, -4.0, 8, 4, (0.3 + 0.7 * ai) * (1.0 - ai * 0.5), 50); vfx_holy_fx_glow_line(field, m, 0.0, top + 16.0, 0.0, -6.0, 10.0, 0.4 * (1.0 - ai)) }; let k = vfx_holy_fx_seg(time, hit, hit + 0.42); if time >= hit && k < 1.0 { vfx_holy_fx_band(field, palette, m, 0.0, 0.0, 6.0 + 84.0 * vfx_holy_fx_out3(k), sy * 0.8, vfx_holy_fx_max(1.0, 5.0 * (1.0 - k)), 1.15 - k, k < 0.12, true, false); vfx_holy_fx_band(field, palette, m, 0.0, 0.0, 6.0 + 84.0 * vfx_holy_fx_out3(k), sy * 0.8, vfx_holy_fx_max(1.0, 5.0 * (1.0 - k)), 1.15 - k, k < 0.12, false, true) }; let d = vfx_holy_fx_seg(time, hit, hit + 0.28); if time >= hit && d < 1.0 { let r = 8.0 + 40.0 * vfx_holy_fx_out3(d); vfx_holy_fx_shade(field, palette, m, -r, -r, r, 1.0, fn(x, y) { let dd = (x * x + y * y).sqrt(); let a = @math.atan2(y, x); if dd > r || dd < r - vfx_holy_fx_max(1.0, 3.0 * (1.0 - d)) || a > 0.0 { (-1, 0, 0.0, 0) } else { let (mt, st) = vfx_holy_fx_role(if d < 0.2 { 8 } else { 5 }); (mt, st, 1.1 - d, 0) } }) }; if time >= hit && time < hit + 0.07 { vfx_holy_fx_disc(field, palette, m, 0.0, -6.0, 16.0, 1.0, 8, 4, 0); vfx_holy_fx_disc(field, palette, m, 0.0, -6.0, 19.0, 0.6, 6, 3, 0) }
  for i in 0..<124 { let life = if i < 60 { 0.25 + vfx_holy_fx_rnd(seed + 90, i, 1) * 0.5 } else if i < 76 { 0.4 + vfx_holy_fx_rnd(seed + 90, i, 1) * 0.5 } else if i < 90 { 1.2 + vfx_holy_fx_rnd(seed + 90, i, 1) * 0.6 } else { 0.9 + vfx_holy_fx_rnd(seed + 90, i, 1) * 0.6 }; let age = time - hit; if age < 0.0 || age >= life { continue }; let a = -1.5707963267948966 + (vfx_holy_fx_rnd(seed + 90, i, 2) * 2.5 - 1.25); let sp = 60.0 + vfx_holy_fx_rnd(seed + 90, i, 3) * 220.0; let drag = if i < 90 { 2.2 } else { 0.4 }; let f = (1.0 - @math.exp(-drag * age)) / drag; let x = @math.cos(a) * sp * f; let y = -2.0 + (@math.sin(a) * sp - 40.0) * f + (if i < 90 { 195.0 } else { 475.0 }) * age; if i < 60 { vfx_holy_fx_dot(field, palette, m, x, y, if i % 3 == 0 { 8 } else { 6 }, 3, 1.0 - age / life, 15) } else if i < 76 { vfx_holy_fx_sparkle(field, palette, m, x, y, 0.8 + vfx_holy_fx_rnd(seed + 90, i, 4) * 1.6, 8, 6, 0.4 * (1.0 - age / life)) } else if i < 90 { vfx_holy_fx_disc(field, palette, m, x, y, 1.0 + vfx_holy_fx_rnd(seed + 90, i, 4) * 2.0, 0.75, 2, 2, 0) } else { vfx_holy_fx_disc(field, palette, m, x, y, 3.5 + vfx_holy_fx_rnd(seed + 90, i, 4) * 2.5, 0.35, 1, 1, 0) } }; if time >= hit && time < hit + 0.25 { vfx_holy_fx_sparkle(field, palette, m, 0.0, -8.0, 16.0 * (1.0 - (time - hit) / 0.25), 8, 5, 0.7) }; vfx_holy_fx_glow(field, m, 0.0, -24.0, 92.0, 1.0 * (1.0 - vfx_holy_fx_smooth((time - hit) / 0.6)))
}
fn vfx_holy_fx_v9(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let m = vfx_holy_fx_map(128, 128, 64, 64); let tau = vfx_holy_fx_tau(); let n = 16; let rot = time / 4.0 * (2.0 * tau / n.to_double()); let core = 4.5; let ring = 7.5; let r0 = 9.0; vfx_holy_fx_glow(field, m, 0.0, 0.0, 62.0, 0.3 + 0.06 * @math.sin(time / 4.0 * tau * 2.0)); let ray = fn(a : Double, l : Double, w0 : Double) -> Unit { let ca = @math.cos(a); let sa = @math.sin(a); let x1 = ca * (r0 + l); let y1 = sa * (r0 + l); let pad = w0 + 1.0; vfx_holy_fx_shade(field, palette, m, vfx_holy_fx_min(0.0, x1) - pad, vfx_holy_fx_min(0.0, y1) - pad, vfx_holy_fx_max(0.0, x1) + pad, vfx_holy_fx_max(0.0, y1) + pad, fn(x, y) { let along = x * ca + y * sa - r0; let u = along / l; if u < 0.0 || u > 1.0 { (-1, 0, 0.0, 0) } else { let across = (-x * sa + y * ca).abs(); let w = w0 / 2.0 * (1.0 - u * 0.85) + 0.25; if across > w { (-1, 0, 0.0, 0) } else { let spine = across < 0.5; let rim = across > w - 0.6 && w > 0.9; let idx = if spine { if u < 0.4 { 8 } else if u < 0.75 { 6 } else { 5 } } else if rim && u > 0.15 { 3 } else if u < 0.3 { 6 } else if u < 0.62 { 5 } else { 4 }; let (mt, st) = vfx_holy_fx_role(idx); (mt, st, if u < 0.72 { 1.0 } else { (1.0 - (u - 0.72) / 0.28) * 1.2 }, 0) } } }); vfx_holy_fx_glow_line(field, m, ca * r0, sa * r0, ca * (r0 + l * 0.8), sa * (r0 + l * 0.8), 5.0, 0.16) }
  for i in 0..<n { let a = rot + (i.to_double() + 0.5) * tau / n.to_double(); let l = 14.0 + 6.0 * @math.sin(a * 3.0 + time / 4.0 * tau); vfx_holy_fx_line(field, palette, m, @math.cos(a) * (r0 + 1.0), @math.sin(a) * (r0 + 1.0), @math.cos(a) * (r0 + l), @math.sin(a) * (r0 + l), 6, 3, 0.7, 10) }; for i in 0..<n { let a = rot + i.to_double() * tau / n.to_double(); let long = i % 2 == 0; let breathe = 0.86 + 0.14 * @math.sin(a * 3.0 - time / 4.0 * tau * 2.0); let l = (if long { 36.0 } else { 21.0 }) * breathe; ray(a, l, if long { 4.0 } else { 2.6 }); if long { let g = vfx_holy_fx_fract(time / 4.0 * 2.0 + a * 3.0 / tau); let r = r0 + g * l; if g < 0.9 { vfx_holy_fx_dot(field, palette, m, @math.cos(a) * r, @math.sin(a) * r, 8, 4, 1.0, 30); vfx_holy_fx_glow(field, m, @math.cos(a) * r, @math.sin(a) * r, 5.0, 0.45 * (1.0 - g)) } else { vfx_holy_fx_sparkle(field, palette, m, @math.cos(a) * (r0 + l), @math.sin(a) * (r0 + l), 1.0 + 3.0 * @math.sin((g - 0.9) / 0.1 * 3.141592653589793), 8, 6, 0.5) } } }; let flick_phase = time / 4.0 * tau * 3.0; vfx_holy_fx_shade(field, palette, m, -ring - 2.0, -ring - 2.0, ring + 2.0, ring + 2.0, fn(x, y) { let d = (x * x + y * y).sqrt(); if d > ring { (-1, 0, 0.0, 0) } else { let flick = 0.5 + 0.5 * @math.sin(@math.atan2(y, x) * 5.0 + flick_phase); let idx = if d < core { 8 } else if d < core + 1.5 { if flick > 0.6 { 8 } else { 6 } } else if flick > 0.5 { 5 } else { 4 }; let (mt, st) = vfx_holy_fx_role(idx); (mt, st, 1.0, 0) } }); vfx_holy_fx_glow(field, m, 0.0, 0.0, 16.0, 0.28); for i in 0..<10 { let (age, _) = vfx_holy_fx_cycle(time, 4.0, seed, i); let life = 0.35 + vfx_holy_fx_rnd(seed, i, 1) * 0.35; if age < life { let a = vfx_holy_fx_rnd(seed, i, 2) * tau; let d = 16.0 + vfx_holy_fx_rnd(seed, i, 3) * 28.0; let k = @math.sin(age / life * 3.141592653589793); vfx_holy_fx_sparkle(field, palette, m, @math.cos(a) * d, @math.sin(a) * d, 1.0 + 2.4 * k * (0.5 + vfx_holy_fx_rnd(seed, i, 4) * 0.5), 8, 5, 0.4 * k) } }
}
fn vfx_holy_fx_pillar_ring_distance(x : Double, y : Double, rx : Double, ry : Double) -> Double { ((x / rx) * (x / rx) + (y / ry) * (y / ry)).sqrt() }
