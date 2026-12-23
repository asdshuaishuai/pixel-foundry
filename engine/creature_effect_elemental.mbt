///|
/// Elemental recipes: radial crystal growth, staged lightning and a nested
/// flame column with cooling smoke and embers.
fn creature_effect_frost_nova(
  field : CreatureField,
  palette : FixedArray[FixedArray[Int32]],
  time : Double,
  seed : Int32,
) -> Unit {
  if time < 0.0 || time > 3.4 {
    return
  }
  let cx = 80
  let ground = 102
  let max_radius = 58.0
  if time < 0.42 {
    let charge = time / 0.42
    creature_fx_ring(field, palette, cx, ground, (4.0 + charge * 18.0).to_int().to_double(), 0.8, seed, 2, 3)
    for i in 0..<10 {
      let angle = i.to_double() * 0.6283185307179586 + indexed_art_noise(i, 0, seed)
      let radius = (1.0 - charge) * 42.0 + 4.0
      let x = (cx.to_double() + @math.cos(angle) * radius).to_int()
      let y = (ground.to_double() + @math.sin(angle) * radius * 0.35).to_int()
      creature_fx_paint(field, palette, x, y, 0, 3, 25)
    }
    return
  }
  let spread_raw = (time - 0.42) / 0.62
  let spread = if spread_raw < 0.0 { 0.0 } else if spread_raw > 1.0 { 1.0 } else { spread_raw }
  let front = 10.0 + (max_radius - 10.0) * (1.0 - (1.0 - spread) * (1.0 - spread) * (1.0 - spread))
  creature_fx_ring(field, palette, cx, ground, front, 0.75, seed, 2, 3)
  if time < 0.62 {
    let burst = 1.0 - (time - 0.42) / 0.2
    creature_fx_light_disc(field, cx, ground - 4, 28, (burst * 220.0).to_int())
    for i in 0..<10 {
      let angle = i.to_double() * 0.6283185307179586 + indexed_art_noise(i, 7, seed) * 0.18
      creature_effect_ray(field, palette, cx, ground - 2, angle, 10.0 + burst * 16.0, 1.2, 0.0, 2, 25)
    }
  }
  for i in 0..<16 {
    let angle = i.to_double() * 0.39269908169872414 + (indexed_art_noise(i, 0, seed) - 0.5) * 0.22
    let distance = 8.0 + indexed_art_noise(i, 1, seed + 5) * (max_radius - 8.0)
    let birth = 0.42 + distance / max_radius * 0.62
    let age = time - birth
    if age < 0.0 {
      continue
    }
    let x = (cx.to_double() + @math.cos(angle) * distance).to_int()
    let y = (ground.to_double() + @math.sin(angle) * distance * 0.32).to_int()
    let height = 10 + (indexed_art_noise(i, 2, seed + 9) * 18.0).to_int()
    let width = 3 + (indexed_art_noise(i, 3, seed + 11) * 4.0).to_int()
    if time < 2.0 {
      let growth = creature_fx_clamp((age / 0.14).to_int(), 0, 1).to_double()
      creature_effect_crystal(field, palette, x, y, height, width, growth, seed + i)
      if growth > 0.8 {
        creature_fx_light_disc(field, x, y - height / 2, 5, 35)
      }
    } else {
      let melt = time - 1.95
      let drift = (indexed_art_noise(i, 4, seed + 13) - 0.5) * 30.0
      let sx = (x.to_double() + drift * melt).to_int()
      let sy = (y.to_double() - 18.0 * melt + 80.0 * melt * melt).to_int()
      creature_fx_paint(field, palette, sx, sy, 2, if melt < 0.25 { 3 } else { 1 }, 0)
    }
  }
  if time > 0.7 && time < 2.6 {
    for i in 0..<7 {
      let r0 = indexed_art_noise(i, 0, seed + 41)
      let r1 = indexed_art_noise(i, 1, seed + 43)
      let x = cx - 48 + (r0 * 96.0).to_int()
      let y = ground - 8 - (r1 * 28.0).to_int() - ((time - 0.7) * 6.0).to_int()
      creature_fx_disc(field, palette, x, y, 3.0 + r0 * 4.0, 0.28, seed + i, 4, 1)
    }
  }
}

///|
fn creature_effect_lightning(
  field : CreatureField,
  palette : FixedArray[FixedArray[Int32]],
  time : Double,
  seed : Int32,
) -> Unit {
  if time < 0.0 || time > 3.0 {
    return
  }
  let ground = 104
  if time < 1.8 {
    let charge = time / 1.8
    creature_fx_ring(field, palette, 80, ground, (5.0 + charge * 20.0).to_int().to_double(), 0.7, seed, 3, 3)
    for i in 0..<12 {
      let angle = i.to_double() * 0.5235987755982988 + charge * 2.0
      let radius = 26.0 - charge * 18.0 + indexed_art_noise(i, 0, seed) * 5.0
      let x = (80.0 + @math.cos(angle) * radius).to_int()
      let y = (ground.to_double() - 8.0 + @math.sin(angle) * radius * 0.35).to_int()
      creature_fx_paint(field, palette, x, y, 0, 3, 35)
    }
    return
  }
  let (xs, ys) = creature_effect_bolt_points(80.0, 8.0, 80.0, ground.to_double(), seed)
  if time < 2.1 {
    let reveal = 0.2 + (time - 1.8) / 0.3 * 0.8
    creature_effect_bolt(field, palette, xs, ys, reveal, false)
    creature_fx_light_disc(field, 80, 58, 20, (reveal * 90.0).to_int())
  } else if time < 2.16 {
    creature_effect_bolt(field, palette, xs, ys, 1.0, true)
    creature_fx_light_disc(field, 80, 58, 46, 230)
  } else if time >= 2.25 && time < 2.31 {
    creature_effect_bolt(field, palette, xs, ys, 1.0, true)
    creature_fx_light_disc(field, 80, 58, 34, 170)
  } else if time >= 2.4 && time < 2.45 {
    creature_effect_bolt(field, palette, xs, ys, 1.0, true)
    creature_fx_light_disc(field, 80, 58, 24, 120)
  } else if time < 2.6 {
    creature_effect_bolt(field, palette, xs, ys, 1.0, false)
  } else {
    let fade = 1.0 - (time - 2.6) / 0.4
    if fade > 0.0 {
      creature_effect_bolt(field, palette, xs, ys, fade, false)
    }
  }
  for branch in 0..<4 {
    let start = 5 + branch * 5
    let direction = if branch % 2 == 0 { -1.0 } else { 1.0 }
    let (bxs, bys) = creature_effect_bolt_points(
      xs[start], ys[start],
      xs[start] + direction * (14.0 + branch.to_double() * 3.0),
      ys[start] + 12.0 + branch.to_double() * 2.0,
      seed + branch * 17,
    )
    if time >= 2.1 && time < 2.5 {
      creature_effect_bolt(field, palette, bxs, bys, 1.0, time < 2.16)
    }
  }
  if time > 2.1 {
    for i in 0..<14 {
      let r0 = indexed_art_noise(i, 0, seed + 61)
      let r1 = indexed_art_noise(i, 1, seed + 67)
      let age = time - 2.1 - r0 * 0.08
      if age < 0.0 || age > 0.5 {
        continue
      }
      let angle = r1 * 6.283185307179586
      let speed = 25.0 + r0 * 95.0
      let x = (80.0 + @math.cos(angle) * speed * age).to_int()
      let y = (ground.to_double() - 4.0 + @math.sin(angle) * speed * age + 60.0 * age * age).to_int()
      creature_fx_paint(field, palette, x, y, 0, 3, 55)
    }
  }
}

///|
fn creature_effect_fire_pillar(
  field : CreatureField,
  palette : FixedArray[FixedArray[Int32]],
  time : Double,
  seed : Int32,
) -> Unit {
  if time < 0.0 || time > 4.0 {
    return
  }
  let base = 104
  let height = if time < 0.6 {
    (time / 0.6 * 28.0).to_int()
  } else if time < 3.0 {
    72
  } else {
    (72.0 * (1.0 - (time - 3.0))).to_int()
  }
  if height > 0 {
    for i in 0..<7 {
      let offset = (i - 3) * 5
      let tongue_height = (height.to_double() * (0.55 + indexed_art_noise(i, 0, seed) * 0.45)).to_int()
      creature_effect_flame_tongue(
        field, palette, 80 + offset, base, tongue_height,
        7 - (i % 2) * 2, time, seed + i * 13,
      )
    }
  }
  if time < 0.35 {
    let flare = 1.0 - time / 0.35
    creature_effect_diamond(field, palette, 80, base - 4, 5, 0, 1)
    creature_fx_light_disc(field, 80, base - 6, 30, (flare * 210.0).to_int())
  }
  for i in 0..<9 {
    let r0 = indexed_art_noise(i, 0, seed + 71)
    let r1 = indexed_art_noise(i, 1, seed + 73)
    let birth = 0.35 + r0 * 2.7
    let age = time - birth
    if age < 0.0 || age > 1.4 {
      continue
    }
    let x = (80.0 + (r1 - 0.5) * 34.0 + @math.sin(age * 3.0 + r0 * 6.0) * 5.0).to_int()
    let y = (base.to_double() - height.to_double() - age * (16.0 + r0 * 20.0)).to_int()
    creature_fx_disc(field, palette, x, y, 3.0 + age * 3.0, 0.32, seed + i, 4, 1)
  }
  for i in 0..<18 {
    let r0 = indexed_art_noise(i, 0, seed + 79)
    let r1 = indexed_art_noise(i, 1, seed + 83)
    let birth = 0.2 + r0 * 2.8
    let age = time - birth
    if age < 0.0 || age > 1.2 {
      continue
    }
    let x = (80.0 + (r1 - 0.5) * 24.0 + @math.sin(age * 4.0 + r0 * 9.0) * 4.0).to_int()
    let y = (base.to_double() - height.to_double() * 0.4 - age * (25.0 + r0 * 35.0)).to_int()
    creature_fx_paint(field, palette, x, y, 1, if age < 0.35 { 4 } else { 2 }, 30)
  }
  creature_fx_light_disc(field, 80, base - 4, 34, if time < 3.0 { 150 } else { (150.0 * (4.0 - time)).to_int() })
}
