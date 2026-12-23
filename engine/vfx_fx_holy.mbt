///| Original indexed MoonBit port of the Pixelfx holy recipes.
///| Recipe-space pixels are sampled at native density and scaled by integer
///| nearest-neighbour placement into the 160x120 indexed field.
#warnings("-unused_value")
priv struct VfxHolyFxMap {
  sw : Int32
  sh : Int32
  ox : Int32
  oy : Int32
}

fn vfx_holy_fx_map(sw : Int32, sh : Int32, ox : Int32, oy : Int32) -> VfxHolyFxMap { { sw, sh, ox, oy } }
let g_vfx_holy_fx_roles : FixedArray[(Int32, Int32)] = FixedArray::from_array([(0, 0), (0, 2), (1, 1), (1, 3), (2, 2), (2, 4), (3, 3), (3, 4), (3, 4)])
let g_vfx_holy_fx_empty_palette : FixedArray[FixedArray[Int32]] = FixedArray::from_array([])
let g_vfx_holy_fx_heart_rows : FixedArray[Int32] = FixedArray::from_array([10, 31, 14, 4])
fn vfx_holy_fx_tau() -> Double { 6.283185307179586 }
fn vfx_holy_fx_max(a : Double, b : Double) -> Double { if a > b { a } else { b } }
fn vfx_holy_fx_min(a : Double, b : Double) -> Double { if a < b { a } else { b } }
fn vfx_holy_fx_min_i(a : Int32, b : Int32) -> Int32 { if a < b { a } else { b } }
fn vfx_holy_fx_fract(x : Double) -> Double { x - x.floor() }
fn vfx_holy_fx_wrap(x : Double, d : Double) -> Double { let r = x % d; if r < 0.0 { r + d } else { r } }
fn vfx_holy_fx_seg(t : Double, a : Double, b : Double) -> Double { vfx_clamp((t - a) / (b - a), 0.0, 1.0) }
fn vfx_holy_fx_smooth(x : Double) -> Double { let k = vfx_clamp(x, 0.0, 1.0); k * k * (3.0 - 2.0 * k) }
fn vfx_holy_fx_out3(x : Double) -> Double { let k = vfx_clamp(x, 0.0, 1.0); 1.0 - (1.0 - k) * (1.0 - k) * (1.0 - k) }
fn vfx_holy_fx_in2(x : Double) -> Double { let k = vfx_clamp(x, 0.0, 1.0); k * k }
fn vfx_holy_fx_in3(x : Double) -> Double { let k = vfx_clamp(x, 0.0, 1.0); k * k * k }
fn vfx_holy_fx_sine(x : Double) -> Double { let k = vfx_clamp(x, 0.0, 1.0); 0.5 - 0.5 * @math.cos(k * vfx_holy_fx_tau()) }
fn vfx_holy_fx_back_s(x : Double, s : Double) -> Double { let k = vfx_clamp(x, 0.0, 1.0); if k >= 1.0 { 1.0 } else { 1.0 + (s + 1.0) * (k - 1.0) * (k - 1.0) * (k - 1.0) + s * (k - 1.0) * (k - 1.0) } }
fn vfx_holy_fx_rnd(seed : Int32, i : Int32, channel : Int32) -> Double { vfx_hash(i * 1013 + channel * 9176, seed) }
fn vfx_holy_fx_cycle(t : Double, period : Double, seed : Int32, i : Int32) -> (Double, Double) { let born = vfx_holy_fx_rnd(seed, i, 911) * period; (vfx_holy_fx_wrap(t - born, period), born) }
fn vfx_holy_fx_empty_palette() -> FixedArray[FixedArray[Int32]] { g_vfx_holy_fx_empty_palette }
fn vfx_holy_fx_role(i : Int32) -> (Int32, Int32) {
  if i >= 0 && i < 9 { g_vfx_holy_fx_roles[i] } else if i <= 0 { (0, 0) } else { (3, 4) }
}
fn vfx_holy_fx_bayer(x : Int32, y : Int32) -> Double { vfx_bayer(x, y) }
fn vfx_holy_fx_scaled(x : Double, source : Int32, target : Int32) -> Int32 { (x * target.to_double() / source.to_double()).floor().to_int() }
fn vfx_holy_fx_tx(m : VfxHolyFxMap, sx : Int32) -> Int32 { ((2 * sx + 1) * vfx_target_w()) / (2 * m.sw) }
fn vfx_holy_fx_ty(m : VfxHolyFxMap, sy : Int32) -> Int32 { ((2 * sy + 1) * vfx_target_h()) / (2 * m.sh) }
fn vfx_holy_fx_light_pixel(field : CreatureField, x : Int32, y : Int32, power : Int32) -> Unit { if x < 0 || y < 0 || x >= field.width || y >= field.height { return }; creature_fx_add_light(field, y * field.width + x, power) }
fn vfx_holy_fx_put(field : CreatureField, palette : FixedArray[FixedArray[Int32]], tx : Int32, ty : Int32, sx : Int32, sy : Int32, material : Int32, stop : Int32, alpha : Double, light : Int32) -> Unit {
  if tx < 0 || ty < 0 || tx >= field.width || ty >= field.height || alpha <= 0.0 { return }; if alpha < 1.0 && vfx_holy_fx_bayer(sx, sy) > alpha { return }; if material >= 0 { vfx_paint(field, palette, tx, ty, material, stop, light) } else if light > 0 { vfx_holy_fx_light_pixel(field, tx, ty, light) }
}
fn vfx_holy_fx_dot(field : CreatureField, palette : FixedArray[FixedArray[Int32]], m : VfxHolyFxMap, x : Double, y : Double, material : Int32, stop : Int32, alpha : Double, light : Int32) -> Unit {
  let sx = m.ox + x.floor().to_int(); let sy = m.oy + y.floor().to_int(); if sx < 0 || sy < 0 || sx >= m.sw || sy >= m.sh { return }
  let projection = vfx_fx_projection(field, m.sw, m.sh)
  if vfx_hd_target() {
    vfx_put_block_hd(field, palette, projection.tx1x[sx], projection.ty1x[sy], sx, sy, material, stop, alpha, light)
  } else {
    vfx_holy_fx_put(field, palette, projection.tx[sx], projection.ty[sy], sx, sy, material, stop, alpha, light)
  }
}
fn vfx_holy_fx_line(field : CreatureField, palette : FixedArray[FixedArray[Int32]], m : VfxHolyFxMap, x0 : Double, y0 : Double, x1 : Double, y1 : Double, material : Int32, stop : Int32, alpha : Double, light : Int32) -> Unit {
  let mut sx = m.ox + x0.floor().to_int(); let mut sy = m.oy + y0.floor().to_int(); let ex = m.ox + x1.floor().to_int(); let ey = m.oy + y1.floor().to_int(); let dx = (ex - sx).abs(); let dy = -((ey - sy).abs()); let step_x = if sx < ex { 1 } else { -1 }; let step_y = if sy < ey { 1 } else { -1 }; let mut err = dx + dy
  let hd = vfx_hd_target()
  let projection = vfx_fx_projection(field, m.sw, m.sh)
  while true { if sx >= 0 && sy >= 0 && sx < m.sw && sy < m.sh { if hd { vfx_put_block_hd(field, palette, projection.tx1x[sx], projection.ty1x[sy], sx, sy, material, stop, alpha, light) } else { vfx_holy_fx_put(field, palette, projection.tx[sx], projection.ty[sy], sx, sy, material, stop, alpha, light) } }; if sx == ex && sy == ey { break }; let e2 = 2 * err; if e2 >= dy { err += dy; sx += step_x }; if e2 <= dx { err += dx; sy += step_y } }
}
fn vfx_holy_fx_shade(field : CreatureField, palette : FixedArray[FixedArray[Int32]], m : VfxHolyFxMap, x0 : Double, y0 : Double, x1 : Double, y1 : Double, shade : (Double, Double) -> (Int32, Int32, Double, Int32)) -> Unit {
  let target_w = field.width
  let target_h = field.height
  let mut tx0 = vfx_holy_fx_scaled(m.ox.to_double() + x0, m.sw, target_w); let mut tx1 = vfx_holy_fx_scaled(m.ox.to_double() + x1, m.sw, target_w); let mut ty0 = vfx_holy_fx_scaled(m.oy.to_double() + y0, m.sh, target_h); let mut ty1 = vfx_holy_fx_scaled(m.oy.to_double() + y1, m.sh, target_h)
  if tx0 > tx1 { let t = tx0; tx0 = tx1; tx1 = t }; if ty0 > ty1 { let t = ty0; ty0 = ty1; ty1 = t }; tx0 = if tx0 < 0 { 0 } else if tx0 > target_w - 1 { target_w - 1 } else { tx0 }; tx1 = if tx1 < 0 { 0 } else if tx1 > target_w - 1 { target_w - 1 } else { tx1 }; ty0 = if ty0 < 0 { 0 } else if ty0 > target_h - 1 { target_h - 1 } else { ty0 }; ty1 = if ty1 < 0 { 0 } else if ty1 > target_h - 1 { target_h - 1 } else { ty1 }
  let projection = vfx_fx_projection(field, m.sw, m.sh)
  let ox_d = m.ox.to_double()
  let oy_d = m.oy.to_double()
  for ty in ty0..=ty1 {
    let sy = projection.sy[ty]
    let y = projection.sy_center[ty] - oy_d
    for tx in tx0..=tx1 {
      let sx = projection.sx[tx]
      let x = projection.sx_center[tx] - ox_d
      let (material, stop, alpha, light) = shade(x, y); vfx_holy_fx_put(field, palette, tx, ty, sx, sy, material, stop, alpha, light)
    }
  }
}
fn vfx_holy_fx_disc(field : CreatureField, palette : FixedArray[FixedArray[Int32]], m : VfxHolyFxMap, cx : Double, cy : Double, radius : Double, coverage : Double, material : Int32, stop : Int32, light : Int32) -> Unit {
  if radius < 0.0 { return }; let r = if radius < 0.5 { 0.5 } else { radius }
  vfx_holy_fx_shade(field, palette, m, cx - radius, cy - radius, cx + radius, cy + radius, fn(x, y) { let dx = x - cx; let dy = y - cy; let d = (dx * dx + dy * dy).sqrt() / r; if d > 1.0 { (-1, 0, 0.0, 0) } else { (material, stop, coverage, light) } })
}
fn vfx_holy_fx_ring(field : CreatureField, palette : FixedArray[FixedArray[Int32]], m : VfxHolyFxMap, cx : Double, cy : Double, radius : Double, width : Double, coverage : Double, material : Int32, stop : Int32) -> Unit {
  let r = if radius < 1.0 { 1.0 } else { radius }; let w = if width < 0.5 { 0.5 } else { width }; vfx_holy_fx_shade(field, palette, m, cx - r - w, cy - r - w, cx + r + w, cy + r + w, fn(x, y) { let dx = x - cx; let dy = y - cy; let d = (dx * dx + dy * dy).sqrt(); if (d - r).abs() > w { (-1, 0, 0.0, 0) } else { (material, stop, coverage, 0) } })
}
fn vfx_holy_fx_oval(field : CreatureField, palette : FixedArray[FixedArray[Int32]], m : VfxHolyFxMap, cx : Double, cy : Double, rx : Double, ry : Double, thickness : Double, material : Int32, stop : Int32, alpha : Double, light : Int32) -> Unit {
  if rx < 0.5 || ry < 0.5 { return }; let scale = if rx > ry { rx } else { ry }; vfx_holy_fx_shade(field, palette, m, cx - rx - thickness, cy - ry - thickness, cx + rx + thickness, cy + ry + thickness, fn(x, y) { let nx = (x - cx) / rx; let ny = (y - cy) / ry; let d = nx * nx + ny * ny; let e = (d.sqrt() - 1.0).abs() * scale; if e > thickness { (-1, 0, 0.0, 0) } else { (material, stop, alpha, light) } })
}
fn vfx_holy_fx_glow(field : CreatureField, m : VfxHolyFxMap, cx : Double, cy : Double, radius : Double, power : Double) -> Unit {
  if radius < 1.0 || power <= 0.0 { return }; vfx_holy_fx_shade(field, vfx_holy_fx_empty_palette(), m, cx - radius, cy - radius, cx + radius, cy + radius, fn(x, y) { let dx = x - cx; let dy = y - cy; let d = (dx * dx + dy * dy).sqrt() / radius; if d >= 1.0 { (-1, 0, 0.0, 0) } else { let f = 1.0 - d; (-1, 0, 0.0, (f * f * power * 255.0).to_int()) } })
}
fn vfx_holy_fx_glow_line(field : CreatureField, m : VfxHolyFxMap, x0 : Double, y0 : Double, x1 : Double, y1 : Double, radius : Double, power : Double) -> Unit {
  if radius < 1.0 || power <= 0.0 { return }; let dx = x1 - x0; let dy = y1 - y0; let l2 = dx * dx + dy * dy; let den = if l2 < 0.000001 { 0.000001 } else { l2 }; vfx_holy_fx_shade(field, vfx_holy_fx_empty_palette(), m, vfx_holy_fx_min(x0, x1) - radius, vfx_holy_fx_min(y0, y1) - radius, vfx_holy_fx_max(x0, x1) + radius, vfx_holy_fx_max(y0, y1) + radius, fn(x, y) { let u = vfx_clamp(((x - x0) * dx + (y - y0) * dy) / den, 0.0, 1.0); let ex = x0 + dx * u - x; let ey = y0 + dy * u - y; let d = (ex * ex + ey * ey).sqrt() / radius; if d >= 1.0 { (-1, 0, 0.0, 0) } else { let f = 1.0 - d; (-1, 0, 0.0, (f * f * power * 255.0).to_int()) } })
}
fn vfx_holy_fx_glow_ring(field : CreatureField, m : VfxHolyFxMap, cx : Double, cy : Double, radius : Double, width : Double, power : Double) -> Unit {
  if width < 1.0 || power <= 0.0 { return }; let e = radius + width; vfx_holy_fx_shade(field, vfx_holy_fx_empty_palette(), m, cx - e, cy - e, cx + e, cy + e, fn(x, y) { let dx = x - cx; let dy = y - cy; let d = ((dx * dx + dy * dy).sqrt() - radius).abs() / width; if d >= 1.0 { (-1, 0, 0.0, 0) } else { let f = 1.0 - d; (-1, 0, 0.0, (f * f * power * 255.0).to_int()) } })
}
fn vfx_holy_fx_band(field : CreatureField, palette : FixedArray[FixedArray[Int32]], m : VfxHolyFxMap, cx : Double, cy : Double, radius : Double, sy : Double, thickness : Double, alpha : Double, hot : Bool, far : Bool, near : Bool) -> Unit {
  if radius <= 0.0 || thickness <= 0.0 || alpha <= 0.0 { return }; let ry = radius * sy; let ry_den = if ry < 0.3 { 0.3 } else { ry }; let inner = 1.0 - thickness / radius; vfx_holy_fx_shade(field, palette, m, cx - radius, cy - ry - thickness, cx + radius, cy + ry + thickness, fn(x, y) { let nx = (x - cx) / radius; let ny = (y - cy) / ry_den; let d = (nx * nx + ny * ny).sqrt(); let u = vfx_clamp((radius - d * radius) / thickness, 0.0, 1.0); let g = @math.atan2(ny, nx); if d > 1.0 || d < inner { (-1, 0, 0.0, 0) } else { let reject = if far || near { let sg = @math.sin(g); (far && sg >= 0.0) || (near && sg < 0.0) } else { false }; if reject { (-1, 0, 0.0, 0) } else { let idx = if u < 0.15 { if hot { 8 } else { 7 } } else if u < 0.4 { 6 } else if u < 0.7 { 5 } else { 4 }; let (mt, st) = vfx_holy_fx_role(idx); (mt, st, alpha * (if u < 0.4 { 1.2 } else { 1.15 - u }), 0) } } })
}
fn vfx_holy_fx_sparkle(field : CreatureField, palette : FixedArray[FixedArray[Int32]], m : VfxHolyFxMap, x : Double, y : Double, arm : Double, body : Int32, tip : Int32, power : Double) -> Unit {
  let n = @math.round(arm).to_int(); if n < 1 { return }; let (bm, bs) = vfx_holy_fx_role(body); let (tm, ts) = vfx_holy_fx_role(tip); let (wm, ws) = vfx_holy_fx_role(8); for d in 1..=n { let (cm, cs) = if d.to_double() > n.to_double() * 0.6 { (tm, ts) } else { (bm, bs) }; vfx_holy_fx_dot(field, palette, m, x + d.to_double(), y, cm, cs, 1.0, 0); vfx_holy_fx_dot(field, palette, m, x - d.to_double(), y, cm, cs, 1.0, 0); vfx_holy_fx_dot(field, palette, m, x, y + d.to_double(), cm, cs, 1.0, 0); vfx_holy_fx_dot(field, palette, m, x, y - d.to_double(), cm, cs, 1.0, 0) }; if n >= 3 { for dx in [-1, 1] { for dy in [-1, 1] { vfx_holy_fx_dot(field, palette, m, x + dx.to_double(), y + dy.to_double(), bm, bs, 1.0, 0) } } }; if n >= 6 { for dx in [-2, 2] { for dy in [-2, 2] { vfx_holy_fx_dot(field, palette, m, x + dx.to_double(), y + dy.to_double(), tm, ts, 1.0, 0) } } }; vfx_holy_fx_dot(field, palette, m, x, y, wm, ws, 1.0, 0); vfx_holy_fx_glow(field, m, x, y, 4.0 + n.to_double() * 2.0, power)
}
fn vfx_holy_fx_flare(field : CreatureField, palette : FixedArray[FixedArray[Int32]], m : VfxHolyFxMap, x : Double, y : Double, length : Double, alpha : Double) -> Unit {
  if length < 1.0 { return }; let (wm, ws) = vfx_holy_fx_role(8); let (hm, hs) = vfx_holy_fx_role(6); let (tm, ts) = vfx_holy_fx_role(5); for i in 0..<8 { let a = i.to_double() * 3.141592653589793 / 4.0; let len = if i % 4 == 0 { length } else if i % 2 == 0 { length * 0.6 } else { length * 0.3 }; let ca = @math.cos(a); let sa = @math.sin(a); let mut d = 0.0; while d <= len { let u = d / len; let (mt, st) = if u < 0.35 { (wm, ws) } else if u < 0.7 { (hm, hs) } else { (tm, ts) }; vfx_holy_fx_dot(field, palette, m, x + ca * d, y + sa * d, mt, st, if u < 0.6 { 1.0 } else { alpha * 1.5 * (1.0 - u) + 0.2 }, 0); d += 0.5 } }
}
fn vfx_holy_fx_plus(field : CreatureField, palette : FixedArray[FixedArray[Int32]], m : VfxHolyFxMap, x : Double, y : Double, length : Int32, thick : Int32, alpha : Double, glint : Bool) -> Unit {
  let x0 = @math.round(x).to_int(); let y0 = @math.round(y).to_int(); let w = if thick > 1 { 1 } else { 0 }; let inside = fn(i : Int32, j : Int32) -> Bool { (i.abs() <= w && j.abs() <= length) || (j.abs() <= w && i.abs() <= length) }; let (wm, ws) = vfx_holy_fx_role(8); let (hm, hs) = vfx_holy_fx_role(6); let (gm, gs) = vfx_holy_fx_role(5); let (dm, ds) = vfx_holy_fx_role(3); let (om, os) = vfx_holy_fx_role(2)
  for j in (-length - 1)..=(length + 1) { for i in (-length - 1)..=(length + 1) { if !inside(i, j) { if w != 0 && (inside(i - 1, j) || inside(i + 1, j) || inside(i, j - 1) || inside(i, j + 1)) { vfx_holy_fx_dot(field, palette, m, (x0 + i).to_double(), (y0 + j).to_double(), om, os, alpha * 0.9, 0) }; continue }; let (mt, st) = if i == 0 && j == 0 { (wm, ws) } else if w == 0 { if i.abs() + j.abs() >= length { (gm, gs) } else { (hm, hs) } } else if i == 0 || j == 0 { if i.abs() + j.abs() < length { (hm, hs) } else { (gm, gs) } } else if i < 0 || j < 0 { (gm, gs) } else { (dm, ds) }; if glint && ((i == 0 && j == -length) || (i == -length && j == 0)) { vfx_holy_fx_dot(field, palette, m, (x0 + i).to_double(), (y0 + j).to_double(), wm, ws, alpha, 0) } else { vfx_holy_fx_dot(field, palette, m, (x0 + i).to_double(), (y0 + j).to_double(), mt, st, alpha, 0) } } }
}
fn vfx_holy_fx_heart(field : CreatureField, palette : FixedArray[FixedArray[Int32]], m : VfxHolyFxMap, x : Double, y : Double, alpha : Double) -> Unit {
  let left = @math.round(x).to_int() - 2; let top = @math.round(y).to_int() - 2; let at = fn(i : Int32, j : Int32) -> Bool { i >= 0 && j >= 0 && i < 5 && j < 4 && (g_vfx_holy_fx_heart_rows[j] & (1 << (4 - i))) != 0 }; let (wm, ws) = vfx_holy_fx_role(8); let (hm, hs) = vfx_holy_fx_role(6); let (gm, gs) = vfx_holy_fx_role(5); let (rm, rs) = vfx_holy_fx_role(3)
  for j in -1..=4 { for i in -1..=5 { if at(i, j) { let (mt, st) = if i == 1 && j == 1 { (wm, ws) } else if j >= 2 { (gm, gs) } else { (hm, hs) }; vfx_holy_fx_dot(field, palette, m, (left + i).to_double(), (top + j).to_double(), mt, st, alpha, 0) } else if at(i - 1, j) || at(i + 1, j) || at(i, j - 1) || at(i, j + 1) { vfx_holy_fx_dot(field, palette, m, (left + i).to_double(), (top + j).to_double(), rm, rs, alpha * 0.9, 0) } } }; vfx_holy_fx_glow(field, m, x, y, 6.0, 0.4 * alpha)
}
fn vfx_holy_fx_feather(field : CreatureField, palette : FixedArray[FixedArray[Int32]], m : VfxHolyFxMap, x : Double, y : Double, angle : Double, length : Double, width : Double, alpha : Double, side : Int32, hot : Bool) -> Unit {
  if length < 1.5 || alpha <= 0.02 { return }; let ca = @math.cos(angle); let sa = @math.sin(angle); let x1 = x + ca * length; let y1 = y + sa * length; let pad = width + 1.2; let h = hot; let edge = if h { 5 } else { 5 }; let lead = if h { 8 } else { 6 }; let b0 = if h { 8 } else { 6 }; let b1 = if h { 8 } else { 5 }; let b2 = if h { 6 } else { 4 }; let side_d = side.to_double()
  vfx_holy_fx_shade(field, palette, m, vfx_holy_fx_min(x, x1) - pad, vfx_holy_fx_min(y, y1) - pad, vfx_holy_fx_max(x, x1) + pad, vfx_holy_fx_max(y, y1) + pad, fn(px, py) { let dx = px - x; let dy = py - y; let u = (dx * ca + dy * sa) / length; if u < 0.0 || u > 1.05 { (-1, 0, 0.0, 0) } else { let v = (-dx * sa + dy * ca) * side_d; let av = v.abs(); let w = width * (vfx_holy_fx_max(0.0, (u - 0.02) / 0.22)).sqrt() * (1.0 - @math.pow(vfx_holy_fx_max(0.0, (u - 0.55) / 0.47), 2.0)).sqrt(); let lim = if v < 0.0 { w * 0.42 } else { w }; let fade = if u < 0.72 { 1.0 } else { 1.0 - (u - 0.72) * 1.6 }; if av < 0.5 && u < 0.9 { let (mt, st) = vfx_holy_fx_role(if u < 0.5 { 8 } else { b0 }); (mt, st, alpha, 0) } else if av > lim + 0.05 || w < 0.5 { (-1, 0, 0.0, 0) } else if lim - av < 1.0 { let (mt, st) = vfx_holy_fx_role(if v > 0.0 { if u > 0.85 { b2 } else { edge } } else { lead }); (mt, st, alpha * fade, 0) } else if u < 0.72 { let (mt, st) = vfx_holy_fx_role(if u < 0.38 { b0 } else { b1 }); (mt, st, alpha, 0) } else { let (mt, st) = vfx_holy_fx_role(b2); (mt, st, alpha * fade, 0) } } })
}
fn vfx_holy_fx_mask(field : CreatureField) -> (FixedArray[Bool], Int32, Int32, Int32, Int32) { vfx_fx_mask(field) }
fn vfx_holy_fx_mask_at(mask : FixedArray[Bool], field : CreatureField, x : Int32, y : Int32) -> Bool { x >= 0 && y >= 0 && x < field.width && y < field.height && mask[y * field.width + x] }
fn vfx_holy_fx_luma(c : Int32) -> Double { ((c & 255).to_double() * 0.299 + ((c >> 8) & 255).to_double() * 0.587 + ((c >> 16) & 255).to_double() * 0.114) / 255.0 }///| Exact registry entry point for all eleven holy variants.
fn vfx_fx_holy(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, phase : Double, seed : Int32, variant : Int32) -> Unit {
  if variant == 0 { vfx_holy_fx_v0(field, palette, time, phase, seed) } else if variant == 1 { vfx_holy_fx_v1(field, palette, time, phase, seed) } else if variant == 2 { vfx_holy_fx_v2(field, palette, time, phase, seed) } else if variant == 3 { vfx_holy_fx_v3(field, palette, time, phase, seed) } else if variant == 4 { vfx_holy_fx_v4(field, palette, time, phase, seed) } else if variant == 5 { vfx_holy_fx_v5(field, palette, time, phase, seed) } else if variant == 6 { vfx_holy_fx_v6(field, palette, time, phase, seed) } else if variant == 7 { vfx_holy_fx_v7(field, palette, time, phase, seed) } else if variant == 8 { vfx_holy_fx_v8(field, palette, time, phase, seed) } else if variant == 9 { vfx_holy_fx_v9(field, palette, time, phase, seed) }
}