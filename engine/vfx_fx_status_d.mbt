///| Status recipes, part D: sleep, slowed and stunned.
fn vfx_status_z_at(i : Int32, u : Double) -> (Double, Double, Int32, Double) {
  let side = if i % 2 == 1 { 1.0 } else { 0.6 }
  let x0 = 24.0 * 0.78
  let x = x0 + 13.0 * side * u + 2.5 * @math.sin(vfx_status_tau * 1.1 * u + i.to_double() * 2.1)
  let y = 7.0 - 32.0 * (1.0 - @math.pow(1.0 - u, 1.35))
  let size = if u < 0.18 { 0 } else if u < 0.42 { 1 } else if u < 0.68 { 2 } else { 3 }
  (x, y, size, vfx_clamp(u / 0.06, 0.0, 1.0))
}

fn vfx_status_sleep(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let sw = 60
  let sh = 82
  let ground = 74.0
  vfx_scene_backdrop(field, palette, seed, 10, vfx_status_y(0.0, ground, sw, sh))
  vfx_status_actor(field, palette, sw, ground, sh, 3)
  for eye in [(13, 3), (15, 3)] {
    for dy in 0..<2 { vfx_paint(field, palette, vfx_status_x((eye.0 - 12).to_double(), sw, sh), vfx_status_y((eye.1 + dy - 38).to_double(), ground, sw, sh), 2, 2, 0) }
    let y = vfx_status_y((eye.1 + 1 - 38).to_double(), ground, sw, sh)
    for x in eye.0..=(eye.0 + 1) { vfx_paint(field, palette, vfx_status_x((x - 12).to_double(), sw, sh), y, 0, 0, 0) }
    vfx_paint(field, palette, vfx_status_x((eye.0 - 13).to_double(), sw, sh), y - 1, 0, 0, 0)
    vfx_paint(field, palette, vfx_status_x((eye.0 + 1 - 12).to_double(), sw, sh), y - 1, 0, 0, 0)
  }
  let breath = 0.5 + 0.5 * @math.sin(time / 2.4 * vfx_status_tau * 2.0)
  vfx_status_glow(field, 0.0, -28.0, 24.0, sw, ground, sh, ((0.1 + 0.1 * breath) * 255.0).to_int())
  for i in 0..<5 {
    let u = vfx_wrap(time / 2.4 + vfx_hash(i, seed + 6))
    let x = 24.0 * (0.3 + vfx_hash(i, seed + 7) * 0.8) - 12.0 + @math.sin(u * vfx_status_tau + vfx_hash(i, seed + 8) * vfx_status_tau) * 3.0
    let y = -6.0 + vfx_hash(i, seed + 9) * 14.0 - u * 10.0
    let rad = (3.0 + vfx_hash(i, seed + 10) * 2.0) * (0.8 + 0.4 * u)
    vfx_status_glow(field, x, y, rad * 2.4, sw, ground, sh, (0.1 * @math.sin(3.141592653589793 * u) * 255.0).to_int())
  }
  for i in 0..<14 {
    let life = 1.2 + vfx_hash(i, seed + 4) * 0.8
    let age = vfx_wrap(time / 2.4 + vfx_hash(i, seed + 5)) * life
    if age > life { continue }
    let x = 24.0 * (0.4 + vfx_hash(i, seed + 11) * 0.7) - 12.0 + @math.sin(age * 2.0 + vfx_hash(i, seed + 12) * vfx_status_tau) * 2.0
    let y = vfx_hash(i, seed + 13) * 10.0 - age * (10.0 + vfx_hash(i, seed + 14) * 8.0)
    let u = age / life
    let tw = @math.sin(3.141592653589793 * u) * (0.6 + 0.4 * @math.sin(age * 9.0 + vfx_hash(i, seed + 15) * vfx_status_tau))
    if tw < 0.15 { continue }
    vfx_paint(field, palette, vfx_status_x(x, sw, sh), vfx_status_y(y, ground, sw, sh), if tw > 0.6 { 5 } else { 4 }, 4, 40)
    if tw > 0.7 && vfx_hash(i, seed + 16) < 0.4 { vfx_status_line(field, palette, x - 1.0, y, x + 1.0, y, sw, ground, sh, 4, 3, 0) }
  }
  let zs = FixedArray::from_array([
    FixedArray::from_array(["#####", "...#.", "..#..", ".#...", "#####"]),
    FixedArray::from_array(["#######", ".....#.", "....#..", "...#...", "..#....", ".#.....", "#######"]),
    FixedArray::from_array([".#######.", "#########", "......##.", ".....##..", "....##...", "...##....", "..##.....", "#########", ".#######."]),
    FixedArray::from_array([".#########.", "###########", ".......###.", "......###..", ".....###...", "....###....", "...###.....", "..###......", ".###.......", "###########", ".#########."]),
  ])
  for i in [2, 1, 0] {
    let u = vfx_wrap((time - i.to_double() * 0.8) / 2.4)
    let z = vfx_status_z_at(i, u)
    if u > 0.9 {
      let k = (u - 0.9) / 0.1
      for j in 0..<7 {
        let an = j.to_double() / 7.0 * vfx_status_tau + i.to_double()
        let d = 3.0 + 6.0 * k.sqrt()
        vfx_status_blend(field, palette, z.0 + @math.cos(an) * d, z.1 + @math.sin(an) * d * 0.8, sw, ground, sh, 1.2 - k, seed + i + j, if j % 2 == 1 { 4 } else { 5 }, 3, 0)
      }
    } else {
      for j in 1..<7 {
        if j % 2 == 0 || u - j.to_double() * 0.025 < 0.05 { continue }
        let q = vfx_status_z_at(i, vfx_status_max(0.0, u - j.to_double() * 0.025))
        vfx_status_blend(field, palette, q.0 - 1.0, q.1 + 4.0 + q.2.to_double(), sw, ground, sh, (1.0 - j.to_double() / 7.0) * 0.9, seed + i + j, 2, 2, 0)
      }
      let old = u > 0.78
      vfx_status_icon_rows(field, palette, zs[z.2], 1, 7, z.0, z.1, sw, ground, sh, if old { 1 } else { 2 }, z.3, seed + i)
      if !old { vfx_paint(field, palette, vfx_status_x(z.0 - 2.0 - z.2.to_double(), sw, sh), vfx_status_y(z.1 - 2.0 - z.2.to_double() * 0.8, ground, sw, sh), 4, 4, 60) }
      vfx_status_glow(field, z.0, z.1, 7.0 + z.2.to_double() * 3.0, sw, ground, sh, (((if old { 0.12 } else { 0.26 }) * z.3) * 255.0).to_int())
    }
  }}

fn vfx_status_slowed_hand(time : Double) -> (Double, Double) {
  let step = 0.6
  let k = (time / step).floor().to_int()
  let ph = (time - k.to_double() * step) / step
  let base = -1.5707963267948966 + k.to_double() * vfx_status_tau / 4.0
  if ph < 0.62 { (base, 0.0) }
  else if ph < 0.72 { (base - 0.1 * @math.sin((ph - 0.62) / 0.1 * 3.141592653589793 * 0.5), 0.0) }
  else {
    let s = (ph - 0.72) / 0.28
    let snap = vfx_status_out_back(vfx_clamp(s / 0.35, 0.0, 1.0), 2.2)
    let wob = @math.exp(-s * 6.0) * @math.sin(s * 22.0) * 0.05
    (base - 0.1 * (1.0 - vfx_clamp(s / 0.2, 0.0, 1.0)) + vfx_status_tau / 4.0 * snap + wob, @math.exp(-s * 5.0))
  }
}

fn vfx_status_slowed(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let sw = 64
  let sh = 76
  let ground = 68.0
  vfx_scene_backdrop(field, palette, seed, 11, vfx_status_y(0.0, ground, sw, sh))
  let h = vfx_status_slowed_hand(time)
  let after = @math.exp(-(vfx_wrap((time - 0.432) / 0.6) * 0.6) * 4.0)
  let fl = vfx_status_max(h.1, after)
  let cx = 0.0
  let cy = -35.0
  let r = 18.0
  vfx_status_disc(field, palette, cx, cy, r - 1.0, r - 1.0, sw, ground, sh, 0.2, seed, 1, 2)
  vfx_status_disc(field, palette, cx - r * 0.25, cy - r * 0.3, r * 0.5, r * 0.5, sw, ground, sh, 0.08, seed + 1, 3, 3)
  vfx_status_ring(field, palette, cx, cy, r + 1.0, r + 1.0, 1.0, sw, ground, sh, 1.0, seed + 2, 0, 0)
  vfx_status_ring(field, palette, cx, cy, r, r, 2.0, sw, ground, sh, 1.0, seed + 3, 3, 3)
  vfx_status_ring(field, palette, cx, cy, r - 3.5, r - 3.5, 1.0, sw, ground, sh, 0.6, seed + 4, 2, 2)
  for i in 0..<60 {
    if i % 5 == 0 { continue }
    let a = i.to_double() / 60.0 * vfx_status_tau
    vfx_paint(field, palette, vfx_status_x(@math.cos(a) * (r - 2.6), sw, sh), vfx_status_y(cy + @math.sin(a) * (r - 2.6), ground, sw, sh), 3, 3, 0)
  }
  for i in 0..<12 {
    let a = i.to_double() / 12.0 * vfx_status_tau
    let big = i % 3 == 0
    let r0 = r - 2.5
    let r1 = r - (if big { 6.0 } else { 4.5 })
    vfx_status_line(field, palette, cx + @math.cos(a) * r0, cy + @math.sin(a) * r0, cx + @math.cos(a) * r1, cy + @math.sin(a) * r1, sw, ground, sh, 3, if big { 4 } else { 3 }, 0)
  }
  let ha = -1.5707963267948966 + 2.2 + h.1 * @math.sin(time * 60.0) * 0.06
  vfx_status_line(field, palette, cx, cy, cx + @math.cos(ha) * r * 0.5, cy + @math.sin(ha) * r * 0.5, sw, ground, sh, 3, 3, 0)
  let tx = cx + @math.cos(h.0) * (r - 4.0)
  let ty = cy + @math.sin(h.0) * (r - 4.0)
  vfx_status_line(field, palette, cx, cy, tx, ty, sw, ground, sh, 4, 4, 70)
  vfx_disc(field, palette, vfx_status_x(cx, sw, sh), vfx_status_y(cy, ground, sw, sh), 2.0, 1.0, seed, 4, 4)
  vfx_paint(field, palette, vfx_status_x(cx, sw, sh), vfx_status_y(cy, ground, sw, sh), 0, 1, 0)
  vfx_status_glow(field, cx, cy, r + 8.0, sw, ground, sh, ((0.14 + 0.2 * fl) * 255.0).to_int())
  if fl > 0.02 {
    let s = 1.0 - fl
    vfx_status_ring(field, palette, cx, cy, r + 2.0 + 10.0 * s, r + 2.0 + 10.0 * s, 1.0, sw, ground, sh, fl, seed + 5, 3, 3)
  }
  if after > 0.05 { vfx_status_actor_outline(field, palette, sw, ground, sh, -1 - (2.0 * after).round().to_int(), 3, 3, 0.55 * after, seed + 6) }
  vfx_status_actor(field, palette, sw, ground, sh, 3)
  vfx_status_body(field, palette, sw, ground, sh, fn(_mx : Int32, _my : Int32, x : Int32, y : Int32) -> Unit { vfx_paint_dither(field, palette, x, y, 3, 3, 0.08 + 0.12 * fl, seed + _mx * 17 + _my, 0) })
  for i in 0..<6 {
    let life = 1.6 + vfx_hash(i, seed + 3) * 0.6
    let age = vfx_wrap(time / 2.4 + vfx_hash(i, seed + 4)) * life
    if age > life { continue }
    let side = if vfx_hash(i, seed + 5) < 0.5 { -1.0 } else { 1.0 }
    let x = side * (10.0 + vfx_hash(i, seed + 6) * 7.0)
    let y0 = 6.0 + vfx_hash(i, seed + 7) * 16.0
    let v0 = 18.0 + vfx_hash(i, seed + 8) * 12.0
    let y_at = fn(g : Double) -> Double { y0 + v0 * (1.0 - @math.exp(-1.1 * g)) / 1.1 + 4.0 * g }
    let y = y_at(age)
    if y < -1.0 {
      if age > 0.22 { vfx_paint(field, palette, vfx_status_x(x, sw, sh), vfx_status_y(y_at(age - 0.22), ground, sw, sh), 3, 3, 0) }
      let yy = vfx_status_y(y, ground, sw, sh)
      vfx_paint(field, palette, vfx_status_x(x, sw, sh), yy - 1, 3, 3, 20)
      vfx_paint(field, palette, vfx_status_x(x, sw, sh), yy, 4, 4, 30)
      vfx_paint(field, palette, vfx_status_x(x, sw, sh), yy + 1, 3, 3, 0)
      vfx_paint(field, palette, vfx_status_x(x - 1.0, sw, sh), yy + 1, 3, 2, 0)
      vfx_paint(field, palette, vfx_status_x(x - 1.0, sw, sh), yy, 4, 4, 20)
    } else {
      let mut g = age
      while g > 0.0 && y_at(g) >= -1.0 { g -= 0.02 }
      let s = vfx_clamp((age - g) / 0.9, 0.0, 1.0)
      if s < 1.0 {
        let rx = 1.0 + 7.0 * s.sqrt()
        for sd in [-1, 1] { vfx_status_line(field, palette, x + sd.to_double() * rx, -0.5, x + sd.to_double() * (rx - 1.5), -0.5, sw, ground, sh, 3, if s < 0.3 { 4 } else { 3 }, 0) }
        vfx_status_glow(field, x, -1.0, 4.0 + rx, sw, ground, sh, (0.12 * (1.0 - s) * 255.0).to_int())
      }
    }
  }}

fn vfx_status_star_shape(u : Double, v : Double) -> Bool {
  let a = @math.atan2(v, u) + 3.141592653589793 * 0.5
  let d = (u * u + v * v).sqrt()
  let seg = vfx_status_tau / 5.0
  let k = 1.0 - (vfx_wrap(a / seg + 0.5) - 0.5).abs() / 0.5
  d <= 1.0 - (1.0 - 0.44) * @math.pow(k, 0.8)
}

fn vfx_status_bird_inside(up : Bool, flip : Bool, dx : Int32, dy : Int32) -> Bool {
  let x = if flip { -dx } else { dx }
  if x == 3 && dy == -2 { return true }
  if (x == 5 || x == 4) && dy == -1 { return true }
  let mut wing = false
  if up {
    for p in [(-1, -1), (-1, -2), (-2, -2), (-2, -3), (-3, -3), (-3, -4)] { if p.0 == x && p.1 == dy { wing = true } }
  } else {
    for p in [(-1, 1), (-1, 2), (-2, 2), (-2, 3), (0, 1)] { if p.0 == x && p.1 == dy { wing = true } }
  }
  let xx = x.to_double() + 0.5
  let yy = dy.to_double() + 0.5
  wing || (xx / 3.3) * (xx / 3.3) + ((yy - 0.6) / 1.9) * ((yy - 0.6) / 1.9) <= 1.0 || (xx - 2.8) * (xx - 2.8) + (yy + 1.2) * (yy + 1.2) <= 1.7 * 1.7 || (x == -4 && (dy == -1 || dy == 0)) || (x == -5 && dy == -1)
}

fn vfx_status_stunned_ring(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, ground : Double, sw : Int32, sh : Int32, seed : Int32, back : Bool) -> Unit {
  let star7 = FixedArray::from_array(["...#...", "..###..", "#######", ".#####.", "..###..", ".##.##.", ".#...#."])
  for i in 0..<5 {
    let th = vfx_status_tau * (2.0 * time / 2.0 + i.to_double() / 5.0)
    let sn = @math.sin(th)
    let near = sn >= 0.0
    if near == back { continue }
    let depth = 0.5 + 0.5 * sn
    let x = @math.cos(th) * 24.0 * 0.62
    let y = -36.0 + sn * 4.5
    if i % 2 == 1 {
      let up = (time * 8.0 + i.to_double() * 0.5).floor().to_int() % 2 == 0
      let bob = @math.sin(time / 2.0 * vfx_status_tau * 4.0 + i.to_double()) * 0.7
      vfx_status_icon_shape(field, palette, fn(dx : Int32, dy : Int32) -> Bool { vfx_status_bird_inside(up, near, dx, dy) }, 7, x, y - 3.0 + bob, sw, ground, sh, 3, 1.0, seed + i)
      vfx_paint(field, palette, vfx_status_x(x + (if near { -3.0 } else { 3.0 }), sw, sh), vfx_status_y(y - 5.0 + bob, ground, sw, sh), 2, 2, 0)
    } else {
      let spin = time / 2.0 * vfx_status_tau * 3.0 + i.to_double()
      let inside = fn(dx : Int32, dy : Int32) -> Bool {
        let ca = @math.cos(spin)
        let sa = @math.sin(spin)
        let u = (dx.to_double() * ca + dy.to_double() * sa) / (4.0 + 0.8 * depth)
        let v = (-dx.to_double() * sa + dy.to_double() * ca) / (4.0 + 0.8 * depth)
        vfx_status_star_shape(u, v)
      }
      if depth > 0.55 { vfx_status_icon_shape(field, palette, inside, 7, x, y - 1.0, sw, ground, sh, 3, 1.0, seed + i) }
      else { vfx_status_icon_rows(field, palette, star7, 1, 5, x, y - 1.0, sw, ground, sh, 3, 1.0, seed + i) }
      vfx_paint(field, palette, vfx_status_x(x, sw, sh), vfx_status_y(y - 1.0, ground, sw, sh), 4, 4, 60)
      vfx_status_glow(field, x, y - 1.0, 11.0, sw, ground, sh, ((0.24 + 0.3 * depth) * 255.0).to_int())
    }
    if i % 2 == 0 {
      for k in 1..=12 {
        let th2 = th - k.to_double() * 0.085
        if ( @math.sin(th2) >= 0.0) == back || vfx_hash(i, k * 37 + (time / 2.0 * 2.0 + k.to_double() * 0.37).floor().to_int() * 9) < 0.25 { continue }
        let xx = @math.cos(th2) * 24.0 * 0.62
        let yy = -37.0 + @math.sin(th2) * 4.5
        vfx_status_blend(field, palette, xx, yy, sw, ground, sh, 1.1 - k.to_double() / 13.0, seed + i + k, 3, if k < 4 { 4 } else if k < 8 { 3 } else { 2 }, 0)
      }
    }
  }
}

fn vfx_status_stunned(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let sw = 60
  let sh = 64
  let ground = 56.0
  vfx_scene_backdrop(field, palette, seed, 12, vfx_status_y(0.0, ground, sw, sh))
  vfx_status_stunned_ring(field, palette, time, ground, sw, sh, seed, true)
  vfx_status_actor(field, palette, sw, ground, sh, 3)
  vfx_status_stunned_ring(field, palette, time, ground, sw, sh, seed, false)
  for i in 0..<14 {
    let life = 0.25 + vfx_hash(i, seed + 3) * 0.25
    let age = vfx_wrap(time / 2.0 + vfx_hash(i, seed + 4)) * life
    if age > life { continue }
    let th = vfx_hash(i, seed + 5) * vfx_status_tau
    let x = @math.cos(th) * 24.0 * (0.45 + vfx_hash(i, seed + 6) * 0.5)
    let y = -37.0 + @math.sin(th) * 7.0 - vfx_hash(i, seed + 7) * 9.0
    let u = age / life
    let arm = ((1.0 + vfx_hash(i, seed + 8) * 1.6) * @math.sin(3.141592653589793 * u)).round().to_int()
    if arm < 1 { vfx_paint(field, palette, vfx_status_x(x, sw, sh), vfx_status_y(y, ground, sw, sh), 4, 4, 30) }
    else { vfx_status_line(field, palette, x - arm.to_double(), y, x + arm.to_double(), y, sw, ground, sh, 3, 3, 0); vfx_status_line(field, palette, x, y - arm.to_double(), x, y + arm.to_double(), sw, ground, sh, 3, 3, 0) }
  }
  vfx_status_glow(field, 0.0, -37.0, 26.0, sw, ground, sh, 33)
}
