///| Pixelfx move choreography: actor, target, cues and layered attack timing.
fn vfx_move_plane(width : Int32, height : Int32, origin_x : Int32, ground : Bool) -> VfxMeleePlane {
  vfx_melee_plane(width, height, origin_x, ground)
}

fn vfx_move_dot(field : CreatureField, palette : FixedArray[FixedArray[Int32]], plane : VfxMeleePlane, x : Double, y : Double, material : Int32, stop : Int32, alpha : Double, seed : Int32, light : Int32) -> Unit {
  vfx_impact_dot(field, palette, plane, x, y, material, stop, alpha, seed, light)
}

fn vfx_move_line(field : CreatureField, palette : FixedArray[FixedArray[Int32]], plane : VfxMeleePlane, x0 : Double, y0 : Double, x1 : Double, y1 : Double, material : Int32, stop : Int32, alpha : Double, seed : Int32, light : Int32) -> Unit {
  vfx_impact_line(field, palette, plane, x0, y0, x1, y1, material, stop, alpha, seed, light)
}

fn vfx_move_disc(field : CreatureField, palette : FixedArray[FixedArray[Int32]], plane : VfxMeleePlane, x : Double, y : Double, radius : Double, material : Int32, stop : Int32, alpha : Double, seed : Int32, light : Int32) -> Unit {
  vfx_impact_disc(field, palette, plane, x, y, radius, material, stop, alpha, seed, light)
}

fn vfx_move_ring(field : CreatureField, palette : FixedArray[FixedArray[Int32]], plane : VfxMeleePlane, x : Double, y : Double, radius : Double, width : Double, material : Int32, stop : Int32, alpha : Double, seed : Int32, sy : Double) -> Unit {
  vfx_impact_ring(field, palette, plane, x, y, radius, width, material, stop, alpha, seed, sy)
}

fn vfx_move_glow(field : CreatureField, plane : VfxMeleePlane, x : Double, y : Double, radius : Double, power : Double) -> Unit {
  vfx_impact_glow(field, plane, x, y, radius, power)
}

fn vfx_move_actor(field : CreatureField, palette : FixedArray[FixedArray[Int32]], plane : VfxMeleePlane, x : Double, y : Double, crouch : Double, lean : Double, weapon : Int32, angle : Double, alpha : Double, seed : Int32) -> Unit {
  vfx_melee_actor(field, palette, plane, x, y, crouch, lean, weapon, angle, alpha, seed)
}

fn vfx_move_target(field : CreatureField, palette : FixedArray[FixedArray[Int32]], plane : VfxMeleePlane, x : Double, hit_age : Double, push : Double, skin : Int32, seed : Int32) -> Unit {
  let wobble = if hit_age >= 0.0 && hit_age < 1.2 { @math.sin(hit_age * 18.0) * push * 0.06 * @math.exp(-hit_age * 2.5) } else { 0.0 }
  let flash = hit_age >= 0.0 && hit_age < 0.06
  let put = fn(px : Int32, py : Int32, mat : Int32, stop : Int32) -> Unit {
    let row_offset = (wobble * (51 - py).to_double()).round().to_int()
    vfx_move_dot(field, palette, plane, x + px.to_double() - 19.0 + row_offset.to_double(), py.to_double() - 52.0, if flash { 5 } else { mat }, if flash { 4 } else { stop }, 1.0, seed + px * 31 + py, 0)
  }
  for py in (38)..<(52){ for px in (15)..<(23){ put(px, py, 4, 0) } }
  for py in (34)..<(52){ for px in (16)..<(22){ put(px, py, 2, if px < 18 { 3 } else if px > 19 { 1 } else { 2 }) } }
  for py in (18)..<(24){ for px in (1)..<(37){ put(px, py, 4, 0) } }
  for py in (19)..<(23){ for px in (1)..<(37){ put(px, py, 2, if py == 19 { 3 } else if py == 22 { 1 } else { 2 }) } }
  for side in [0, 33] {
    for py in (17)..<(25) { for px in (side)..<(side + 5) { put(px, py, 1, 3) } }
    for j in (0)..<(10) {
      let dx = if side == 0 { j } else { 4 - j }
      let dy = [0, -1, -2, -1, 0, 1, 2, 1, 0, -1][j]
      put(side + dx, 17 + dy, 1, if j % 2 == 0 { 4 } else { 2 })
    }
  }
  let sack = fn(x0 : Int32, y0 : Int32, w : Int32, h : Int32) -> Unit {
    for py in (y0)..<(y0 + h) {
      for px in (x0)..<(x0 + w) {
        let edge = px == x0 || px == x0 + w - 1 || py == y0 || py == y0 + h - 1
        let mat = if edge { 4 } else if px >= x0 + w - 4 || py >= y0 + h - 3 { 2 } else { 1 }
        put(px, py, mat, if edge { 0 } else if px == x0 + 1 || py == y0 + 1 { 3 } else { 2 })
      }
    }
  }
  sack(9, 17, 20, 24)
  for py in (19)..<(37) {
    for px in (11)..<(27){
      let d = ((px.to_double() - 18.5) * (px.to_double() - 18.5) + (py.to_double() - 27.0) * (py.to_double() - 27.0)).sqrt()
      if (d > 4.0 && d < 5.4) || d < 1.9 { put(px, py, if skin > 0 { skin } else { 0 }, 3) }
    }
  }
  for px in (10)..<(28){ put(px, 36, 2, if px % 2 == 0 { 3 } else { 1 }); put(px, 37, 2, if px % 2 == 0 { 1 } else { 2 }) }
  sack(10, 1, 18, 16)
  for ex in [14, 23] {
    for d in (-2)..=(2) { put(ex + d, 7 + d, 4, 0); put(ex - d, 7 + d, 4, 0) }
  }
  for px in (14)..<(24) { put(px, 12, 4, 0) }
  for px in (12)..<(26){ put(px, 16, 1, if px % 2 == 0 { 3 } else { 2 }); put(px, 17, 2, if px % 2 == 0 { 2 } else { 1 }) }
  if skin > 0 && hit_age > 0.08 {
    for py in (2)..<(41){
      for px in (9)..<(29){
        if vfx_melee_rng(seed, px * 41 + py, 601) < 0.35 { put(px, py, skin, 2) }
      }
    }
  }
}

fn vfx_move_straw(field : CreatureField, palette : FixedArray[FixedArray[Int32]], plane : VfxMeleePlane, x : Double, age : Double, count : Int32, seed : Int32) -> Unit {
  for i in (0)..<(count){
    let delay = vfx_melee_range(seed, i, 602, 0.0, 0.08)
    let a = age - delay
    if a < 0.0 { continue }
    let life = vfx_melee_range(seed, i, 603, 1.2, 2.2)
    if a > life { continue }
    let vx = if vfx_melee_rng(seed, i, 604) < 0.3 { vfx_melee_range(seed, i, 605, -60.0, -5.0) } else { vfx_melee_range(seed, i, 605, 10.0, 130.0) }
    let vy = -vfx_melee_range(seed, i, 606, 120.0, 5.0)
    let px = x + vfx_melee_range(seed, i, 607, -3.0, 3.0) + vx * a
    let py = -29.0 + vy * a + 105.0 * a * a
    let floor_y = if py > -1.0 { -1.0 } else { py }
    let size = if vfx_melee_rng(seed, i, 608) < 0.5 { 2 } else { 1 }
    for j in (0)..<(size){ vfx_move_dot(field, palette, plane, px + j.to_double(), floor_y, 1, if a / life < 0.4 { 4 } else if a / life < 0.8 { 2 } else { 1 }, 1.0, seed + i * 7 + j, 0) }
  }
}

fn vfx_move_dust(field : CreatureField, palette : FixedArray[FixedArray[Int32]], plane : VfxMeleePlane, x : Double, age : Double, count : Int32, seed : Int32, direction : Double) -> Unit {
  for i in (0)..<(count){
    let delay = i.to_double() * 0.006
    let a = age - delay
    if a < 0.0 || a > 0.4 { continue }
    let dir = if direction == 0.0 { if vfx_melee_rng(seed, i, 611) < 0.5 { -1.0 } else { 1.0 } } else { direction }
    let vx = dir * vfx_melee_range(seed, i, 612, 22.0, 90.0)
    let vy = -vfx_melee_range(seed, i, 613, 34.0, 6.0)
    let px = x + vfx_melee_range(seed, i, 614, -3.0, 3.0) + vx * a
    let py = -2.0 + vy * a + 55.0 * a * a
    let r = if vfx_melee_rng(seed, i, 615) < 0.45 { 2.0 } else { 1.0 }
    vfx_move_disc(field, palette, plane, px, vfx_melee_min(-1.0, py), r + a * 2.0, 3, 2, 0.55 * (1.0 - a / 0.4), seed + i, 0)
  }
}

fn vfx_move_hit_spark(field : CreatureField, palette : FixedArray[FixedArray[Int32]], plane : VfxMeleePlane, x : Double, y : Double, age : Double, seed : Int32) -> Unit {
  if age < 0.0 { return }
  let length = 34.0 * (if age < 0.025 { 1.0 } else if age < 0.058 { 1.2 } else { 1.3 })
  let width = if age < 0.025 { 2.2 } else if age < 0.058 { 1.2 } else { 0.6 }
  let from = if age < 0.025 { 0.0 } else if age < 0.058 { 0.12 } else { 0.4 }
  vfx_impact_ray(field, palette, plane, x, y, 0.1, length, width, from, seed)
  if age < 0.058 {
    let r = if age < 0.025 { 4 } else { 3 }
    for dy in (-r - 1)..=(r + 1){
      for dx in (-r - 1)..=(r + 1){
        let m = dx.abs() + dy.abs()
        if m <= r { vfx_move_dot(field, palette, plane, x + dx.to_double(), y + dy.to_double(), 5, 4, 1.0, seed + dx * 31 + dy, 65) }
      }
    }
  }
  for i in (0)..<(9){
    let a = age - i.to_double() * 0.002
    if a < 0.0 || a > 0.45 { continue }
    let angle = -0.05 + vfx_melee_range(seed, i, 621, -0.6, 0.6)
    let v = vfx_melee_range(seed, i, 622, 170.0, 360.0)
    vfx_melee_spark(field, palette, plane, x, y, @math.cos(angle) * v, @math.sin(angle) * v - 40.0, a, 0.45, seed + i, 5, 1, 0)
  }
}

///| One entry point for all twelve registered move variants.
#warnings("-unused_value")
fn vfx_fx_moves(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, phase : Double, seed : Int32, variant : Int32) -> Unit {
  let v = if variant < 0 { 0 } else { variant % 12 }
  if v == 0 { vfx_move_arrow_shot(field, palette, time, phase, seed) }
  else if v == 1 { vfx_move_dash_strike(field, palette, time, phase, seed) }
  else if v == 2 { vfx_move_earth_stomp(field, palette, time, phase, seed) }
  else if v == 3 { vfx_move_fireball_throw(field, palette, time, phase, seed) }
  else if v == 4 { vfx_move_ground_pound(field, palette, time, phase, seed) }
  else if v == 5 { vfx_move_holy_smite(field, palette, time, phase, seed) }
  else if v == 6 { vfx_move_ice_lance(field, palette, time, phase, seed) }
  else if v == 7 { vfx_move_lightning_call(field, palette, time, phase, seed) }
  else if v == 8 { vfx_move_meteor_call(field, palette, time, phase, seed) }
  else if v == 9 { vfx_move_pistol_shots(field, palette, time, phase, seed) }
  else if v == 10 { vfx_move_rocket_launcher(field, palette, time, phase, seed) }
  else { vfx_move_sword_combo(field, palette, time, phase, seed) }
}
///| Move variants 8..11: meteor call, pistol shots, rocket launcher and sword combo.
fn vfx_move_meteor_call(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let plane = vfx_move_plane(380, 240, 92, true)
  let bolt = 1.52
  let hit = 2.05
  let tx = 170.0
  vfx_move_target(field, palette, plane, tx, time - hit, 3.8, 4, seed)
  let chant = vfx_melee_smooth(0.0, 0.75, time) * (1.0 - vfx_melee_smooth(1.4, bolt, time))
  let point = vfx_melee_smooth(bolt, hit, time)
  vfx_move_actor(field, palette, plane, if time < hit { 0.0 } else { -3.0 }, -chant * 2.0, if time < bolt { 1.0 } else { 6.0 - 3.0 * vfx_melee_smooth(hit + 0.9, hit + 1.7, time) }, if time < bolt { -2.0 } else { -4.0 + 5.0 * point }, 0, 0.0, 1.0, seed)
  vfx_move_circle(field, palette, plane, 0.0, time, seed + 3)
  if time >= hit - 0.62 { vfx_move_meteor(field, palette, plane, tx, time - (hit - 0.62), seed + 5) }
  vfx_move_straw(field, palette, plane, tx, time - hit, 44, seed + 7)
}

fn vfx_move_pistol_shots(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let plane = vfx_move_plane(378, 76, 111, true)
  let shots = [0.14, 0.42, 0.7]
  let tx = 180.0
  let mx = 28.0
  let mut last_hit = -10.0
  for i in (0)..<(shots.length()){
    let shot = shots[i]
    let hit = shot + 0.12
    if time >= hit && hit > last_hit { last_hit = hit }
  }
  vfx_move_target(field, palette, plane, tx, time - last_hit, if last_hit == 0.26 || last_hit == 0.54 { -1.8 } else { 2.0 }, 0, seed)
  let mut kick = 0.0
  for i in (0)..<(shots.length()){
    let shot = shots[i]
    let age = time - shot
    if age >= 0.0 && age < 0.14 { kick = @math.sin(age / 0.14 * vfx_melee_pi) * (3.0 + i.to_double()) }
  }
  vfx_move_actor(field, palette, plane, 0.0, 0.0, 3.0, 2.0, 0, 0.0, 1.0, seed)
  vfx_move_line(field, palette, plane, 12.0, -24.0, 30.0, -32.0 - kick, 2, 2, 1.0, seed, 20)
  vfx_move_line(field, palette, plane, 27.0, -31.0 - kick, 34.0, -32.0 - kick, 4, 0, 1.0, seed + 1, 0)
  for i in (0)..<(shots.length()){
    let shot = shots[i]
    let cue_time = time - shot
    if cue_time < 0.0 || cue_time > 0.4 { continue }
    let f = if cue_time < 1.0 / 30.0 { 1 } else { 2 }
    let lobes = vfx_projectile_flash_shape(seed + i * 31, f, 1.15)
    vfx_projectile_flash(field, palette, plane, mx, -32.0, -kick * 0.02, lobes, if f == 1 { 5 } else { 0 }, 0, if f == 1 { 0 } else { 2 }, if f == 1 { 3 } else { 1 }, seed + i)
    vfx_move_glow(field, plane, mx + 4.0, -32.0, 30.0, 0.85 * @math.exp(-cue_time / 0.035))
    if cue_time < 0.12 {
      let x = mx + 4.0 + cue_time * ((tx - mx - 14.0) / 0.12)
      vfx_move_line(field, palette, plane, mx + 2.0, -32.0, x, -32.0, 5, 4, 1.0, seed + i, 65)
      vfx_move_line(field, palette, plane, mx + 2.0, -32.0, x - 18.0, -32.0, 0, 3, 0.8, seed + i + 1, 30)
    }
    if cue_time >= 0.12 { vfx_move_hit_spark(field, palette, plane, tx - 10.0, -30.0, cue_time - 0.12, seed + i * 7 + 3) }
  }
  vfx_move_straw(field, palette, plane, tx, time - last_hit, 10, seed + 11)
}

fn vfx_move_rocket_launcher(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let plane = vfx_move_plane(480, 244, 178, true)
  let fire = 0.6
  let fly = 0.56
  let hit = fire + fly
  let tx = 200.0
  let mx = 34.0
  vfx_move_target(field, palette, plane, tx, time - hit, 3.8, 4, seed)
  let kneel = vfx_melee_smooth(0.0, 0.18, time) * (1.0 - vfx_melee_smooth(hit + 1.5, hit + 2.2, time))
  let recoil = if time >= fire && time < fire + 0.36 { 6.0 * (1.0 - vfx_melee_smooth(fire, fire + 0.36, time)) } else { 0.0 }
  vfx_move_actor(field, palette, plane, -recoil, 0.0, 6.0 * kneel, 2.0 - 6.0 * kneel, 0, 0.0, 1.0, seed)
  vfx_move_line(field, palette, plane, 4.0, -24.0, 38.0, -21.0, 2, 2, 1.0, seed, 20)
  vfx_move_line(field, palette, plane, 34.0, -22.0, 44.0, -21.0, 4, 0, 1.0, seed + 1, 0)
  let cue_time = time - fire
  if cue_time >= 0.0 && cue_time < 0.1 {
    let f = if cue_time < 1.0 / 30.0 { 1 } else if cue_time < 2.0 / 30.0 { 2 } else { 3 }
    let k = if f == 1 { 1.0 } else if f == 2 { 0.82 } else { 0.55 }
    let w = if f == 1 { 1.0 } else { 1.25 }
    let lobes : Array[FixedArray[Double]] = []
    lobes.push(FixedArray::from_array([0.5, 0.0, 11.0 * k, 3.6 * w, 0.5]))
    for i in (0)..<(9){
      let u = i.to_double() / 8.0 - 0.5
      let a = u * 1.15 + vfx_melee_rng(seed, i * 3, 771) * 0.12
      let len = (17.0 + 11.0 * (1.0 - u.abs() * 1.4) + vfx_melee_rng(seed, i * 3 + 1, 772) * 7.0) * k
      lobes.push(FixedArray::from_array([2.0, a, len, (1.7 + vfx_melee_rng(seed, i * 3 + 2, 773)) * w, if f == 1 { 0.32 } else { 0.0 }]))
    }
    vfx_projectile_flash(field, palette, plane, mx, -21.0, 0.0, lobes, if f == 1 { 5 } else { 0 }, if f == 2 { 0 } else { 1 }, if f == 3 { 2 } else { 0 }, if f == 1 { 3 } else { 1 }, seed + f)
    vfx_move_glow(field, plane, mx + 8.0, -21.0, 46.0, 0.95 * @math.exp(-cue_time / 0.05))
  }
  if cue_time >= 0.0 && cue_time < fly {
    let u = cue_time / fly
    let x = mx + 10.0 + @math.pow(cue_time, 1.5) * ((tx - mx - 16.0) / @math.pow(fly, 1.5))
    let y = -21.0 - @math.sin(u * vfx_melee_pi) * 3.0
    for i in (0)..<(18){
      let age = cue_time - i.to_double() * 0.025
      if age < 0.0 || age > 1.8 { continue }
      let px = x - i.to_double() * 4.0
      vfx_move_disc(field, palette, plane, px - 8.0, y + 1.0, 2.0 + age * 3.5, 3, 2, 0.4 * (1.0 - age / 1.8), seed + i, 0)
    }
    let j = 16.0 + 4.0 * @math.sin(cue_time * 51.0)
    for d in (0)..<(j.to_int()){
      let v = d.to_double() / j
      vfx_move_dot(field, palette, plane, x - 14.0 - d.to_double(), y, if v < 0.3 { 5 } else if v < 0.65 { 0 } else { 2 }, 4, 1.0, seed + d, 45)
    }
    vfx_move_line(field, palette, plane, x - 13.0, y - 3.0, x + 5.0, y, 2, 3, 1.0, seed, 25)
    vfx_move_line(field, palette, plane, x - 13.0, y + 3.0, x + 5.0, y, 2, 1, 1.0, seed + 1, 10)
    vfx_move_line(field, palette, plane, x + 5.0, y, x + 12.0, y, 0, 4, 1.0, seed + 2, 45)
    vfx_move_glow(field, plane, x - 14.0, y, 18.0, 0.5)
  }
  if time >= hit { vfx_move_explosion(field, palette, plane, tx, time - hit, seed + 5, 1.0) }
  vfx_move_dust(field, palette, plane, -16.0, time - fire, 10, seed + 7, -1.0)
  vfx_move_straw(field, palette, plane, tx, time - hit, 44, seed + 9)
}

fn vfx_move_sword_combo(field : CreatureField, palette : FixedArray[FixedArray[Int32]], time : Double, _phase : Double, seed : Int32) -> Unit {
  let plane = vfx_move_plane(264, 150, 72, true)
  let tx = 118.0
  let step = 10.0
  let a = 0.0
  let b = 0.5
  let c = 1.04
  let x = if time < b { 0.0 } else if time < c { step } else { step * 2.0 - 4.0 * vfx_melee_smooth(c + 1.6, c + 1.9, time) }
  vfx_move_target(field, palette, plane, tx, time - (c + 0.335), 3.2, 0, seed)
  vfx_move_actor(field, palette, plane, x, 0.0, 4.0, 3.0, 2, -1.2 + 2.8 * vfx_melee_smooth(0.0, c + 0.335, time), 1.0, seed)
  if time >= a && time < b + 0.3 {
    let swing = vfx_melee_swing(x + 6.0, -26.0, 42.0, 0.6, -0.38, -2.55, 1.0, 3.5, 12.0, 0.0, 0.06, 0.06, 0.24, 0.0, false)
    vfx_melee_slash(field, palette, plane, swing, time - a, 7, 0, seed)
  }
  if time >= b && time < c + 0.3 {
    let cue_time = time - b
    let ox = x + 6.0
    let down = vfx_melee_through(ox + 28.0, -23.0, 0.72, 1.0, 62.0, 0.84, 0.55, 10.0, 0.0, 0.06, 0.07, 0.24, true)
    let up = vfx_melee_through(ox + 28.0, -23.0, -0.66, -1.0, 62.0, 0.84, 0.55, 11.0, 0.14, 0.06, 0.06, 0.26, true)
    let flash = if cue_time >= 0.152 && cue_time < 0.222 { 1.0 } else { 0.0 }
    vfx_melee_slash(field, palette, plane, { ..down, hot: flash }, cue_time, 7, 0, seed + 3)
    vfx_melee_slash(field, palette, plane, { ..up, hot: flash }, cue_time, 7, 0, seed + 5)
    if cue_time >= 0.152 && cue_time < 0.412 {
      let q = (cue_time - 0.152) / 0.26
      vfx_impact_star(field, palette, plane, ox + 28.0, -23.0, 8, 0.0, 1.5 * (1.0 - q), 0.7, seed, 12.0, 2.2, 4, 1, 0, 5)
    }
  }
  if time >= c {
    let cue_time = time - c
    let ox = x
    let swing = vfx_melee_swing(ox + 3.0, -22.0, 37.0, 0.88, 0.32, -2.45, 1.0, 3.13, 17.0, 0.0, 0.135, 0.05, 0.22, 0.0, false)
    let u = 3.13 * vfx_melee_in_quad(vfx_melee_clamp(cue_time / 0.135, 0.0, 1.0))
    if u > 0.02 && cue_time < 0.405 { vfx_melee_smear(field, palette, plane, swing, 0.0, u, 17.0 * (1.0 - vfx_melee_smooth(0.185, 0.405, cue_time) * 0.75), 8, 0, seed + 7, 0, vfx_melee_max(0.0, cue_time - 0.335)) }
    let q = cue_time - 0.335
    if q >= 0.0 {
      let xhit = ox + 30.0
      let heat = @math.pow(vfx_melee_clamp(1.0 - q / 1.2, 0.0, 1.0), 1.2)
      vfx_impact_cracks(field, palette, plane, xhit, 4, 40.0, 7.0, vfx_melee_clamp(q / 0.13, 0.0, 1.0), heat, 1.0 - vfx_melee_smooth(1.15, 1.5, q), seed + 9)
      if q < 0.07 { vfx_impact_star(field, palette, plane, xhit, -1.0, 10, -vfx_melee_pi / 2.0, if q < 0.035 { 1.0 } else { 1.25 }, if q < 0.035 { 1.0 } else { 0.55 }, seed, 13.0, 2.1, 1, 2, 5, 5) }
      for i in (0)..<(26){
        let age = q - i.to_double() * 0.002
        if age < 0.0 || age > 0.5 { continue }
        let angle = -vfx_melee_pi / 2.0 + vfx_melee_range(seed, i, 781, -1.2, 1.35)
        let sp = vfx_melee_range(seed, i, 782, 140.0, 360.0)
        vfx_melee_spark(field, palette, plane, xhit, -1.0, @math.cos(angle) * sp, @math.sin(angle) * sp - 40.0, age, 0.5, seed + i, 5, 1, 0)
      }
      vfx_move_dust(field, palette, plane, xhit, q, 8, seed + 11, 0.0)
    }
  }
  vfx_move_straw(field, palette, plane, tx, time - (c + 0.335), 28, seed + 13)
}
///| Shared move cues: magic circle and meteor.
fn vfx_move_circle(field : CreatureField, palette : FixedArray[FixedArray[Int32]], plane : VfxMeleePlane, x : Double, time : Double, seed : Int32) -> Unit {
  let outer = 40.0
  let middle = 35.0
  let inner = 24.0
  let runes = 30.0
  let sy = 0.3
  let flash = 1.52
  let break_at = 2.42
  let gone = 3.45
  let level = if time < 0.9 { 0.55 } else if time < flash { 0.55 + 0.4 * vfx_melee_smooth(0.9, flash, time) } else if time < flash + 0.07 { 1.2 } else if time < break_at { 0.92 } else { 0.92 * (1.0 - vfx_melee_smooth(break_at, gone, time)) }
  if time >= gone { return }
  let alpha = vfx_melee_clamp(level / 0.3, 0.0, 1.0)
  let ring = fn(radius : Double, low : Double, high : Double, chase : Bool) -> Unit {
    let n = (radius * 6.283185307179586 * 1.6).ceil().to_int()
    for j in (0)..<(n){
      let a = j.to_double() * 6.283185307179586 / n.to_double()
      let distance = @math.atan2(@math.sin(a - vfx_melee_pi / 2.0), @math.cos(a - vfx_melee_pi / 2.0)).abs()
      let when = low + distance / vfx_melee_pi * (high - low)
      if time < when { continue }
      let run = if time > 0.9 && time < break_at { (time - 0.9) * 5.0 + (time - 0.9) * (time - 0.9) * 4.0 } else { -100.0 }
      let hot = chase && (@math.atan2(@math.sin(a - run), @math.cos(a - run)).abs() < 0.22 || @math.atan2(@math.sin(a - run - vfx_melee_pi), @math.cos(a - run - vfx_melee_pi)).abs() < 0.22)
      let mat = if hot || level > 1.0 { 5 } else if level > 0.8 { 0 } else if level > 0.45 { 1 } else if level > 0.28 { 2 } else { 3 }
      vfx_move_dot(field, palette, plane, x + @math.cos(a) * radius, @math.sin(a) * radius * sy, mat, 4, alpha, seed + j, 25)
    }
  }
  ring(outer, 0.04, 0.42, true)
  ring(middle, 0.1, 0.48, false)
  let n = 160
  for j in (0)..<(n){
    let a = j.to_double() * 6.283185307179586 / n.to_double()
    let when = 0.3 + ((a + vfx_melee_pi / 2.0 + 6.283185307179586) % 6.283185307179586) / 6.283185307179586 * 0.3
    if time < when { continue }
    vfx_move_dot(field, palette, plane, x + @math.cos(a) * inner, @math.sin(a) * inner * sy, if level > 0.8 { 0 } else { 2 }, 4, alpha, seed + j, 20)
  }
  for j in (0)..<(32){
    let a = (j.to_double() + 0.5) * 6.283185307179586 / 32.0
    let when = 0.13 + @math.atan2(@math.sin(a - vfx_melee_pi / 2.0), @math.cos(a - vfx_melee_pi / 2.0)).abs() / vfx_melee_pi * 0.38 + 0.03
    if time < when { continue }
    vfx_move_line(field, palette, plane, x + @math.cos(a) * middle, @math.sin(a) * middle * sy, x + @math.cos(a) * outer, @math.sin(a) * outer * sy, if level > 0.8 { 0 } else { 1 }, 4, alpha * (if j % 2 == 0 { 1.0 } else { 0.6 }), seed + j, 15)
  }
  for k in (0)..<(8){
    let a = -vfx_melee_pi / 2.0 + (k.to_double() + 0.5) * 6.283185307179586 / 8.0
    let px = x + @math.cos(a) * runes
    let py = @math.sin(a) * runes * sy - 1.0
    let lit = time - (0.9 + k.to_double() * 0.4 / 7.0)
    let out = vfx_melee_clamp((time - (break_at + 0.2 + k.to_double() * 0.08)) / 0.25, 0.0, 1.0)
    if time < 0.6 || out >= 1.0 { continue }
    let mat = if lit < 0.0 { 3 } else if lit < 0.07 || (time > flash && time < flash + 0.07) { 5 } else { 0 }
    for arm in (0)..<(3){
      let aa = a + arm.to_double() * 2.0
      vfx_move_line(field, palette, plane, px, py, px + @math.cos(aa) * 3.0, py + @math.sin(aa) * 2.0, mat, 4, alpha * (1.0 - out), seed + k * 7 + arm, 35)
    }
    vfx_move_glow(field, plane, px, py - 2.0, 8.0, (0.3 + 0.3 * level) * (1.0 - out))
  }
  for i in (0)..<(2){
    let d = if i == 0 { 0.0 } else { 0.08 }
    let k = (time - flash - d) / (if i == 0 { 0.5 } else { 0.4 })
    if k < 0.0 || k >= 1.0 { continue }
    let r = (if i == 0 { 24.0 } else { 16.0 }) + (if i == 0 { 56.0 } else { 40.0 }) * vfx_melee_out_cubic(k)
    for half in [-1, 1] {
      for j in (0)..<(r.to_int() * 2 + 1) {
        let a = j.to_double() * 6.283185307179586 / (r.to_int() * 2).to_double()
        if (if @math.sin(a) < 0.0 { -1 } else { 1 }) == half { vfx_move_dot(field, palette, plane, x + @math.cos(a) * r, @math.sin(a) * r * sy, if k < 0.2 { 5 } else { 1 }, 4, 1.15 - k, seed + j, 25) }
      }
    }
  }
  if time >= flash - 0.22 && time < break_at + 0.6 {
    let u = time - flash
    let top = if time < flash { -182.0 * vfx_melee_out_cubic(vfx_melee_smooth(flash - 0.22, flash - 0.04, time)) } else { -192.0 * vfx_melee_out_expo(vfx_melee_clamp(u / 0.09, 0.0, 1.0)) }
    let w = if time < break_at { 11.0 * (1.0 + 0.38 * @math.exp(-u * 9.0)) } else { 11.0 * (1.0 - vfx_melee_out_cubic(vfx_melee_clamp((time - break_at) / 0.45, 0.0, 1.0)) * 0.85) }
    let fade = 1.0 - vfx_melee_smooth(break_at + 0.25, break_at + 0.55, time)
    let mut py = 3
    while py >= top.ceil().to_int() {
      let ww = w * (1.0 + 0.5 * @math.exp(-vfx_melee_max(0.0, -py.to_double()) / 6.0))
      for px in (-ww * 1.3).floor().to_int()..=(ww * 1.3).ceil().to_int() {
        let q = (px.to_double() + 0.5).abs() / ww
        if q > 1.3 { continue }
        let lv = if q < 0.2 { 0 } else if q < 0.42 { 1 } else if q < 0.66 { 2 } else if q < 0.88 { 3 } else { 4 }
        let mat = if lv == 0 { 5 } else if lv == 1 { 0 } else if lv == 2 { 1 } else if lv == 3 { 2 } else { 3 }
        let a = (if q < 0.88 { 1.0 } else { (1.3 - q) / 0.42 }) * fade
        vfx_move_dot(field, palette, plane, x + px.to_double(), py.to_double(), mat, 4, a, seed + px * 31 + py, if lv < 2 { 45 } else { 10 })
      }
      py -= 1
    }
    vfx_move_glow(field, plane, x, -4.0, 34.0, 0.45 * fade)
  }
  if time >= flash && time < flash + 0.24 {
    let a = (time - flash) / 0.24
    let l = 34.0 * @math.pow(1.0 - a, 1.5)
    for dir in [-1.0, 1.0] { vfx_move_line(field, palette, plane, x - l * dir, -8.0, x + l * dir, -8.0, 5, 4, 1.0 - a, seed, 65); vfx_move_line(field, palette, plane, x, -8.0 - l * 0.45 * dir, x, -8.0 + l * 0.45 * dir, 0, 4, 1.0 - a, seed + 1, 45) }
  }
  for i in (0)..<(46) {
    let born = if i < 36 { flash } else if i < 26 + 36 { flash } else { break_at }
    let age = time - born - i.to_double() * 0.003
    if age < 0.0 || age > 1.15 { continue }
    let px = x + vfx_melee_range(seed, i, 731, -30.0, 30.0)
    let py = -vfx_melee_range(seed, i, 732, 2.0, 150.0)
    let vx = vfx_melee_range(seed, i, 733, -20.0, 20.0)
    let vy = -vfx_melee_range(seed, i, 734, 8.0, 130.0)
    let (qx, qy, _, _) = vfx_projectile_wake(px, py, vx, vy, age, 0.0, 1.0, 20.0)
    vfx_move_line(field, palette, plane, qx - 2.0, qy, qx + 2.0, qy, 5, 4, 1.0 - age / 1.15, seed + i, 40)
    vfx_move_line(field, palette, plane, qx, qy - 2.0, qx, qy + 2.0, 5, 4, 1.0 - age / 1.15, seed + i + 1, 40)
  }
  vfx_move_glow(field, plane, x, -56.0, 104.0, 0.9 * (1.0 - vfx_melee_smooth(flash, flash + 0.6, time)))
}
