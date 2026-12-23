///| Move variants 4..7: ground pound, holy smite, ice lance and lightning call.
fn vfx_move_ground_pound(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let plane = vfx_move_plane(304, 204, 152, true)
  let land = 0.62
  let tx = 80.0
  let y = if time < 0.03 { -10.0 * vfx_melee_out_cubic(time / 0.03) } else if time < 0.42 { -10.0 - 52.0 * vfx_melee_smooth(0.03, 0.26, time) } else if time < land { -62.0 + 58.0 * vfx_melee_in_quad(vfx_melee_clamp((time - 0.42) / (land - 0.42), 0.0, 1.0)) } else { 0.0 }
  vfx_move_target(field, palette, plane, tx, time - land - 0.14, 3.0, 0, seed)
  vfx_move_actor(field, palette, plane, 0.0, y, if time < land { -1.0 } else { 8.0 - 3.0 * vfx_melee_smooth(land + 0.8, land + 1.8, time) }, if time < land { -1.0 } else { 5.0 - 2.0 * vfx_melee_smooth(land + 1.3, land + 1.8, time) }, 0, 0.0, 1.0, seed)
  let q = time - land
  if q >= 0.0 {
    let heat = @math.pow(vfx_melee_clamp(1.0 - q / 0.8, 0.0, 1.0), 1.4)
    let fade = 1.0 - vfx_melee_smooth(2.3, 3.05, time)
    for x in (-12)..=(11){
      let u = (x.to_double() + 0.5).abs() / 12.0
      let dep = (2.6 * (1.0 - u * u)).round().to_int()
      if u < 0.84 {
        for py in (0)..<(dep){ vfx_move_dot(field, palette, plane, x.to_double(), py.to_double(), 4, 0, fade, seed + x, 0) }
        vfx_move_dot(field, palette, plane, x.to_double(), dep.to_double(), if heat > 0.5 { 0 } else { 2 }, 4, fade, seed + x + 1, 35)
      }
    }
    vfx_impact_cracks(field, palette, plane, 0.0, 10, 58.0, 22.0, vfx_melee_clamp(q / 0.1, 0.0, 1.0), heat, fade, seed + 3)
    let front = 7.0 + 97.0 * vfx_melee_out_cubic(vfx_melee_clamp((q - 0.015) / 0.6, 0.0, 1.0))
    let u = vfx_melee_clamp((q - 0.015) / 0.7, 0.0, 1.0)
    if q >= 0.015 && u < 0.9 {
      for half in [-1, 1] {
        for j in (0)..<(front.to_int() * 2 + 1) {
          let a = j.to_double() * 6.283185307179586 / (front.to_int() * 2).to_double()
          if (if @math.sin(a) < 0.0 { -1 } else { 1 }) == half { vfx_move_dot(field, palette, plane, @math.cos(a) * (front + 1.0), 0.5 + @math.sin(a) * (front + 1.0) * 0.16, if u < 0.35 { 0 } else { 2 }, 4, if u < 0.55 { 1.1 } else { (0.9 - u) / 0.35 }, seed + j, 20) }
        }
      }
    }
    let fu = vfx_melee_clamp((q - 0.03) / 0.76, 0.0, 1.0)
    if q >= 0.03 && fu < 1.0 {
      let h = 6.0 + 28.0 * @math.pow(1.0 - fu, 0.75)
      let w = 1.5 + 5.0 * @math.pow(1.0 - fu, 0.9)
      let k = if fu < 0.7 { 1.0 } else { (1.0 - fu) / 0.3 }
      for side in [-1.0, 1.0] { vfx_impact_front(field, palette, plane, side * front, side, h, w, if fu < 0.14 { 5 } else { 0 }, if fu < 0.34 { 1 } else { 2 }, 3, k, seed) }
    }
    if q < 0.035 { vfx_move_disc(field, palette, plane, 0.0, -1.0, 18.0, 5, 4, 1.0, seed, 80); vfx_impact_star(field, palette, plane, 0.0, -1.0, 7, 0.0, 1.0, 1.0, seed, 24.0, 1.8, 1, 0, 5, 5) }
    for i in (0)..<(56) {
      let age = q - i.to_double() * 0.001
      if age < 0.0 || age > 0.65 { continue }
      let a = -vfx_melee_pi / 2.0 + vfx_melee_range(seed, i, 761, -1.15, 1.15)
      let sp = vfx_melee_range(seed, i, 762, 200.0, 500.0)
      vfx_melee_spark(field, palette, plane, 0.0, -1.0, @math.cos(a) * sp, @math.sin(a) * sp, age, 0.65, seed + i, 5, 1, 0)
    }
    for i in (0)..<(20) {
      let age = q - i.to_double() * 0.01
      if age < 0.0 || age > 2.7 { continue }
      let size = if i < 3 { 4.0 } else { 1.0 + (i % 3).to_double() }
      let a = -vfx_melee_pi / 2.0 + vfx_melee_range(seed, i, 763, -0.5, 0.5)
      let sp = vfx_melee_range(seed, i, 764, 170.0, 380.0) * (if size > 3.0 { 0.6 } else { 1.0 })
      let (px, py) = vfx_melee_particle(vfx_melee_range(seed, i, 765, -7.0, 7.0), -2.0, @math.cos(a) * sp, @math.sin(a) * sp, age, 100.0, 0.4)
      vfx_impact_rock(field, palette, plane, px, vfx_melee_min(0.0, py), size, age * 8.0, 1.0 - age / 2.7, seed + i)
    }
    for i in (0)..<(38) {
      let age = q - i.to_double() * 0.035
      if age < 0.0 || age > 2.7 { continue }
      let side = if i % 2 == 0 { -1.0 } else { 1.0 }
      let (px, py) = vfx_melee_particle(side * 8.0, -6.0, side * 30.0, -80.0, age, -10.0, 2.5)
      vfx_move_disc(field, palette, plane, px, py, 4.0 + age * 4.0, 3, 2, 0.35 * (1.0 - age / 2.7), seed + i, 0)
    }
    vfx_move_glow(field, plane, 0.0, 1.0, 46.0, 0.35 * heat)
  }
  vfx_move_dust(field, palette, plane, 0.0, time - 0.03, 8, seed + 9, 0.0)
  vfx_move_straw(field, palette, plane, tx, time - land - 0.14, 26, seed + 11)
}

fn vfx_move_holy_smite(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let plane = vfx_move_plane(252, 182, 42, true)
  let bolt = 0.47
  let tx = 118.0
  vfx_move_target(field, palette, plane, tx, time - bolt, 2.8, 5, seed)
  let up = vfx_melee_smooth(0.0, 0.26, time) * (1.0 - vfx_melee_smooth(bolt, bolt + 0.2, time))
  vfx_move_actor(field, palette, plane, 0.0, -up * 2.0, if time < bolt { -1.0 } else { 5.0 - 2.0 * vfx_melee_smooth(1.1, 1.7, time) }, if time < bolt { -2.0 } else { 5.0 - 2.0 * vfx_melee_smooth(1.1, 1.7, time) }, 0, 0.0, 1.0, seed)
  vfx_move_smite(field, palette, plane, tx, time, seed + 3)
  vfx_move_dust(field, palette, plane, 14.0, time - bolt, 6, seed + 5, 1.0)
  vfx_move_straw(field, palette, plane, tx, time - bolt, 24, seed + 7)
}

fn vfx_move_ice_lance(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let plane = vfx_move_plane(310, 136, 86, true)
  let throw_at = 0.8
  let fly = 0.34
  let hit = throw_at + fly
  let tx = 170.0
  vfx_move_target(field, palette, plane, tx, time - hit, 2.4, 2, seed)
  let x = if time < throw_at { -3.0 } else if time < hit { -3.0 + 12.0 * vfx_melee_smooth(throw_at, throw_at + 0.08, time) } else { 9.0 - 12.0 * vfx_melee_smooth(hit + 0.9, hit + 1.4, time) }
  vfx_move_actor(field, palette, plane, x, 0.0, if time < hit { 4.0 } else { 3.0 }, if time < throw_at { 2.0 } else if time < hit { 6.0 } else { 3.0 }, 0, 0.0, 1.0, seed)
  if time >= 0.06 && time < throw_at { vfx_move_charge(field, palette, plane, 18.0, -24.0, time - 0.06, seed + 3, false) }
  if time >= throw_at && time < hit { vfx_move_ice_lance_cue(field, palette, plane, 34.0 + (time - throw_at) * ((170.0 - 34.0) / fly), -24.0, time - throw_at, seed + 5) }
  if time >= hit { vfx_move_snowflake(field, palette, plane, tx, -26.0, time - hit, seed + 7) }
  vfx_move_dust(field, palette, plane, 13.0, time - throw_at, 6, seed + 9, 1.0)
  vfx_move_straw(field, palette, plane, tx, time - hit, 12, seed + 11)
}

fn vfx_move_lightning_call(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let plane = vfx_move_plane(290, 266, 42, true)
  let bolt = 0.76
  let tx = 130.0
  vfx_move_target(field, palette, plane, tx, time - bolt, 2.8, 1, seed)
  let up = vfx_melee_smooth(0.0, 0.26, time) * (1.0 - vfx_melee_smooth(bolt, bolt + 0.2, time))
  vfx_move_actor(field, palette, plane, 0.0, -up * 2.0, if time < bolt { 1.0 } else { 5.0 - 2.0 * vfx_melee_smooth(1.4, 2.0, time) }, if time < bolt { -2.0 } else { 5.0 - 2.0 * vfx_melee_smooth(1.4, 2.0, time) }, 0, 0.0, 1.0, seed)
  vfx_move_lightning(field, palette, plane, tx, time, seed + 3)
  vfx_move_dust(field, palette, plane, 14.0, time - bolt, 6, seed + 5, 1.0)
  vfx_move_straw(field, palette, plane, tx, time - bolt, 24, seed + 7)
}
///| Shared move cues: smite, ice lance, snowflake burst and lightning strike.
fn vfx_move_smite(field : CreatureField, palette : FixedArray[FixedArray[Int32]], plane : VfxMeleePlane, x : Double, time : Double, seed : Int32) -> Unit {
  let mark = 0.42
  let hit = 0.54
  let top = -148.0
  if time < hit {
    let u = vfx_melee_clamp(time / mark, 0.0, 1.0)
    let k = vfx_melee_smooth(0.0, 0.08, time)
    let spin = time * 3.0
    let rr = 26.0 - 18.0 * vfx_melee_in_out_sine(u)
    for j in (0)..<(80) {
      let a = j.to_double() * 6.283185307179586 / 80.0
      let mat = if @math.sin(a * 4.0 + spin) > 0.0 { 5 } else { 1 }
      vfx_move_dot(field, palette, plane, x + @math.cos(a) * rr, @math.sin(a) * rr * 0.38, mat, 4, k * (0.65 + 0.35 * @math.sin(time * 40.0)), seed + j, 25)
    }
    let l = (3.0 + 8.0 * vfx_melee_out_back(vfx_melee_clamp(time / 0.2, 0.0, 1.0), 2.0)) * (if time > mark { 1.0 + 0.6 * vfx_melee_clamp((time - mark) / (hit - mark), 0.0, 1.0) } else { 1.0 })
    for i in (0)..<(4) {
      let a = spin * 0.3 + i.to_double() * vfx_melee_pi / 2.0
      let len = if i % 2 == 0 { l } else { l * 0.6 }
      vfx_move_line(field, palette, plane, x, -2.0, x + @math.cos(a) * len, -2.0 + @math.sin(a) * len, 5, 4, 1.2 - time * 0.2, seed + i, 45)
    }
    vfx_move_dot(field, palette, plane, x, -2.0, 5, 4, 1.0, seed, 70)
    vfx_move_glow(field, plane, x, -2.0, 14.0 + 10.0 * u, 0.5 * k)
  }
  if time >= mark && time < hit + 0.06 {
    let u = vfx_melee_clamp((time - mark) / (hit - mark), 0.0, 1.0)
    let y1 = if time >= hit { 0.0 } else { top - 6.0 + 148.0 * u * u * u }
    let y0 = vfx_melee_max(top + 5.0, y1 - 44.0 * (if time >= hit { 1.0 - (time - hit) / 0.06 } else { 1.0 }))
    if y1 >= top + 12.0 {
      for dx in [-5.0, -2.0, 2.0, 5.0] { vfx_move_line(field, palette, plane, x + dx, vfx_melee_max(top, y0 - 70.0), x + dx, y0, 0, 4, 0.7, seed + dx.to_int(), 20) }
      vfx_move_line(field, palette, plane, x, y0, x, y1 - 3.0, 5, 4, 1.0, seed, 70)
      vfx_move_line(field, palette, plane, x - 4.0, y1 - 6.0, x + 4.0, y1 - 1.0, 5, 4, 1.0, seed + 1, 80)
      vfx_move_glow(field, plane, x, y1 - 4.0, 22.0, 0.5)
    }
  }
  let q = time - hit
  if q >= 0.0 {
    let grow = vfx_melee_out_cubic(vfx_melee_clamp(q / 0.1, 0.0, 1.0))
    for i in (0)..<(7) {
      let a = 0.12 + i.to_double() / 6.0 * (vfx_melee_pi - 0.24) + vfx_melee_range(seed, i, 681, -0.12, 0.12)
      let l = vfx_melee_range(seed, i, 682, 30.0, 54.0) * (if @math.sin(a).abs() > 0.7 { 0.6 } else { 1.0 })
      let n = ((l * grow) / 2.0).floor().to_int()
      for j in (0)..<(n) {
        let d0 = j.to_double() * 2.0
        let d1 = vfx_melee_min(l * grow, d0 + 2.0)
        let heat = vfx_melee_clamp(1.0 - q / vfx_melee_range(seed, i, 683, 1.6, 2.1) - d0 / l * 0.5, 0.0, 1.0)
        let mat = if heat > 0.85 { 5 } else if heat > 0.65 { 0 } else if heat > 0.45 { 1 } else if heat > 0.3 { 2 } else if heat > 0.18 { 3 } else { 4 }
        vfx_move_line(field, palette, plane, x + @math.cos(a) * d0, @math.sin(a) * d0 * 0.38, x + @math.cos(a) * d1, @math.sin(a) * d1 * 0.38, mat, 4, 1.0, seed + i, if heat > 0.18 { 35 } else { 0 })
      }
    }
    if q < 0.42 {
      let k = q / 0.42
      let r = 6.0 + 84.0 * vfx_melee_out_cubic(k)
      for half in [-1, 1] {
        for j in (0)..<(r.to_int() * 2 + 1) {
          let a = j.to_double() * 6.283185307179586 / (r.to_int() * 2).to_double()
          if (if @math.sin(a) < 0.0 { -1 } else { 1 }) == half { vfx_move_dot(field, palette, plane, x + @math.cos(a) * r, @math.sin(a) * r * 0.176, 0, 4, 1.15 - k, seed + j, 25) }
        }
      }
    }
    if q < 0.28 {
      let d = q / 0.28
      let r = 8.0 + 40.0 * vfx_melee_out_cubic(d)
      for j in (0)..<(100) {
        let a = vfx_melee_pi + j.to_double() * vfx_melee_pi / 100.0
        vfx_move_dot(field, palette, plane, x + @math.cos(a) * r, @math.sin(a) * r, if d < 0.2 { 5 } else { 1 }, 4, 1.1 - d, seed + j, 30)
      }
    }
    if q < 0.07 {
      vfx_move_disc(field, palette, plane, x, -6.0, 16.0, 5, 4, 1.0, seed, 80)
      vfx_move_disc(field, palette, plane, x, -6.0, 19.0, 0, 3, 0.6, seed + 1, 30)
    }
    for i in (0)..<(60) {
      let age = q - i.to_double() * 0.001
      if age < 0.0 || age > 0.75 { continue }
      let a = -vfx_melee_pi / 2.0 + vfx_melee_range(seed, i, 684, -1.25, 1.25)
      let sp = vfx_melee_range(seed, i, 685, 110.0, 280.0)
      vfx_melee_spark(field, palette, plane, x, -2.0, @math.cos(a) * sp, @math.sin(a) * sp, age, 0.75, seed + i, 5, 1, 0)
    }
    for i in (0)..<(14) {
      let age = q - i.to_double() * 0.004
      if age < 0.0 || age > 1.8 { continue }
      let a = -vfx_melee_pi / 2.0 + vfx_melee_range(seed, i, 686, -1.2, 1.2)
      let sp = vfx_melee_range(seed, i, 687, 90.0, 230.0)
      let (px, py) = vfx_melee_particle(x, -2.0, @math.cos(a) * sp, @math.sin(a) * sp, age, 100.0, 0.4)
      vfx_impact_rock(field, palette, plane, px, vfx_melee_min(0.0, py), 1.0 + (i % 3).to_double(), age * 8.0, 1.0 - age / 1.8, seed + i)
    }
    vfx_move_glow(field, plane, x, -24.0, 92.0, 0.6 * (1.0 - vfx_melee_smooth(0.0, 0.6, q)))
  }
}

fn vfx_move_ice_lance_cue(field : CreatureField, palette : FixedArray[FixedArray[Int32]], plane : VfxMeleePlane, x : Double, y : Double, time : Double, seed : Int32) -> Unit {
  let length = 40.0
  let ph = vfx_projectile_wrap(time, 0.8)
  for i in (0)..<(14) {
    let life = vfx_melee_range(seed, i, 691, 0.35, 0.55)
    let born = vfx_melee_rng(seed, i, 692) * 0.8
    let age = vfx_projectile_wrap(ph - born, 0.8)
    if age > life { continue }
    let k = age / life
    let x0 = x - length + vfx_melee_range(seed, i, 693, 2.0, 8.0)
    let (px, py, _, _) = vfx_projectile_wake(x0, y + vfx_melee_range(seed, i, 694, -2.5, 2.5), -vfx_melee_range(seed, i, 695, 150.0, 230.0), (if vfx_melee_rng(seed, i, 696) < 0.5 { -1.0 } else { 1.0 }) * vfx_melee_range(seed, i, 697, 8.0, 30.0), age, 0.0, 2.2, 0.0)
    vfx_move_disc(field, palette, plane, px, py, 1.2 + 5.5 * k, 2, 4, 0.5 * @math.pow(1.0 - k, 1.3), seed + i, 15)
  }
  for i in (0)..<(9) {
    let life = vfx_melee_range(seed, i, 698, 0.4, 0.6)
    let born = vfx_melee_rng(seed, i, 699) * 0.8
    let age = vfx_projectile_wrap(ph - born, 0.8)
    if age > life { continue }
    let k = age / life
    let (px, py, _, _) = vfx_projectile_wake(x + vfx_melee_range(seed, i, 700, -40.0, -6.0), y + vfx_melee_range(seed, i, 701, -3.0, 3.0), -vfx_melee_range(seed, i, 702, 170.0, 260.0), vfx_melee_range(seed, i, 703, -35.0, 35.0), age, 0.0, 1.2, 60.0)
    let a = vfx_melee_range(seed, i, 704, 0.0, 6.283185307179586) + age * 14.0
    let l = vfx_melee_range(seed, i, 705, 1.2, 2.2)
    vfx_move_line(field, palette, plane, px - @math.cos(a) * l, py - @math.sin(a) * l, px + @math.cos(a) * l, py + @math.sin(a) * l, 2, 4, 1.0 - k, seed + i, 30)
  }
  for i in (0)..<(3) {
    let q = (ph * 3.0 + i.to_double() / 3.0) % 1.0
    if q > 0.8 { continue }
    let rx = 1.2 + q * 2.6
    let ry = 4.5 + q * 8.0
    for j in (0)..<(40) {
      let a = j.to_double() * 6.283185307179586 / 40.0
      let px = x - 4.0 - q * 60.0 + @math.cos(a) * rx
      let py = y + @math.sin(a) * ry
      if py.abs() < 4.6 && px > x - length - 2.0 { continue }
      vfx_move_dot(field, palette, plane, px, py, if @math.cos(a) > 0.0 { 5 } else { 2 }, 4, 1.0, seed + i * 40 + j, 25)
    }
  }
  for py in (-5)..=(5) {
    for px in (-41)..=(0) {
      let xx = px.to_double()
      let half = if xx > -16.0 { 3.5 * (-xx / 16.0) + 0.3 } else if xx < -length + 3.0 { 3.5 * (0.7 + 0.3 * (xx + length) / 3.0) } else { 3.5 }
      let v = py.to_double() / vfx_melee_max(0.5, half)
      if v.abs() > half + 0.5 { continue }
      if v.abs() > half { vfx_move_dot(field, palette, plane, x + xx, y + py.to_double(), 0, 0, 1.0, seed + px * 31 + py, 0); continue }
      let pulse = x - length + ((ph * 2.0) % 1.0) * (length + 6.0)
      let glint = -((ph * 2.0 + 0.5) % 1.0) * length * 1.2
      let hot = px > -1 || (v > -0.3 && v < 0.35 && (xx - pulse).abs() < 2.5) || (v < -0.3 && (xx - glint).abs() < 1.0)
      let stop = if hot { 4 } else if v < -0.72 { 3 } else if v < -0.36 { 4 } else if v < -0.18 { 3 } else if v < 0.38 { 2 } else if v < 0.78 { 1 } else { 0 }
      vfx_move_dot(field, palette, plane, x + xx, y + py.to_double(), 0, stop, 1.0, seed + px * 31 + py, if stop >= 3 { 40 } else { 0 })
    }
  }
  for dy in [-1.0, 1.0, -0.2] {
    let l = if dy < 0.0 { 10.0 } else if dy > 0.0 { 9.0 } else { 6.0 }
    vfx_move_line(field, palette, plane, x - length + 3.0, y + dy * 1.5, x - length + 3.0 - l, y + dy * (2.0 + l * 0.5), 2, 4, 1.0, seed + dy.to_int(), 30)
  }
  vfx_move_glow(field, plane, x - length * 0.4, y, 30.0, 0.16)
  vfx_move_glow(field, plane, x, y, 8.0, 0.4)
}

fn vfx_move_snowflake(field : CreatureField, palette : FixedArray[FixedArray[Int32]], plane : VfxMeleePlane, x : Double, y : Double, time : Double, seed : Int32) -> Unit {
  let pop = 0.16
  if time < pop {
    let k = time / pop
    for i in (0)..<(6) {
      let a = i.to_double() * 6.283185307179586 / 6.0 + time * 20.0
      let r = 1.0 + 3.2 * k * k
      vfx_move_line(field, palette, plane, x, y, x + @math.cos(a) * r, y + @math.sin(a) * r, 5, 4, 1.0, seed + i, 45)
      let bx = x + @math.cos(a) * r * 0.6
      let by2 = y + @math.sin(a) * r * 0.6
      vfx_move_line(field, palette, plane, bx, by2, bx + @math.cos(a + 0.8) * r * 0.3, by2 + @math.sin(a + 0.8) * r * 0.3, 2, 4, 1.0, seed + i + 1, 25)
    }
  }
  let q = time - pop
  if q >= 0.0 && q < 0.4 {
    if q < 0.07 { vfx_move_disc(field, palette, plane, x, y, 6.0 * (1.0 - q / 0.07) + 1.0, 5, 4, 1.0, seed, 75) }
    let l = 28.0 * @math.pow(vfx_melee_max(0.0, 1.0 - q / 0.26), 1.5)
    for dir in [-1.0, 1.0] { vfx_move_line(field, palette, plane, x - l * dir, y, x + l * dir, y, 5, 4, 1.0 - q / 0.26, seed, 55); vfx_move_line(field, palette, plane, x, y - l * 0.45 * dir, x, y + l * 0.45 * dir, 0, 4, 1.0 - q / 0.26, seed + 1, 35) }
    let e = vfx_melee_out_cubic(q / 0.4)
    vfx_move_ring(field, palette, plane, x, y, 5.0 + 34.0 * e, vfx_melee_max(1.0, 2.4 * (1.0 - e)), if q < 0.08 { 5 } else if q < 0.2 { 0 } else { 1 }, 4, 1.15 - e, seed + 2, 1.0)
  }
  let sizes = [2, 0, 1, 0, 2, 0, 1, 0, 1]
  for i in (0)..<(9) {
    let z = sizes[i]
    let r = if z == 2 { vfx_melee_range(seed, i, 711, 9.5, 11.5) } else if z == 1 { vfx_melee_range(seed, i, 711, 6.0, 7.5) } else { vfx_melee_range(seed, i, 711, 3.0, 4.5) }
    let life = vfx_melee_range(seed, i, 712, 2.1, 2.8)
    let age = q - i.to_double() * 0.008
    if age < 0.0 || age > life { continue }
    let a = i.to_double() * 6.283185307179586 / 9.0 + 0.4 + vfx_melee_range(seed, i, 713, -0.3, 0.3)
    let sp = vfx_melee_range(seed, i, 714, 80.0, 120.0) * (1.4 - r / 14.0)
    let (px, py, _, _) = vfx_projectile_wake(x, y - 48.0, @math.cos(a) * sp, @math.sin(a) * sp * 0.85 - 20.0, age, 0.0, 2.8, 26.0)
    let size = r * vfx_melee_out_back(vfx_melee_clamp(age / 0.18, 0.0, 1.0), 2.0) * vfx_melee_min(1.0, (life - age) / 0.35)
    let rot = vfx_melee_range(seed, i, 715, 0.0, 6.283185307179586) + age * vfx_melee_range(seed, i, 716, 4.0, 8.0)
    for arm in (0)..<(6) {
      let aa = rot + arm.to_double() * 6.283185307179586 / 6.0
      vfx_move_line(field, palette, plane, px, py, px + @math.cos(aa) * size, py + @math.sin(aa) * size, 5, 4, 1.0, seed + i * 7 + arm, 35)
      for side in [-1.0, 1.0] {
        let bx = px + @math.cos(aa) * size * 0.55
        let by2 = py + @math.sin(aa) * size * 0.55
        vfx_move_line(field, palette, plane, bx, by2, bx + @math.cos(aa + side * 0.65) * size * 0.3, by2 + @math.sin(aa + side * 0.65) * size * 0.3, 2, 4, 1.0, seed + i * 7 + arm + 1, 20)
      }
    }
  }
  vfx_move_glow(field, plane, x, y, 46.0, 0.3 * (1.0 - vfx_melee_smooth(pop, pop + 1.6, time)))
}

fn vfx_move_bolt(field : CreatureField, palette : FixedArray[FixedArray[Int32]], plane : VfxMeleePlane, xs : FixedArray[Double], ys : FixedArray[Double], reveal : Double, hot : Bool) -> Unit {
  let mx : Array[Double] = []
  let my : Array[Double] = []
  for i in (0)..<(xs.length()) {
    let (x, y) = vfx_melee_xy(plane, xs[i], ys[i])
    mx.push(x.to_double())
    my.push(y.to_double())
  }
  vfx_bolt(field, palette, FixedArray::from_array(mx), FixedArray::from_array(my), reveal, hot)
}

fn vfx_move_lightning(field : CreatureField, palette : FixedArray[FixedArray[Int32]], plane : VfxMeleePlane, x : Double, time : Double, seed : Int32) -> Unit {
  let charge = vfx_melee_clamp(time / 0.76, 0.0, 1.0)
  let rx = 28.0
  if time < 1.21 {
    let reveal = vfx_melee_clamp(time / 0.22, 0.0, 1.0)
    for half in [-1, 1] {
      for i in (0)..<(22) {
        let a = i.to_double() * 6.283185307179586 / 22.0 + time * 0.8
        if (if @math.sin(a) < 0.0 { -1 } else { 1 }) != half { continue }
        let from = (@math.atan2(@math.sin(a - vfx_melee_pi / 2.0), @math.cos(a - vfx_melee_pi / 2.0))).abs() / vfx_melee_pi
        if from > reveal { continue }
        for da in [0.0, 0.06, 0.12] { vfx_move_dot(field, palette, plane, x + @math.cos(a + da) * rx, @math.sin(a + da) * rx * 0.22, 0, 4, 1.0, seed + i, 30) }
      }
    }
    vfx_move_glow(field, plane, x, -2.0, 36.0, 0.12 + 0.3 * charge)
  }
  let strokes = [(0.76, 1.0), (1.04, 0.8), (1.26, 0.55)]
  let mut current = -1
  let mut age = 0.0
  let mut power = 0.0
  for i in (0)..<(strokes.length()) {
    let (t, k) = strokes[i]
    if time >= t { current = i; age = time - t; power = k }
  }
  if time >= 0.48 && time < 0.76 {
    let u = vfx_melee_clamp((time - 0.48) / 0.28, 0.0, 1.0)
    let (xs, ys) = vfx_bolt_points(x, -224.0, x, -1.0, seed)
    let mapped_x : Array[Double] = []
    let mapped_y : Array[Double] = []
    for i in (0)..<(xs.length()) { if ys[i] >= -224.0 + 223.0 * u { mapped_x.push(xs[i]); mapped_y.push(ys[i]) } }
    if mapped_x.length() > 1 { vfx_move_bolt(field, palette, plane, FixedArray::from_array(mapped_x), FixedArray::from_array(mapped_y), 1.0, true) }
  }
  if current >= 0 {
    let flick = [1.0, 0.72, 0.3, 0.95, 0.5, 0.8, 0.22][(age * 30.0).floor().to_int() % 7]
    let k = power * flick
    let (xs, ys) = vfx_bolt_points(x + vfx_melee_range(seed, 0, 721, -18.0, 18.0), -224.0, x, -1.0, seed + current * 17)
    vfx_move_bolt(field, palette, plane, xs, ys, 1.0, k > 0.3)
    for i in (0)..<(3) {
      let index = 3 + i * 5
      if index >= xs.length() { continue }
      let (bx, by) = vfx_bolt_points(xs[index], ys[index], xs[index] + (if i % 2 == 0 { -28.0 } else { 28.0 }), ys[index] + 16.0, seed + i * 19)
      vfx_move_bolt(field, palette, plane, bx, by, 1.0, k > 0.3)
    }
    vfx_move_disc(field, palette, plane, x, -1.0, 4.5 * k + 1.5, 0, 3, 1.0, seed, 0)
    vfx_move_disc(field, palette, plane, x, -1.0, 4.5 * k + 0.5, 1, 4, 1.0, seed + 1, 40)
    vfx_move_disc(field, palette, plane, x, -1.0, 4.5 * k * 0.65, 5, 4, 1.0, seed + 2, 70)
    vfx_move_glow(field, plane, x, -16.0, 96.0, 0.42 * k)
    for i in (0)..<(44) {
      let a = age - i.to_double() * 0.001
      if a < 0.0 || a > 0.55 { continue }
      let angle = -vfx_melee_pi / 2.0 + vfx_melee_range(seed, i, 722, -1.3, 1.3)
      let sp = vfx_melee_range(seed, i, 723, 110.0, 320.0)
      vfx_melee_spark(field, palette, plane, x, -2.0, @math.cos(angle) * sp, @math.sin(angle) * sp, a, 0.55, seed + i, 5, 1, 0)
    }
  }
  if time >= 0.76 {
    let front = 52.0 * vfx_melee_out_cubic(vfx_melee_clamp((time - 0.76) / 0.35, 0.0, 1.0))
    for i in (0)..<(6) {
      let side = if i % 2 == 0 { -1.0 } else { 1.0 }
      let mut d = 0.0
      while d < front * vfx_melee_range(seed, i, 724, 0.55, 1.0) {
        let step = 2.0
        let px = x + side * d
        let py = @math.sin(d * 0.7 + i.to_double()) * 1.2
        vfx_move_dot(field, palette, plane, px, py, if time < 0.9 { 5 } else { 2 }, 4, 1.0 - vfx_melee_smooth(2.3, 2.95, time), seed + i, 35)
        d += step
      }
    }
  }
}
