///| Nature recipes, part B: acid splash, boulder and earth spike.
fn vfx_nature_acid(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let sw = 184
  let sh = 116
  let ground = 100.0
  vfx_scene_backdrop(field, palette, seed, 0, vfx_nature_y(0.0, ground, sw, sh))
  let hit = 0.3
  let spread = vfx_nature_out_cubic(vfx_clamp((time - hit) / 0.4, 0.0, 1.0))
  let pw = 30.0 * spread * 1.02
  let pit_d = 5.0 * vfx_nature_out_cubic(vfx_clamp((time - hit) / 1.1, 0.0, 1.0))
  let level = if time < hit { 0.0 } else { -1.6 + 6.6 * vfx_nature_in_cubic(vfx_nature_smooth(0.7, 2.2, time)) }
  let width = fn() -> Double { if level <= 0.0 { pw } else { pw * (vfx_nature_max(0.0, 1.0 - (level / vfx_nature_max(0.1, pit_d)) * (level / vfx_nature_max(0.1, pit_d)))).sqrt() } }
  let depth = fn(x : Double) -> Double { let w = width(); let d = x.abs() / vfx_nature_max(1.0, w); if d >= 1.0 { -1.0 } else { pit_d * (1.0 - d * d).sqrt() + (vfx_hash(x.round().to_int(), seed + 5) - 0.5) * 0.9 } }
  let heat = vfx_nature_smooth(hit, hit + 0.3, time) * (1.0 - vfx_nature_smooth(1.9, 2.45, time))
  let fade = 1.0 - vfx_nature_smooth(2.2, 2.72, time)
  let crown_r = 4.0 + 11.0 * vfx_nature_out_cubic(vfx_clamp((time - hit) / 0.16, 0.0, 1.0))
  let crown_h = 5.0 * @math.sin(3.141592653589793 * vfx_clamp((time - hit) / 0.26, 0.0, 1.0))
  let spike_k = @math.sin(3.141592653589793 * @math.pow(vfx_clamp((time - hit - 0.015) / 0.26, 0.0, 1.0), 0.6))
  for group in 0..<3{
    let count = if group == 0 { 26 } else if group == 1 { 13 } else { 30 }
    for i in 0..<count{
      let born = if group == 0 { hit } else if group == 1 { hit + 0.09 } else { hit + 0.15 + vfx_hash(i, seed + 90) * 1.65 }
      let age = time - born
      let life = if group == 2 { 0.25 + vfx_hash(i, seed + 91) * 0.35 } else { 1.2 }
      if age < 0.0 || age > life { continue }
      let x0 = if group == 0 { (vfx_hash(i, seed + 10) - 0.5) * 6.0 } else if group == 1 { @math.cos(i.to_double() / 13.0 * vfx_nature_tau) * crown_r * (0.85 + vfx_hash(i, seed + 11) * 0.27) } else { (vfx_hash(i, seed + 12) - 0.5) * width() * 1.7 }
      let y0 = if group == 0 { -2.0 } else if group == 1 { -crown_h * (0.75 + 0.25 * @math.sin(i.to_double() / 13.0 * vfx_nature_tau).abs()) - 1.0 } else { -2.0 }
      let an = if group == 0 { -1.5707963267948966 + (vfx_hash(i, seed + 13) - 0.5) * 2.7 } else if group == 1 { i.to_double() / 13.0 * vfx_nature_tau } else { -1.5707963267948966 + (vfx_hash(i, seed + 14) - 0.5) * 2.4 }
      let sp = if group == 0 { 60.0 + vfx_hash(i, seed + 15) * 190.0 } else if group == 1 { 50.0 + vfx_hash(i, seed + 16) * 80.0 } else { 50.0 + vfx_hash(i, seed + 17) * 60.0 }
      let size = if vfx_hash(i, seed + 18) < 0.3 { 2.0 } else { 1.0 }
      let drag = 0.6 / size
      let x = vfx_nature_fly_x(x0, @math.cos(an) * sp, 0.0, drag, age)
      let y = vfx_nature_fly_y(y0, @math.sin(an) * sp, 950.0, drag, age)
      if y < 0.5 {
        let tail = vfx_nature_min(5.0, 0.5 + (sp * sp + 900.0 * 900.0 * age * age).sqrt() * 0.012)
        vfx_nature_line(field, palette, x - @math.cos(an) * tail, y - @math.sin(an) * tail, x, y, sw, ground, sh, 3, 2, 0)
        vfx_paint(field, palette, vfx_nature_x(x, sw, sh), vfx_nature_y(y, ground, sw, sh), 4, 4, 40)
        if size > 1.0 { vfx_paint(field, palette, vfx_nature_x(x + 1.0, sw, sh), vfx_nature_y(y, ground, sw, sh), 3, 2, 0) }
      } else {
        let land_age = (-( @math.sin(an) * sp - 950.0 / drag) + ((@math.sin(an) * sp - 950.0 / drag) * (@math.sin(an) * sp - 950.0 / drag) + 1900.0 * (0.5 - y0)).sqrt()) / 950.0
        let lx = vfx_nature_fly_x(x0, @math.cos(an) * sp, 0.0, drag, land_age)
        let stain_age = age - land_age
        if stain_age >= 0.0 && stain_age < 1.8 {
          let w = size * 0.8 + vfx_hash(i, seed + 19) * 1.2
          let k = (1.0 - vfx_nature_smooth(1.0, 1.8, stain_age)) * fade
          for xx in ((lx - w).floor().to_int())..=((lx + w).ceil().to_int()){ vfx_nature_blend(field, palette, xx.to_double(), 0.0, sw, ground, sh, k, seed + i + xx, if (xx.to_double() - lx).abs() < w * 0.5 { 0 } else { 1 }, if stain_age < 0.5 { 2 } else { 1 }, 0) }
        }
      }
    }
  }
  if time >= hit && pw > 1.0 {
    for x in ((-pw - 1.0).floor().to_int())..=((pw + 1.0).ceil().to_int()){
      let dp = depth(x.to_double() + 0.5)
      if dp < 0.0 { continue }
      let bottom = dp.round().to_int().max(0)
      let edge = (x.to_double() + 0.5).abs() / pw > 0.88
      for y in 0..=bottom{ vfx_nature_blend(field, palette, x.to_double(), y.to_double(), sw, ground, sh, fade, seed + x * 17 + y, 0, 0, 0) }
      vfx_nature_blend(field, palette, x.to_double(), (bottom + 1).to_double(), sw, ground, sh, fade * 0.8, seed + x, if heat > 0.5 { 4 } else if heat > 0.15 { 2 } else { 0 }, if heat > 0.5 { 3 } else { 1 }, 0)
      if edge { vfx_nature_blend(field, palette, x.to_double(), -1.0, sw, ground, sh, fade, seed + x + 1, if heat > 0.4 { 5 } else if heat > 0.1 { 4 } else { 0 }, 4, 0) }
      if time < 2.2 {
        let d = (x.to_double() + 0.5).abs() / pw
        let dome = if level < 0.0 { (level * (1.0 - d * d).max(0.0)).sqrt() * level } else { level.round() }
        let n = vfx_nature_noise2(x.to_double() * 0.25 - time * 2.4, 3.0, seed) + vfx_nature_noise2(x.to_double() * 0.1 + time * 1.4, 5.0, seed) * 0.6
        let dome_i = dome.round().to_int()
        for y in dome_i..=bottom {
          let mat = if y == dome_i { if n > 0.7 { 5 } else { 4 } } else if y == dome_i + 1 { if n > 0.2 { 4 } else { 3 } } else if y >= bottom { 2 } else { 3 }
          vfx_paint(field, palette, vfx_nature_x(x.to_double(), sw, sh), vfx_nature_y(y.to_double(), ground, sw, sh), mat, if y == dome_i { 4 } else { 2 }, if y == dome_i { 30 } else { 0 })
        }
      }
    }
    vfx_nature_glow(field, 0.0, -6.0, pw * 1.4 + 10.0, sw, ground, sh, (0.3 * heat * (0.85 + 0.15 * @math.sin(time * 9.0)) * 255.0).to_int())
  }
  if time < hit {
    let y = -62.0 + 60.0 * time + 475.0 * time * time
    let v = 60.0 + 950.0 * time
    let st = 1.0 + v * 0.0022
    let rx = 2.6 / st.sqrt()
    let ry = 2.8 * st
    vfx_nature_disc(field, palette, 0.0, y, rx, ry, sw, ground, sh, 1.0, seed, 3, 3)
    vfx_nature_disc(field, palette, -rx * 0.25, y - ry * 0.25, rx * 0.55, ry * 0.55, sw, ground, sh, 1.0, seed + 1, 4, 4)
    for i in 1..=3{ vfx_nature_blend(field, palette, 0.0, y - ry - 2.0 - i.to_double() * 4.0, sw, ground, sh, 1.0 - i.to_double() * 0.25, seed + i, 3, 3, 0) }
    vfx_nature_glow(field, 0.0, y, 10.0, sw, ground, sh, 110)
  }
  if time >= hit && time < hit + 0.27 {
    for x in (-crown_r.round().to_int())..=(crown_r.round().to_int()){
      let c = (x.to_double() + 0.5) / crown_r
      if c.abs() > 1.0 { continue }
      let e = (1.0 - c * c).sqrt()
      for back in [true, false] {
        let yb = (if back { -0.3 } else { 0.3 }) * crown_r * e
        let hh = crown_h * (0.75 + 0.25 * e)
        for y in (yb - hh).floor().to_int()..=yb.round().to_int() { vfx_nature_blend(field, palette, x.to_double(), y.to_double(), sw, ground, sh, if back { 0.55 } else { 0.7 }, seed + x * 17 + y, if c < -0.25 { 4 } else if c > 0.45 { 2 } else { 3 }, if y == (yb - hh).floor().to_int() { 4 } else { 2 }, 0) }
      }
    }
    for i in 0..<13 {
      let a = i.to_double() / 13.0 * vfx_nature_tau + (vfx_hash(i, seed + 20) - 0.5) * 0.36
      let sn = @math.sin(a)
      for back in [true, false] {
        if (sn < 0.0) != back { continue }
        let rr = crown_r * (0.85 + vfx_hash(i, seed + 21) * 0.27)
        let bx = @math.cos(a) * rr
        let by = sn * rr * 0.3 - crown_h * (0.75 + 0.25 * sn.abs())
        let shh = (4.0 + vfx_hash(i, seed + 22) * 6.0) * spike_k
        let tx = bx + @math.cos(a) * shh * 0.55
        let ty = by - shh
        vfx_nature_line(field, palette, bx, by, tx, ty, sw, ground, sh, if back { 3 } else { 4 }, 3, 0)
        vfx_paint(field, palette, vfx_nature_x(tx, sw, sh), vfx_nature_y(ty - 1.0, ground, sw, sh), if back { 4 } else { 5 }, 4, 50)
      }
    }
  }
  for i in 0..<24 {
    let born = hit + vfx_hash(i, seed + 30) * 1.9
    let age = time - born
    let life = 0.5 + vfx_hash(i, seed + 31) * 0.6
    if age < 0.0 || age >= life { continue }
    let u = age / life
    let head = (22.0 + vfx_hash(i, seed + 32) * 10.0) * age
    let tail = (head - (5.0 + vfx_hash(i, seed + 33) * 7.0)).max(0.0)
    let x0 = (vfx_hash(i, seed + 34) - 0.5) * pw * 1.8
    let y0 = -2.0 - vfx_hash(i, seed + 35) * 5.0
    let k = vfx_nature_smooth(0.0, 0.15, u) * (1.0 - vfx_nature_smooth(0.4, 1.0, u))
    let mut h = tail
    while h <= head {
      let s = (h - tail) / vfx_nature_max(1.0, head - tail)
      let x = x0 + (1.0 + vfx_hash(i, seed + 36) * 1.5) * @math.sin(h * (0.35 + vfx_hash(i, seed + 37) * 0.25) + vfx_hash(i, seed + 38) * vfx_nature_tau) * (0.2 + s) + (vfx_hash(i, seed + 39) - 0.5) * 8.0 * age
      vfx_nature_blend(field, palette, x, y0 - h, sw, ground, sh, k * @math.sin(3.141592653589793 * s) * 0.42, seed + i, 4, 4, 0)
      h += 0.5
    }
  }
  let e = time - hit
  if e >= 0.0 && e < 0.07 {
    let k = 1.0 - e / 0.07
    vfx_nature_ring(field, palette, 0.0, -2.0, 6.0 + 6.0 * (1.0 - k), 2.5, 1.0, sw, ground, sh, k, seed, 5, 4)
  }}

fn vfx_nature_boulder(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let sw = 264
  let sh = 120
  let ground = 104.0
  vfx_scene_backdrop(field, palette, seed, 1, vfx_nature_y(0.0, ground, sw, sh))
  let rad = 11.0
  let vx = 220.0
  let vy = -170.0
  let gravity = 860.0
  let t_hit = (-vy + (vy * vy - 2.0 * gravity * (-26.0 + rad * 0.8)).sqrt()) / gravity
  let x_hit = 6.0 + vx * t_hit
  let shape = vfx_nature_stone(seed, 8)
  if time < t_hit {
    let x = 6.0 + vx * time
    let y = -26.0 + vy * time + 430.0 * time * time
    for i in 0..<4 {
      let off = (i.to_double() - 1.5) * rad * 0.55
      let nx = -(vy + gravity * time) * off / (vx * vx + (vy + gravity * time) * (vy + gravity * time)).sqrt()
      let ny = vx * off / (vx * vx + (vy + gravity * time) * (vy + gravity * time)).sqrt()
      let len = 10.0 + (if i % 2 == 1 { 6.0 } else { 0.0 })
      vfx_nature_line(field, palette, x - vx / (vx * vx + (vy + gravity * time) * (vy + gravity * time)).sqrt() * (rad + 2.0) + nx, y - (vy + gravity * time) / (vx * vx + (vy + gravity * time) * (vy + gravity * time)).sqrt() * (rad + 2.0) + ny, x - vx / (vx * vx + (vy + gravity * time) * (vy + gravity * time)).sqrt() * (rad + 2.0 + len) + nx, y - (vy + gravity * time) / (vx * vx + (vy + gravity * time) * (vy + gravity * time)).sqrt() * (rad + 2.0 + len) + ny, sw, ground, sh, 3, if i % 2 == 1 { 2 } else { 3 }, 0)
    }
    vfx_nature_rock(field, palette, x, y, rad, time * 13.0, shape, sw, ground, sh, 1.0, seed, false)
    let ca = @math.cos(time * 13.0)
    let sa = @math.sin(time * 13.0)
    for uv in [(0.42, 0.12), (-0.3, 0.38)] { let px = x + (uv.0 * ca - uv.1 * sa) * rad; let py = y + (uv.0 * sa + uv.1 * ca) * rad; vfx_paint(field, palette, vfx_nature_x(px, sw, sh), vfx_nature_y(py, ground, sw, sh), 2, 1, 0) }
    for k in 0..<9 { let g = 3.6 + k.to_double() / 8.0 * 1.3; let rr = if k % 3 == 1 { 0.78 } else { 0.92 }; let px = x + @math.cos(g) * rr * rad * 0.8; let py = y + @math.sin(g) * rr * rad * 0.8; vfx_paint(field, palette, vfx_nature_x(px, sw, sh), vfx_nature_y(py, ground, sw, sh), 3, if py < y { 3 } else { 1 }, 0) }
    vfx_nature_glow(field, x, y, rad * 2.0, sw, ground, sh, 30)}
  let age = time - t_hit
  if age >= 0.0 {
    let fade = 1.0 - vfx_nature_smooth(1.7, 2.15, time)
    let w = 10.0 * vfx_nature_min(1.0, age / 0.05)
    for x in (-w.floor().to_int())..=(w.ceil().to_int()) {
      let d = x.to_double().abs() / vfx_nature_max(1.0, w)
      vfx_nature_blend(field, palette, x_hit + x.to_double(), 0.0, sw, ground, sh, fade, seed + x, 0, if d < 0.6 { 0 } else { 1 }, 0)
      if d < 0.5 { vfx_nature_blend(field, palette, x_hit + x.to_double(), 1.0, sw, ground, sh, fade * 0.8, seed + x + 1, 0, 1, 0) }
    }
    for sd in [-1, 1] { for k in 0..<4 { vfx_nature_blend(field, palette, x_hit + sd.to_double() * (w + 2.0 + k.to_double() * 3.0), if (k & 1) == 1 { 1.0 } else { 0.0 }, sw, ground, sh, fade * (1.0 - k.to_double() / 4.0), seed + k + sd, 0, 1, 0) } }
    if age < 0.45 { let k = age / 0.45; vfx_nature_band(field, palette, x_hit, 0.5, 46.0 * vfx_nature_out_cubic(k), 0.18, (3.0 * (1.0 - k)).max(1.0), 1.15 - k, sw, ground, sh, seed, false, k < 0.15) }
    if age < 0.07 { vfx_nature_rock(field, palette, x_hit, -rad * 0.8, rad, t_hit * 13.0, shape, sw, ground, sh, 1.0, seed, true) }
    for i in 0..<23 {
      let life = if i < 9 { 1.3 + vfx_hash(i, seed + 30) * 0.4 } else { 1.1 + vfx_hash(i, seed + 30) * 0.4 }
      if age > life { continue }
      let an = -1.5707963267948966 + (vfx_hash(i, seed + 31) - 0.5) * (if i < 9 { 2.3 } else { 2.8 })
      let sp = if i < 9 { 100.0 + vfx_hash(i, seed + 32) * 140.0 } else { 120.0 + vfx_hash(i, seed + 32) * 160.0 }
      let size = if i < 9 { 2.8 + vfx_hash(i, seed + 33) * 2.4 } else { 1.4 + vfx_hash(i, seed + 33) * 1.2 }
      let drag = if i < 9 { 0.7 } else { 0.8 }
      let x = x_hit + (vfx_hash(i, seed + 34) - 0.5) * 10.0 + @math.cos(an) * sp * vfx_nature_travel(1.0, 0.0, drag, age) + (if i < 9 { 30.0 } else { 25.0 }) * vfx_nature_travel(1.0, 0.0, drag, age)
      let y = -rad * 0.6 + (vfx_hash(i, seed + 35) - 0.5) * 10.0 + @math.sin(an) * sp * vfx_nature_travel(1.0, 0.0, drag, age) + 430.0 * age * age
      if y < 1.0 { vfx_nature_rock(field, palette, x, y, size, age * (vfx_hash(i, seed + 36) - 0.5) * 28.0, vfx_nature_stone(seed + i, 6), sw, ground, sh, (1.0 - age / life).max(0.0), seed + i, false) }
    }
    for i in 0..<60 {
      let life = 0.7 + vfx_hash(i, seed + 40) * 0.8
      if age > life { continue }
      let u = (vfx_hash(i, seed + 41) - 0.5) * 2.0
      let an = -1.5707963267948966 + u * 1.1
      let sp = (80.0 + vfx_hash(i, seed + 42) * 220.0) * (1.0 - 0.3 * u.abs())
      let x = x_hit + u * 6.0 + (@math.cos(an) * sp + 30.0) * age
      let y = -1.0 + @math.sin(an) * sp * age + 430.0 * age * age
      if y < 0.5 { vfx_paint(field, palette, vfx_nature_x(x, sw, sh), vfx_nature_y(y, ground, sw, sh), 3, 2 + i % 2, 0) }
    }
    for i in 0..<20 {
      let life = 1.1 + vfx_hash(i, seed + 50) * 0.8
      if age > life { continue }
      let sd = if vfx_hash(i, seed + 51) < 0.5 { -1.0 } else { 1.0 }
      let x = x_hit + sd * (2.0 + vfx_hash(i, seed + 52) * 12.0) + sd * (40.0 + vfx_hash(i, seed + 53) * 100.0) * vfx_nature_travel(1.0, 0.0, 1.4, age)
      let y = -2.0 - (4.0 + vfx_hash(i, seed + 54) * 16.0) * vfx_nature_travel(1.0, 0.0, 1.0, age)
      let r = (2.0 + vfx_hash(i, seed + 55) * 3.0) * (0.6 + age)
      vfx_nature_disc(field, palette, x, y, r, r, sw, ground, sh, 0.35 * (1.0 - age / life), seed + i, 2, 1)
    }
    if age < 0.45 { let k = age / 0.45; vfx_nature_band(field, palette, x_hit, 0.5, 46.0 * vfx_nature_out_cubic(k), 0.18, (3.0 * (1.0 - k)).max(1.0), 1.15 - k, sw, ground, sh, seed, true, k < 0.15) }
    vfx_nature_glow(field, x_hit, -6.0, 60.0, sw, ground, sh, if age < 0.6 { ((1.0 - age / 0.6) * 180.0).to_int() } else { 0 })}
}

fn vfx_nature_earth_spike(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let sw = 272
  let sh = 150
  let ground = 132.0
  vfx_scene_backdrop(field, palette, seed, 2, vfx_nature_y(0.0, ground, sw, sh))
  let h = 62.0
  let up = 0.34
  let split = 1.5
  let cracks = FixedArray::make(4, FixedArray::make(1, (0.0, 0.0)))
  for i in 0..<4 {
    let side = if i % 2 == 0 { -1.0 } else { 1.0 }
    let len = if i < 2 { 34.0 + vfx_hash(i, seed + 20) * 10.0 } else { 14.0 + vfx_hash(i, seed + 20) * 6.0 }
    let pts : Array[(Double, Double)] = [(0.0, 0.0)]
    let mut x = 0.0
    while x.abs() < len { x += side * (2.0 + vfx_hash(x.round().to_int(), seed + 21) * 3.0); pts.push((x, (vfx_hash(x.round().to_int(), seed + 22) * 3.0).floor())) }
    cracks[i] = FixedArray::from_array(pts)
  }
  let spike_x = [-h * 0.17, h * 0.18, 0.0]
  let spike_h = [h * 0.52, h * 0.4, h]
  let spike_w = [h * 0.22, h * 0.2, h * 0.36]
  let lean = [-h * (0.13 + vfx_hash(0, seed + 30) * 0.05), h * (0.11 + vfx_hash(1, seed + 30) * 0.04), (vfx_hash(2, seed + 30) - 0.5) * 4.0]
  let at = [up + 0.045, up + 0.085, up]
  let split_at = [split - 0.1, split + 0.08, split]
  let cut = [0.24 + vfx_hash(0, seed + 31) * 0.08, 0.24 + vfx_hash(1, seed + 31) * 0.08, 0.24 + vfx_hash(2, seed + 31) * 0.08]
  let heat = if time < up { vfx_nature_smooth(0.0, up, time) } else { 1.0 - vfx_nature_smooth(up, up + 0.9, time) }
  let open = vfx_nature_out_cubic(vfx_clamp((time - 0.02) / 0.24, 0.0, 1.0))
  let fade = 1.0 - vfx_nature_smooth(2.3, 3.1, time)
  for path in cracks {
    let m = (path.length().to_double() * open).ceil().to_int().max(2)
    for k in 1..<m {
      let (x0, y0) = path[k - 1]
      let (x1, y1) = path[k]
      vfx_nature_line(field, palette, x0, y0 + 1.0, x1, y1 + 1.0, sw, ground, sh, 0, 0, 0)
      vfx_nature_line(field, palette, x0, y0, x1, y1, sw, ground, sh, 3, if heat > 0.65 { 4 } else if heat > 0.35 { 3 } else if heat > 0.12 { 2 } else { 1 }, if heat > 0.35 { 35 } else { 0 })
    }
  }
  for i in 0..<3 {
    let g = if time < at[i] { 0.0 } else { vfx_nature_out_back((time - at[i]) / 0.09, 2.2) }
    if g <= 0.0 { continue }
    let white = time - at[i] < 0.04 || time > split_at[i] - 0.045
    if time < split_at[i] {
      let look = vfx_nature_look(seed + i * 17)
      let crack_path = FixedArray::from_array([(0.06, -0.4), (0.14, -0.2), (0.22, -0.5), (0.31, -0.1), (0.4, -0.35), (0.5, -0.1)])
      let sw0 = (time - at[i]) * 0.9 - 0.15
      let glint = if sw0 > 0.0 && sw0 % 1.2 < 0.55 { sw0 % 1.2 / 0.55 } else { -1.0 }
      vfx_nature_spike(field, palette, spike_x[i], 0.0, spike_h[i] * g, spike_w[i], lean[i] * vfx_nature_min(1.0, g), look, sw, ground, sh, 1.0, seed + i, 0, 1.0, 0.0, crack_path, vfx_nature_smooth(1.18 + (if i == 2 { 0.0 } else { 0.05 }), split_at[i] - 0.03, time), vfx_nature_smooth(1.18, split_at[i], time), white, glint)
    } else {
      let top = 1.0 + (cut[i] - 1.0) * vfx_nature_in_cubic(vfx_clamp((time - split_at[i] - 0.04) / 0.42, 0.0, 1.0))
      let sink = vfx_nature_smooth(split_at[i] + 0.42, split_at[i] + 0.97, time) * spike_h[i] * (cut[i] + 0.06)
      if sink < spike_h[i] * (cut[i] + 0.05) {
        for half in [-1, 1] { vfx_nature_spike(field, palette, spike_x[i] + half.to_double() * 1.5, sink, spike_h[i], spike_w[i], lean[i] + half.to_double() * spike_h[i] * 0.12 * vfx_nature_smooth(split_at[i], split_at[i] + 0.52, time), vfx_nature_look(seed + i * 17), sw, ground, sh, 1.0, seed + i, half, top, 0.0, FixedArray::make(0, (0.0, 0.0)), 1.0, 1.0 - vfx_nature_smooth(split_at[i], split_at[i] + 0.45, time), false, -1.0) }
      }
    }
  }
  if time < up + 0.02 {
    let k = vfx_nature_smooth(0.06, up, time)
    let hm = 8.0 * k
    if hm > 0.6 { vfx_nature_disc(field, palette, 0.0, -hm * 0.25, 16.0, hm * 0.75, sw, ground, sh, 0.8, seed, 3, 2) }
  }
  for i in 0..<3 {
    let age = time - at[i]
    if age < 0.0 { continue }
    let k = spike_h[i] / h
    for j in 0..<((16.0 * k).round().to_int() + 3) {
      let life = 1.4 + vfx_hash(j, seed + 40 + i) * 1.0
      if age > life { continue }
      let an = -1.5707963267948966 + (vfx_hash(j, seed + 41 + i) - 0.5) * 2.2
      let sp = (140.0 + vfx_hash(j, seed + 42 + i) * 220.0) * (0.6 + 0.4 * k)
      vfx_nature_particle(field, palette, spike_x[i], -2.0, @math.cos(an) * sp, @math.sin(an) * sp, age, 950.0, 0.35, 1 + j % 2, sw, ground, sh, 3, 2 + j % 2, seed + j)
    }
    for j in 0..<((55.0 * k).round().to_int() + 10) {
      let life = 0.6 + vfx_hash(j, seed + 50 + i) * 0.8
      if age > life { continue }
      let u = (vfx_hash(j, seed + 51 + i) - 0.5) * 2.0
      let an = -1.5707963267948966 + u * 0.9
      let sp = (90.0 + vfx_hash(j, seed + 52 + i) * 240.0) * (1.0 - 0.35 * u.abs())
      let x = spike_x[i] + u * spike_w[i] * 0.4 + @math.cos(an) * sp * age
      let y = -1.0 + @math.sin(an) * sp * age + 475.0 * age * age
      if y < 0.5 { vfx_paint(field, palette, vfx_nature_x(x, sw, sh), vfx_nature_y(y, ground, sw, sh), 3, 2 + j % 2, 0) }
    }
    for j in 0..<12 {
      let life = 0.8 + vfx_hash(j, seed + 60 + i) * 0.7
      if age > life { continue }
      let sd = if vfx_hash(j, seed + 61 + i) < 0.5 { -1.0 } else { 1.0 }
      let x = spike_x[i] + sd * (2.0 + vfx_hash(j, seed + 62 + i) * 14.0) + sd * (40.0 + vfx_hash(j, seed + 63 + i) * 100.0) * vfx_nature_travel(1.0, 0.0, 1.2, age)
      let y = -2.0 - (4.0 + vfx_hash(j, seed + 64 + i) * 18.0) * age
      let r = 2.0 + age * 2.0
      vfx_nature_disc(field, palette, x, y, r, r, sw, ground, sh, 0.3 * (1.0 - age / life), seed + j + i, 2, 1)
    }
    if age < 0.2 { vfx_nature_glow(field, spike_x[i], -spike_h[i] * 0.5, 30.0 + spike_h[i] * 0.4, sw, ground, sh, ((1.0 - age / 0.2) * 160.0).to_int()) }
  }
  if time > 1.5 {
    for i in 0..<36 {
      let age = time - 1.5 - vfx_hash(i, seed + 70) * 0.5
      let life = 0.8 + vfx_hash(i, seed + 71) * 0.6
      if age < 0.0 || age > life { continue }
      let sd = if i % 2 == 0 { -1.0 } else { 1.0 }
      let x = sd * (3.0 + vfx_hash(i, seed + 72) * 20.0) + sd * (10.0 + vfx_hash(i, seed + 73) * 35.0) * age
      let y = -(10.0 + vfx_hash(i, seed + 74) * 45.0) + (20.0 + vfx_hash(i, seed + 75) * 70.0) * age + 475.0 * age * age
      if y < 0.0 { vfx_nature_particle(field, palette, x, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1, sw, ground, sh, 3, 2, seed + i); vfx_paint(field, palette, vfx_nature_x(x, sw, sh), vfx_nature_y(y, ground, sw, sh), 3, 2 + i % 2, 0) }
    }
  }
  vfx_nature_glow(field, 0.0, -3.0, 26.0, sw, ground, sh, (0.35 * heat * 255.0).to_int())
  let _ = fade
}
