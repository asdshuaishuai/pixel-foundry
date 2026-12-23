///| Original indexed MoonBit port of the Pixelfx shadow recipes.
///| Native recipe coordinates are rasterized at source density and placed by
///| integer nearest-neighbour scaling into the 160x120 field.
#warnings("-unused_value")
priv struct VfxShadowFxMap {
  sw : Int32
  sh : Int32
  ox : Int32
  oy : Int32
}

fn vfx_shadow_fx_map(sw : Int32, sh : Int32, ox : Int32, oy : Int32) -> VfxShadowFxMap { { sw, sh, ox, oy } }
let g_vfx_shadow_fx_roles : FixedArray[(Int32, Int32)] = FixedArray::from_array([(0, 0), (0, 2), (1, 1), (1, 3), (2, 2), (2, 4), (3, 3), (4, 3), (4, 4)])
let g_vfx_shadow_fx_neutral_roles : FixedArray[(Int32, Int32)] = FixedArray::from_array([(0, 0), (1, 1), (2, 2), (3, 3), (4, 4)])
let g_vfx_shadow_fx_empty_palette : FixedArray[FixedArray[Int32]] = FixedArray::from_array([])
fn vfx_shadow_fx_tau() -> Double { 6.283185307179586 }
fn vfx_shadow_fx_max(a : Double, b : Double) -> Double { if a > b { a } else { b } }
fn vfx_shadow_fx_max_i(a : Int32, b : Int32) -> Int32 { if a > b { a } else { b } }
fn vfx_shadow_fx_min(a : Double, b : Double) -> Double { if a < b { a } else { b } }
fn vfx_shadow_fx_wrap(x : Double, d : Double) -> Double { let r = x % d; if r < 0.0 { r + d } else { r } }
fn vfx_shadow_fx_smooth(x : Double) -> Double { let k = vfx_clamp(x, 0.0, 1.0); k * k * (3.0 - 2.0 * k) }
fn vfx_shadow_fx_out3(x : Double) -> Double { let k = vfx_clamp(x, 0.0, 1.0); 1.0 - (1.0 - k) * (1.0 - k) * (1.0 - k) }
fn vfx_shadow_fx_in2(x : Double) -> Double { let k = vfx_clamp(x, 0.0, 1.0); k * k }
fn vfx_shadow_fx_in3(x : Double) -> Double { let k = vfx_clamp(x, 0.0, 1.0); k * k * k }
fn vfx_shadow_fx_sine(x : Double) -> Double { let k = vfx_clamp(x, 0.0, 1.0); 0.5 - 0.5 * @math.cos(k * vfx_shadow_fx_tau()) }
fn vfx_shadow_fx_back_s(x : Double, s : Double) -> Double { let k = vfx_clamp(x, 0.0, 1.0); if k >= 1.0 { 1.0 } else { 1.0 + (s + 1.0) * (k - 1.0) * (k - 1.0) * (k - 1.0) + s * (k - 1.0) * (k - 1.0) } }
fn vfx_shadow_fx_rnd(seed : Int32, i : Int32, channel : Int32) -> Double { vfx_hash(i * 1013 + channel * 9176, seed) }
fn vfx_shadow_fx_cycle(t : Double, period : Double, seed : Int32, i : Int32) -> (Double, Double) { let born = vfx_shadow_fx_rnd(seed, i, 911) * period; (vfx_shadow_fx_wrap(t - born, period), born) }
fn vfx_shadow_fx_empty_palette() -> FixedArray[FixedArray[Int32]] { g_vfx_shadow_fx_empty_palette }
fn vfx_shadow_fx_role(i : Int32) -> (Int32, Int32) {
  if i >= 0 && i < 9 { g_vfx_shadow_fx_roles[i] } else if i <= 0 { (0, 0) } else { (4, 4) }
}
fn vfx_shadow_fx_neutral(i : Int32) -> (Int32, Int32) { if i >= 0 && i < 5 { g_vfx_shadow_fx_neutral_roles[i] } else if i <= 0 { (0, 0) } else { (4, 4) } }
fn vfx_shadow_fx_bayer(x : Int32, y : Int32) -> Double { vfx_bayer(x, y) }
fn vfx_shadow_fx_scaled(x : Double, source : Int32, target : Int32) -> Int32 { (x * target.to_double() / source.to_double()).floor().to_int() }
fn vfx_shadow_fx_light_pixel(field : CreatureField, x : Int32, y : Int32, power : Int32) -> Unit { if x < 0 || y < 0 || x >= field.width || y >= field.height { return }; creature_fx_add_light(field, y * field.width + x, power) }
fn vfx_shadow_fx_unlight_pixel(field : CreatureField, x : Int32, y : Int32, keep : Double) -> Unit { if x < 0 || y < 0 || x >= field.width || y >= field.height { return }; let o = y * field.width + x; let before = field.light[o].to_int(); let after = (before.to_double() * keep).to_int(); if after != before { field.light[o] = after.to_byte(); field.light_sum += after - before } }
fn vfx_shadow_fx_put(field : CreatureField, palette : FixedArray[FixedArray[Int32]], tx : Int32, ty : Int32, sx : Int32, sy : Int32, material : Int32, stop : Int32, alpha : Double, light : Int32) -> Unit {
  if tx < 0 || ty < 0 || tx >= field.width || ty >= field.height || alpha <= 0.0 { return }; if alpha < 1.0 && vfx_shadow_fx_bayer(sx, sy) > alpha { return }; if material >= 0 { vfx_paint(field, palette, tx, ty, material, stop, light) } else if light > 0 { vfx_shadow_fx_light_pixel(field, tx, ty, light) }
}
fn vfx_shadow_fx_dot(field : CreatureField, palette : FixedArray[FixedArray[Int32]], m : VfxShadowFxMap, x : Double, y : Double, material : Int32, stop : Int32, alpha : Double, light : Int32) -> Unit {
  let sx = m.ox + x.floor().to_int(); let sy = m.oy + y.floor().to_int(); if sx < 0 || sy < 0 || sx >= m.sw || sy >= m.sh { return }
  let projection = vfx_fx_projection(field, m.sw, m.sh)
  if vfx_hd_target() {
    vfx_put_block_hd(field, palette, projection.tx1x[sx], projection.ty1x[sy], sx, sy, material, stop, alpha, light)
  } else {
    vfx_shadow_fx_put(field, palette, projection.tx[sx], projection.ty[sy], sx, sy, material, stop, alpha, light)
  }
}
fn vfx_shadow_fx_line(field : CreatureField, palette : FixedArray[FixedArray[Int32]], m : VfxShadowFxMap, x0 : Double, y0 : Double, x1 : Double, y1 : Double, material : Int32, stop : Int32, alpha : Double, light : Int32) -> Unit {
  let mut sx = m.ox + x0.floor().to_int(); let mut sy = m.oy + y0.floor().to_int(); let ex = m.ox + x1.floor().to_int(); let ey = m.oy + y1.floor().to_int(); let dx = (ex - sx).abs(); let dy = -((ey - sy).abs()); let step_x = if sx < ex { 1 } else { -1 }; let step_y = if sy < ey { 1 } else { -1 }; let mut err = dx + dy
  let hd = vfx_hd_target()
  let projection = vfx_fx_projection(field, m.sw, m.sh)
  while true { if sx >= 0 && sy >= 0 && sx < m.sw && sy < m.sh { if hd { vfx_put_block_hd(field, palette, projection.tx1x[sx], projection.ty1x[sy], sx, sy, material, stop, alpha, light) } else { vfx_shadow_fx_put(field, palette, projection.tx[sx], projection.ty[sy], sx, sy, material, stop, alpha, light) } }; if sx == ex && sy == ey { break }; let e2 = 2 * err; if e2 >= dy { err += dy; sx += step_x }; if e2 <= dx { err += dx; sy += step_y } }
}
fn vfx_shadow_fx_shade(field : CreatureField, palette : FixedArray[FixedArray[Int32]], m : VfxShadowFxMap, x0 : Double, y0 : Double, x1 : Double, y1 : Double, shade : (Double, Double) -> (Int32, Int32, Double, Int32)) -> Unit {
  let target_w = field.width
  let target_h = field.height
  let mut tx0 = vfx_shadow_fx_scaled(m.ox.to_double() + x0, m.sw, target_w); let mut tx1 = vfx_shadow_fx_scaled(m.ox.to_double() + x1, m.sw, target_w); let mut ty0 = vfx_shadow_fx_scaled(m.oy.to_double() + y0, m.sh, target_h); let mut ty1 = vfx_shadow_fx_scaled(m.oy.to_double() + y1, m.sh, target_h)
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
      let (material, stop, alpha, light) = shade(x, y); vfx_shadow_fx_put(field, palette, tx, ty, sx, sy, material, stop, alpha, light)
    }
  }
}
fn vfx_shadow_fx_disc(field : CreatureField, palette : FixedArray[FixedArray[Int32]], m : VfxShadowFxMap, cx : Double, cy : Double, radius : Double, coverage : Double, material : Int32, stop : Int32, light : Int32) -> Unit {
  if radius < 0.0 { return }; let r = if radius < 0.5 { 0.5 } else { radius }
  vfx_shadow_fx_shade(field, palette, m, cx - radius, cy - radius, cx + radius, cy + radius, fn(x, y) { let dx = x - cx; let dy = y - cy; let d = (dx * dx + dy * dy).sqrt() / r; if d > 1.0 { (-1, 0, 0.0, 0) } else { (material, stop, coverage, light) } })
}
fn vfx_shadow_fx_ring(field : CreatureField, palette : FixedArray[FixedArray[Int32]], m : VfxShadowFxMap, cx : Double, cy : Double, radius : Double, width : Double, coverage : Double, material : Int32, stop : Int32) -> Unit {
  let r = if radius < 1.0 { 1.0 } else { radius }; let w = if width < 0.5 { 0.5 } else { width }; vfx_shadow_fx_shade(field, palette, m, cx - r - w, cy - r - w, cx + r + w, cy + r + w, fn(x, y) { let dx = x - cx; let dy = y - cy; let d = (dx * dx + dy * dy).sqrt(); if (d - r).abs() > w { (-1, 0, 0.0, 0) } else { (material, stop, coverage, 0) } })
}
fn vfx_shadow_fx_ellipse(field : CreatureField, palette : FixedArray[FixedArray[Int32]], m : VfxShadowFxMap, cx : Double, cy : Double, rx : Double, ry : Double, material : Int32, stop : Int32, alpha : Double, light : Int32) -> Unit {
  if rx < 0.5 || ry < 0.5 { return }; vfx_shadow_fx_shade(field, palette, m, cx - rx, cy - ry, cx + rx, cy + ry, fn(x, y) { let nx = (x - cx) / rx; let ny = (y - cy) / ry; let d = nx * nx + ny * ny; if d > 1.0 { (-1, 0, 0.0, 0) } else { (material, stop, alpha, light) } })
}
fn vfx_shadow_fx_glow(field : CreatureField, m : VfxShadowFxMap, cx : Double, cy : Double, radius : Double, power : Double) -> Unit {
  if radius < 1.0 || power <= 0.0 { return }; vfx_shadow_fx_shade(field, vfx_shadow_fx_empty_palette(), m, cx - radius, cy - radius, cx + radius, cy + radius, fn(x, y) { let dx = x - cx; let dy = y - cy; let d = (dx * dx + dy * dy).sqrt() / radius; if d >= 1.0 { (-1, 0, 0.0, 0) } else { let f = 1.0 - d; (-1, 0, 0.0, (f * f * power * 255.0).to_int()) } })
}
fn vfx_shadow_fx_glow_line(field : CreatureField, m : VfxShadowFxMap, x0 : Double, y0 : Double, x1 : Double, y1 : Double, radius : Double, power : Double) -> Unit {
  if radius < 1.0 || power <= 0.0 { return }; let dx = x1 - x0; let dy = y1 - y0; let l2 = dx * dx + dy * dy; let den = if l2 < 0.000001 { 0.000001 } else { l2 }; vfx_shadow_fx_shade(field, vfx_shadow_fx_empty_palette(), m, vfx_shadow_fx_min(x0, x1) - radius, vfx_shadow_fx_min(y0, y1) - radius, vfx_shadow_fx_max(x0, x1) + radius, vfx_shadow_fx_max(y0, y1) + radius, fn(x, y) { let u = vfx_clamp(((x - x0) * dx + (y - y0) * dy) / den, 0.0, 1.0); let ex = x0 + dx * u - x; let ey = y0 + dy * u - y; let d = (ex * ex + ey * ey).sqrt() / radius; if d >= 1.0 { (-1, 0, 0.0, 0) } else { let f = 1.0 - d; (-1, 0, 0.0, (f * f * power * 255.0).to_int()) } })
}
fn vfx_shadow_fx_glow_ring(field : CreatureField, m : VfxShadowFxMap, cx : Double, cy : Double, radius : Double, width : Double, power : Double) -> Unit {
  if width < 1.0 || power <= 0.0 { return }; let e = radius + width; vfx_shadow_fx_shade(field, vfx_shadow_fx_empty_palette(), m, cx - e, cy - e, cx + e, cy + e, fn(x, y) { let dx = x - cx; let dy = y - cy; let d = ((dx * dx + dy * dy).sqrt() - radius).abs() / width; if d >= 1.0 { (-1, 0, 0.0, 0) } else { let f = 1.0 - d; (-1, 0, 0.0, (f * f * power * 255.0).to_int()) } })
}
fn vfx_shadow_fx_halo(field : CreatureField, m : VfxShadowFxMap, cx : Double, cy : Double, r0 : Double, r1 : Double, power : Double) -> Unit {
  if r1 <= r0 || power <= 0.0 { return }; let span = r1 - r0; vfx_shadow_fx_shade(field, vfx_shadow_fx_empty_palette(), m, cx - r1, cy - r1, cx + r1, cy + r1, fn(x, y) { let dx = x - cx; let dy = y - cy; let d = (dx * dx + dy * dy).sqrt(); if d < r0 || d >= r1 { (-1, 0, 0.0, 0) } else { let f = 1.0 - (d - r0) / span; (-1, 0, 0.0, (f * f * power * 255.0).to_int()) } })
}
fn vfx_shadow_fx_band(field : CreatureField, palette : FixedArray[FixedArray[Int32]], m : VfxShadowFxMap, cx : Double, cy : Double, radius : Double, sy : Double, thickness : Double, alpha : Double, hot : Bool, far : Bool, near : Bool) -> Unit {
  if radius <= 0.0 || thickness <= 0.0 || alpha <= 0.0 { return }; let ry = radius * sy; let ry_den = if ry < 0.3 { 0.3 } else { ry }; let inner = 1.0 - thickness / radius; vfx_shadow_fx_shade(field, palette, m, cx - radius, cy - ry - thickness, cx + radius, cy + ry + thickness, fn(x, y) { let nx = (x - cx) / radius; let ny = (y - cy) / ry_den; let d = (nx * nx + ny * ny).sqrt(); let u = vfx_clamp((radius - d * radius) / thickness, 0.0, 1.0); let g = @math.atan2(ny, nx); if d > 1.0 || d < inner { (-1, 0, 0.0, 0) } else { let reject = if far || near { let sg = @math.sin(g); (far && sg >= 0.0) || (near && sg < 0.0) } else { false }; if reject { (-1, 0, 0.0, 0) } else { let idx = if u < 0.15 { if hot { 8 } else { 7 } } else if u < 0.4 { 6 } else if u < 0.7 { 5 } else { 4 }; let (mt, st) = vfx_shadow_fx_role(idx); (mt, st, alpha * (if u < 0.4 { 1.2 } else { 1.15 - u }), 0) } } })
}
fn vfx_shadow_fx_sparkle(field : CreatureField, palette : FixedArray[FixedArray[Int32]], m : VfxShadowFxMap, x : Double, y : Double, arm : Double, body : Int32, tip : Int32, power : Double) -> Unit {
  let n = @math.round(arm).to_int(); if n < 1 { return }; let (bm, bs) = vfx_shadow_fx_role(body); let (tm, ts) = vfx_shadow_fx_role(tip); let (wm, ws) = vfx_shadow_fx_role(8); for d in 1..=n { let (cm, cs) = if d.to_double() > n.to_double() * 0.6 { (tm, ts) } else { (bm, bs) }; vfx_shadow_fx_dot(field, palette, m, x + d.to_double(), y, cm, cs, 1.0, 0); vfx_shadow_fx_dot(field, palette, m, x - d.to_double(), y, cm, cs, 1.0, 0); vfx_shadow_fx_dot(field, palette, m, x, y + d.to_double(), cm, cs, 1.0, 0); vfx_shadow_fx_dot(field, palette, m, x, y - d.to_double(), cm, cs, 1.0, 0) }; if n >= 3 { for dx in [-1, 1] { for dy in [-1, 1] { vfx_shadow_fx_dot(field, palette, m, x + dx.to_double(), y + dy.to_double(), bm, bs, 1.0, 0) } } }; if n >= 6 { for dx in [-2, 2] { for dy in [-2, 2] { vfx_shadow_fx_dot(field, palette, m, x + dx.to_double(), y + dy.to_double(), tm, ts, 1.0, 0) } } }; vfx_shadow_fx_dot(field, palette, m, x, y, wm, ws, 1.0, 0); vfx_shadow_fx_glow(field, m, x, y, 4.0 + n.to_double() * 2.0, power)
}
fn vfx_shadow_fx_noise2(x : Double, y : Double, seed : Int32) -> Double {
  let ix = x.floor().to_int(); let iy = y.floor().to_int(); let fx = x - ix.to_double(); let fy = y - iy.to_double(); let ux = fx * fx * (3.0 - 2.0 * fx); let uy = fy * fy * (3.0 - 2.0 * fy); let a = vfx_hash(ix + iy * 131, seed); let b = vfx_hash(ix + 1 + iy * 131, seed); let c = vfx_hash(ix + (iy + 1) * 131, seed); let d = vfx_hash(ix + 1 + (iy + 1) * 131, seed); let top = a + (b - a) * ux; (top + ((c + (d - c) * ux) - top) * uy) * 2.0 - 1.0
}
fn vfx_shadow_fx_curse_cells_init() -> FixedArray[Char] {
  let rows = ["......kkkkk......", "....kkhhhhlkk....", "...khhhhhhlllk...", "..khhhhhllllllk..", ".khhhhlllllllmmk.", ".khhhllllllllmmk.", "khhllllllllllmmdk", "khlldddllldddmmdk", "khleeeeelleeeeedk", "kleeeeeelleeeeedk", "kleeeeeemleeeeedk", "kmleeeelmmleeedkk", ".kmmlllmnnmlmddk.", "..kmmlmnnnnmddk..", "..kdmlllmmlmddk..", "...kgtgtgtgtgk...", "...kdgtgtgtgdk...", "....kkkkkkkkk...."]
  let cells = FixedArray::make(18 * 17, '.')
  for row in 0..<18 {
    let chars = rows[row].to_array()
    for col in 0..<17 { cells[row * 17 + col] = chars[col] }
  }
  cells
}

///|
let g_vfx_shadow_fx_curse_cells : FixedArray[Char] = vfx_shadow_fx_curse_cells_init()

///|
fn vfx_shadow_fx_crack_cells_init() -> FixedArray[Bool] {
  let cracks = [[(8, 1), (7, 3), (8, 5), (6, 6), (5, 7)], [(9, 1), (10, 3), (10, 4), (12, 6), (12, 7)], [(4, 3), (3, 5), (2, 6)], [(13, 4), (14, 6)]]
  let cells = FixedArray::make(18 * 17, false)
  for path in cracks {
    for k in 0..<(path.length() - 1) {
      let a = path[k]; let b = path[k + 1]
      let steps = vfx_shadow_fx_max_i((b.0 - a.0).abs(), (b.1 - a.1).abs()).to_int()
      for s in 0..=steps {
        let col = @math.round(a.0.to_double() + (b.0 - a.0).to_double() * s.to_double() / steps.to_double()).to_int()
        let row = @math.round(a.1.to_double() + (b.1 - a.1).to_double() * s.to_double() / steps.to_double()).to_int()
        if row >= 0 && row < 18 && col >= 0 && col < 17 { cells[row * 17 + col] = true }
      }
    }
  }
  cells
}

///|
let g_vfx_shadow_fx_crack_cells : FixedArray[Bool] = vfx_shadow_fx_crack_cells_init()

///|
fn vfx_shadow_fx_necro_cells_init() -> FixedArray[Char] {
  let rows = ["...kkkkk...", ".kkhhhllkk.", "khhhhlllmmk", "khhllllllmk", "kleeeleeemk", "kleeeleeedk", "kmleelleedk", ".kmllnllmk.", ".kmmlnlmdk.", "..kmmmmmk..", "..ktgtgtk..", "...kkkkk..."]
  let cells = FixedArray::make(12 * 11, '.')
  for row in 0..<12 {
    let chars = rows[row].to_array()
    for col in 0..<11 { cells[row * 11 + col] = chars[col] }
  }
  cells
}

///|
let g_vfx_shadow_fx_necro_cells : FixedArray[Char] = vfx_shadow_fx_necro_cells_init()

///|
fn vfx_shadow_fx_curse_skull(field : CreatureField, palette : FixedArray[FixedArray[Int32]], m : VfxShadowFxMap, cx : Double, cy : Double, scale : Double, squash : Double, white : Bool, crack : Double) -> Unit {
  let left = @math.round(cx).to_int() - 8; let top = @math.round(cy).to_int() - 9
  for row in 0..<18 {
    for col in 0..<17 {
      let ch = g_vfx_shadow_fx_curse_cells[row * 17 + col]
      if ch == '.' { continue }
      let x = left + (@math.round((col.to_double() - 8.0) * scale)).to_int(); let y = top + (@math.round((row.to_double() - 8.5) * scale * squash)).to_int()
      let split = g_vfx_shadow_fx_crack_cells[row * 17 + col]
      let idx = if white { if ch == 'e' || ch == 'n' { 5 } else { 8 } } else if split && crack > 0.0 { if crack > 0.55 && (col + row) % 2 == 1 { 6 } else { 0 } } else if ch == 'k' || ch == 'g' { 0 } else if ch == 'd' { 1 } else if ch == 'm' { 2 } else if ch == 'l' || ch == 't' { 3 } else if ch == 'h' { 4 } else { 0 }
      let (mt, st) = vfx_shadow_fx_neutral(idx); vfx_shadow_fx_dot(field, palette, m, x.to_double(), y.to_double(), mt, st, 1.0, 0)
    }
  }
}
fn vfx_shadow_fx_necro_skull(field : CreatureField, palette : FixedArray[FixedArray[Int32]], m : VfxShadowFxMap, x : Double, y : Double, front : Bool, k : Double) -> Unit {
  let x0 = @math.round(x).to_int() - 5; let y0 = @math.round(y).to_int() - 6; for row in 0..<12 { for col in 0..<11 { let ch = g_vfx_shadow_fx_necro_cells[row * 11 + col]; if ch == '.' { continue }; let idx = if ch == 'k' || ch == 'g' { 0 } else if !front { if ch == 'd' { 0 } else if ch == 'm' { 1 } else if ch == 'l' || ch == 't' { 2 } else if ch == 'h' { 3 } else { 0 } } else if ch == 'd' { 1 } else if ch == 'm' { 2 } else if ch == 'l' || ch == 't' { 3 } else if ch == 'h' { 4 } else { 0 }; let (mt, st) = vfx_shadow_fx_neutral(idx); vfx_shadow_fx_dot(field, palette, m, (x0 + col).to_double(), (y0 + row).to_double(), mt, st, 1.0, 0) } }; for ex in [3, 7] { vfx_shadow_fx_dot(field, palette, m, (x0 + ex).to_double(), (y0 + 5).to_double(), if front && k > 0.75 { 8 } else { 6 }, 4, 1.0, 20); if front { vfx_shadow_fx_dot(field, palette, m, (x0 + ex).to_double(), (y0 + 4).to_double(), 5, 3, 1.0, 0) }; vfx_shadow_fx_glow(field, m, (x0 + ex + 1).to_double(), (y0 + 6).to_double(), 6.0, 0.45 * k) }; vfx_shadow_fx_glow(field, m, x, y, 11.0, 0.18)
}
fn vfx_shadow_fx_floor_pool(field : CreatureField, palette : FixedArray[FixedArray[Int32]], m : VfxShadowFxMap, radius : Double, time : Double) -> Unit {
  if radius < 1.0 { return }; let ry = radius * 0.17 + 0.6; vfx_shadow_fx_shade(field, palette, m, -radius - 3.0, -ry - 2.0, radius + 3.0, ry + 2.0, fn(x, y) { let dx = x / radius; let dy = (y - 0.5) / ry; let d = (dx * dx + dy * dy).sqrt(); if d > 1.18 { (-1, 0, 0.0, 0) } else if d > 1.0 { if dy < 0.0 && d < 1.09 { let idx = if dx.abs() < 0.55 { 6 } else if dx.abs() < 0.85 { 5 } else { 4 }; let (mt, st) = vfx_shadow_fx_role(idx); (mt, st, 1.0, 0) } else if dy >= 0.0 && d < 1.09 { let (mt, st) = vfx_shadow_fx_role(2); (mt, st, 1.0, 0) } else if y > -0.5 && vfx_shadow_fx_noise2(x * 0.7, 9.0, 4) > 0.15 { let (mt, st) = vfx_shadow_fx_role(1); (mt, st, 1.0, 0) } else { (-1, 0, 0.0, 0) } } else { let idx = if dy < -0.55 && dy > -0.85 { if vfx_shadow_fx_noise2(x * 0.6 - time * 2.0, 6.0, 4) > 0.55 { 5 } else { 2 } } else if dy < -0.35 && d > 0.72 { if d > 0.9 { 3 } else { 2 } } else if d > 0.86 { 1 } else { 0 }; let (mt, st) = vfx_shadow_fx_role(idx); (mt, st, 1.0, 0) } })
}
fn vfx_shadow_fx_unlight_disc(field : CreatureField, m : VfxShadowFxMap, cx : Double, cy : Double, radius : Double) -> Unit {
  let target_w = field.width; let target_h = field.height
  let tx0 = vfx_shadow_fx_scaled(m.ox.to_double() + cx - radius, m.sw, target_w); let tx1 = vfx_shadow_fx_scaled(m.ox.to_double() + cx + radius, m.sw, target_w); let ty0 = vfx_shadow_fx_scaled(m.oy.to_double() + cy - radius, m.sh, target_h); let ty1 = vfx_shadow_fx_scaled(m.oy.to_double() + cy + radius, m.sh, target_h)
  let projection = vfx_fx_projection(field, m.sw, m.sh)
  let ox_d = m.ox.to_double(); let oy_d = m.oy.to_double(); let r2 = radius * radius
  for y in ty0..=ty1 { let ly = projection.sy_center[y] - oy_d; for x in tx0..=tx1 { let lx = projection.sx_center[x] - ox_d; if (lx - cx) * (lx - cx) + (ly - cy) * (ly - cy) < r2 { vfx_shadow_fx_unlight_pixel(field, x, y, 0.0) } } }
}
fn vfx_shadow_fx_mask(field : CreatureField) -> (FixedArray[Bool], Int32, Int32, Int32, Int32) { vfx_fx_mask(field) }
fn vfx_shadow_fx_mask_at(mask : FixedArray[Bool], field : CreatureField, x : Int32, y : Int32) -> Bool { x >= 0 && y >= 0 && x < field.width && y < field.height && mask[y * field.width + x] }
fn vfx_shadow_fx_luma(c : Int32) -> Double { ((c & 255).to_double() * 0.299 + ((c >> 8) & 255).to_double() * 0.587 + ((c >> 16) & 255).to_double() * 0.114) / 255.0 }///| Exact registry entry point for all twelve shadow variants.
fn vfx_fx_shadow(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, phase : Double, seed : Int32, variant : Int32) -> Unit {
  if variant == 0 { vfx_shadow_fx_v0(field, palette, time, phase, seed) } else if variant == 1 { vfx_shadow_fx_v1(field, palette, time, phase, seed) } else if variant == 2 { vfx_shadow_fx_v2(field, palette, time, phase, seed) } else if variant == 3 { vfx_shadow_fx_v3(field, palette, time, phase, seed) } else if variant == 4 { vfx_shadow_fx_v4(field, palette, time, phase, seed) } else if variant == 5 { vfx_shadow_fx_v5(field, palette, time, phase, seed) } else if variant == 6 { vfx_shadow_fx_v6(field, palette, time, phase, seed) } else if variant == 7 { vfx_shadow_fx_v7(field, palette, time, phase, seed) } else if variant == 8 { vfx_shadow_fx_v8(field, palette, time, phase, seed) } else if variant == 9 { vfx_shadow_fx_v9(field, palette, time, phase, seed) } else if variant == 10 { vfx_shadow_fx_v10(field, palette, time, phase, seed) } else if variant == 11 { vfx_shadow_fx_v11(field, palette, time, phase, seed) }
}