///| Deterministic aftermath layers for Thunderclap and Zap hit.
///| Pure frame functions keep the one-shots reproducible without shared particle state.

///|
priv struct VfxLightningFern {
  xs : Array[Double]
  ys : Array[Double]
  ds : Array[Double]
  width : Double
}

///|
fn vfx_lightning_aftermath_smoke_flight(
  x : Double,
  y : Double,
  vx : Double,
  vy : Double,
  born : Double,
  time : Double,
  big : Bool,
  phase : Double,
) -> (Double, Double) {
  let mut xx = x
  let mut yy = y
  let mut vvx = vx
  let mut vvy = vy
  let mut s = 0.0
  while s < time - born {
    let h = if 1.0 / 120.0 < time - born - s { 1.0 / 120.0 } else { time - born - s }
    vvy -= (if big { 23.0 } else { 16.0 }) * h
    vvx += @math.sin((born + s) * 1.3 + phase) * 8.0 * h
    vvx -= vvx * 1.6 * h
    vvy -= vvy * 1.2 * h
    xx += vvx * h
    yy += vvy * h
    s += h
  }
  (xx, yy)
}

///|
fn vfx_lightning_aftermath_smoke(
  field : CreatureField,
  palette : FixedArray[FixedArray[Int32]],
  v : VfxLightningView,
  x : Double,
  y : Double,
  size : Double,
  u : Double,
  big : Bool,
  seed : Int32,
  index : Int32,
) -> Unit {
  let k = 1.0 - u
  let r = size * (0.65 + (if 1.0 < u * 2.5 { 1.0 } else { u * 2.5 }) * 0.45 + u * (if big { 0.5 } else { 0.4 }))
  let a = (if 1.0 < u * 12.0 { 1.0 } else { u * 12.0 }) * (if 1.0 < k * 2.4 { 1.0 } else { k * 2.4 }) * (if big { 0.7 } else { 0.58 })
  if a <= 0.01 { return }
  let ci = vfx_lightning_clamp_i(index - (u * 3.0).floor().to_int(), 0, 4)
  vfx_lightning_disc(field, palette, v, x, y, r, a * 0.45, seed, 0, ci, 5, 0)
  vfx_lightning_disc(field, palette, v, x + r * 0.05, y + r * 0.06, r * 0.74, a * 0.62, seed + 1, 0, ci, 5, 0)
  if u < 0.5 {
    vfx_lightning_disc(field, palette, v, x - r * 0.22, y - r * 0.3, r * 0.5, a * 0.4 * (1.0 - u * 2.0), seed + 2, 0, vfx_lightning_clamp_i(ci + 1, 0, 4), 5, 0)
  }
}

///|
fn vfx_lightning_thunderclap_ring(
  field : CreatureField,
  palette : FixedArray[FixedArray[Int32]],
  v : VfxLightningView,
  time : Double,
  clap : Double,
  near : Bool,
  seed : Int32,
) -> Unit {
  let u = (time - clap) / 0.5
  if u <= 0.0 || u >= 1.0 { return }
  let tau = 6.283185307179586
  let fr = 8.0 + 96.0 * vfx_lightning_out_cubic(u)
  let th = if 2.0 > 16.0 * (1.0 - u) { 2.0 } else { 16.0 * (1.0 - u) }
  let m = (fr * tau * 1.2).ceil().to_int()
  for i in (0)..<(m) {
    let ang = i.to_double() * tau / m.to_double()
    if (@math.sin(ang) >= 0.0) != near { continue }
    let mut o = th
    while o >= 0.0 {
      let q = o / th
      let ci = if q < 0.15 { if u < 0.15 { 7 } else { 6 } } else if q < 0.4 { 5 } else if q < 0.7 { 4 } else { 2 }
      vfx_lightning_dot(field, palette, v, @math.cos(ang) * (fr - o), 0.5 + @math.sin(ang) * (fr - o) * 0.18, 0, ci, 8, 1.25 - u, seed + i, 25)
      o -= 0.5
    }
  }
}

///|
fn vfx_lightning_thunderclap_back(
  field : CreatureField,
  palette : FixedArray[FixedArray[Int32]],
  v : VfxLightningView,
  time : Double,
  clap : Double,
  cy : Double,
  bolts : Array[(Double, Double, Double, Bool)],
  seed : Int32,
) -> Unit {
  for b in bolts {
    let (x1, _y1, t0, down) = b
    if !down || time < t0 { continue }
    let heat = @math.pow(vfx_clamp(1.0 - (time - t0) / 1.1, 0.0, 1.0), 1.3)
    let fade = 1.0 - vfx_lightning_smooth(1.4, 1.85, time)
    vfx_lightning_scorch(field, palette, v, x1, 0.0, 9.0, heat, fade)
  }
  vfx_lightning_thunderclap_ring(field, palette, v, time, clap, false, seed)
  for i in (0)..<(8) {
    let born = clap + 0.05 + 0.15 * vfx_lightning_rand(i, seed + 101, 1)
    let life = 0.8 + 0.5 * vfx_lightning_rand(i, seed + 101, 2)
    let age = time - born
    if age < 0.0 || age >= life { continue }
    let x0 = vfx_lightning_rand(i, seed + 101, 3) * 16.0 - 8.0
    let y0 = cy + vfx_lightning_rand(i, seed + 101, 4) * 12.0 - 6.0
    let vx = vfx_lightning_rand(i, seed + 101, 5) * 50.0 - 25.0
    let vy = -(10.0 + 20.0 * vfx_lightning_rand(i, seed + 101, 6))
    let size = 4.0 + 3.0 * vfx_lightning_rand(i, seed + 101, 7)
    let phase = vfx_lightning_rand(i, seed + 101, 8) * 100.0
    let (x, y) = vfx_lightning_aftermath_smoke_flight(x0, y0, vx, vy, born, time, false, phase)
    vfx_lightning_aftermath_smoke(field, palette, v, x, y, size, age / life, false, seed + i, 3)
  }
  for side in [-1.0, 1.0] {
    let salt = if side < 0.0 { 0 } else { 1000 }
    // 70 smoke emissions per side per second across the 0.5 s ring front.
    for j in (0)..<(35) {
      let born = clap + (j.to_double() + 0.5) / 70.0
      let life = 0.6 + 0.5 * vfx_lightning_rand(j, seed + 110 + salt, 1)
      let age = time - born
      if age < 0.0 || age >= life { continue }
      let u = vfx_clamp((born - clap) / 0.5, 0.0, 1.0)
      let fr = 8.0 + 96.0 * vfx_lightning_out_cubic(u)
      let x0 = side * fr + vfx_lightning_rand(j, seed + 110 + salt, 2) * 6.0 - 3.0
      let y0 = -(1.0 + 3.0 * vfx_lightning_rand(j, seed + 110 + salt, 3))
      let vx = side * (10.0 + 30.0 * vfx_lightning_rand(j, seed + 110 + salt, 4))
      let vy = -(5.0 + 15.0 * vfx_lightning_rand(j, seed + 110 + salt, 5))
      let size = (3.0 + 3.0 * vfx_lightning_rand(j, seed + 110 + salt, 6)) * (1.0 - 0.4 * fr / 104.0)
      let phase = vfx_lightning_rand(j, seed + 110 + salt, 7) * 100.0
      let (x, y) = vfx_lightning_aftermath_smoke_flight(x0, y0, vx, vy, born, time, true, phase)
      vfx_lightning_aftermath_smoke(field, palette, v, x, y, size, age / life, true, seed + j, 3)
    }
  }
}

///|
fn vfx_lightning_aftermath_grit_flight(
  x : Double,
  y : Double,
  vx : Double,
  vy : Double,
  age : Double,
  seed : Int32,
) -> (Double, Double, Double) {
  let mut xx = x
  let mut yy = y
  let mut vvx = vx
  let mut vvy = vy
  let mut rest = -1.0
  let mut bounces = 0
  let mut s = 0.0
  while s < age {
    let h = if 1.0 / 120.0 < age - s { 1.0 / 120.0 } else { age - s }
    vvy += 950.0 * h
    vvx -= vvx * 0.8 * h
    xx += vvx * h
    let ny = yy + vvy * h
    if vvy > 0.0 && yy <= 0.0 && ny >= 0.0 {
      let chance = vfx_lightning_rand(seed, bounces, 83)
      if vvy > 130.0 && chance < 0.4 {
        let jitter = vfx_lightning_rand(seed, bounces, 89)
        vvy = -vvy * 0.25
        vvx = vvx * 0.5 + jitter * 20.0 - 10.0
        yy = -0.25
        bounces += 1
      } else {
        vvx = 0.0
        vvy = 0.0
        yy = -0.25
        rest = s + h
      }
    } else {
      yy = ny
    }
    s += h
    if rest >= 0.0 { break }
  }
  (xx, yy, rest)
}

///|
fn vfx_lightning_aftermath_grit(
  field : CreatureField,
  palette : FixedArray[FixedArray[Int32]],
  v : VfxLightningView,
  x : Double,
  y : Double,
  pick : Int32,
  size : Int32,
  seed : Int32,
) -> Unit {
  let (material, index) = if pick == 0 { (1, 2) } else if pick == 1 { (0, 1) } else { (0, 0) }
  vfx_lightning_dot(field, palette, v, x, y, material, index, 5, 1.0, seed, 0)
  if size >= 2 {
    vfx_lightning_dot(field, palette, v, x + 1.0, y, material, index, 5, 1.0, seed + 1, 0)
    vfx_lightning_dot(field, palette, v, x, y + 1.0, material, vfx_lightning_clamp_i(index - 1, 0, 4), 5, 1.0, seed + 2, 0)
    vfx_lightning_dot(field, palette, v, x + 1.0, y + 1.0, material, vfx_lightning_clamp_i(index - 2, 0, 4), 5, 1.0, seed + 3, 0)
  }
}

///|
fn vfx_lightning_thunderclap_front(
  field : CreatureField,
  palette : FixedArray[FixedArray[Int32]],
  v : VfxLightningView,
  time : Double,
  clap : Double,
  seed : Int32,
) -> Unit {
  for side in [-1.0, 1.0] {
    let salt = if side < 0.0 { 0 } else { 1000 }
    // 50 grit emissions per side per second across the 0.5 s ring front.
    for j in (0)..<(25) {
      let born = clap + (j.to_double() + 0.5) / 50.0
      let life = 0.8 + 0.5 * vfx_lightning_rand(j, seed + 120 + salt, 1)
      let age = time - born
      if age < 0.0 || age >= life * 0.875 { continue }
      let u = vfx_clamp((born - clap) / 0.5, 0.0, 1.0)
      let fr = 8.0 + 96.0 * vfx_lightning_out_cubic(u)
      let vx = side * (10.0 + 50.0 * vfx_lightning_rand(j, seed + 120 + salt, 2))
      let vy = -(60.0 + 120.0 * vfx_lightning_rand(j, seed + 120 + salt, 3))
      let (x, y, rest) = vfx_lightning_aftermath_grit_flight(side * fr, -1.0, vx, vy, age, seed + j + salt)
      if rest >= 0.0 && age - rest >= 0.5 { continue }
      let pick = (vfx_lightning_rand(j, seed + 120 + salt, 4) * 3.0).floor().to_int()
      let size = if vfx_lightning_rand(j, seed + 120 + salt, 5) < 0.3 { 2 } else { 1 }
      vfx_lightning_aftermath_grit(field, palette, v, x, y, pick, size, seed + j)
    }
  }
}

///|
fn vfx_lightning_fern_branch(
  seed : Int32,
  x : Double,
  y : Double,
  angle : Double,
  len : Double,
  width : Double,
  start_d : Double,
  depth : Int32,
) -> (Array[VfxLightningFern], Int32) {
  let xs : Array[Double] = [x]
  let ys : Array[Double] = [y]
  let ds : Array[Double] = [start_d]
  let children : Array[VfxLightningFern] = []
  let mut xx = x
  let mut yy = y
  let mut a = angle
  let mut d = 0.0
  let mut distance = start_d
  let mut s = seed
  let (sign, s0) = vfx_lightning_next(s)
  s = s0
  let mut side = if sign < 0.5 { -1.0 } else { 1.0 }
  while d < len {
    let step_start = d
    let (turn, s1) = vfx_lightning_range(s, -0.3, 0.3)
    s = s1
    a += turn
    xx += @math.cos(a) * 1.4
    yy += @math.sin(a) * 1.4
    d += 1.4
    distance += 1.4
    xs.push(xx)
    ys.push(yy)
    ds.push(distance)
    if depth < 2 && step_start > 2.0 {
      let (chance, s2) = vfx_lightning_next(s)
      s = s2
      if chance < 0.24 {
        side = -side
        let (spread, s3) = vfx_lightning_range(s, 0.55, 1.05)
        s = s3
        let (fraction, s4) = vfx_lightning_range(s, 0.3, 0.55)
        s = s4
        let (child, s5) = vfx_lightning_fern_branch(s, xx, yy, a + side * spread, (len - step_start) * fraction, width * 0.6, distance, depth + 1)
        s = s5
        for p in child { children.push(p) }
      }
    }
  }
  children.push({ xs, ys, ds, width })
  (children, s)
}

///|
fn vfx_lightning_zap_fern(seed : Int32) -> Array[VfxLightningFern] {
  let tree : Array[VfxLightningFern] = []
  let mut s = seed
  for i in (0)..<(6) {
    let base = i.to_double() * 6.283185307179586 / 6.0
    let (angle, s1) = vfx_lightning_range(s, base - 0.35, base + 0.35)
    s = s1
    let (len, s2) = vfx_lightning_range(s, 18.0, 32.0)
    s = s2
    let (branches, s3) = vfx_lightning_fern_branch(s, 0.0, 0.0, angle, len, 1.0, 0.0, 0)
    s = s3
    for p in branches { tree.push(p) }
  }
  tree
}

///|
fn vfx_lightning_fern_segment(
  v : VfxLightningView,
  x0 : Double,
  y0 : Double,
  x1 : Double,
  y1 : Double,
  index : Int32,
  stops : FixedArray[Int32],
) -> Unit {
  let stop = vfx_lightning_stop(index, 8)
  let (ax, ay) = if vfx_hd_target() {
    (
      vfx_lightning_round((x0.floor().to_int() + v.ox).to_double() * VFX_WIDTH.to_double() / v.sw.to_double()),
      vfx_lightning_round((y0.floor().to_int() + v.oy).to_double() * VFX_HEIGHT.to_double() / v.sh.to_double())
    )
  } else {
    vfx_lightning_xy(v, x0, y0)
  }
  let (bx, by) = if vfx_hd_target() {
    (
      vfx_lightning_round((x1.floor().to_int() + v.ox).to_double() * VFX_WIDTH.to_double() / v.sw.to_double()),
      vfx_lightning_round((y1.floor().to_int() + v.oy).to_double() * VFX_HEIGHT.to_double() / v.sh.to_double())
    )
  } else {
    vfx_lightning_xy(v, x1, y1)
  }
  let dx = bx - ax
  let dy = by - ay
  let steps = if dx.abs() > dy.abs() { dx.abs() } else { dy.abs() }
  let denominator = if steps == 0 { 1 } else { steps }
  for i in (0)..=(steps) {
    let x = ax + (dx.to_double() * i.to_double() / denominator.to_double()).to_int()
    let y = ay + (dy.to_double() * i.to_double() / denominator.to_double()).to_int()
    if x < 0 || y < 0 || x >= VFX_WIDTH || y >= VFX_HEIGHT { continue }
    stops[y * VFX_WIDTH + x] = stop
  }
}

///|
fn vfx_lightning_fern_flush(
  field : CreatureField,
  palette : FixedArray[FixedArray[Int32]],
  stops : FixedArray[Int32],
  fade : Double,
  seed : Int32,
) -> Unit {
  for y in (0)..<(VFX_HEIGHT) {
    for x in (0)..<(VFX_WIDTH) {
      let stop = stops[y * VFX_WIDTH + x]
      if stop < 0 { continue }
      if vfx_hd_target() {
        vfx_paint_dither_block_hd(field, palette, x, y, 0, stop, fade, 0)
      } else {
        vfx_paint_dither(field, palette, x, y, 0, stop, fade, seed + y * VFX_WIDTH + x, 0)
      }
    }
  }
}

///|
fn vfx_lightning_zap_burn(
  field : CreatureField,
  palette : FixedArray[FixedArray[Int32]],
  v : VfxLightningView,
  time : Double,
  seed : Int32,
) -> Unit {
  if time < 0.05 { return }
  let cool = vfx_lightning_smooth(0.45, 0.85, time)
  let fade = 1.0 - vfx_lightning_smooth(0.78, 0.88, time)
  if fade <= 0.0 { return }
  let tree = vfx_lightning_zap_fern(seed)
  // Later segments overwrite earlier stops; one flush prevents stacked fade.
  let stops = FixedArray::make(VFX_WIDTH * VFX_HEIGHT, -1)
  for br in tree {
    let mut i = 1
    while i < br.xs.length() {
      let d = br.ds[i]
      let age = time - 0.05 - d / 260.0
      if age < 0.0 { break }
      let k = @math.exp(-age / 0.22) - cool * 0.3
      let ci = if k > 0.75 { 7 } else if k > 0.45 { 6 } else if k > 0.25 { 5 } else if k > 0.1 { 4 } else if k > -0.05 { 2 } else { 1 }
      vfx_lightning_fern_segment(v, br.xs[i - 1], br.ys[i - 1], br.xs[i], br.ys[i], ci, stops)
      if br.width >= 1.0 && d < 9.0 {
        vfx_lightning_fern_segment(v, br.xs[i - 1] + 1.0, br.ys[i - 1], br.xs[i] + 1.0, br.ys[i], if k > 0.45 { 5 } else { 2 }, stops)
      }
      if i % 4 == 0 && k > 0.0 {
        let (sx, sy) = vfx_lightning_xy(v, br.xs[i], br.ys[i])
        vfx_light(field, sx, sy, 5, (35.0 * k * fade).to_int())
      }
      i += 1
    }
  }
  vfx_lightning_fern_flush(field, palette, stops, fade, seed)
}
