///| Nature recipes, part A: shared nearest-neighbour rasterizers, faceted
///| stones/spikes, leaves, gas, noise and ballistic helpers.
let vfx_nature_tau : Double = 6.283185307179586
priv struct VfxNatureLook {
  notches : FixedArray[(Double, Int32, Double)]
  strata : FixedArray[Double]
  slope : Double
  seed : Int32
}

fn vfx_nature_max(a : Double, b : Double) -> Double { if a > b { a } else { b } }
fn vfx_nature_min(a : Double, b : Double) -> Double { if a < b { a } else { b } }
fn vfx_nature_x(x : Double, sw : Int32, sh : Int32) -> Int32 { vfx_source_x(x, sw, sh) }
fn vfx_nature_y(y : Double, ground : Double, sw : Int32, sh : Int32) -> Int32 { vfx_source_y(y, ground, sw, sh) }
fn vfx_nature_line(field : CreatureField, palette : FixedArray[FixedArray[Int32]], x0 : Double, y0 : Double, x1 : Double, y1 : Double, sw : Int32, ground : Double, sh : Int32, material : Int32, stop : Int32, light : Int32) -> Unit {
  vfx_line(field, palette, vfx_nature_x(x0, sw, sh), vfx_nature_y(y0, ground, sw, sh), vfx_nature_x(x1, sw, sh), vfx_nature_y(y1, ground, sw, sh), material, stop, light)
}
fn vfx_nature_blend(field : CreatureField, palette : FixedArray[FixedArray[Int32]], x : Double, y : Double, sw : Int32, ground : Double, sh : Int32, coverage : Double, seed : Int32, material : Int32, stop : Int32, light : Int32) -> Unit {
  if coverage > 0.0 { vfx_paint_dither(field, palette, vfx_nature_x(x, sw, sh), vfx_nature_y(y, ground, sw, sh), material, stop, coverage, seed, light) }
}
fn vfx_nature_disc(field : CreatureField, palette : FixedArray[FixedArray[Int32]], cx : Double, cy : Double, rx : Double, ry : Double, sw : Int32, ground : Double, sh : Int32, coverage : Double, seed : Int32, material : Int32, stop : Int32) -> Unit {
  if rx <= 0.0 || ry <= 0.0 || coverage <= 0.0 { return }
  for y in ((cy - ry).floor().to_int())..=((cy + ry).ceil().to_int()){
    for x in ((cx - rx).floor().to_int())..=((cx + rx).ceil().to_int()){
      let dx = (x.to_double() + 0.5 - cx) / rx
      let dy = (y.to_double() + 0.5 - cy) / ry
      if dx * dx + dy * dy <= 1.0 && vfx_hash(x * 131 + y * 17, seed) <= coverage { vfx_paint(field, palette, vfx_nature_x(x.to_double(), sw, sh), vfx_nature_y(y.to_double(), ground, sw, sh), material, stop, 0) }
    }
  }}
fn vfx_nature_ring(field : CreatureField, palette : FixedArray[FixedArray[Int32]], cx : Double, cy : Double, rx : Double, ry : Double, width : Double, sw : Int32, ground : Double, sh : Int32, coverage : Double, seed : Int32, material : Int32, stop : Int32) -> Unit {
  if rx <= 0.0 || ry <= 0.0 { return }
  for y in ((cy - ry - width).floor().to_int())..=((cy + ry + width).ceil().to_int()){
    for x in ((cx - rx - width).floor().to_int())..=((cx + rx + width).ceil().to_int()){
      let dx = (x.to_double() + 0.5 - cx) / rx
      let dy = (y.to_double() + 0.5 - cy) / ry
      if ((dx * dx + dy * dy).sqrt() - 1.0).abs() * vfx_nature_max(rx, ry) <= width && vfx_hash(x * 131 + y * 17, seed) <= coverage { vfx_paint(field, palette, vfx_nature_x(x.to_double(), sw, sh), vfx_nature_y(y.to_double(), ground, sw, sh), material, stop, 0) }
    }
  }}
fn vfx_nature_glow(field : CreatureField, x : Double, y : Double, radius : Double, sw : Int32, ground : Double, sh : Int32, power : Int32) -> Unit {
  let scale = vfx_source_canonical_scale(sw, sh)
  vfx_light(field, vfx_nature_x(x, sw, sh), vfx_nature_y(y, ground, sw, sh), (radius.abs() * scale).round().to_int(), power)
}
fn vfx_nature_noise2(x : Double, y : Double, seed : Int32) -> Double {
  let ix = x.floor().to_int()
  let iy = y.floor().to_int()
  let fx = x - ix.to_double()
  let fy = y - iy.to_double()
  let ux = fx * fx * (3.0 - 2.0 * fx)
  let uy = fy * fy * (3.0 - 2.0 * fy)
  let a = vfx_hash(ix, iy * 131 + seed)
  let b = vfx_hash(ix + 1, iy * 131 + seed)
  let c = vfx_hash(ix, (iy + 1) * 131 + seed)
  let d = vfx_hash(ix + 1, (iy + 1) * 131 + seed)
  let top = a + (b - a) * ux
  let bottom = c + (d - c) * ux
  (top + (bottom - top) * uy) * 2.0 - 1.0
}
fn vfx_nature_tile(x : Double, y : Double, px : Int32, py : Int32, seed : Int32) -> Double {
  let wrap = fn(v : Int32, p : Int32) -> Int32 { if p <= 0 { v } else { ((v % p) + p) % p } }
  let ix = x.floor().to_int()
  let iy = y.floor().to_int()
  let fx = x - ix.to_double()
  let fy = y - iy.to_double()
  let ux = fx * fx * (3.0 - 2.0 * fx)
  let uy = fy * fy * (3.0 - 2.0 * fy)
  let a = vfx_hash(wrap(ix, px), wrap(iy, py) * 131 + seed)
  let b = vfx_hash(wrap(ix + 1, px), wrap(iy, py) * 131 + seed)
  let c = vfx_hash(wrap(ix, px), wrap(iy + 1, py) * 131 + seed)
  let d = vfx_hash(wrap(ix + 1, px), wrap(iy + 1, py) * 131 + seed)
  let top = a + (b - a) * ux
  let bottom = c + (d - c) * ux
  (top + (bottom - top) * uy) * 2.0 - 1.0
}
fn vfx_nature_smooth(a : Double, b : Double, x : Double) -> Double { vfx_smooth((x - a) / (b - a)) }
fn vfx_nature_out_cubic(x : Double) -> Double { let t = vfx_clamp(x, 0.0, 1.0); 1.0 - @math.pow(1.0 - t, 3.0) }
fn vfx_nature_in_cubic(x : Double) -> Double { let t = vfx_clamp(x, 0.0, 1.0); t * t * t }
fn vfx_nature_out_back(x : Double, s : Double) -> Double { let t = vfx_clamp(x, 0.0, 1.0); if t <= 0.0 { 0.0 } else if t >= 1.0 { 1.0 } else { 1.0 + (s + 1.0) * @math.pow(t - 1.0, 3.0) + s * (t - 1.0) * (t - 1.0) } }
fn vfx_nature_travel(v : Double, g : Double, drag : Double, age : Double) -> Double { if drag <= 0.0 { v * age + 0.5 * g * age * age } else { (g / drag) * age + ((v - g / drag) * (1.0 - @math.exp(-drag * age))) / drag } }
fn vfx_nature_fly_x(x : Double, vx : Double, _g : Double, drag : Double, age : Double) -> Double { x + vx * vfx_nature_travel(1.0, 0.0, drag, age) }
fn vfx_nature_fly_y(y : Double, vy : Double, g : Double, drag : Double, age : Double) -> Double { y + vfx_nature_travel(vy, g, drag, age) }

fn vfx_nature_leaf(field : CreatureField, palette : FixedArray[FixedArray[Int32]], x : Double, y : Double, len : Double, wid : Double, ang : Double, flip : Double, sw : Int32, ground : Double, sh : Int32, dark : Int32, shade : Int32, body : Int32, light : Int32, coverage : Double, seed : Int32) -> Unit {
  if len < 0.5 { return }
  let ca = @math.cos(ang)
  let sa = @math.sin(ang)
  let sq = @math.cos(flip)
  let w = vfx_nature_max(0.55, sq.abs() * wid)
  let under = sq < 0.0
  let r = (len * 0.5 + 2.0).ceil().to_int()
  let inside = fn(i : Int32, j : Int32) -> Int32 {
    let u = (i.to_double() + 0.5) * ca + (j.to_double() + 0.5) * sa + len * 0.5
    let v = -(i.to_double() + 0.5) * sa + (j.to_double() + 0.5) * ca
    if u < 0.0 || u > len { 0 } else { let half = w * @math.pow(@math.sin(3.141592653589793 * u / len), 0.75); if v.abs() <= half { if v < 0.0 { 1 } else { 2 } } else { 0 } }
  }
  for j in (-r)..=r{
    for i in (-r)..=r{
      let s = inside(i, j)
      let px = vfx_nature_x(x + i.to_double(), sw, sh)
      let py = vfx_nature_y(y + j.to_double(), ground, sw, sh)
      if s == 0 {
        if inside(i - 1, j) + inside(i + 1, j) + inside(i, j - 1) + inside(i, j + 1) > 0 { vfx_paint_dither(field, palette, px, py, dark, 0, coverage, seed + i * 17 + j, 0) }
      } else {
        let u = (i.to_double() + 0.5) * ca + (j.to_double() + 0.5) * sa + len * 0.5
        let v = -(i.to_double() + 0.5) * sa + (j.to_double() + 0.5) * ca
        let rib = v.abs() < 0.5 && u > len * 0.12 && u < len * 0.88 && w > 1.2
        let mat = if rib { shade } else if (s == 1) != under { light } else { body }
        vfx_paint_dither(field, palette, px, py, mat, if mat == light { 3 } else { 2 }, coverage, seed + i * 17 + j, 0)
      }
    }
  }
  vfx_nature_blend(field, palette, x - ca * (len * 0.5 + 1.0), y - sa * (len * 0.5 + 1.0), sw, ground, sh, coverage, seed + 3, shade, 2, 0)}

fn vfx_nature_stone(seed : Int32, count : Int32) -> FixedArray[(Double, Double)] {
  let n = if count < 5 { 5 } else if count > 8 { 8 } else { count }
  let a0 = vfx_hash(seed, 11) * vfx_nature_tau
  let squash = 0.7 + vfx_hash(seed, 12) * 0.3
  let pts = FixedArray::make(n, (0.0, 0.0))
  for i in 0..<n{
    let a = a0 + (i.to_double() + (vfx_hash(seed, i * 31 + 13) - 0.5) * 0.56) * vfx_nature_tau / n.to_double()
    let r = 0.72 + vfx_hash(seed, i * 31 + 14) * 0.4
    pts[i] = (@math.cos(a) * r, @math.sin(a) * r * squash)
  }
  pts}
fn vfx_nature_in_poly(pts : FixedArray[(Double, Double)], x : Double, y : Double) -> Bool {
  let mut inside = false
  let mut j = pts.length() - 1
  for i in 0..<(pts.length()){
    let (xi, yi) = pts[i]
    let (xj, yj) = pts[j]
    if (yi > y) != (yj > y) && x < (xj - xi) * (y - yi) / (yj - yi) + xi { inside = !inside }
    j = i
  }
  inside}
fn vfx_nature_rock(field : CreatureField, palette : FixedArray[FixedArray[Int32]], x : Double, y : Double, size : Double, angle : Double, pts : FixedArray[(Double, Double)], sw : Int32, ground : Double, sh : Int32, coverage : Double, seed : Int32, white : Bool) -> Unit {
  if size < 0.5 || coverage <= 0.0 { return }
  if size < 1.4 {
    vfx_nature_blend(field, palette, x, y, sw, ground, sh, coverage, seed, 3, 3, 0)
    vfx_nature_blend(field, palette, x + 1.0, y, sw, ground, sh, coverage, seed + 1, 2, 2, 0)
    return
  }
  let ca = @math.cos(angle)
  let sa = @math.sin(angle)
  let verts = FixedArray::make(pts.length(), (0.0, 0.0))
  for i in 0..<(pts.length()){ let (u, v) = pts[i]; verts[i] = ((u * ca - v * sa) * size, (u * sa + v * ca) * size) }
  let x0 = (x - size * 1.25 - 1.0).floor().to_int()
  let y0 = (y - size * 1.25 - 1.0).floor().to_int()
  let n = (size * 2.5 + 3.0).ceil().to_int()
  let at = fn(i : Int32, j : Int32) -> Bool { i >= 0 && j >= 0 && i < n && j < n && vfx_nature_in_poly(verts, (x0 + i).to_double() + 0.5 - x, (y0 + j).to_double() + 0.5 - y) }
  for j in -1..=n{
    for i in -1..=n{
      let px = x0 + i
      let py = y0 + j
      let inside = at(i, j)
      let edge = !inside && (at(i - 1, j) || at(i + 1, j) || at(i, j - 1) || at(i, j + 1))
      if !inside && !edge { continue }
      let mut stop = 0
      if inside && !white {
        let dx = px.to_double() + 0.5 - x
        let dy = py.to_double() + 0.5 - y
        let q = vfx_hash(px, py * 31 + seed)
        stop = if edge { if dx - dy * 0.8 < 0.0 { 4 } else { 1 } } else if q < 0.18 { 1 } else if dx < 0.0 && dy < 0.0 { 4 } else if dx + dy > 0.0 { 2 } else { 3 }
      }
      vfx_nature_blend(field, palette, px.to_double(), py.to_double(), sw, ground, sh, coverage, seed + i * 17 + j, 3, if white { 4 } else { stop }, 0)
    }
  }}

fn vfx_nature_look(seed : Int32) -> VfxNatureLook {
  let nc = 3 + (vfx_hash(seed, 21) * 3.0).floor().to_int()
  let ns = 2 + (vfx_hash(seed, 22) * 3.0).floor().to_int()
  let notches = FixedArray::make(nc, (0.0, 0, 0.0))
  let strata = FixedArray::make(ns, 0.0)
  for i in 0..<nc{ notches[i] = (0.1 + vfx_hash(seed, i * 31 + 23) * 0.7, if vfx_hash(seed, i * 31 + 24) < 0.5 { -1 } else { 1 }, 0.8 + vfx_hash(seed, i * 31 + 25)) }
  for i in 0..<ns{ strata[i] = 0.12 + vfx_hash(seed, i * 31 + 26) * 0.68 }
  { notches: notches, strata: strata, slope: (vfx_hash(seed, 27) - 0.5) * 0.5, seed: 1 + (vfx_hash(seed, 28) * 9999.0).floor().to_int() }}
fn vfx_nature_spike_half(look : VfxNatureLook, u : Double, side : Int32, w : Double) -> Double {
  let mut v = w * 0.5 * @math.pow(vfx_nature_max(0.0, 1.0 - u), 0.85) + 0.3
  for n in look.notches { let (nu, ns, nd) = n; if ns == side && u > nu && u < nu + 0.07 { v -= nd * (1.0 - u * 0.5) } }
  vfx_nature_max(0.0, v)
}
fn vfx_nature_spike(field : CreatureField, palette : FixedArray[FixedArray[Int32]], x : Double, base : Double, h : Double, w : Double, lean : Double, look : VfxNatureLook, sw : Int32, ground : Double, sh : Int32, coverage : Double, seed : Int32, half : Int32, clip : Double, floor_y : Double, cracks : FixedArray[(Double, Double)], crack : Double, heat : Double, white : Bool, glint : Double) -> Unit {
  if h < 1.5 || coverage <= 0.0 { return }
  let inside = fn(px : Int32, py : Int32) -> Bool {
    let fx = px.to_double() + 0.5
    let fy = py.to_double() + 0.5
    let u = (base - fy) / h
    if u < 0.0 || u > 1.0 || fy > floor_y { return false }
    if clip < 1.0 && u > clip + (vfx_hash(px, 77) - 0.5) * 0.07 { return false }
    let l = x + lean * u - vfx_nature_spike_half(look, u, -1, w)
    let r = x + lean * u + vfx_nature_spike_half(look, u, 1, w)
    if fx < l || fx > r { return false }
    if half == 0 { true } else { let q = (fx - l) / vfx_nature_max(0.5, r - l) * 2.0 - 1.0; if half < 0 { q < -0.18 } else { q >= -0.18 } }
  }
  let x0 = (x - w * 0.5 - lean.abs() - 2.0).floor().to_int()
  let x1 = (x + w * 0.5 + lean.abs() + 2.0).ceil().to_int()
  for py in (base - h - 1.0).floor().to_int()..=(base).ceil().to_int() {
    for px in x0..=x1 {
      if !inside(px, py) {
        if inside(px - 1, py) || inside(px + 1, py) || inside(px, py + 1) || inside(px, py - 1) { vfx_nature_blend(field, palette, px.to_double(), py.to_double(), sw, ground, sh, coverage, seed + px * 17 + py, 0, 0, 0) }
        continue
      }
      if white { vfx_nature_blend(field, palette, px.to_double(), py.to_double(), sw, ground, sh, coverage, seed + px * 17 + py, 5, 4, 80); continue }
      let u = (base - (py.to_double() + 0.5)) / h
      let c = x + lean * u
      let l = c - vfx_nature_spike_half(look, u, -1, w)
      let r = c + vfx_nature_spike_half(look, u, 1, w)
      let fx = px.to_double() + 0.5
      let q = (fx - l) / vfx_nature_max(0.5, r - l) * 2.0 - 1.0
      let mut stop = if u > 0.93 { if q < 0.1 { 4 } else { 3 } } else if q < -0.18 { if fx - l < 1.0 { 4 } else { 3 } } else { if r - fx < 1.0 { 1 } else { 2 } }
      for st in look.strata { if (u * h - st * h - look.slope * (fx - c)).abs() < 0.5 && stop > 0 { stop -= 1 } }
      let fleck = vfx_hash(px * 7 + 3, py * 13 + 5 + look.seed)
      if fleck < 0.035 { stop = if q < -0.18 { 4 } else if stop > 0 { stop - 1 } else { 0 } } else if fleck > 0.965 && stop > 0 { stop -= 1 }
      if glint >= 0.0 && q < -0.08 { let g = (u - glint).abs(); if g < 0.035 { stop = 4 } else if g < 0.07 && stop < 4 { stop = 3 } }
      vfx_nature_blend(field, palette, px.to_double(), py.to_double(), sw, ground, sh, coverage, seed + px * 17 + py, 3, stop, if stop == 4 { 25 } else { 0 })
    }
  }
  if crack > 0.0 {
    let m = vfx_nature_max(1.0, (cracks.length().to_double() * crack).floor()).to_int()
    for k in 1..<m {
      let (u0, v0) = cracks[k - 1]
      let (u1, v1) = cracks[k]
      if u1 > clip { continue }
      let ax = x + lean * u0 + v0 * vfx_nature_spike_half(look, u0, if v0 < 0.0 { -1 } else { 1 }, w)
      let ay = base - u0 * h
      let bx = x + lean * u1 + v1 * vfx_nature_spike_half(look, u1, if v1 < 0.0 { -1 } else { 1 }, w)
      let by = base - u1 * h
      if !inside(ax.floor().to_int(), ay.floor().to_int()) || !inside(bx.floor().to_int(), by.floor().to_int()) { continue }
      vfx_nature_line(field, palette, ax, ay, bx, by, sw, ground, sh, 0, 0, 0)
      if heat > 0.05 { vfx_nature_line(field, palette, ax + 1.0, ay, bx + 1.0, by, sw, ground, sh, 3, if heat > 0.7 { 4 } else if heat > 0.4 { 3 } else { 2 }, 40) }
    }
  }
}

fn vfx_nature_gas(field : CreatureField, palette : FixedArray[FixedArray[Int32]], x : Double, y : Double, r : Double, alpha : Double, sw : Int32, ground : Double, sh : Int32, seed : Int32, belly : Int32, body : Int32, cap : Int32, hi : Int32) -> Unit {
  if alpha < 0.02 || r < 0.6 { return }
  vfx_nature_disc(field, palette, x + r * 0.06, y + r * 0.28, r * 0.9, r * 0.9, sw, ground, sh, alpha * 0.55, seed, belly, 1)
  vfx_nature_disc(field, palette, x, y, r, r, sw, ground, sh, alpha * 0.45, seed + 1, body, 2)
  vfx_nature_disc(field, palette, x + r * 0.03, y - r * 0.02, r * 0.76, r * 0.76, sw, ground, sh, alpha * 0.5, seed + 2, body, 2)
  vfx_nature_disc(field, palette, x - r * 0.2, y - r * 0.34, r * 0.52, r * 0.52, sw, ground, sh, alpha * 0.45, seed + 3, cap, 3)
  if hi >= 0 { vfx_nature_disc(field, palette, x - r * 0.3, y - r * 0.55, r * 0.26, r * 0.26, sw, ground, sh, alpha * 0.32, seed + 4, hi, 4) }
}
fn vfx_nature_band(field : CreatureField, palette : FixedArray[FixedArray[Int32]], x : Double, y : Double, radius : Double, sy : Double, width : Double, coverage : Double, sw : Int32, ground : Double, sh : Int32, seed : Int32, near : Bool, hot : Bool) -> Unit {
  for py in (y - radius * sy - width).floor().to_int()..=(y + radius * sy + width).ceil().to_int() {
    for px in (x - radius - width).floor().to_int()..=(x + radius + width).ceil().to_int() {
      let dx = (px.to_double() + 0.5 - x) / radius
      let dy = (py.to_double() + 0.5 - y) / vfx_nature_max(0.01, radius * sy)
      let d = (dx * dx + dy * dy).sqrt()
      if (d - 1.0).abs() * radius > width || (@math.sin(@math.atan2(dy, dx)) >= 0.0) != near { continue }
      let mat = if hot && vfx_hash(px, py * 31 + seed) < 0.35 { 5 } else if d > 0.92 { 4 } else { 3 }
      vfx_nature_blend(field, palette, px.to_double(), py.to_double(), sw, ground, sh, coverage, seed + px * 17 + py, mat, 4, 0)
    }
  }
}
fn vfx_nature_particle(field : CreatureField, palette : FixedArray[FixedArray[Int32]], x : Double, y : Double, vx : Double, vy : Double, age : Double, gravity : Double, drag : Double, size : Int32, sw : Int32, ground : Double, sh : Int32, material : Int32, stop : Int32, seed : Int32) -> Unit {
  let px = vfx_nature_fly_x(x, vx, gravity, drag, age)
  let py = vfx_nature_fly_y(y, vy, gravity, drag, age)
  if size <= 1 { vfx_paint(field, palette, vfx_nature_x(px, sw, sh), vfx_nature_y(py, ground, sw, sh), material, stop, 0) }
  else { vfx_polygon(field, palette, FixedArray::from_array([vfx_nature_x(px, sw, sh), vfx_nature_y(py - size.to_double(), ground, sw, sh), vfx_nature_x(px + size.to_double(), sw, sh), vfx_nature_y(py, ground, sw, sh), vfx_nature_x(px, sw, sh), vfx_nature_y(py + size.to_double(), ground, sw, sh), vfx_nature_x(px - size.to_double(), sw, sh), vfx_nature_y(py, ground, sw, sh)]), material, stop, 0) }
  let _ = seed
}

///|
fn vfx_fx_nature(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, phase : Double, seed : Int32, variant : Int32) -> Unit {
  let v = if variant < 0 { 0 } else { variant % 13 }
  if v == 0 { vfx_nature_acid(field, palette, time, phase, seed) }
  else if v == 1 { vfx_nature_boulder(field, palette, time, phase, seed) }
  else if v == 2 { vfx_nature_earth_spike(field, palette, time, phase, seed) }
  else if v == 3 { vfx_nature_healing(field, palette, time, phase, seed) }
  else if v == 4 { vfx_nature_leaf_storm(field, palette, time, phase, seed) }
  else if v == 5 { vfx_nature_poison_cloud(field, palette, time, phase, seed) }
  else if v == 6 { vfx_nature_quake(field, palette, time, phase, seed) }
  else if v == 7 { vfx_nature_roots(field, palette, time, phase, seed) }
  else if v == 8 { vfx_nature_spores(field, palette, time, phase, seed) }
  else if v == 9 { vfx_nature_thorns(field, palette, time, phase, seed) }
  else if v == 10 { vfx_nature_tornado(field, palette, time, phase, seed) }
  else if v == 11 { vfx_nature_puddle(field, palette, time, phase, seed) }
  else { vfx_nature_vine(field, palette, time, phase, seed) }
}
