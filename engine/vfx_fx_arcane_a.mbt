///| Arcane recipe variants 0-4: beam, missiles, orb and blink pair.
#warnings("-unused_value")
fn vfx_arcane_fx_glyph_row(i : Int32, row : Int32) -> Int32 {
  let glyphs = [[2, 5, 2, 2, 5], [5, 5, 2, 5, 5], [6, 5, 6, 4, 4], [4, 5, 7, 5, 1], [3, 4, 2, 1, 6], [7, 2, 7, 2, 2], [5, 7, 5, 1, 1], [2, 3, 2, 6, 2]]
  let k = if i < 0 { i + 8 } else { i }; glyphs[k % 8][row]
}
fn vfx_arcane_fx_glyph(field : CreatureField, palette : FixedArray[FixedArray[Int32]], m : VfxArcaneFxMap, i : Int32, x : Double, y : Double, body : Int32, alpha : Double, under : Int32) -> Unit {
  let left = @math.round(x).to_int() - 1; let top = @math.round(y).to_int() - 4; let (bm, bs) = vfx_arcane_fx_role(body); let (um, us) = vfx_arcane_fx_role(under)
  for row in 0..<5 { let bits = vfx_arcane_fx_glyph_row(i, row); for col in 0..<3 { if (bits & (1 << (2 - col))) != 0 { if under >= 0 { vfx_arcane_fx_dot(field, palette, m, (left + col).to_double(), (top + row + 1).to_double(), um, us, alpha, 0) }; vfx_arcane_fx_dot(field, palette, m, (left + col).to_double(), (top + row).to_double(), bm, bs, alpha, 0) } } }
}
fn vfx_arcane_fx_sigil_row(i : Int32, row : Int32) -> Int32 {
  let sigils = [[4, 10, 21, 4, 14, 4, 10], [17, 10, 4, 14, 4, 10, 17], [16, 24, 20, 18, 20, 24, 16], [4, 21, 14, 4, 4, 10, 17], [21, 21, 31, 4, 4, 4, 14], [17, 27, 21, 17, 21, 27, 17], [4, 10, 16, 10, 4, 4, 4], [18, 20, 24, 16, 24, 20, 18]]
  let k = if i < 0 { i + 8 } else { i }; sigils[k % 8][row]
}
fn vfx_arcane_fx_sigil(field : CreatureField, palette : FixedArray[FixedArray[Int32]], m : VfxArcaneFxMap, i : Int32, x : Double, y : Double, body : Int32, alpha : Double, edge : Int32) -> Unit {
  let left = @math.round(x).to_int() - 2; let top = @math.round(y).to_int() - 3; let (bm, bs) = vfx_arcane_fx_role(body); let (em, es) = vfx_arcane_fx_role(edge)
  for row in 0..<7 { let bits = vfx_arcane_fx_sigil_row(i, row); for col in 0..<5 { if (bits & (1 << (4 - col))) != 0 { if edge >= 0 { for d in [(1, 0), (-1, 0), (0, 1), (0, -1)] { vfx_arcane_fx_dot(field, palette, m, (left + col + d.0).to_double(), (top + row + d.1).to_double(), em, es, alpha, 0) } }; vfx_arcane_fx_dot(field, palette, m, (left + col).to_double(), (top + row).to_double(), bm, bs, alpha, 0) } } }
}
fn vfx_arcane_fx_squeeze(field : CreatureField, palette : FixedArray[FixedArray[Int32]], mask : FixedArray[Bool], min_x : Int32, min_y : Int32, max_x : Int32, max_y : Int32, scale : Double, body : Int32, edge : Int32, alpha : Double) -> Unit {
  if max_x < min_x || max_y < min_y || scale <= 0.02 { return }; let cx = (min_x + max_x).to_double() * 0.5; let (bm, bs) = vfx_arcane_fx_role(body); let (em, es) = vfx_arcane_fx_role(edge)
  for y in min_y..=max_y { for x in min_x..=max_x { let sx = @math.round(cx + (x.to_double() - cx) / scale).to_int(); if vfx_arcane_fx_mask_at(mask, field, sx, y) { vfx_paint(field, palette, x, y, bm, bs, (alpha * 180.0).to_int()) } else if vfx_arcane_fx_mask_at(mask, field, sx - 1, y) || vfx_arcane_fx_mask_at(mask, field, sx + 1, y) { vfx_paint(field, palette, x, y, em, es, (alpha * 50.0).to_int()) } } }
}
fn vfx_arcane_fx_orb_ring(field : CreatureField, palette : FixedArray[FixedArray[Int32]], m : VfxArcaneFxMap, cx : Double, cy : Double, radius : Double, sy : Double, rotation : Double, beads : Int32, turn : Double, phase : Double, near : Bool) -> Unit {
  let n = (radius * vfx_arcane_fx_tau() * 1.5).ceil().to_int(); let cr = @math.cos(rotation); let sr = @math.sin(rotation)
  let pos = fn(g : Double) -> (Double, Double) { let lx = @math.cos(g) * radius; let ly = @math.sin(g) * radius * sy; (cx + lx * cr - ly * sr, cy + lx * sr + ly * cr) }
  for j in 0..<n { let g = j.to_double() * vfx_arcane_fx_tau() / n.to_double(); if (@math.sin(g) > 0.0) != near { continue }; let (x, y) = pos(g); let (mt, st) = vfx_arcane_fx_role(if near { 5 } else { 4 }); vfx_arcane_fx_dot(field, palette, m, x, y, mt, st, if near { 0.7 } else { 0.4 }, 0) }
  for b in 0..<beads { let g = phase * vfx_arcane_fx_tau() * turn + b.to_double() * vfx_arcane_fx_tau() / beads.to_double(); for k in 0..<7 { let gg = g - (if turn < 0.0 { -1.0 } else { 1.0 }) * k.to_double() * 0.07; if (@math.sin(gg) > 0.0) != near { continue }; let (x, y) = pos(gg); let idx = if k == 0 { 8 } else if k < 3 { 6 } else { 5 }; let (mt, st) = vfx_arcane_fx_role(idx); vfx_arcane_fx_dot(field, palette, m, x, y, mt, st, if k < 4 { 1.0 } else { 1.0 - (k - 3).to_double() / 4.0 }, 0); if k == 0 { vfx_arcane_fx_glow(field, m, x, y, if near { 7.0 } else { 5.0 }, if near { 0.5 } else { 0.25 }) } } }
}
fn vfx_arcane_fx_v0(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let m = vfx_arcane_fx_map(264, 100, 26, 84); let d = 1.2; let ph = time / d; let hx = 15.0; let hy = -24.0; let ex = hx + 168.0; let tau = vfx_arcane_fx_tau(); let (wm, ws) = vfx_arcane_fx_role(8); let (pm, ps) = vfx_arcane_fx_role(6)
  vfx_arcane_fx_glow(field, m, ex, -1.0, 30.0, 0.25); vfx_arcane_fx_glow(field, m, hx + 84.0, -1.0, 60.0, 0.12)
  for step in 0..=336 { let dd = step.to_double() * 0.5; let x = hx + dd; let w = 6.0 * (1.0 + 0.12 * @math.sin(dd * 0.35 - ph * tau * 8.0)) * vfx_arcane_fx_min(1.0, (dd + 3.0) / 7.0); let pulse = if vfx_arcane_fx_fract(dd * 0.025 - ph * 4.0) < 0.07 { 1 } else { 0 }
    for qs in 0..=(w * 2.6).ceil().to_int() { let q0 = -w * 1.3 + qs.to_double() * 0.5; let q = q0.abs() / w; let mut lv = if q < 0.2 { 0 } else if q < 0.4 { 1 } else if q < 0.62 { 2 } else if q < 0.85 { 3 } else if q < 1.0 { 4 } else { 5 }; lv = vfx_arcane_fx_max_i(0, lv - pulse); if lv == 5 && vfx_arcane_fx_bayer(x.floor().to_int(), (hy + q0).floor().to_int()) > (1.3 - q) / 0.3 { continue }; let idx = [8, 6, 5, 4, 3, 2][lv]; let (mt, st) = vfx_arcane_fx_role(idx); vfx_arcane_fx_dot(field, palette, m, x, hy + q0, mt, st, 1.0, 0) }
    for s in 0..<3 { let a = dd * 0.17 - ph * tau * 6.0 + s.to_double() * tau / 3.0; if @math.cos(a) > -0.15 { let (mt, st) = vfx_arcane_fx_role(if @math.cos(a) > 0.55 { 8 } else { 6 }); vfx_arcane_fx_dot(field, palette, m, x, hy + @math.sin(a) * w * 1.05, mt, st, 1.0, 0) } }
    if (step & 11) == 0 { vfx_arcane_fx_glow(field, m, x, hy, w * 2.2 + 4.0, 0.2) }
  }
  let fr = 4.2 + @math.sin(ph * tau * 10.0) * 0.6
  for i in 0..<4 { let a = ph * tau * 2.5 + i.to_double() * tau / 4.0; let l = 7.0 + 3.0 * @math.sin(ph * tau * 6.0 + i.to_double()); vfx_arcane_fx_line(field, palette, m, hx, hy, hx + @math.cos(a) * l, hy + @math.sin(a) * l, wm, ws, 1.0, 20) }
  vfx_arcane_fx_disc(field, palette, m, hx, hy, fr + 1.5, 1.0, 4, 3, 0); vfx_arcane_fx_disc(field, palette, m, hx, hy, fr, 1.0, 6, 3, 0); vfx_arcane_fx_disc(field, palette, m, hx, hy, fr * 0.6, 1.0, 8, 4, 0); vfx_arcane_fx_glow(field, m, hx, hy, 32.0, 0.8)
  for i in 0..<10 { let (age, _) = vfx_arcane_fx_cycle(time, d, seed * 3 + 1, i); if age < 0.18 { let a = vfx_arcane_fx_rnd(seed * 3 + 1, i, 1) * tau; let dd = 16.0 * (1.0 - age / 0.18) + 3.0; let (mt, st) = vfx_arcane_fx_role(if age / 0.18 > 0.6 { 8 } else { 6 }); vfx_arcane_fx_dot(field, palette, m, hx + @math.cos(a) * dd, hy + @math.sin(a) * dd, mt, st, 1.0, 0) } }
  let ir = 5.0 + @math.sin(ph * tau * 12.0) * 0.8
  for i in 0..<7 { let a = 3.141592653589793 + (i.to_double() - 3.0) * 0.36; let l = 8.0 + 8.0 * vfx_arcane_fx_loop_noise(ph, 4.0, seed * 7 + i).abs(); vfx_arcane_fx_line(field, palette, m, ex, hy, ex + @math.cos(a) * l, hy + @math.sin(a) * l, if i % 2 == 0 { pm } else { wm }, if i % 2 == 0 { ps } else { ws }, 1.0, 25) }
  for k in 0..<3 { let q = vfx_arcane_fx_fract(ph * 3.0 + k.to_double() / 3.0); let (mt, st) = vfx_arcane_fx_role(if q < 0.25 { 8 } else { 5 }); vfx_arcane_fx_ring(field, palette, m, ex, hy, 3.0 + 15.0 * vfx_arcane_fx_out3(q), vfx_arcane_fx_max(1.0, 2.0 * (1.0 - q)), 1.1 - q, mt, st) }
  vfx_arcane_fx_disc(field, palette, m, ex, hy, ir + 1.5, 1.0, 4, 3, 0); vfx_arcane_fx_disc(field, palette, m, ex, hy, ir, 1.0, 6, 3, 0); vfx_arcane_fx_disc(field, palette, m, ex, hy, ir * 0.55, 1.0, 8, 4, 0); vfx_arcane_fx_glow(field, m, ex, hy, 40.0, 0.9); vfx_arcane_fx_glow(field, m, ex, hy, 12.0, 0.6)
  for i in 0..<220 { let (age, _) = vfx_arcane_fx_cycle(time, d, seed * 3 + 2, i); let life = 0.18 + vfx_arcane_fx_rnd(seed * 3 + 2, i, 1) * 0.32; if age >= life { continue }; let a = -1.5707963267948966 + (vfx_arcane_fx_rnd(seed * 3 + 2, i, 2) * 2.15 - 1.7); let sp = 70.0 + vfx_arcane_fx_rnd(seed * 3 + 2, i, 3) * 190.0; let vx = @math.cos(a) * sp; let vy = @math.sin(a) * sp - 30.0; let f = (1.0 - @math.exp(-2.2 * age)) / 2.2; let vt = 480.0 / 2.2; let x = ex + vx * f; let y = hy + vt * age + (vy - vt) * f; if y > -1.0 { continue }; let k = 1.0 - age / life; let idx = if k > 0.6 { 8 } else if k > 0.3 { 6 } else { 5 }; let (mt, st) = vfx_arcane_fx_role(idx); let ux = vx * @math.exp(-2.2 * age); let uy = vt + (vy - vt) * @math.exp(-2.2 * age); let speed = (ux * ux + uy * uy).sqrt() / 1.0; let len = vfx_arcane_fx_min(8.0, 1.0 + speed * 0.022); vfx_arcane_fx_line(field, palette, m, x - ux / speed * len, y - uy / speed * len, x, y, mt, st, 1.0, 0); vfx_arcane_fx_glow(field, m, x, y, 3.0, 0.45 * k) }
  for i in 0..<7 { let (age, _) = vfx_arcane_fx_cycle(time, d, seed * 3 + 5, i); let life = 0.8 + vfx_arcane_fx_rnd(seed * 3 + 5, i, 1) * 0.4; if age < life { let q = age / life; let x = ex + vfx_arcane_fx_rnd(seed * 3 + 5, i, 2) * 12.0 - 8.0 - q * 6.0; let y = hy - 4.0 - q * (14.0 + vfx_arcane_fx_rnd(seed * 3 + 5, i, 3) * 10.0); let rad = (3.0 + vfx_arcane_fx_rnd(seed * 3 + 5, i, 4) * 2.0) * (0.7 + 0.8 * q); vfx_arcane_fx_disc(field, palette, m, x, y, rad, 0.28 * @math.sin(q * 3.141592653589793), 4, 3, 0) } }
  for i in 0..<16 { let (age, _) = vfx_arcane_fx_cycle(time, d, seed * 3 + 4, i); let life = 0.3 + vfx_arcane_fx_rnd(seed * 3 + 4, i, 1) * 0.3; if age < life { let q = age / life; let x = hx + 10.0 + vfx_arcane_fx_rnd(seed * 3 + 4, i, 2) * 148.0 + q * 20.0; let y = hy + (if vfx_arcane_fx_rnd(seed * 3 + 4, i, 3) < 0.5 { -1.0 } else { 1.0 }) * (7.0 + q * (4.0 + vfx_arcane_fx_rnd(seed * 3 + 4, i, 4) * 6.0)); let (mt, st) = vfx_arcane_fx_role(if vfx_arcane_fx_rnd(seed * 3 + 4, i, 5) < 0.5 { 6 } else { 5 }); vfx_arcane_fx_dot(field, palette, m, x, y, mt, st, 1.0 - q, 10) } }
}
fn vfx_arcane_fx_v1(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let m = vfx_arcane_fx_map(240, 116, 26, 88); let fan = [-1.05, 0.7, -0.5, 1.1, -1.4]; let tx0 = 152.0; let ty0 = -22.0; let trails : Array[Array[Double]] = []; let heads : Array[(Double, Double, Double, Double, Double)] = []
  for i in 0..<5 { let t0 = 0.05 + i.to_double() * 0.1; let a = fan[i] + (vfx_arcane_fx_rnd(seed, i, 1) * 0.24 - 0.12); let sp = 130.0 + vfx_arcane_fx_rnd(seed, i, 2) * 35.0; let mut x = 15.0; let mut y = -24.0; let mut vx = @math.cos(a) * sp; let mut vy = @math.sin(a) * sp; let tx = tx0 + vfx_arcane_fx_rnd(seed, i, 3) * 6.0 - 3.0; let ty = ty0 + vfx_arcane_fx_rnd(seed, i, 4) * 12.0 - 6.0; let tr : Array[Double] = []; let mut hit = -1.0; let end = vfx_arcane_fx_min(time, t0 + 1.3); let steps = ((end - t0) * 120.0).floor().to_int()
    for step in 0..<steps { let age = t0 + step.to_double() / 120.0; if hit >= 0.0 { break }; let dx = tx - x; let dy = ty - y; let d = (dx * dx + dy * dy).sqrt() / 1.0; let speed = 150.0 + 560.0 * age * age; let steer = vfx_arcane_fx_min(1.0, (1.4 + 15.0 * age) / 120.0); vx += (dx / d * speed - vx) * steer; vy += (dy / d * speed - vy) * steer; x += vx / 120.0; y += vy / 120.0; tr.push(x); tr.push(y); if d < 3.0 || age > 1.3 { hit = age } }
    trails.push(tr); heads.push((x, y, hit, t0, vfx_arcane_fx_rnd(seed, i, 5) * vfx_arcane_fx_tau()))
  }
  let lock = vfx_arcane_fx_smooth(time / 0.22) * (1.0 - vfx_arcane_fx_smooth((time - 1.15) / 0.3)); let mut kick = 0.0
  for h in heads { let (_, _, hit, _, _) = h; if hit >= 0.0 { kick = vfx_arcane_fx_max(kick, @math.exp(-((time - hit) / 0.06) * ((time - hit) / 0.06))) } }
  if lock > 0.0 { let r = 9.0 + 10.0 * (1.0 - vfx_arcane_fx_out3(vfx_arcane_fx_smooth(time / 0.22))) + 3.0 * kick; for i in 0..<4 { let a0 = time * 1.5 + i.to_double() * vfx_arcane_fx_tau() / 4.0 - 0.38; let mut a = a0; while a <= a0 + 0.76 { let (mt, st) = vfx_arcane_fx_role(if kick > 0.4 { 8 } else { 5 }); vfx_arcane_fx_dot(field, palette, m, tx0 + @math.cos(a) * r, ty0 + @math.sin(a) * r, mt, st, lock, 0); a += 0.06 } }; vfx_arcane_fx_glow(field, m, tx0, ty0, 12.0, 0.2 * lock) }
  for i in 0..<5 { let (x, y, hit, t0, tw) = heads[i]; if hit >= 0.0 { let k = 1.0 - vfx_clamp((time - hit) / 0.5, 0.0, 1.0); if k > 0.0 { vfx_arcane_fx_glow(field, m, x, -1.0, 22.0, 0.25 * k * k) } }; if time < t0 { continue }; let tr = trails[i]; let n = tr.length() / 2; let fade = if hit < 0.0 { 1.0 } else { 1.0 - vfx_clamp((time - hit) / 0.16, 0.0, 1.0) }; if n < 2 || fade <= 0.0 { continue }
    for j in 0..<(n - 1) { let x0 = tr[j * 2]; let y0 = tr[j * 2 + 1]; let x1 = tr[(j + 1) * 2]; let y1 = tr[(j + 1) * 2 + 1]; let dx = x1 - x0; let dy = y1 - y0; let len = (dx * dx + dy * dy).sqrt() / 1.0; let nx = -dy / len; let ny = dx / len; let u = j.to_double() / (n - 1).to_double(); let w = 2.6 * @math.pow(1.0 - u, 0.8) + 0.3
      for qs in 0..=(w * 2.0).ceil().to_int() { let q = -w + qs.to_double() * 0.5; let v = q.abs() / w; let idx = if v < 0.35 { if u < 0.25 { 8 } else { 6 } } else if v < 0.7 { if u < 0.4 { 6 } else { 5 } } else if u < 0.5 { 5 } else { 4 }; let (mt, st) = vfx_arcane_fx_role(idx); vfx_arcane_fx_dot(field, palette, m, (x0 + x1) * 0.5 + nx * q, (y0 + y1) * 0.5 + ny * q, mt, st, fade * (if v < 0.7 { 1.0 } else { 0.75 }), 0) }
      for s in [0.0, 3.141592653589793] { let ph = u * 10.0 - time * 26.0 + tw + s; let off = @math.sin(ph) * (w + 1.4); if @math.cos(ph) > -0.2 { let idx = if @math.cos(ph) > 0.4 { if u < 0.35 { 8 } else { 6 } } else { 4 }; let (mt, st) = vfx_arcane_fx_role(idx); vfx_arcane_fx_dot(field, palette, m, (x0 + x1) * 0.5 + nx * off, (y0 + y1) * 0.5 + ny * off, mt, st, fade, 0) } }
      if j % 3 == 0 { vfx_arcane_fx_glow(field, m, x0, y0, 9.0 * (1.0 - j.to_double() / n.to_double()) + 3.0, 0.3 * (1.0 - j.to_double() / n.to_double()) * fade) }
    }
    if hit < 0.0 { for k in 0..<4 { let a = time * 24.0 + k.to_double() * vfx_arcane_fx_tau() / 4.0 + tw; let l = 5.5 + 1.5 * @math.sin(time * 50.0 + k.to_double()); vfx_arcane_fx_line(field, palette, m, x + @math.cos(a) * 3.2, y + @math.sin(a) * 3.2, x + @math.cos(a) * l, y + @math.sin(a) * l, 6, 3, 1.0, 0) }; vfx_arcane_fx_disc(field, palette, m, x, y, 3.8, 1.0, 4, 3, 0); vfx_arcane_fx_disc(field, palette, m, x, y, 3.0, 1.0, 5, 3, 0); vfx_arcane_fx_disc(field, palette, m, x, y, 2.1, 1.0, 6, 3, 0); vfx_arcane_fx_disc(field, palette, m, x, y, 1.2, 1.0, 8, 4, 0); vfx_arcane_fx_glow(field, m, x, y, 24.0, 0.6) }
    if hit >= 0.0 && time - hit < 0.35 { let q = (time - hit) / 0.35; if q < 0.16 { let r = 9.0 * (1.0 - q / 0.16) + 1.5; vfx_arcane_fx_disc(field, palette, m, x, y, r + 1.5, 1.0, 5, 3, 0); vfx_arcane_fx_disc(field, palette, m, x, y, r, 1.0, 8, 4, 0) }; if q < 0.4 { let l = 15.0 * (1.0 - q / 0.4) + 3.0; for di in (-l).floor().to_int()..=(l).ceil().to_int() { let a = di.to_double().abs() / l; let idx = if a < 0.3 { 8 } else if a < 0.65 { 6 } else { 5 }; let (mt, st) = vfx_arcane_fx_role(idx); vfx_arcane_fx_dot(field, palette, m, x + di.to_double(), y, mt, st, 1.15 - a, 0); vfx_arcane_fx_dot(field, palette, m, x, y + di.to_double() * 0.7, mt, st, 1.15 - a, 0) } }; let (mt, st) = vfx_arcane_fx_role(if q < 0.3 { 8 } else { 6 }); vfx_arcane_fx_ring(field, palette, m, x, y, 3.0 + 18.0 * vfx_arcane_fx_out3(q), vfx_arcane_fx_max(1.0, 3.0 * (1.0 - q)), 1.2 - q, mt, st) }
  }
  if time < 0.55 { vfx_arcane_fx_sparkle(field, palette, m, 15.0, -24.0, 3.0 + 2.0 * @math.sin(time * 40.0), 6, 5, 0.45 * (1.0 - time / 0.55)) }
  for i in 0..<5 { let (x, y, hit, _, _) = heads[i]; if hit < 0.0 || time - hit > 0.7 { continue }; for j in 0..<23 { let life = 0.15 + vfx_arcane_fx_rnd(seed + 90, i * 23 + j, 1) * 0.3; let age = time - hit; if age >= life { continue }; let a = vfx_arcane_fx_rnd(seed + 90, i * 23 + j, 2) * vfx_arcane_fx_tau(); let sp = 80.0 + vfx_arcane_fx_rnd(seed + 90, i * 23 + j, 3) * 150.0; let f = (1.0 - @math.exp(-2.2 * age)) / 2.2; let px = x + @math.cos(a) * sp * f; let py = y + (@math.sin(a) * sp - 40.0) * f + 195.0 * age; let (mt, st) = vfx_arcane_fx_role(if j % 3 == 0 { 8 } else { 6 }); vfx_arcane_fx_dot(field, palette, m, px, py, mt, st, 1.0 - age / life, 15) } }
  vfx_arcane_fx_glow(field, m, 120.0, 60.0, 30.0, 0.5 * (1.0 - vfx_arcane_fx_smooth((time - 1.2) / 0.25)))
}
fn vfx_arcane_fx_v2(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let m = vfx_arcane_fx_map(136, 112, 68, 104); let d = 2.4; let ph = time / d; let cy = -52.0 + @math.sin(ph * vfx_arcane_fx_tau()) * 2.0; let lift = (cy + 52.0) / 2.0; let tau = vfx_arcane_fx_tau()
  vfx_arcane_fx_glow(field, m, 0.0, -1.0, 36.0, 0.26 - 0.04 * lift); for x in -20..=20 { let u = (x.to_double() + 0.5).abs() / 20.0; let (mt, st) = vfx_arcane_fx_role(if u < 0.3 { 6 } else { 5 }); vfx_arcane_fx_dot(field, palette, m, x.to_double(), 0.0, mt, st, (1.1 - u) * (0.9 - 0.15 * lift), 0) }; vfx_arcane_fx_glow(field, m, 0.0, cy, 60.0, 0.36)
  for near in [false, true] { if !near { vfx_arcane_fx_orb_ring(field, palette, m, 0.0, cy, 31.0, 0.24, 0.36 + 0.12 * @math.sin(ph * tau), 3, 2.0, ph, false); vfx_arcane_fx_orb_ring(field, palette, m, 0.0, cy, 27.0, 0.3, -0.55 + 0.12 * @math.sin(ph * tau + 1.0), 2, -3.0, ph, false) } }
  vfx_arcane_fx_shade(field, palette, m, -17.0, cy - 17.0, 17.0, cy + 17.0, fn(x, y) { let dd = (x * x + (y - cy) * (y - cy)).sqrt() / 17.0; if dd > 1.0 { (-1, 0, 0.0, 0) } else { let idx = if dd > 0.82 { 2 } else { 1 }; let (mt, st) = vfx_arcane_fx_role(idx); (mt, st, 0.32 + 0.5 * dd * dd, 0) } })
  for s0 in [0.0, 3.141592653589793, 1.5707963267948966, 4.71238898038469] { let main = s0 == 0.0 || s0 == 3.141592653589793; let mut u = 0.08; while u <= 0.85 { let a = ph * tau * 2.0 + s0 + u * 3.4; let r = u * 17.0 * 0.92; let fade = if u < 0.6 { 1.0 } else { 1.0 - (u - 0.6) / 0.25 }; if !main { let (mt, st) = vfx_arcane_fx_role(4); vfx_arcane_fx_dot(field, palette, m, @math.cos(a) * r, cy + @math.sin(a) * r, mt, st, fade * 0.8, 0) } else { let b = a - 0.16; let (em, es) = vfx_arcane_fx_role(if u < 0.4 { 6 } else { 5 }); let (bm, bs) = vfx_arcane_fx_role(if u < 0.3 { 8 } else if u < 0.55 { 6 } else { 5 }); vfx_arcane_fx_dot(field, palette, m, @math.cos(b) * r, cy + @math.sin(b) * r, em, es, fade, 0); vfx_arcane_fx_dot(field, palette, m, @math.cos(a) * r, cy + @math.sin(a) * r, bm, bs, fade, 0) }; u += 0.012 } }
  let pulse = 0.85 + 0.15 * @math.sin(ph * tau * 3.0); vfx_arcane_fx_disc(field, palette, m, 0.0, cy, 3.6 * pulse + 1.0, 1.0, 5, 3, 0); vfx_arcane_fx_disc(field, palette, m, 0.0, cy, 2.8 * pulse, 1.0, 6, 3, 0); vfx_arcane_fx_disc(field, palette, m, 0.0, cy, 1.7 * pulse, 1.0, 8, 4, 0)
  vfx_arcane_fx_ring(field, palette, m, 0.0, cy, 17.4, 1.0, 1.0, 5, 3); vfx_arcane_fx_ring(field, palette, m, 0.0, cy, 18.3, 1.0, 0.8, 2, 2); let mut a = 3.5; while a < 4.7 { let (mt, st) = vfx_arcane_fx_role(if a > 3.85 && a < 4.35 { 8 } else { 6 }); vfx_arcane_fx_dot(field, palette, m, @math.cos(a) * 14.6, cy + @math.sin(a) * 14.6, mt, st, 1.0, 0); a += 0.03 }; vfx_arcane_fx_disc(field, palette, m, -7.14, cy - 8.5, 1.3, 1.0, 8, 4, 0); vfx_arcane_fx_dot(field, palette, m, 8.84, cy + 9.35, 6, 3, 1.0, 0); vfx_arcane_fx_glow(field, m, 0.0, cy, 20.0, 0.26 * pulse); vfx_arcane_fx_glow_ring(field, m, 0.0, cy, 17.0, 6.0, 0.25)
  vfx_arcane_fx_orb_ring(field, palette, m, 0.0, cy, 31.0, 0.24, 0.36 + 0.12 * @math.sin(ph * tau), 3, 2.0, ph, true); vfx_arcane_fx_orb_ring(field, palette, m, 0.0, cy, 27.0, 0.3, -0.55 + 0.12 * @math.sin(ph * tau + 1.0), 2, -3.0, ph, true)
  for i in 0..<8 { let a = ((i.to_double() * 2.4 + seed.to_double()) % tau) + ph * tau * (if i % 2 == 1 { 1.0 } else { -1.0 }) * (1.0 + (i % 3).to_double()); let rr = 22.0 + ((i.to_double() * 0.37) % 1.0) * 12.0; let tilt = (((i.to_double() * 0.71) % 1.0) - 0.5) * 1.4; let z = @math.sin(a); for near in [false, true] { if (z > 0.0) != near { continue }; let x0 = @math.cos(a) * rr; let x = x0 * @math.cos(tilt); let y = cy + x0 * @math.sin(tilt) + z * rr * 0.28; let dir = if i % 2 == 1 { 1.0 } else { -1.0 }; let (mt, st) = vfx_arcane_fx_role(if near { 8 } else { 5 }); vfx_arcane_fx_dot(field, palette, m, x, y, mt, st, 1.0, 0); let (tm, ts) = vfx_arcane_fx_role(if near { 6 } else { 4 }); vfx_arcane_fx_dot(field, palette, m, x - dir, y, tm, ts, if near { 1.0 } else { 0.6 }, 0); if near { vfx_arcane_fx_dot(field, palette, m, x - 2.0 * dir, y, 4, 2, 0.6, 0); vfx_arcane_fx_glow(field, m, x, y, 5.0, 0.35) } } }
  for i in 0..<10 { let (age, _) = vfx_arcane_fx_cycle(time, d, seed * 3 + 1, i); let life = 0.6 + vfx_arcane_fx_rnd(seed * 3 + 1, i, 1) * 0.4; if age < life { let q = age / life; let a = vfx_arcane_fx_rnd(seed * 3 + 1, i, 2) * tau; let dd = 18.0 + q * (8.0 + vfx_arcane_fx_rnd(seed * 3 + 1, i, 3) * 10.0); let (mt, st) = vfx_arcane_fx_role(if vfx_arcane_fx_rnd(seed * 3 + 1, i, 4) < 0.5 { 6 } else { 5 }); vfx_arcane_fx_dot(field, palette, m, @math.cos(a) * dd, cy + @math.sin(a) * dd - q * 10.0, mt, st, 1.0 - q, 10) } }
  vfx_arcane_fx_sparkle(field, palette, m, -7.14, cy - 8.5, 1.5 + vfx_arcane_fx_max(0.0, @math.sin(ph * tau * 2.0)) * 2.0, 6, 5, 0.3)
}
fn vfx_arcane_fx_v3(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let m = vfx_arcane_fx_map(136, 96, 68, 80)
  let arrive = 0.48
  let (mask, min_x, min_y, max_x, max_y) = vfx_arcane_fx_mask(field)
  let cx = (min_x + max_x).to_double() * 0.5
  let cy = (min_y + max_y).to_double() * 0.55
  let height = (max_y - min_y + 1).to_double()
  if time < arrive { vfx_arcane_fx_clear_mask(field, mask) }
  let bk = (time - arrive + 0.03) / 0.5
  if bk >= 0.0 && bk < 1.0 {
    vfx_arcane_fx_band(field, palette, m, 0.0, 0.0, 4.0 + 30.0 * vfx_arcane_fx_out3(bk), 0.2, vfx_arcane_fx_max(1.0, 3.0 * (1.0 - bk)), 1.15 - bk, bk < 0.25, true, false)
  }
  vfx_arcane_fx_glow(field, m, 0.0, -1.0, 26.0, 0.3 * (if time < arrive { time / arrive } else { 1.0 - vfx_clamp((time - arrive) / 0.5, 0.0, 1.0) }))
  for i in 0..<230 {
    let t0 = vfx_arcane_fx_rnd(seed, i, 1) * 0.1
    let t1 = 0.26 + vfx_arcane_fx_rnd(seed, i, 2) * 0.12 - 0.02
    if time < t0 || time > t1 + 0.02 { continue }
    let k = vfx_clamp((time - t0) / (t1 - t0), 0.0, 1.0)
    let r = 1.0 - vfx_arcane_fx_out3(k)
    let a = vfx_arcane_fx_rnd(seed, i, 3) * vfx_arcane_fx_tau()
    let dd = 16.0 + vfx_arcane_fx_rnd(seed, i, 4) * 30.0
    let spin = (0.8 + vfx_arcane_fx_rnd(seed, i, 5)) * (if vfx_arcane_fx_rnd(seed, i, 6) < 0.5 { -1.0 } else { 1.0 }) * r * 1.2
    let ox = @math.cos(a) * dd
    let oy = @math.sin(a) * dd * 0.8 - 6.0
    let x = cx + ox * @math.cos(spin) - oy * @math.sin(spin)
    let y = vfx_arcane_fx_min(-1.0, cy + height * 0.55 + ox * @math.sin(spin) + oy * @math.cos(spin))
    let idx = if k > 0.75 { 8 } else { 3 + (vfx_arcane_fx_rnd(seed, i, 7) * 3.0).to_int() }
    let (mt, st) = vfx_arcane_fx_role(idx)
    vfx_arcane_fx_dot(field, palette, m, x - 80.0, y - 100.0, mt, st, vfx_arcane_fx_min(1.0, 0.35 + k * 2.0), 0)
    if k > 0.8 { vfx_arcane_fx_glow(field, m, x - 80.0, y - 100.0, 3.0, 0.3) }
  }
  if time >= 0.22 && time < 0.26 {
    let q = (time - 0.22) / 0.04
    vfx_arcane_fx_sparkle(field, palette, m, 0.0, cy - 100.0, 2.0 + 3.0 * q, 6, 5, 0.6)
  } else if time >= 0.26 && time < 0.36 {
    let q = vfx_arcane_fx_out3((time - 0.26) / 0.1)
    let hh = (height * 0.5 + 3.0) * q
    for y in (-hh - 2.0).floor().to_int()..=(hh + 2.0).ceil().to_int() {
      let hot = y.to_double().abs() < hh
      let (mt, st) = vfx_arcane_fx_role(if hot { 8 } else { 6 })
      vfx_arcane_fx_dot(field, palette, m, 0.0, cy - 100.0 + y.to_double(), mt, st, if hot { 1.0 } else { 0.7 }, 0)
    }
    vfx_arcane_fx_glow(field, m, 0.0, cy - 100.0, 30.0, 0.9)
  } else if time >= 0.36 && time < arrive {
    let q = vfx_arcane_fx_out3((time - 0.36) / 0.12)
    vfx_arcane_fx_squeeze(field, palette, mask, min_x, min_y, max_x, max_y, q, 8, 6, 1.0)
    vfx_arcane_fx_glow(field, m, 0.0, cy - 100.0, 36.0, 0.8)
  } else if time >= arrive && time < arrive + 0.42 {
    let k = 1.0 - (time - arrive) / 0.42
    if k > 0.86 { vfx_arcane_fx_squeeze(field, palette, mask, min_x, min_y, max_x, max_y, 1.0, 8, 6, 1.0) }
    for y in min_y..=max_y {
      for x in min_x..=max_x {
        if vfx_arcane_fx_mask_at(mask, field, x, y) {
          vfx_paint(field, palette, x, y, 6, 3, (k * k * 120.0).to_int())
        } else if (vfx_arcane_fx_mask_at(mask, field, x - 1, y) || vfx_arcane_fx_mask_at(mask, field, x + 1, y) || vfx_arcane_fx_mask_at(mask, field, x, y - 1) || vfx_arcane_fx_mask_at(mask, field, x, y + 1)) && vfx_arcane_fx_rnd((time * 30.0).to_int(), x * 17 + y, 1) < 0.85 * k {
          vfx_paint(field, palette, x, y, if k > 0.5 { 8 } else { 6 }, 4, 40)
        }
      }
    }
    vfx_arcane_fx_glow(field, m, 0.0, cy - 100.0, 34.0, 0.6 * k)
  }
  if time >= arrive && time < arrive + 0.2 {
    let q = (time - arrive) / 0.2
    vfx_arcane_fx_flare(field, palette, m, 0.0, cy - 104.0, 18.0 * @math.pow(1.0 - q, 1.5) + 2.0, 1.0 - q)
  }
  if bk >= 0.0 && bk < 1.0 {
    vfx_arcane_fx_band(field, palette, m, 0.0, 0.0, 4.0 + 30.0 * vfx_arcane_fx_out3(bk), 0.2, vfx_arcane_fx_max(1.0, 3.0 * (1.0 - bk)), 1.15 - bk, bk < 0.25, false, true)
  }
  for i in 0..<42 {
    let life = 0.4 + vfx_arcane_fx_rnd(seed + 50, i, 1) * 0.45
    let age = time - arrive
    if age < 0.0 || age >= life { continue }
    let a = vfx_arcane_fx_rnd(seed + 50, i, 2) * vfx_arcane_fx_tau()
    let sp = 35.0 + vfx_arcane_fx_rnd(seed + 50, i, 3) * 75.0
    let f = (1.0 - @math.exp(-1.6 * age)) / 1.6
    let x = cx + @math.cos(a) * sp * f
    let y = cy + @math.sin(a) * sp * 0.7 * f - 30.0 * age
    let (mt, st) = vfx_arcane_fx_role(if i % 3 == 0 { 8 } else { 6 })
    let light = (60.0 * (1.0 - age / life)).to_int()
    if vfx_hd_target() { vfx_paint_block_hd(field, palette, x.to_int(), y.to_int(), mt, st, light) } else { vfx_paint(field, palette, x.to_int(), y.to_int(), mt, st, light) }
  }
}
fn vfx_arcane_fx_v4(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let m = vfx_arcane_fx_map(136, 96, 68, 80); let out = 0.32; let pop = 0.52; let (mask, min_x, min_y, max_x, max_y) = vfx_arcane_fx_mask(field); let cx = (min_x + max_x).to_double() * 0.5; let cy = (min_y + max_y).to_double() * 0.55; let height = (max_y - min_y + 1).to_double(); if time >= out { vfx_arcane_fx_clear_mask(field, mask) }
  if time < out { let k = time / out; for y in min_y..=max_y { for x in min_x..=max_x { if vfx_arcane_fx_mask_at(mask, field, x, y) { vfx_paint(field, palette, x, y, 6, 3, (k * k * 110.0).to_int()) } else if (vfx_arcane_fx_mask_at(mask, field, x - 1, y) || vfx_arcane_fx_mask_at(mask, field, x + 1, y) || vfx_arcane_fx_mask_at(mask, field, x, y - 1) || vfx_arcane_fx_mask_at(mask, field, x, y + 1)) && vfx_arcane_fx_rnd((time * 30.0).to_int(), x * 17 + y, 2) < 0.25 + 0.65 * k { vfx_paint(field, palette, x, y, if k > 0.6 { 8 } else { 6 }, 4, 45) } } }; vfx_arcane_fx_glow(field, m, 0.0, cy - 100.0, 30.0, 0.5 * k) } else if time < out + 0.05 { vfx_arcane_fx_squeeze(field, palette, mask, min_x, min_y, max_x, max_y, 1.0, 8, 6, 1.0); vfx_arcane_fx_glow(field, m, 0.0, cy - 100.0, 40.0, 0.8) } else if time < out + 0.12 { let q = vfx_arcane_fx_in3((time - out - 0.05) / 0.07); vfx_arcane_fx_squeeze(field, palette, mask, min_x, min_y, max_x, max_y, 1.0 - q, 8, 6, 1.0); vfx_arcane_fx_glow(field, m, 0.0, cy - 100.0, 34.0, 0.8) } else if time < pop { let q = (time - out - 0.12) / 0.08; let hh = (height * 0.5 + 2.0) * (1.0 - q * q); for y in (-hh - 3.0).floor().to_int()..=(hh + 3.0).ceil().to_int() { let hot = y.to_double().abs() < hh; let (mt, st) = vfx_arcane_fx_role(if hot { 8 } else { 6 }); vfx_arcane_fx_dot(field, palette, m, 0.0, cy - 100.0 + y.to_double(), mt, st, if hot { 1.0 } else { 0.7 }, 0) }; vfx_arcane_fx_glow(field, m, 0.0, cy - 100.0, 30.0, 0.9) }
  if time > pop && time < pop + 0.6 { let k = 0.5 * (1.0 - (time - pop) / 0.6); for y in min_y..=max_y { for x in min_x..=max_x { if vfx_arcane_fx_mask_at(mask, field, x, y) { vfx_paint(field, palette, x, y, 4, 2, (k * 100.0).to_int()) } } } }
  if time >= pop && time < pop + 0.22 { let q = (time - pop) / 0.22; vfx_arcane_fx_flare(field, palette, m, 0.0, cy - 100.0, 22.0 * @math.pow(1.0 - q, 1.5) + 2.0, 1.0 - q); if q < 0.3 { vfx_arcane_fx_disc(field, palette, m, 0.0, cy - 100.0, 4.0 * (1.0 - q / 0.3) + 1.0, 1.0, 8, 4, 0) } }
  let bk = (time - pop) / 0.5; if bk >= 0.0 && bk < 1.0 { vfx_arcane_fx_band(field, palette, m, 0.0, 0.0, 4.0 + 30.0 * vfx_arcane_fx_out3(bk), 0.2, vfx_arcane_fx_max(1.0, 3.0 * (1.0 - bk)), 1.15 - bk, bk < 0.25, true, false); vfx_arcane_fx_band(field, palette, m, 0.0, 0.0, 4.0 + 30.0 * vfx_arcane_fx_out3(bk), 0.2, vfx_arcane_fx_max(1.0, 3.0 * (1.0 - bk)), 1.15 - bk, bk < 0.25, false, true) }; if time > pop && time < pop + 0.3 { vfx_arcane_fx_sparkle(field, palette, m, 0.0, cy - 101.0, 3.0, 6, 5, 0.3 * (1.0 - (time - pop) / 0.3)) }
  for i in 0..<142 { let life = 0.2 + vfx_arcane_fx_rnd(seed + 70, i, 1) * 0.75; let age = time - pop; if age < 0.0 || age >= life { continue }; let a = vfx_arcane_fx_rnd(seed + 70, i, 2) * vfx_arcane_fx_tau(); let sp = 20.0 + vfx_arcane_fx_rnd(seed + 70, i, 3) * 220.0; let f = (1.0 - @math.exp(-1.6 * age)) / 1.6; let x = cx + @math.cos(a) * sp * f; let y = cy - height * 0.45 + @math.sin(a) * sp * 0.8 * f - 20.0 * age; let (mt, st) = vfx_arcane_fx_role(if i % 4 == 0 { 8 } else { 6 }); let light = (50.0 * (1.0 - age / life)).to_int(); if vfx_hd_target() { vfx_paint_block_hd(field, palette, x.to_int(), y.to_int(), mt, st, light) } else { vfx_paint(field, palette, x.to_int(), y.to_int(), mt, st, light) } }
}