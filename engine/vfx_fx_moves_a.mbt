///| Move variants 0..3: arrow shot, dash strike, earth stomp and fireball throw.
fn vfx_move_arrow_shot(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let plane = vfx_move_plane(300, 74, 38, true)
  let loose = 0.56
  let fly = 0.24
  let hit = loose + fly
  let tx = 180.0
  vfx_move_target(field, palette, plane, tx, time - hit, 2.2, 0, seed)
  let aim = vfx_melee_smooth(0.0, 0.16, time)
  let draw = vfx_melee_smooth(loose, loose + 0.02, time)
  vfx_move_actor(field, palette, plane, 0.0, 0.0, 3.0 + aim, 1.0, 0, 0.0, 1.0, seed)
  let hx = 18.0
  let hy = -28.0
  vfx_move_line(field, palette, plane, hx - 2.0, hy - 10.0, hx + 2.0, hy + 10.0, 2, 3, 1.0, seed, 20)
  vfx_move_line(field, palette, plane, hx + 2.0, hy - 10.0, hx - 2.0 - 8.0 * draw, hy, 1, 4, 1.0, seed + 1, 25)
  vfx_move_line(field, palette, plane, hx - 2.0 - 8.0 * draw, hy, hx + 2.0, hy + 10.0, 1, 4, 1.0, seed + 2, 25)
  if time >= loose && time < hit {
    let cue_time = time - loose
    let x = 30.0 + cue_time * 625.0
    vfx_move_line(field, palette, plane, x - 36.0, -28.0, x, -28.0, 2, 3, 1.0, seed, 20)
    vfx_move_line(field, palette, plane, x - 32.0, -28.0, x - 8.0, -28.0, 5, 4, 0.7, seed + 1, 30)
    vfx_move_line(field, palette, plane, x, -28.0, x - 7.0, -31.0, 5, 4, 1.0, seed + 2, 45)
    vfx_move_line(field, palette, plane, x, -28.0, x - 7.0, -25.0, 2, 3, 1.0, seed + 3, 25)
    for i in (0)..<(4){ vfx_move_line(field, palette, plane, x - 30.0 - i.to_double() * 6.0, -31.0 - i.to_double(), x - 34.0 - i.to_double() * 6.0, -31.0 - i.to_double(), 2, 3, 0.5, seed + i, 0) }
  }
  if time >= hit { vfx_move_hit_spark(field, palette, plane, tx - 10.0, -30.0, time - hit, seed + 5) }
  vfx_move_straw(field, palette, plane, tx, time - hit, 14, seed + 7)
  vfx_move_dust(field, palette, plane, 13.0, time - loose, 7, seed + 9, 1.0)
}

fn vfx_move_dash_strike(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let plane = vfx_move_plane(372, 156, 66, true)
  let at = 116.0
  let tx = 176.0
  let cut = 0.16
  let hit = 0.22
  let x = if time < 0.14 { at * vfx_melee_out_cubic(time / 0.14) } else if time < 1.32 { at + 2.0 } else if time < 1.6 { at + 2.0 - 122.0 * vfx_melee_out_cubic((time - 1.32) / 0.28) } else { 0.0 }
  let y = if time >= 1.32 && time < 1.74 { -18.0 * @math.sin(vfx_melee_clamp((time - 1.32) / 0.42, 0.0, 1.0) * vfx_melee_pi) } else { 0.0 }
  vfx_move_target(field, palette, plane, tx, time - hit, 3.4, 0, seed)
  if (time < 0.14 || (time >= 1.32 && time < 1.74)) && time > 0.0 {
    for i in (1)..<(5){
      let old = if time < 0.14 { at * vfx_melee_out_cubic(vfx_melee_max(0.0, time - i.to_double() * 0.025) / 0.14) } else { at + 2.0 - 122.0 * vfx_melee_out_cubic(vfx_melee_clamp((time - i.to_double() * 0.025 - 1.32) / 0.28, 0.0, 1.0)) }
      vfx_move_actor(field, palette, plane, old, y, 5.0, 5.0, 2, -0.8, 0.12 * (5.0 - i.to_double()), seed + i)
    }
  }
  vfx_move_actor(field, palette, plane, x, y, if time < 0.14 { 6.0 } else { 4.0 }, if time < 0.14 { 5.0 } else { 3.0 }, 2, -2.4 + 3.0 * vfx_melee_out_expo((time - cut) / 0.06), 1.0, seed)
  if time >= cut {
    let cue_time = time - cut
    let swing = vfx_melee_swing(at + 6.0, -26.0, 42.0, 0.6, -0.38, -2.55, 1.0, 3.5, 12.0, 0.0, 0.06, 0.06, 0.24, 0.0, false)
    vfx_melee_slash(field, palette, plane, swing, cue_time, 7, 0, seed + 3)
    let (ex, ey) = vfx_melee_on(swing, swing.radius - swing.width * 0.3, swing.span)
    for i in (0)..<(10){
      let age = cue_time - 0.06 - i.to_double() * 0.002
      if age < 0.0 || age > 0.35 { continue }
      let a = vfx_melee_range(seed, i, 751, -0.5, 0.5)
      let sp = vfx_melee_range(seed, i, 752, 150.0, 400.0)
      vfx_melee_spark(field, palette, plane, ex, ey, @math.cos(a) * sp, @math.sin(a) * sp, age, 0.35, seed + i, 5, 1, 0)
    }
  }
  if time >= hit {
    let age = time - hit
    vfx_impact_star(field, palette, plane, tx - 10.0, -28.0, 14, 0.12, if age < 0.025 { 1.0 } else if age < 0.058 { 1.3 } else { 1.05 }, if age < 0.058 { 1.0 } else { 0.72 }, seed, 13.0, 2.2, 5, 0, 1, 5)
    vfx_impact_broken_ring(field, palette, plane, tx - 10.0, -28.0, 10.0 + 30.0 * vfx_melee_out_cubic(vfx_melee_clamp(age / 0.37, 0.0, 1.0)), vfx_melee_max(1.0, 3.6 * (1.0 - age / 0.37)), 7, vfx_melee_smooth(0.12, 0.6, age / 0.37), 1, 2, 1.0 - age / 0.4, 1.0, 0.0, seed + 5)
    for i in (0)..<(36){
      let a = age - i.to_double() * 0.001
      if a < 0.0 || a > 0.5 { continue }
      let angle = 0.12 + vfx_melee_range(seed, i, 753, -0.8, 0.8)
      let sp = vfx_melee_range(seed, i, 754, 170.0, 430.0)
      vfx_melee_spark(field, palette, plane, tx - 10.0, -28.0, @math.cos(angle) * sp, @math.sin(angle) * sp - 50.0, a, 0.5, seed + i, 5, 1, 0)
    }
  }
  vfx_move_straw(field, palette, plane, tx, time - hit, 32, seed + 11)
  vfx_move_dust(field, palette, plane, x, time - (if time < 0.14 { 0.0 } else { 1.74 }), 8, seed + 13, if time < 0.14 { -1.0 } else { 1.0 })
}

fn vfx_move_earth_stomp(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let plane = vfx_move_plane(290, 142, 50, true)
  let stomp = 0.06
  let ram = 0.49
  let tx = 112.0
  vfx_move_target(field, palette, plane, tx, time - ram, -3.2, 2, seed)
  let knee = if time < stomp { 26.0 * @math.sin(vfx_melee_clamp(time / stomp, 0.0, 1.0) * vfx_melee_pi / 2.0) } else { 26.0 * (1.0 - vfx_melee_smooth(stomp, ram, time)) }
  vfx_move_actor(field, palette, plane, 0.0, -knee, if time < stomp { 1.0 } else { 7.0 - 2.0 * vfx_melee_smooth(ram + 0.5, ram + 1.1, time) }, if time < stomp { -3.0 } else { 3.0 }, 0, 0.0, 1.0, seed)
  if time >= stomp { vfx_move_earth_spike(field, palette, plane, tx, time - stomp, seed + 3) }
  vfx_move_dust(field, palette, plane, 11.0, time - stomp, 9, seed + 5, 1.0)
  if time >= ram { vfx_move_straw(field, palette, plane, tx, time - ram, 30, seed + 7) }
}

fn vfx_move_fireball_throw(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let plane = vfx_move_plane(356, 244, 64, true)
  let throw_at = 0.95
  let fly = 0.46
  let hit = throw_at + fly
  let tx = 190.0
  vfx_move_target(field, palette, plane, tx, time - hit, 3.4, 4, seed)
  let x = if time < throw_at { -3.0 } else if time < hit { -3.0 + 12.0 * vfx_melee_smooth(throw_at, throw_at + 0.1, time) } else { 7.0 - 3.0 * vfx_melee_smooth(hit + 1.4, hit + 2.1, time) }
  let lean = if time < throw_at { 2.0 } else if time < hit { 6.0 } else { -3.0 + 3.0 * vfx_melee_smooth(hit + 0.7, hit + 1.4, time) }
  vfx_move_actor(field, palette, plane, x, 0.0, if time < hit { 4.0 } else { 5.0 }, lean, 0, 0.0, 1.0, seed)
  if time >= 0.08 && time < throw_at { vfx_move_charge(field, palette, plane, 18.0, -22.0, time - 0.08, seed + 3, true) }
  if time >= throw_at && time < hit { vfx_move_fireball(field, palette, plane, 28.0 + (time - throw_at) * 340.0, -22.0, time - throw_at, seed + 5) }
  if time >= hit { vfx_move_explosion(field, palette, plane, tx, time - hit, seed + 7, 1.0) }
  vfx_move_dust(field, palette, plane, 13.0, time - throw_at, 7, seed + 9, 1.0)
  vfx_move_straw(field, palette, plane, tx, time - hit, 34, seed + 11)
}
///| Shared move cues: charge, fireball, explosion and earth spike.
fn vfx_move_charge(field : CreatureField, palette : FixedArray[FixedArray[Int32]], plane : VfxMeleePlane, x : Double, y : Double, time : Double, seed : Int32, fire : Bool) -> Unit {
  let duration = 1.6
  let ph = vfx_projectile_wrap(time, duration) / duration
  let since = vfx_projectile_wrap(time, 0.4)
  let swell = @math.exp(-@math.pow(since / 0.07, 2.0)) + 0.5 * @math.exp(-@math.pow(since / 0.18, 2.0))
  let r = 6.1 + 0.5 * @math.sin(ph * 6.283185307179586 * 4.0) + 1.4 * swell
  let mat = if fire { 1 } else { 2 }
  for i in (0)..<(110){
    let life = vfx_melee_range(seed, i, 631, 0.2, 0.34)
    let born = vfx_melee_rng(seed, i, 632) * duration
    let age = vfx_projectile_wrap(time - born, duration)
    if age > life { continue }
    let q = age / life
    let a0 = vfx_melee_range(seed, i, 633, 2.8, 5.75)
    let d0 = vfx_melee_range(seed, i, 634, 20.0, 52.0)
    let spin = vfx_melee_range(seed, i, 635, 0.6, 1.3)
    let a = a0 + spin * q * q
    let d = d0 * (1.0 - q * q) + r
    let px = x + @math.cos(a) * d
    let py = y + @math.sin(a) * d * 0.92
    let qa = a0 + spin * (q + 0.02) * (q + 0.02)
    let qd = d0 * (1.0 - (q + 0.02) * (q + 0.02)) + r
    let qx = x + @math.cos(qa) * qd
    let qy = y + @math.sin(qa) * qd * 0.92
    vfx_move_line(field, palette, plane, px, py, qx, qy, mat, 4, vfx_melee_min(1.0, q * 4.0) * (1.0 - vfx_melee_smooth(0.9, 1.0, q)), seed + i, 25)
  }
  for i in (0)..<(56){
    let life = vfx_melee_range(seed, i, 636, 0.4, 0.7)
    let born = vfx_melee_rng(seed, i, 637) * duration
    let age = vfx_projectile_wrap(time - born, duration)
    if age > life { continue }
    let q = age / life
    let a0 = vfx_melee_range(seed, i, 638, 2.6, 5.2)
    let d0 = vfx_melee_range(seed, i, 639, 12.0, 32.0)
    let spin = vfx_melee_range(seed, i, 640, 1.0, 2.2)
    let a = a0 + spin * q
    let d = d0 * (1.0 - vfx_melee_in_quad(q)) + r
    vfx_move_dot(field, palette, plane, x + @math.cos(a) * d, y + @math.sin(a) * d, mat, 4, vfx_melee_min(1.0, q * 3.0), seed + i, 30)
  }
  for k in (0)..<(4){
    for off in [-duration, 0.0] {
      let q = (time - k.to_double() * duration / 4.0 - off) / 0.5
      if q < 0.0 || q >= 1.0 { continue }
      let rr = r + 1.5 + 22.0 * (1.0 - vfx_melee_in_quad(q))
      let n = (rr * 6.283185307179586 * 1.4).ceil().to_int()
      for j in (0)..<(n) {
        let a = j.to_double() * 6.283185307179586 / n.to_double()
        let sy = if k == 1 { 0.55 } else if k == 3 { -0.7 } else { 1.0 }
        let rot = if k == 1 { 0.55 } else if k == 3 { -0.7 } else { 0.0 }
        let lx = @math.cos(a) * rr
        let ly = @math.sin(a) * rr * sy
        let px = x + lx * @math.cos(rot) - ly * @math.sin(rot)
        let py = y + lx * @math.sin(rot) + ly * @math.cos(rot)
        if py < -0.5 { vfx_move_dot(field, palette, plane, px, py, if q > 0.85 { 5 } else { mat }, 4, vfx_melee_min(1.0, q * 3.0), seed + j, 20) }
      }
    }
  }
  vfx_move_disc(field, palette, plane, x, y, r + 1.3, mat, 3, 1.0, seed, 0)
  vfx_move_disc(field, palette, plane, x, y, r + 0.3, mat, 4, 1.0, seed + 1, 35)
  vfx_move_disc(field, palette, plane, x - r * 0.12, y - r * 0.12, r * 0.8, mat, 4, 1.0, seed + 2, 45)
  vfx_move_disc(field, palette, plane, x, y, r * 0.5, 5, 4, 1.0, seed + 3, 70)
  for i in (0)..<(8) {
    let a = i.to_double() * 6.283185307179586 / 8.0 + ph * 6.283185307179586 / 8.0 * 3.0
    let l = (1.5 + 4.5 * @math.sin(ph * 19.0 + i.to_double()).abs()) * (if i % 2 == 0 { 1.0 } else { 0.7 })
    vfx_move_line(field, palette, plane, x + @math.cos(a) * (r + 1.2), y + @math.sin(a) * (r + 1.2), x + @math.cos(a) * (r + 1.2 + l), y + @math.sin(a) * (r + 1.2 + l), mat, 4, 1.0, seed + i, 30)
  }
  vfx_move_glow(field, plane, x, y, 46.0, 0.26 * (0.85 + 0.15 * @math.sin(ph * 6.283185307179586 * 4.0) + 0.2 * swell))
  vfx_move_glow(field, plane, x, y, r, 0.2)
}

fn vfx_move_fireball(field : CreatureField, palette : FixedArray[FixedArray[Int32]], plane : VfxMeleePlane, x : Double, y : Double, time : Double, seed : Int32) -> Unit {
  let ph = vfx_projectile_wrap(time, 1.2)
  let hx = x + @math.sin(ph * 5.0) * 0.5
  let hy = y + @math.sin(ph * 4.0) * 0.7
  for i in (0)..<(130) {
    let life = vfx_melee_range(seed, i, 641, 0.22, 1.0)
    let born = vfx_melee_rng(seed, i, 642) * 1.2
    let age = vfx_projectile_wrap(ph - born, 1.2)
    if age > life { continue }
    let fl = vfx_melee_range(seed, i, 643, 0.22, 0.55)
    let ta = vfx_melee_min(age, fl)
    let start_x = -vfx_melee_range(seed, i, 644, 2.0, 24.0)
    let start_y = vfx_melee_range(seed, i, 645, -1.0, 1.0) * (5.0 + 0.1 * start_x.abs())
    let v = 120.0 * vfx_melee_range(seed, i, 646, 0.3, 0.6)
    let (wx, wy, _, _) = vfx_projectile_wake(0.0, start_y, v, vfx_melee_range(seed, i, 647, -16.0, 16.0), ta, 0.0, 4.5, -70.0)
    let px = hx + start_x + wx - 120.0 * ta
    let k = ta / fl
    vfx_move_disc(field, palette, plane, px, hy + wy, 1.3 + k * 3.5, 0, if k < 0.35 { 4 } else if k < 0.7 { 3 } else { 2 }, 0.75 * (1.0 - k), seed + i, 30)
  }
  let body = [(30.0, 4.2, 0.0), (23.0, 4.4, -1.6), (22.0, 4.4, 1.6), (15.0, 4.6, 0.0)]
  for i in (0)..<(body.length()) {
    let (len, w, dy) = body[i]
    let l = len * (0.82 + 0.25 * @math.sin(ph * 17.0 + i.to_double()))
    let mut d = 0.0
    while d < l {
      let u = d / l
      let half = w * (1.0 - u) * (0.8 + 0.2 * @math.sin(ph * 31.0 + d))
      let mut o = -half
      while o <= half {
        vfx_move_dot(field, palette, plane, hx + 1.0 - d, hy + dy * 0.5 + o + @math.sin(ph * 23.0 + d * 0.4) * 2.0 * u, 0, if u < 0.25 { 4 } else if u < 0.6 { 3 } else { 1 }, 1.0 - u * 0.4, seed + i * 31 + d.to_int(), if u < 0.3 { 45 } else { 10 })
        o += 0.5
      }
      d += 0.5
    }
  }
  for i in (0)..<(6) {
    let a = if i < 3 { -1.3 - (i.to_double() * 0.5) } else { 1.3 + (i.to_double() - 3.0) * 0.5 }
    let len = 6.0 + (i % 3).to_double()
    let ox = @math.cos(a) * 4.5
    let oy = @math.sin(a) * 4.5
    let mut d = 0.0
    while d < len {
      let u = d / len
      vfx_move_dot(field, palette, plane, hx + ox + @math.cos(a) * d * 0.55 - d, hy + oy + @math.sin(a) * d * 0.55, 0, if u < 0.35 { 4 } else { 2 }, 1.0 - u, seed + i, 25)
      d += 0.5
    }
  }
  for y in (-10)..=(10) {
    for x in (-10)..=(10) {
      let dx = x.to_double() + 0.5 - hx
      let dy = y.to_double() + 0.5 - hy
      let d = (dx * dx + dy * dy).sqrt()
      let th = @math.atan2(dy, dx)
      let back = vfx_melee_max(0.0, -@math.cos(th))
      let rim = 5.0 * (1.0 + 0.55 * back * back) + 0.55 * @math.sin(th * 9.0 + ph * 9.0) + 0.35 * @math.sin(th * 5.0 - ph * 10.0)
      if d > rim { continue }
      let h = 1.0 - d / rim + 0.26 * @math.sin(th * 5.0 - ph * 10.0 + d * 0.45) + 0.1 * (1.0 - back)
      let stop = if h > 0.74 { 4 } else if h > 0.58 { 3 } else if h > 0.42 { 2 } else if h > 0.27 { 1 } else { 0 }
      vfx_move_dot(field, palette, plane, x.to_double(), y.to_double(), 0, stop, 1.0, seed + x * 31 + y, if stop >= 3 { 55 } else { 0 })
    }
  }
  vfx_move_glow(field, plane, hx - 2.0, hy, 42.0, 0.42)
  vfx_move_glow(field, plane, hx, hy, 13.0, 0.3)
}

fn vfx_move_explosion(field : CreatureField, palette : FixedArray[FixedArray[Int32]], plane : VfxMeleePlane, x : Double, time : Double, seed : Int32, scale : Double) -> Unit {
  let y = -18.0 * scale * 0.3
  if time < 0.06 {
    let r = 18.0 * scale * 1.05 * (0.8 + 0.2 * (1.0 - time / 0.06))
    vfx_move_disc(field, palette, plane, x, y, r + 1.2, 2, 3, 1.0, seed, 0)
    vfx_move_disc(field, palette, plane, x, y, r, if time < 0.027 { 5 } else { 0 }, 4, 1.0, seed + 1, 70)
    vfx_move_disc(field, palette, plane, x, y, r * 0.6, 5, 4, 1.0, seed + 2, 80)
  }
  for i in (0)..<(2) {
    let life = if i == 0 { 0.34 } else { 0.22 }
    let k = 1.0 - time / life
    if k <= 0.0 { continue }
    let r0 = 18.0 * scale * (if i == 0 { 0.45 } else { 0.3 })
    let r1 = 18.0 * scale * (if i == 0 { 2.7 } else { 1.6 })
    let e = 1.0 - k * k * k
    vfx_move_ring(field, palette, plane, x, y, r0 + (r1 - r0) * e, vfx_melee_max(1.0, (if i == 0 { 3.0 } else { 1.8 }) * k + 0.4), if i == 0 { 1 } else { 2 }, 4, vfx_melee_min(1.0, k * 1.6), seed + i, 1.0)
  }
  for i in (0)..<(33) {
    let age = time - i.to_double() * 0.002
    if age < 0.0 || age > 1.15 { continue }
    let a = vfx_melee_range(seed, i, 651, 0.0, 6.283185307179586)
    let d = vfx_melee_range(seed, i, 652, 0.0, 10.0)
    let sp = vfx_melee_range(seed, i, 653, 40.0, 210.0)
    let (px, py) = vfx_melee_particle(x + @math.cos(a) * d, y + @math.sin(a) * d, @math.cos(a) * sp, @math.sin(a) * sp * 0.8 - 40.0, age, 70.0, 2.5)
    vfx_move_disc(field, palette, plane, px, py, (4.0 + age * 5.0) * scale, 0, if age < 0.35 { 4 } else if age < 0.75 { 3 } else { 1 }, 0.7 * (1.0 - age / 1.15), seed + i, 35)
  }
  for i in (0)..<(19) {
    let age = time - i.to_double() * 0.003
    if age < 0.0 || age > 2.8 { continue }
    let a = vfx_melee_range(seed, i, 654, 0.0, 6.283185307179586)
    let sp = vfx_melee_range(seed, i, 655, 15.0, 100.0)
    let (px, py) = vfx_melee_particle(x + @math.cos(a) * 8.0, y + @math.sin(a) * 6.0, @math.cos(a) * sp, @math.sin(a) * sp * 0.6 - 35.0, age, -8.0, 2.5)
    vfx_move_disc(field, palette, plane, px, py, (5.0 + age * 4.0) * scale, 3, 2, 0.4 * (1.0 - age / 2.8), seed + i, 0)
  }
  for i in (0)..<(72) {
    let age = time - i.to_double() * 0.001
    if age < 0.0 || age > 0.6 { continue }
    let a = vfx_melee_range(seed, i, 656, 0.0, 6.283185307179586)
    let sp = vfx_melee_range(seed, i, 657, 140.0, 380.0)
    vfx_melee_spark(field, palette, plane, x, y, @math.cos(a) * sp, @math.sin(a) * sp - 70.0, age, 0.6, seed + i, 5, 1, 0)
  }
  for i in (0)..<(26) {
    let age = time - i.to_double() * 0.004
    if age < 0.0 || age > 2.6 { continue }
    let vx = vfx_melee_range(seed, i, 658, -80.0, 110.0)
    let vy = -vfx_melee_range(seed, i, 659, 140.0, 340.0)
    let (px, py) = vfx_melee_particle(x + vfx_melee_range(seed, i, 660, -8.0, 8.0), -3.0, vx, vy, age, 100.0, 0.4)
    vfx_impact_rock(field, palette, plane, px, vfx_melee_min(0.0, py), 1.0 + (i % 3).to_double(), age * 9.0, 1.0 - age / 2.6, seed + i)
  }
  for i in (0)..<(80) {
    let age = time - vfx_melee_range(seed, i, 661, 0.0, 0.05)
    if age < 0.0 || age > 2.2 { continue }
    let u = vfx_melee_range(seed, i, 662, -1.0, 1.0)
    let a = -vfx_melee_pi / 2.0 + u * 0.7 + 0.15
    let sp = vfx_melee_range(seed, i, 663, 90.0, 270.0) * (1.0 - 0.4 * u.abs())
    let (px, py) = vfx_melee_particle(x + u * 6.0, -1.0, @math.cos(a) * sp, @math.sin(a) * sp, age, 120.0, 0.25)
    vfx_move_dot(field, palette, plane, px, vfx_melee_min(-1.0, py), 2, 1 + i % 3, 1.0 - age / 2.2, seed + i, 0)
  }
  let fade = 1.0 - vfx_melee_smooth(4.2, 5.2, time)
  let rx = 22.0 * scale * vfx_melee_min(1.0, time / 0.08)
  for y in (0)..=(2) {
    for px in (-rx).floor().to_int()..=(rx).ceil().to_int() {
      let dx = (px.to_double() + 0.5) / rx
      let dy = (y.to_double() + 0.5) / 4.0
      let d = (dx * dx + dy * dy).sqrt()
      if d > 1.0 { continue }
      let t = @math.pow(vfx_melee_clamp(1.0 - time / 1.8, 0.0, 1.0), 1.4) * (1.25 - d) - vfx_melee_rng(seed, px * 31 + y, 664) * 0.35
      if t > 0.06 { vfx_move_dot(field, palette, plane, x + px.to_double(), y.to_double(), 0, vfx_melee_stop((t * 8.0).round().to_int(), 9), fade, seed + px, 40) }
      else { vfx_move_dot(field, palette, plane, x + px.to_double(), y.to_double(), 4, 0, fade, seed + px, 0) }
    }
  }
  vfx_move_glow(field, plane, x, y, 60.0, 0.6 * @math.exp(-time / 0.12))
}

fn vfx_move_earth_spike(field : CreatureField, palette : FixedArray[FixedArray[Int32]], plane : VfxMeleePlane, x : Double, time : Double, seed : Int32) -> Unit {
  let height = 62.0
  let up = 0.34
  let split = 1.5
  let grow = fn(at : Double) -> Double { if time < at { 0.0 } else { vfx_melee_out_back(vfx_melee_clamp((time - at) / 0.09, 0.0, 1.0), 2.2) } }
  let heat = if time < up { vfx_melee_smooth(0.0, up, time) } else { 1.0 - vfx_melee_smooth(up, up + 0.9, time) }
  let fade = 1.0 - vfx_melee_smooth(2.3, 3.1, time)
  for i in (0)..<(4) {
    let side = if i % 2 == 0 { -1.0 } else { 1.0 }
    let reach = (if i < 2 { 40.0 } else { 18.0 }) * vfx_melee_out_cubic(vfx_melee_clamp((time - 0.02) / 0.24, 0.0, 1.0))
    let mut px = x
    let mut py = 0.0
    let mut d = 0.0
    while d < reach {
      let step = 2.0
      px += side * step
      py = vfx_melee_min(5.0, vfx_melee_max(0.0, py + vfx_melee_range(seed, i * 30 + d.to_int(), 671, -0.3, 1.0)))
      vfx_move_line(field, palette, plane, px - side * step, py, px, py, if heat > 0.65 { 5 } else if heat > 0.35 { 1 } else { 2 }, 4, fade, seed + i, if heat > 0.12 { 25 } else { 0 })
      d += step
    }
  }
  let spikes = [(-10.5, 32.2, 13.6, -9.0, 0.385, true), (11.2, 24.8, 12.4, 8.0, 0.425, false), (0.0, 62.0, 22.3, 0.0, 0.34, false)]
  for i in (0)..<(spikes.length()) {
    let (sx, h, w, lean, at, _back) = spikes[i]
    let g = grow(at)
    if g <= 0.0 { continue }
    let sink = if time > split { vfx_melee_smooth(split + 0.42, split + 0.97, time) * h * 0.38 } else { 0.0 }
    let half_gap = if time > split { vfx_melee_smooth(split, split + 0.1, time) * (if i == 2 { 3.0 } else { 2.0 }) } else { 0.0 }
    let top = if time < split { 1.0 } else { 1.0 - vfx_melee_smooth(split + 0.04, split + 0.46, time) * 0.68 }
    for half in [-1.0, 1.0] {
      for py in (0)..<(h * g * top).floor().to_int() {
        let u = py.to_double() / vfx_melee_max(1.0, h * g)
        let centre = x + sx + lean * u + half * half_gap / 2.0
        let hw = w / 2.0 * @math.pow(1.0 - u, 0.85)
        if hw < 0.8 && half > 0.0 { continue }
        for px in (-hw).ceil().to_int()..=(hw).ceil().to_int() {
          let edge = px.to_double().abs() > hw - 1.0
          let mat = if edge { 4 } else if px.to_double() < -hw * 0.25 { 1 } else if px.to_double() > hw * 0.35 { 2 } else { 0 }
          let stop = if edge { 0 } else if px == 0 { 4 } else if px < 0 { 3 } else { 1 }
          vfx_move_dot(field, palette, plane, centre + px.to_double(), sink - py.to_double(), mat, stop, fade, seed + i * 1000 + py * 31 + px, if px == 0 { 35 } else { 0 })
        }
      }
    }
  }
  for i in (0)..<(65) {
    let born = if i < 19 { 0.34 } else if i < 41 { 0.385 } else { 0.425 }
    let age = time - born - vfx_melee_range(seed, i, 672, 0.0, 0.04)
    if age < 0.0 || age > 2.0 { continue }
    let a = -vfx_melee_pi / 2.0 + vfx_melee_range(seed, i, 673, -1.1, 1.1)
    let sp = vfx_melee_range(seed, i, 674, 90.0, 330.0)
    let (px, py) = vfx_melee_particle(x, -1.0, @math.cos(a) * sp, @math.sin(a) * sp, age, 120.0, 0.3)
    vfx_move_dot(field, palette, plane, px, vfx_melee_min(-1.0, py), 2, 1 + i % 3, 1.0 - age / 2.0, seed + i, 0)
  }
  for i in (0)..<(28) {
    let age = time - 0.34 - i.to_double() * 0.025
    if age < 0.0 || age > 1.6 { continue }
    let side = if i % 2 == 0 { -1.0 } else { 1.0 }
    let (px, py) = vfx_melee_particle(x + side * 6.0, -4.0, side * 90.0, -10.0, age, -8.0, 4.5)
    vfx_move_disc(field, palette, plane, px, py, 3.0 + age * 3.0, 3, 2, 0.4 * (1.0 - age / 1.6), seed + i, 0)
  }
  let e = time - 0.34
  if e > 0.0 && e < 0.2 {
    let g = grow(0.34)
    vfx_move_line(field, palette, plane, x - 10.0 * (1.0 - e / 0.2), -height * g, x + 10.0 * (1.0 - e / 0.2), -height * g, 5, 4, 1.0 - e / 0.2, seed, 70)
  }
  vfx_move_glow(field, plane, x, -3.0, 26.0, 0.35 * heat * fade)
}
fn vfx_move_meteor(field : CreatureField, palette : FixedArray[FixedArray[Int32]], plane : VfxMeleePlane, x : Double, time : Double, seed : Int32) -> Unit {
  let hit = 0.62
  let pos = fn(t : Double) -> (Double, Double) {
    let u = vfx_melee_clamp(t / hit, 0.0, 1.0)
    let k = u * u * 0.35 + u * 0.65
    (x - 112.0 * (1.0 - k), -142.0 * (1.0 - k))
  }
  if time < hit {
    let (px, py) = pos(time)
    let ux = 112.0 / (112.0 * 112.0 + 142.0 * 142.0).sqrt()
    let uy = 142.0 / (112.0 * 112.0 + 142.0 * 142.0).sqrt()
    for i in (0)..<(4) {
      let len = [36.0, 26.0, 26.0, 16.0][i]
      let w = [7.0, 7.5, 7.5, 8.0][i]
      let off = [0.0, -2.5, 2.5, 0.0][i]
      let mut d = 0.0
      while d < len {
        let u = d / len
        let half = w * (1.0 - u) * (0.8 + 0.2 * @math.sin(time * 31.0 + d + i.to_double()))
        let mut o = -half
        while o <= half {
          vfx_move_dot(field, palette, plane, px - uy * off - ux * d - uy * o, py + ux * off - uy * d + ux * o, 0, if u < 0.25 { 4 } else if u < 0.65 { 3 } else { 1 }, 1.0 - u * 0.5, seed + i * 31 + d.to_int(), if u < 0.3 { 50 } else { 15 })
          o += 0.5
        }
        d += 0.5
      }
    }
    for yy in (-9)..=(9) {
      for xx in (-9)..=(9) {
        let dx = xx.to_double() + 0.5
        let dy = yy.to_double() + 0.5
        let d = (dx * dx + dy * dy).sqrt()
        let a = @math.atan2(dy, dx)
        let rr = 6.5 * (1.0 + 0.18 * @math.sin(a * 2.2 + 3.0) + 0.1 * @math.sin(a * 5.0))
        if d > rr + 1.0 { continue }
        let face = (dx * ux + dy * uy) / vfx_melee_max(1.0, d)
        let heat = face * 0.6 + 0.5 - d / rr * 0.25
        let mat = if d > rr { 4 } else if heat > 0.62 { 0 } else if heat > 0.42 { 1 } else if dx * -0.6 + dy * -0.8 > 0.0 { 2 } else { 4 }
        vfx_move_dot(field, palette, plane, px + dx, py + dy, mat, if mat == 0 { 4 } else { 2 }, 1.0, seed + xx * 31 + yy, if heat > 0.62 { 55 } else { 0 })
      }
    }
    vfx_move_glow(field, plane, px, py, 46.0, 0.55)
  } else {
    let q = time - hit
    let fade = 1.0 - vfx_melee_smooth(3.9, 4.8, time)
    let rx = 36.0 * vfx_melee_min(1.0, q / 0.08)
    for y in (-1)..=(3) {
      for px in (-rx).floor().to_int()..=(rx).ceil().to_int() {
        let dx = (px.to_double() + 0.5) / rx
        let dy = (y.to_double() + 0.5) / 6.0
        let d = (dx * dx + dy * dy).sqrt()
        if d > 1.0 { continue }
        let t = @math.pow(vfx_melee_clamp(1.0 - q / 2.6, 0.0, 1.0), 1.3) * (1.25 - d) - vfx_melee_rng(seed, px * 31 + y, 741) * 0.35
        if t > 0.06 { vfx_move_dot(field, palette, plane, x + px.to_double(), y.to_double(), 0, vfx_melee_stop((t * 8.0).round().to_int(), 9), fade, seed + px, 45) }
        else { vfx_move_dot(field, palette, plane, x + px.to_double(), y.to_double(), 4, 0, fade, seed + px, 0) }
      }
    }
    if q < 0.5 {
      let k = q / 0.5
      let r = 110.0 * vfx_melee_out_cubic(k)
      for half in [-1, 1] {
        for j in (0)..<(r.to_int() * 2 + 1) {
          let a = j.to_double() * 6.283185307179586 / (r.to_int() * 2).to_double()
          if (if @math.sin(a) < 0.0 { -1 } else { 1 }) == half { vfx_move_dot(field, palette, plane, x + @math.cos(a) * r, 0.5 + @math.sin(a) * r * 0.16, if half < 0 { 2 } else { 1 }, 4, 1.15 - k, seed + j, 25) }
        }
      }
    }
    for i in (0)..<(34) {
      let age = q - i.to_double() * 0.002
      if age < 0.0 || age > 1.1 { continue }
      let a = -vfx_melee_pi / 2.0 + vfx_melee_range(seed, i, 742, -1.3, 1.3) + 0.25
      let sp = vfx_melee_range(seed, i, 743, 50.0, 210.0)
      let (px, py) = vfx_melee_particle(x + vfx_melee_range(seed, i, 744, -6.0, 6.0), -6.0, @math.cos(a) * sp, @math.sin(a) * sp * 0.75 - 30.0, age, 70.0, 2.5)
      vfx_move_disc(field, palette, plane, px, py, 5.0 + age * 4.0, 0, if age < 0.35 { 4 } else { 2 }, 0.7 * (1.0 - age / 1.1), seed + i, 35)
    }
    for i in (0)..<(20) {
      let age = q - i.to_double() * 0.004
      if age < 0.0 || age > 2.8 { continue }
      let a = vfx_melee_range(seed, i, 745, vfx_melee_pi, 6.283185307179586)
      let d = vfx_melee_range(seed, i, 746, 4.0, 18.0)
      let (px, py, _, _) = vfx_projectile_wake(x + @math.cos(a) * d, -18.0, @math.cos(a) * 25.0, -70.0, age, 0.0, 2.0, -30.0)
      vfx_move_disc(field, palette, plane, px, py, 8.0 + age * 3.0, 3, 2, 0.4 * (1.0 - age / 2.8), seed + i, 0)
    }
    for i in (0)..<(90) {
      let age = q - i.to_double() * 0.001
      if age < 0.0 || age > 0.7 { continue }
      let a = -vfx_melee_pi / 2.0 + vfx_melee_range(seed, i, 747, -1.3, 1.3) + 0.15
      let sp = vfx_melee_range(seed, i, 748, 100.0, 300.0)
      vfx_melee_spark(field, palette, plane, x, -4.0, @math.cos(a) * sp, @math.sin(a) * sp, age, 0.7, seed + i, 5, 1, 0)
    }
    for i in (0)..<(28) {
      let age = q - i.to_double() * 0.004
      if age < 0.0 || age > 2.8 { continue }
      let vx = vfx_melee_range(seed, i, 749, -80.0, 110.0)
      let vy = -vfx_melee_range(seed, i, 750, 140.0, 340.0)
      let (px, py) = vfx_melee_particle(x + vfx_melee_range(seed, i, 751, -8.0, 8.0), -3.0, vx, vy, age, 100.0, 0.4)
      vfx_impact_rock(field, palette, plane, px, vfx_melee_min(0.0, py), 1.0 + (i % 3).to_double(), age * 9.0, 1.0 - age / 2.8, seed + i)
    }
    if q < 0.08 {
      let f = q / 0.08
      vfx_move_disc(field, palette, plane, x, -6.0, 11.0 * (1.0 - f * 0.3) + 1.5, 2, 3, 1.0, seed, 0)
      vfx_move_disc(field, palette, plane, x, -6.0, 11.0 * (1.0 - f * 0.3), if f < 0.5 { 0 } else { 2 }, 4, 1.0, seed + 1, 60)
      vfx_move_disc(field, palette, plane, x, -6.0, 7.0 * (1.0 - f * 0.3), 5, 4, 1.0, seed + 2, 75)
    }
    vfx_move_glow(field, plane, x, -40.0, 100.0, 0.95 * @math.exp(-q / 0.2))
  }
}
