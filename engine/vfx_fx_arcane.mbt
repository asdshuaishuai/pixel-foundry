///| Original indexed MoonBit port of the Pixelfx arcane recipes.
///| Native recipe coordinates are rasterized at source density and placed by
///| integer nearest-neighbour scaling into the 160x120 field.
#warnings("-unused_value")
priv struct VfxArcaneFxMap {
  sw : Int32
  sh : Int32
  ox : Int32
  oy : Int32
}

fn vfx_arcane_fx_map(sw : Int32, sh : Int32, ox : Int32, oy : Int32) -> VfxArcaneFxMap { { sw, sh, ox, oy } }
let g_vfx_arcane_fx_roles : FixedArray[(Int32, Int32)] = FixedArray::from_array([(0, 0), (5, 1), (1, 1), (1, 3), (2, 2), (2, 4), (4, 3), (3, 4), (3, 4)])
let g_vfx_arcane_fx_empty_palette : FixedArray[FixedArray[Int32]] = FixedArray::from_array([])
fn vfx_arcane_fx_tau() -> Double { 6.283185307179586 }
fn vfx_arcane_fx_max(a : Double, b : Double) -> Double { if a > b { a } else { b } }
fn vfx_arcane_fx_min(a : Double, b : Double) -> Double { if a < b { a } else { b } }
fn vfx_arcane_fx_max_i(a : Int32, b : Int32) -> Int32 { if a > b { a } else { b } }
fn vfx_arcane_fx_clamp_int(value : Int32, low : Int32, high : Int32) -> Int32 { if value < low { low } else if value > high { high } else { value } }
fn vfx_arcane_fx_fract(x : Double) -> Double { x - x.floor() }
fn vfx_arcane_fx_wrap(x : Double, d : Double) -> Double { let r = x % d; if r < 0.0 { r + d } else { r } }
fn vfx_arcane_fx_smooth(x : Double) -> Double { let k = vfx_clamp(x, 0.0, 1.0); k * k * (3.0 - 2.0 * k) }
fn vfx_arcane_fx_out3(x : Double) -> Double { let k = vfx_clamp(x, 0.0, 1.0); 1.0 - (1.0 - k) * (1.0 - k) * (1.0 - k) }
fn vfx_arcane_fx_in2(x : Double) -> Double { let k = vfx_clamp(x, 0.0, 1.0); k * k }
fn vfx_arcane_fx_out2(x : Double) -> Double { 1.0 - vfx_arcane_fx_in2(1.0 - x) }
fn vfx_arcane_fx_in3(x : Double) -> Double { let k = vfx_clamp(x, 0.0, 1.0); k * k * k }
fn vfx_arcane_fx_back(x : Double) -> Double { let k = vfx_clamp(x, 0.0, 1.0) - 1.0; 1.0 + 2.70158 * k * k * k + 1.70158 * k * k }
fn vfx_arcane_fx_rnd(seed : Int32, i : Int32, channel : Int32) -> Double { vfx_hash(i * 1013 + channel * 9176, seed) }
fn vfx_arcane_fx_cycle(t : Double, period : Double, seed : Int32, i : Int32) -> (Double, Double) { let born = vfx_arcane_fx_rnd(seed, i, 911) * period; (vfx_arcane_fx_wrap(t - born, period), born) }
fn vfx_arcane_fx_empty_palette() -> FixedArray[FixedArray[Int32]] { g_vfx_arcane_fx_empty_palette }
fn vfx_arcane_fx_role(i : Int32) -> (Int32, Int32) {
  if i >= 0 && i < 9 { g_vfx_arcane_fx_roles[i] } else if i <= 0 { (0, 0) } else { (3, 4) }
}
fn vfx_arcane_fx_bayer(x : Int32, y : Int32) -> Double {
  vfx_bayer(x, y)
}
fn vfx_arcane_fx_scaled(x : Double, source : Int32, target : Int32) -> Int32 { (x * target.to_double() / source.to_double()).floor().to_int() }
fn vfx_arcane_fx_light_pixel(field : CreatureField, x : Int32, y : Int32, power : Int32) -> Unit {
  if x < 0 || y < 0 || x >= field.width || y >= field.height { return }
  creature_fx_add_light(field, y * field.width + x, power)
}
fn vfx_arcane_fx_put(field : CreatureField, palette : FixedArray[FixedArray[Int32]], tx : Int32, ty : Int32, sx : Int32, sy : Int32, material : Int32, stop : Int32, alpha : Double, light : Int32) -> Unit {
  if tx < 0 || ty < 0 || tx >= field.width || ty >= field.height || alpha <= 0.0 { return }
  if alpha < 1.0 && vfx_arcane_fx_bayer(sx, sy) > alpha { return }
  if material >= 0 { vfx_paint(field, palette, tx, ty, material, stop, light) } else if light > 0 { vfx_arcane_fx_light_pixel(field, tx, ty, light) }
}
fn vfx_arcane_fx_dot(field : CreatureField, palette : FixedArray[FixedArray[Int32]], m : VfxArcaneFxMap, x : Double, y : Double, material : Int32, stop : Int32, alpha : Double, light : Int32) -> Unit {
  let sx = m.ox + x.floor().to_int(); let sy = m.oy + y.floor().to_int()
  if sx < 0 || sy < 0 || sx >= m.sw || sy >= m.sh { return }
  let projection = vfx_fx_projection(field, m.sw, m.sh)
  if vfx_hd_target() {
    vfx_put_block_hd(field, palette, projection.tx1x[sx], projection.ty1x[sy], sx, sy, material, stop, alpha, light)
  } else {
    vfx_arcane_fx_put(field, palette, projection.tx[sx], projection.ty[sy], sx, sy, material, stop, alpha, light)
  }
}
fn vfx_arcane_fx_line(field : CreatureField, palette : FixedArray[FixedArray[Int32]], m : VfxArcaneFxMap, x0 : Double, y0 : Double, x1 : Double, y1 : Double, material : Int32, stop : Int32, alpha : Double, light : Int32) -> Unit {
  let mut sx = m.ox + x0.floor().to_int(); let mut sy = m.oy + y0.floor().to_int(); let ex = m.ox + x1.floor().to_int(); let ey = m.oy + y1.floor().to_int()
  let dx = (ex - sx).abs(); let dy = -((ey - sy).abs()); let step_x = if sx < ex { 1 } else { -1 }; let step_y = if sy < ey { 1 } else { -1 }; let mut err = dx + dy
  let hd = vfx_hd_target()
  let projection = vfx_fx_projection(field, m.sw, m.sh)
  while true {
    if sx >= 0 && sy >= 0 && sx < m.sw && sy < m.sh {
      if hd { vfx_put_block_hd(field, palette, projection.tx1x[sx], projection.ty1x[sy], sx, sy, material, stop, alpha, light) } else { vfx_arcane_fx_put(field, palette, projection.tx[sx], projection.ty[sy], sx, sy, material, stop, alpha, light) }
    }
    if sx == ex && sy == ey { break }
    let e2 = 2 * err; if e2 >= dy { err += dy; sx += step_x }; if e2 <= dx { err += dx; sy += step_y }
  }
}
fn vfx_arcane_fx_shade(field : CreatureField, palette : FixedArray[FixedArray[Int32]], m : VfxArcaneFxMap, x0 : Double, y0 : Double, x1 : Double, y1 : Double, shade : (Double, Double) -> (Int32, Int32, Double, Int32)) -> Unit {
  let target_w = field.width
  let target_h = field.height
  let mut tx0 = vfx_arcane_fx_scaled(m.ox.to_double() + x0, m.sw, target_w); let mut tx1 = vfx_arcane_fx_scaled(m.ox.to_double() + x1, m.sw, target_w)
  let mut ty0 = vfx_arcane_fx_scaled(m.oy.to_double() + y0, m.sh, target_h); let mut ty1 = vfx_arcane_fx_scaled(m.oy.to_double() + y1, m.sh, target_h)
  if tx0 > tx1 { let t = tx0; tx0 = tx1; tx1 = t }; if ty0 > ty1 { let t = ty0; ty0 = ty1; ty1 = t }
  tx0 = if tx0 < 0 { 0 } else if tx0 > target_w - 1 { target_w - 1 } else { tx0 }; tx1 = if tx1 < 0 { 0 } else if tx1 > target_w - 1 { target_w - 1 } else { tx1 }
  ty0 = if ty0 < 0 { 0 } else if ty0 > target_h - 1 { target_h - 1 } else { ty0 }; ty1 = if ty1 < 0 { 0 } else if ty1 > target_h - 1 { target_h - 1 } else { ty1 }
  let projection = vfx_fx_projection(field, m.sw, m.sh)
  let ox_d = m.ox.to_double()
  let oy_d = m.oy.to_double()
  for ty in ty0..=ty1 {
    let sy = projection.sy[ty]
    let y = projection.sy_center[ty] - oy_d
    for tx in tx0..=tx1 {
      let sx = projection.sx[tx]
      let x = projection.sx_center[tx] - ox_d
      let (material, stop, alpha, light) = shade(x, y); vfx_arcane_fx_put(field, palette, tx, ty, sx, sy, material, stop, alpha, light)
    }
  }
}
fn vfx_arcane_fx_disc(field : CreatureField, palette : FixedArray[FixedArray[Int32]], m : VfxArcaneFxMap, cx : Double, cy : Double, radius : Double, coverage : Double, material : Int32, stop : Int32, light : Int32) -> Unit {
  if radius < 0.0 { return }
  let r = if radius < 0.5 { 0.5 } else { radius }
  vfx_arcane_fx_shade(field, palette, m, cx - radius, cy - radius, cx + radius, cy + radius, fn(x, y) { let dx = x - cx; let dy = y - cy; let d = (dx * dx + dy * dy).sqrt() / r; if d > 1.0 { (-1, 0, 0.0, 0) } else { (material, stop, coverage, light) } })
}
fn vfx_arcane_fx_ring(field : CreatureField, palette : FixedArray[FixedArray[Int32]], m : VfxArcaneFxMap, cx : Double, cy : Double, radius : Double, width : Double, coverage : Double, material : Int32, stop : Int32) -> Unit {
  let r = if radius < 1.0 { 1.0 } else { radius }; let w = if width < 0.5 { 0.5 } else { width }
  vfx_arcane_fx_shade(field, palette, m, cx - r - w, cy - r - w, cx + r + w, cy + r + w, fn(x, y) { let dx = x - cx; let dy = y - cy; let d = (dx * dx + dy * dy).sqrt(); if (d - r).abs() > w { (-1, 0, 0.0, 0) } else { (material, stop, coverage, 0) } })
}
fn vfx_arcane_fx_oval(field : CreatureField, palette : FixedArray[FixedArray[Int32]], m : VfxArcaneFxMap, cx : Double, cy : Double, rx : Double, ry : Double, thickness : Double, material : Int32, stop : Int32, alpha : Double, light : Int32) -> Unit {
  if rx < 0.5 || ry < 0.5 { return }
  let scale = if rx > ry { rx } else { ry }
  vfx_arcane_fx_shade(field, palette, m, cx - rx - thickness, cy - ry - thickness, cx + rx + thickness, cy + ry + thickness, fn(x, y) { let nx = (x - cx) / rx; let ny = (y - cy) / ry; let d = nx * nx + ny * ny; let e = (d.sqrt() - 1.0).abs() * scale; if e > thickness { (-1, 0, 0.0, 0) } else { (material, stop, alpha, light) } })
}
fn vfx_arcane_fx_glow(field : CreatureField, m : VfxArcaneFxMap, cx : Double, cy : Double, radius : Double, power : Double) -> Unit {
  if radius < 1.0 || power <= 0.0 { return }
  vfx_arcane_fx_shade(field, vfx_arcane_fx_empty_palette(), m, cx - radius, cy - radius, cx + radius, cy + radius, fn(x, y) { let dx = x - cx; let dy = y - cy; let d = (dx * dx + dy * dy).sqrt() / radius; if d >= 1.0 { (-1, 0, 0.0, 0) } else { let f = 1.0 - d; (-1, 0, 0.0, (f * f * power * 255.0).to_int()) } })
}
fn vfx_arcane_fx_glow_ring(field : CreatureField, m : VfxArcaneFxMap, cx : Double, cy : Double, radius : Double, width : Double, power : Double) -> Unit {
  if width < 1.0 || power <= 0.0 { return }; let e = radius + width
  vfx_arcane_fx_shade(field, vfx_arcane_fx_empty_palette(), m, cx - e, cy - e, cx + e, cy + e, fn(x, y) { let dx = x - cx; let dy = y - cy; let d = ((dx * dx + dy * dy).sqrt() - radius).abs() / width; if d >= 1.0 { (-1, 0, 0.0, 0) } else { let f = 1.0 - d; (-1, 0, 0.0, (f * f * power * 255.0).to_int()) } })
}
fn vfx_arcane_fx_band(field : CreatureField, palette : FixedArray[FixedArray[Int32]], m : VfxArcaneFxMap, cx : Double, cy : Double, radius : Double, sy : Double, thickness : Double, alpha : Double, hot : Bool, far : Bool, near : Bool) -> Unit {
  if radius <= 0.0 || thickness <= 0.0 || alpha <= 0.0 { return }; let ry = radius * sy; let ry_den = if ry < 0.3 { 0.3 } else { ry }; let inner = 1.0 - thickness / radius
  vfx_arcane_fx_shade(field, palette, m, cx - radius, cy - ry - thickness, cx + radius, cy + ry + thickness, fn(x, y) {
    let nx = (x - cx) / radius; let ny = (y - cy) / ry_den; let d = (nx * nx + ny * ny).sqrt(); let u = vfx_clamp((radius - d * radius) / thickness, 0.0, 1.0); let g = @math.atan2(ny, nx)
    if d > 1.0 || d < inner { (-1, 0, 0.0, 0) } else { let reject = if far || near { let sg = @math.sin(g); (far && sg >= 0.0) || (near && sg < 0.0) } else { false }; if reject { (-1, 0, 0.0, 0) } else { let idx = if u < 0.15 { if hot { 8 } else { 7 } } else if u < 0.4 { 6 } else if u < 0.7 { 5 } else { 4 }; let (mt, st) = vfx_arcane_fx_role(idx); (mt, st, alpha * (if u < 0.4 { 1.2 } else { 1.15 - u}), 0) } }
  })
}
fn vfx_arcane_fx_sparkle(field : CreatureField, palette : FixedArray[FixedArray[Int32]], m : VfxArcaneFxMap, x : Double, y : Double, arm : Double, body : Int32, tip : Int32, power : Double) -> Unit {
  let n = @math.round(arm).to_int(); if n < 1 { return }; let (bm, bs) = vfx_arcane_fx_role(body); let (tm, ts) = vfx_arcane_fx_role(tip); let (wm, ws) = vfx_arcane_fx_role(8)
  for d in 1..=n { let c = if d.to_double() > n.to_double() * 0.6 { (tm, ts) } else { (bm, bs) }; vfx_arcane_fx_dot(field, palette, m, x + d.to_double(), y, c.0, c.1, 1.0, 0); vfx_arcane_fx_dot(field, palette, m, x - d.to_double(), y, c.0, c.1, 1.0, 0); vfx_arcane_fx_dot(field, palette, m, x, y + d.to_double(), c.0, c.1, 1.0, 0); vfx_arcane_fx_dot(field, palette, m, x, y - d.to_double(), c.0, c.1, 1.0, 0) }
  if n >= 3 { for dx in [-1, 1] { for dy in [-1, 1] { vfx_arcane_fx_dot(field, palette, m, x + dx.to_double(), y + dy.to_double(), bm, bs, 1.0, 0) } } }
  if n >= 6 { for dx in [-2, 2] { for dy in [-2, 2] { vfx_arcane_fx_dot(field, palette, m, x + dx.to_double(), y + dy.to_double(), tm, ts, 1.0, 0) } } }
  vfx_arcane_fx_dot(field, palette, m, x, y, wm, ws, 1.0, 0); vfx_arcane_fx_glow(field, m, x, y, 4.0 + n.to_double() * 2.0, power)
}
fn vfx_arcane_fx_flare(field : CreatureField, palette : FixedArray[FixedArray[Int32]], m : VfxArcaneFxMap, x : Double, y : Double, length : Double, alpha : Double) -> Unit {
  if length < 1.0 { return }; let (wm, ws) = vfx_arcane_fx_role(8); let (hm, hs) = vfx_arcane_fx_role(6); let (tm, ts) = vfx_arcane_fx_role(5)
  for i in 0..<8 { let a = i.to_double() * 3.141592653589793 / 4.0; let len = if i % 4 == 0 { length } else if i % 2 == 0 { length * 0.6 } else { length * 0.3 }; let ca = @math.cos(a); let sa = @math.sin(a); let mut d = 0.0
    while d <= len { let u = d / len; let (mt, st) = if u < 0.35 { (wm, ws) } else if u < 0.7 { (hm, hs) } else { (tm, ts) }; vfx_arcane_fx_dot(field, palette, m, x + ca * d, y + sa * d, mt, st, if u < 0.6 { 1.0 } else { alpha * 1.5 * (1.0 - u) + 0.2 }, 0); d += 0.5 }
  }
}
fn vfx_arcane_fx_noise2(x : Double, y : Double, seed : Int32) -> Double {
  let ix = x.floor().to_int(); let iy = y.floor().to_int(); let fx = x - ix.to_double(); let fy = y - iy.to_double(); let ux = fx * fx * (3.0 - 2.0 * fx); let uy = fy * fy * (3.0 - 2.0 * fy)
  let a = vfx_hash(ix + iy * 131, seed); let b = vfx_hash(ix + 1 + iy * 131, seed); let c = vfx_hash(ix + (iy + 1) * 131, seed); let d = vfx_hash(ix + 1 + (iy + 1) * 131, seed)
  let top = a + (b - a) * ux
  (top + ((c + (d - c) * ux) - top) * uy) * 2.0 - 1.0
}
fn vfx_arcane_fx_tile_noise(x : Double, y : Double, px : Int32, py : Int32, seed : Int32) -> Double {
  let ix = x.floor().to_int(); let iy = y.floor().to_int(); let fx = x - ix.to_double(); let fy = y - iy.to_double(); let ux = fx * fx * (3.0 - 2.0 * fx); let uy = fy * fy * (3.0 - 2.0 * fy)
  let x0 = if px > 0 { let r = ix % px; if r < 0 { r + px } else { r } } else { ix }; let x1 = if px > 0 { let v = ix + 1; let r = v % px; if r < 0 { r + px } else { r } } else { ix + 1 }
  let y0 = if py > 0 { let r = iy % py; if r < 0 { r + py } else { r } } else { iy }; let y1 = if py > 0 { let v = iy + 1; let r = v % py; if r < 0 { r + py } else { r } } else { iy + 1 }
  let a = vfx_hash(x0 + y0 * 131, seed); let b = vfx_hash(x1 + y0 * 131, seed); let c = vfx_hash(x0 + y1 * 131, seed); let d = vfx_hash(x1 + y1 * 131, seed)
  let top = a + (b - a) * ux
  (top + ((c + (d - c) * ux) - top) * uy) * 2.0 - 1.0
}
fn vfx_arcane_fx_loop_noise(phase : Double, radius : Double, seed : Int32) -> Double { let a = phase * vfx_arcane_fx_tau(); vfx_arcane_fx_noise2(@math.cos(a) * radius + 50.0, @math.sin(a) * radius + 50.0, seed) }
fn vfx_arcane_fx_mask(field : CreatureField) -> (FixedArray[Bool], Int32, Int32, Int32, Int32) { vfx_fx_mask(field) }
fn vfx_arcane_fx_mask_at(mask : FixedArray[Bool], field : CreatureField, x : Int32, y : Int32) -> Bool { x >= 0 && y >= 0 && x < field.width && y < field.height && mask[y * field.width + x] }
fn vfx_arcane_fx_clear_mask(field : CreatureField, mask : FixedArray[Bool]) -> Unit { for y in 0..<field.height { for x in 0..<field.width { let o = y * field.width + x; if mask[o] { field.rgba[o] = 0; field.index[o] = (255).to_byte(); field.kind[o] = CREATURE_EMPTY.to_byte() } } } }///| Exact registry entry point for all twelve arcane variants.
fn vfx_fx_arcane(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, phase : Double, seed : Int32, variant : Int32) -> Unit {
  if variant == 0 { vfx_arcane_fx_v0(field, palette, time, phase, seed) } else if variant == 1 { vfx_arcane_fx_v1(field, palette, time, phase, seed) } else if variant == 2 { vfx_arcane_fx_v2(field, palette, time, phase, seed) } else if variant == 3 { vfx_arcane_fx_v3(field, palette, time, phase, seed) } else if variant == 4 { vfx_arcane_fx_v4(field, palette, time, phase, seed) } else if variant == 5 { vfx_arcane_fx_v5(field, palette, time, phase, seed) } else if variant == 6 { vfx_arcane_fx_v6(field, palette, time, phase, seed) } else if variant == 7 { vfx_arcane_fx_v7(field, palette, time, phase, seed) } else if variant == 8 { vfx_arcane_fx_v8(field, palette, time, phase, seed) } else if variant == 9 { vfx_arcane_fx_v9(field, palette, time, phase, seed) } else if variant == 10 { vfx_arcane_fx_v10(field, palette, time, phase, seed) } else if variant == 11 { vfx_arcane_fx_v11(field, palette, time, phase, seed) }
}