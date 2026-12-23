///|
/// Deterministic, palette-local action VFX. Particles are sampled from their
/// birth tick rather than advanced through mutable state, so arbitrary seeks
/// and different render cadences produce the same pixels.
fn creature_fx_clamp(value : Int32, low : Int32, high : Int32) -> Int32 {
  if value < low {
    low
  } else if value > high {
    high
  } else {
    value
  }
}

///|
fn creature_fx_add_light(field : CreatureField, offset : Int32, amount : Int32) -> Unit {
  if amount <= 0 {
    return
  }
  let before = field.light[offset].to_int()
  let after = creature_fx_clamp(before + amount, 0, 255)
  if after != before {
    field.light[offset] = after.to_byte()
    field.light_sum += after - before
    if after > field.light_peak {
      field.light_peak = after
    }
  }
}

///|
fn creature_fx_light_disc(
  field : CreatureField,
  x : Int32,
  y : Int32,
  radius : Int32,
  power : Int32,
) -> Unit {
  if radius <= 0 || power <= 0 {
    return
  }
  let r2 = radius * radius
  for py in (y - radius)..=(y + radius) {
    if py < 0 || py >= field.height {
      continue
    }
    for px in (x - radius)..=(x + radius) {
      if px < 0 || px >= field.width {
        continue
      }
      let dx = px - x
      let dy = py - y
      let d2 = dx * dx + dy * dy
      if d2 > r2 {
        continue
      }
      let falloff = 1.0 - d2.to_double() / r2.to_double()
      creature_fx_add_light(
        field,
        py * field.width + px,
        (falloff * falloff * power.to_double()).to_int(),
      )
    }
  }
}

///|
fn creature_fx_paint_indexed(
  field : CreatureField,
  ramps : FixedArray[FixedArray[Int32]],
  x : Int32,
  y : Int32,
  material : Int32,
  stop : Int32,
  light : Int32,
) -> Unit {
  if x < 0 || y < 0 || x >= field.width || y >= field.height {
    return
  }
  if material < 0 || material >= ramps.length() {
    return
  }
  let shade = creature_fx_clamp(stop, 0, CREATURE_RAMP_STOPS - 1)
  let offset = y * field.width + x
  field.rgba[offset] = ramps[material][shade]
  field.index[offset] = (material * CREATURE_RAMP_STOPS + shade).to_byte()
  field.kind[offset] = CREATURE_FX.to_byte()
  field.fx_pixels += 1
  creature_fx_add_light(field, offset, light)
}

///|
fn creature_fx_paint(
  field : CreatureField,
  ramps : FixedArray[FixedArray[Int32]],
  x : Int32,
  y : Int32,
  material : Int32,
  stop : Int32,
  light : Int32,
) -> Unit {
  if x < 0 || y < 0 || x >= field.width || y >= field.height {
    return
  }
  if material < 0 || material >= ramps.length() {
    return
  }
  creature_fx_paint_indexed(field, ramps, x, y, material, stop, light)
  let offset = y * field.width + x
  let shade = creature_fx_clamp(stop, 0, CREATURE_RAMP_STOPS - 1)
  field.display[offset] = ramps[material][shade]
  field.coverage[offset] = (255).to_byte()
}

///|
fn creature_fx_line(
  field : CreatureField,
  ramps : FixedArray[FixedArray[Int32]],
  x0 : Int32,
  y0 : Int32,
  x1 : Int32,
  y1 : Int32,
  material : Int32,
  stop : Int32,
  light : Int32,
) -> Unit {
  let dx = x1 - x0
  let dy = y1 - y0
  let steps = if dx.abs() > dy.abs() { dx.abs() } else { dy.abs() }
  if steps == 0 {
    creature_fx_paint(field, ramps, x0, y0, material, stop, light)
    return
  }
  for i in 0..=steps {
    let x = x0 + (dx.to_double() * i.to_double() / steps.to_double()).to_int()
    let y = y0 + (dy.to_double() * i.to_double() / steps.to_double()).to_int()
    creature_fx_paint(field, ramps, x, y, material, stop, light)
  }
}

///|
fn creature_fx_disc(
  field : CreatureField,
  ramps : FixedArray[FixedArray[Int32]],
  x : Int32,
  y : Int32,
  radius : Double,
  coverage : Double,
  seed : Int32,
  material : Int32,
  stop : Int32,
) -> Unit {
  let r = if radius < 0.5 { 0.5 } else { radius }
  let rr = r.to_int()
  let r2 = r * r
  for py in (y - rr)..=(y + rr) {
    for px in (x - rr)..=(x + rr) {
      let dx = px.to_double() - x.to_double()
      let dy = py.to_double() - y.to_double()
      if dx * dx + dy * dy > r2 {
        continue
      }
      if indexed_art_noise(px, py, seed) > coverage {
        continue
      }
      creature_fx_paint(field, ramps, px, py, material, stop, 0)
    }
  }
}

///|
fn creature_fx_ring(
  field : CreatureField,
  ramps : FixedArray[FixedArray[Int32]],
  x : Int32,
  y : Int32,
  radius : Double,
  coverage : Double,
  seed : Int32,
  material : Int32,
  stop : Int32,
) -> Unit {
  let r = if radius < 1.0 { 1.0 } else { radius }
  let rr = r.to_int() + 1
  for py in (y - rr)..=(y + rr) {
    for px in (x - rr)..=(x + rr) {
      let dx = px.to_double() - x.to_double()
      let dy = py.to_double() - y.to_double()
      let d = (dx * dx + dy * dy).sqrt()
      if (d - r).abs() > 0.65 || indexed_art_noise(px, py, seed) > coverage {
        continue
      }
      creature_fx_paint(field, ramps, px, py, material, stop, 0)
    }
  }
}

///|
/// Contact flash: a crisp diamond, four unequal rays and a short light pop.
fn creature_fx_impact_flash(
  field : CreatureField,
  ramps : FixedArray[FixedArray[Int32]],
  x : Int32,
  y : Int32,
  age : Int32,
  material : Int32,
  light_material : Int32,
  scale : Double,
) -> Unit {
  let k = if scale < 1.0 { 1.0 } else { scale }
  let radius = (3.0 + age.to_double() * 1.5) * k
  let reach = (16.0 + age.to_double() * 5.0) * k
  let cx = x.to_int()
  let cy = y.to_int()
  creature_fx_line(field, ramps, cx - reach.to_int(), cy, cx + reach.to_int(), cy, light_material, 4, 120)
  creature_fx_line(field, ramps, cx, cy - (reach * 0.55).to_int(), cx, cy + (reach * 0.45).to_int(), light_material, 3, 80)
  creature_fx_line(field, ramps, cx - (reach * 0.45).to_int(), cy - (reach * 0.35).to_int(), cx + (reach * 0.35).to_int(), cy + (reach * 0.35).to_int(), material, 3, 40)
  let r = radius.to_int()
  for py in (cy - r)..=(cy + r) {
    for px in (cx - r)..=(cx + r) {
      let manhattan = (px - cx).abs() + (py - cy).abs()
      if manhattan <= r {
        creature_fx_paint(field, ramps, px, py, light_material, 4, 160)
      } else if manhattan == r + 1 {
        creature_fx_paint(field, ramps, px, py, material, 3, 40)
      }
    }
  }
  creature_fx_light_disc(field, cx, cy, (12.0 * k).to_int(), 220)
}

///|
/// Add a masked hit flash before tone quantization, preserving palette exactness.
pub fn creature_apply_hit_flash(field : CreatureField, flash : Double) -> Unit {
  if flash <= 0.0 {
    return
  }
  for offset in 0..<field.owner.length() {
    if field.owner[offset] < 0 {
      continue
    }
    let lum = field.lum[offset] + flash * 0.85
    field.lum[offset] = if lum > 1.0 { 1.0 } else { lum }
    creature_fx_add_light(field, offset, (flash * 120.0).to_int())
  }
}

///|
/// Render one action's colour particles and independent emission buffer.
pub fn creature_vfx_render(
  creature : Creature,
  action : CreatureAction,
  sample : CreatureActionSample,
  bones : FixedArray[ProjBone],
  field : CreatureField,
  ramps : FixedArray[FixedArray[Int32]],
) -> Unit {
  let kind = action.vfx_kind
  if kind == CREATURE_ACTION_VFX_NONE {
    return
  }
  let age = sample.fx_tick - action.contact_tick
  if age < 0 || age > 36 {
    return
  }
  let (anchor_x, anchor_y, _) = creature_anchor(
    bones,
    action.anchor_bone,
    action.anchor_t,
    action.anchor_side,
  )
  let scale = field.width.to_double() / creature.width.to_double()
  let k = if scale < 1.0 { 1.0 } else { scale }
  let ax = anchor_x.to_int()
  let ay = anchor_y.to_int()
  let ground = (field.height.to_double() - creature.ground_y * k - 1.0).to_int()
  let material = action.vfx_material
  let light_material = action.light_material
  if kind == CREATURE_ACTION_VFX_IMPACT && age <= 2 {
    creature_fx_impact_flash(field, ramps, ax, ay, age, material, light_material, k)
  }
  if kind == CREATURE_ACTION_VFX_WATER && age <= 10 {
    creature_fx_ring(
      field,
      ramps,
      ax,
      ground,
      (2.0 + age.to_double() * 1.4) * k,
      0.7 - age.to_double() * 0.05,
      action.seed + age,
      material,
      3,
    )
  }
  let count = if kind == CREATURE_ACTION_VFX_IMPACT {
    30
  } else if kind == CREATURE_ACTION_VFX_WATER {
    22
  } else if kind == CREATURE_ACTION_VFX_DEBRIS {
    18
  } else if kind == CREATURE_ACTION_VFX_SPARK {
    20
  } else {
    16
  }
  for i in 0..<count {
    let r0 = indexed_art_noise(i, 0, action.seed)
    let r1 = indexed_art_noise(i, 1, action.seed + 17)
    let r2 = indexed_art_noise(i, 2, action.seed + 31)
    let r3 = indexed_art_noise(i, 3, action.seed + 47)
    let birth = action.contact_tick + (r0 * 3.0).to_int()
    let life = if kind == CREATURE_ACTION_VFX_SPARK {
      5 + (r1 * 7.0).to_int()
    } else if kind == CREATURE_ACTION_VFX_WATER {
      8 + (r1 * 10.0).to_int()
    } else {
      10 + (r1 * 14.0).to_int()
    }
    if sample.fx_tick < birth || sample.fx_tick > birth + life {
      continue
    }
    let dt = (sample.fx_tick - birth).to_double() / 12.0
    let progress = dt * 12.0 / life.to_double()
    let direction = if r2 < 0.5 { -1.0 } else { 1.0 }
    let x0 = anchor_x + (r3 - 0.5) * 4.0 * k
    let mut y0 = anchor_y + (indexed_art_noise(i, 4, action.seed + 61) - 0.5) * 3.0 * k
    let mut vx = direction * (25.0 + r2 * 75.0) * k
    let mut vy = -(25.0 + r3 * 55.0) * k
    let mut gravity = 70.0 * k
    if kind == CREATURE_ACTION_VFX_SPARK || kind == CREATURE_ACTION_VFX_IMPACT {
      vx = (70.0 + r2 * 170.0) * k
      vy = (-120.0 + r3 * 210.0) * k
      gravity = 110.0 * k
    } else if kind == CREATURE_ACTION_VFX_DEBRIS {
      vx = direction * (45.0 + r2 * 95.0) * k
      vy = -(90.0 + r3 * 80.0) * k
      gravity = 330.0 * k
    } else if kind == CREATURE_ACTION_VFX_WATER {
      vx = direction * (20.0 + r2 * 55.0) * k
      vy = -(70.0 + r3 * 90.0) * k
      gravity = 180.0 * k
    }
    if kind != CREATURE_ACTION_VFX_SPARK && kind != CREATURE_ACTION_VFX_IMPACT {
      y0 = ground.to_double() - r3 * 3.0 * k
    }
    let drag = if kind == CREATURE_ACTION_VFX_SPARK {
      1.8
    } else if kind == CREATURE_ACTION_VFX_WATER {
      0.8
    } else {
      2.8
    }
    let damp = 1.0 / (1.0 + drag * dt)
    let mut px = x0 + vx * dt * damp
    let mut py = y0 + vy * dt * damp + 0.5 * gravity * dt * dt
    if kind == CREATURE_ACTION_VFX_DEBRIS && py > ground.to_double() {
      let landing = (-vy + (vy * vy + 2.0 * gravity * (ground.to_double() - y0)).sqrt()) / gravity
      if dt > landing && landing > 0.0 {
        let after = dt - landing
        let bounce = -(vy + gravity * landing) * 0.32
        px = x0 + vx * landing * 0.7 + vx * 0.35 * after
        py = ground.to_double() + bounce * after - 0.5 * gravity * after * after
        if py > ground.to_double() {
          py = ground.to_double()
        }
      }
    }
    let x = px.to_int()
    let y = py.to_int()
    let stop = if progress < 0.25 {
      4
    } else if progress < 0.55 {
      3
    } else if progress < 0.8 {
      2
    } else {
      1
    }
    if kind == CREATURE_ACTION_VFX_SPARK || kind == CREATURE_ACTION_VFX_IMPACT {
      let tail_x = (px - vx * damp * 0.045).to_int()
      let tail_y = (py - vy * damp * 0.045).to_int()
      creature_fx_line(field, ramps, tail_x, tail_y, x, y, light_material, stop, 90)
      creature_fx_light_disc(field, x, y, (2.5 * k).to_int(), ((1.0 - progress) * 150.0).to_int())
    } else if kind == CREATURE_ACTION_VFX_WATER {
      creature_fx_paint(field, ramps, x, y, light_material, stop, 20)
      if r3 > 0.65 {
        creature_fx_paint(field, ramps, x + 1, y, material, 2, 0)
      }
    } else if kind == CREATURE_ACTION_VFX_DEBRIS {
      creature_fx_paint(field, ramps, x, y, material, if progress < 0.6 { 2 } else { 1 }, 0)
      if r3 > 0.55 {
        creature_fx_paint(field, ramps, x + 1, y + 1, material, 1, 0)
      }
    } else {
      let radius = (0.8 + progress * 2.2) * k
      creature_fx_disc(
        field,
        ramps,
        x,
        y,
        radius,
        0.85 - progress * 0.55,
        action.seed + i * 13,
        material,
        if progress < 0.5 { 2 } else { 1 },
      )
    }
  }
  field.unique_colors = creature_count_colors(field, ramps.length() * CREATURE_RAMP_STOPS)
}

///|
/// Straw and wood chips thrown from the target on contact.
pub fn creature_target_vfx_render(
  bones : FixedArray[ProjBone],
  field : CreatureField,
  sample : CreatureTargetSample,
  ramps : FixedArray[FixedArray[Int32]],
) -> Unit {
  if sample.age < 0 || sample.age > 14 {
    return
  }
  let (ax, ay, _) = creature_anchor(bones, 3, 0.75, 0.0)
  for i in 0..<12 {
    let r0 = indexed_art_noise(i, 0, 701)
    let r1 = indexed_art_noise(i, 1, 719)
    let r2 = indexed_art_noise(i, 2, 733)
    let birth = 1 + (r0 * 3.0).to_int()
    let life = 7 + (r1 * 7.0).to_int()
    if sample.age < birth || sample.age > birth + life {
      continue
    }
    let dt = (sample.age - birth).to_double() / 12.0
    let direction = if r2 < 0.5 { -1.0 } else { 1.0 }
    let vx = direction * (25.0 + r1 * 85.0)
    let vy = -(55.0 + r2 * 75.0)
    let x = (ax + vx * dt).to_int()
    let y = (ay + vy * dt + 0.5 * 240.0 * dt * dt).to_int()
    let material = if r0 > 0.45 { 1 } else { 0 }
    creature_fx_paint(field, ramps, x, y, material, if dt < 0.18 { 2 } else { 1 }, 0)
    if r2 > 0.7 {
      creature_fx_paint(field, ramps, x + 1, y + 1, material, 1, 0)
    }
  }
  field.unique_colors = creature_count_colors(field, ramps.length() * CREATURE_RAMP_STOPS)
}
