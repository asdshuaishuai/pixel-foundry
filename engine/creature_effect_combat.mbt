///|
/// Basic combat recipes: sharp impact, delayed crescent and reactive shield.
fn creature_effect_hit_spark(
  field : CreatureField,
  palette : FixedArray[FixedArray[Int32]],
  time : Double,
  seed : Int32,
) -> Unit {
  if time < 0.0 || time > 0.5 {
    return
  }
  let x = 80
  let y = 62
  let tilt = (indexed_art_noise(0, 0, seed) * 2.0 - 1.0) * 0.08
  let aim = 0.1
  if time < 0.025 {
    creature_effect_ray(field, palette, x, y, aim + tilt, 18.0, 1.4, 0.0, 0, 45)
    creature_effect_ray(field, palette, x, y, aim - 1.5707963267948966 + tilt, 10.0, 1.5, 0.0, 1, 30)
    creature_effect_diamond(field, palette, x, y, 2, 0, 1)
  } else if time < 0.058 {
    creature_effect_ray(field, palette, x, y, aim + tilt, 43.0, 1.2, 0.12, 0, 90)
    creature_effect_ray(field, palette, x, y, aim + 3.141592653589793 + tilt, 12.0, 1.8, 0.0, 1, 60)
    creature_effect_ray(field, palette, x, y, aim - 1.5707963267948966 + tilt, 22.0, 1.0, 0.12, 1, 40)
    creature_effect_ray(field, palette, x, y, aim + 1.5707963267948966 + tilt, 14.0, 1.5, 0.0, 0, 60)
    creature_effect_diamond(field, palette, x, y, 4, 0, 1)
  } else if time < 0.092 {
    creature_effect_ray(field, palette, x, y, aim + tilt, 47.0, 0.6, 0.4, 1, 30)
  }
  for i in 0..<9 {
    let r0 = indexed_art_noise(i, 0, seed + 11)
    let r1 = indexed_art_noise(i, 1, seed + 13)
    let birth = r0 * 0.02
    let life = 0.25 + r1 * 0.2
    let age = time - birth
    if age < 0.0 || age > life {
      continue
    }
    let angle = aim + (r0 - 0.5) * 1.2 - 0.15
    let speed = 170.0 + r1 * 190.0
    let vx = @math.cos(angle) * speed
    let vy = @math.sin(angle) * speed - 40.0
    let damp = 1.0 / (1.0 + 2.2 * age)
    let px = (x.to_double() + 1.0 + vx * age * damp).to_int()
    let py = (y.to_double() + vy * age * damp + 0.5 * 430.0 * age * age).to_int()
    creature_fx_paint(field, palette, px, py, 0, if age < life * 0.4 { 4 } else { 2 }, 70)
  }
  let pop = if time < 0.025 { 0.35 } else { @math.exp(-(time - 0.025) / 0.045) }
  if pop > 0.02 {
    creature_fx_light_disc(field, x, y, 22, (pop * 180.0).to_int())
  }
}

///|
fn creature_effect_sword_slash(
  field : CreatureField,
  palette : FixedArray[FixedArray[Int32]],
  time : Double,
  seed : Int32,
) -> Unit {
  if time < 0.0 || time > 0.75 {
    return
  }
  let cx = 74.0
  let cy = 62.0
  let a0 = -2.55
  let a1 = 0.95
  let span = a1 - a0
  let head = 1.0 - @math.pow(1.0 - creature_fx_clamp((time / 0.06).to_int(), 0, 1).to_double(), 3.0)
  let tail = if time < 0.12 { 0.0 } else { creature_fx_clamp(((time - 0.12) / 0.24).to_int(), 0, 1).to_double() }
  let age = creature_fx_clamp((time / 0.36).to_int(), 0, 1).to_double()
  if tail < 1.0 {
    creature_effect_crescent(
      field, palette, cx, cy, 38.0, 0.6, -0.38,
      a0 + span * tail, a0 + span * head, 12.0 * (1.0 - tail * 0.55), age, 0, 2,
    )
    creature_effect_crescent(
      field, palette, cx, cy, 30.0, 0.6, -0.38,
      a0 + span * 0.1 + span * tail, a0 + span * (0.1 + tail + 0.85 * (head - tail)),
      4.0 * (1.0 - tail * 0.55), (age + 0.17) % 1.0, 0, 3,
    )
  }
  if tail > 0.02 {
    let steps = (tail * 28.0).to_int()
    for i in 0..=steps {
      let u = tail * i.to_double() / steps.to_double()
      let angle = a0 + span * u
      let x = (cx + @math.cos(angle) * 37.0).to_int()
      let y = (cy + @math.sin(angle) * 37.0 * 0.6).to_int()
      creature_fx_paint(field, palette, x, y, 3, 2, 0)
    }
  }
  let tip_x = (cx + @math.cos(a1) * 35.0).to_int()
  let tip_y = (cy + @math.sin(a1) * 35.0 * 0.6).to_int()
  if time > 0.02 && time < 0.24 {
    creature_effect_diamond(field, palette, tip_x, tip_y, 2, 0, 2)
  }
  if time > 0.05 && time < 0.45 {
    for i in 0..<10 {
      let r0 = indexed_art_noise(i, 0, seed + 23)
      let r1 = indexed_art_noise(i, 1, seed + 29)
      let age = time - 0.05 - r0 * 0.05
      if age < 0.0 {
        continue
      }
      let angle = a0 + span * (0.3 + r1 * 0.7)
      let ox = @math.cos(angle) * 38.0
      let oy = @math.sin(angle) * 38.0 * 0.6
      let px = (cx + ox + @math.cos(angle) * age * (30.0 + r0 * 70.0)).to_int()
      let py = (cy + oy + @math.sin(angle) * age * (30.0 + r0 * 70.0) - 10.0).to_int()
      creature_fx_paint(field, palette, px, py, 0, 3, 35)
    }
  }
}

///|
fn creature_effect_shield_block(
  field : CreatureField,
  palette : FixedArray[FixedArray[Int32]],
  time : Double,
  seed : Int32,
) -> Unit {
  if time < 0.0 || time > 1.1 {
    return
  }
  let cx = 80
  let cy = 60
  let fade = if time < 0.65 { 1.0 } else { 1.0 - (time - 0.65) / 0.45 }
  let points : Array[Int32] = [cx - 28, cy - 16, cx - 8, cy - 29, cx + 14, cy - 25, cx + 29, cy - 7, cx + 24, cy + 18, cx + 2, cy + 30, cx - 24, cy + 18]
  let mut i = 0
  while i + 3 < points.length() {
    creature_fx_line(field, palette, points[i], points[i + 1], points[i + 2], points[i + 3], 3, if time < 0.08 { 4 } else { 2 }, if time < 0.08 { 120 } else { 15 })
    i += 2
  }
  creature_fx_line(field, palette, points[points.length() - 2], points[points.length() - 1], points[0], points[1], 3, 2, 15)
  let ripple = (8.0 + creature_fx_clamp((time / 0.3).to_int(), 0, 1).to_double() * 38.0).to_int()
  creature_fx_ring(field, palette, cx - 4, cy, ripple.to_double(), fade, seed, 2, 3)
  if time < 0.32 {
    let crack = creature_fx_clamp((time / 0.18).to_int(), 0, 1).to_double()
    for k in 0..<7 {
      let angle = -2.7 + k.to_double() * 0.42
      let length = (12.0 + indexed_art_noise(k, 0, seed) * 20.0) * crack
      creature_fx_line(
        field, palette, cx - 4, cy,
        (cx.to_double() - 4.0 + @math.cos(angle) * length).to_int(),
        (cy.to_double() + @math.sin(angle) * length).to_int(),
        0, 4, 80,
      )
    }
  }
  for k in 0..<12 {
    let r0 = indexed_art_noise(k, 0, seed + 31)
    let r1 = indexed_art_noise(k, 1, seed + 37)
    let age = time - r0 * 0.04
    if age < 0.0 || age > 0.45 {
      continue
    }
    let angle = -2.8 + r1 * 2.2
    let speed = 40.0 + r0 * 120.0
    let x = (cx.to_double() - 4.0 + @math.cos(angle) * speed * age).to_int()
    let y = (cy.to_double() + @math.sin(angle) * speed * age + 40.0 * age * age).to_int()
    creature_fx_paint(field, palette, x, y, 0, 3, 45)
  }
  let power = if time < 0.5 { ((1.0 - time / 0.5) * 150.0).to_int() } else { 0 }
  creature_fx_light_disc(field, cx - 4, cy, 26, power)
}
