///|
/// Shared pure-effect drawing helpers. All writes stay inside the supplied
/// field and use the effect palette plus the independent light plane.
pub fn creature_effect_clear(field : CreatureField) -> Unit {
  field.owner.fill(-1)
  field.kind.fill(CREATURE_EMPTY.to_byte())
  field.rgba.fill(0)
  field.index.fill((255).to_byte())
  field.display.fill(0)
  field.coverage.fill((0).to_byte())
  field.light.fill((0).to_byte())
  field.fx_pixels = 0
  field.light_sum = 0
  field.light_peak = 0
  field.unique_colors = 0
  field.min_x = field.width
  field.min_y = field.height
  field.max_x = -1
  field.max_y = -1
}

///|
fn creature_effect_ray(
  field : CreatureField,
  palette : FixedArray[FixedArray[Int32]],
  x : Int32,
  y : Int32,
  angle : Double,
  length : Double,
  width : Double,
  from : Double,
  material : Int32,
  light : Int32,
) -> Unit {
  let c = @math.cos(angle)
  let s = @math.sin(angle)
  let mut d = from * length
  while d <= length {
    let u = d / length
    let half = width * @math.pow(1.0 - u, 1.6)
    let stop = if u < 0.3 { 4 } else if u < 0.62 { 3 } else { 2 }
    let px = (x.to_double() + c * d).to_int()
    let py = (y.to_double() + s * d).to_int()
    creature_fx_paint(field, palette, px, py, material, stop, light)
    let steps = half.to_int()
    for o in 1..=steps {
      let ox = (-s * o.to_double()).to_int()
      let oy = (c * o.to_double()).to_int()
      creature_fx_paint(field, palette, px + ox, py + oy, material, stop - 1, light / 2)
      creature_fx_paint(field, palette, px - ox, py - oy, material, stop - 1, light / 2)
    }
    d += 0.5
  }
}

///|
fn creature_effect_diamond(
  field : CreatureField,
  palette : FixedArray[FixedArray[Int32]],
  x : Int32,
  y : Int32,
  radius : Int32,
  hot : Int32,
  rim : Int32,
) -> Unit {
  for py in (y - radius - 1)..=(y + radius + 1) {
    for px in (x - radius - 1)..=(x + radius + 1) {
      let distance = (px - x).abs() + (py - y).abs()
      if distance <= radius {
        creature_fx_paint(field, palette, px, py, hot, 4, 180)
      } else if distance == radius + 1 {
        creature_fx_paint(field, palette, px, py, rim, 3, 50)
      }
    }
  }
}

///|
fn creature_effect_crescent(
  field : CreatureField,
  palette : FixedArray[FixedArray[Int32]],
  cx : Double,
  cy : Double,
  radius : Double,
  sy : Double,
  rotation : Double,
  a0 : Double,
  a1 : Double,
  width : Double,
  age : Double,
  hot : Int32,
  cool : Int32,
) -> Unit {
  let c = @math.cos(rotation)
  let s = @math.sin(rotation)
  let bound = (radius + width + 3.0).to_int()
  let centre_x = cx.to_int()
  let centre_y = cy.to_int()
  let span = a1 - a0
  for py in (centre_y - bound)..=(centre_y + bound) {
    for px in (centre_x - bound)..=(centre_x + bound) {
      let dx = px.to_double() + 0.5 - cx
      let dy = py.to_double() + 0.5 - cy
      let lx = dx * c + dy * s
      let ly = (-dx * s + dy * c) / sy
      let r = (lx * lx + ly * ly).sqrt()
      if r > radius + 0.5 || r < radius - width - 1.0 {
        continue
      }
      let mut u = @math.atan2(ly, lx) - a0
      while u < 0.0 {
        u += 6.283185307179586
      }
      if u > span {
        continue
      }
      let v = u / span
      let w = width * @math.pow(@math.sin(3.141592653589793 * v * v), 0.6)
      if w < 0.35 {
        continue
      }
      let q = (radius - r) / w
      if q < 0.0 || q > 1.0 {
        continue
      }
      let step = if q < 0.22 && age < 0.5 {
        4
      } else {
        creature_fx_clamp((q * 3.0 + age * 2.4 - v * 0.8 + 0.4).to_int(), 0, 4)
      }
      creature_fx_paint(field, palette, px, py, if step >= 3 { hot } else { cool }, step, if step == 4 { 90 } else { 0 })
    }
  }
}

///|
fn creature_effect_crystal(
  field : CreatureField,
  palette : FixedArray[FixedArray[Int32]],
  x : Int32,
  y : Int32,
  height : Int32,
  width : Int32,
  growth : Double,
  seed : Int32,
) -> Unit {
  if growth <= 0.0 {
    return
  }
  let h = (height.to_double() * growth).to_int()
  let w = (width.to_double() * growth).to_int()
  if h <= 0 {
    return
  }
  for py in (y - h)..=y {
    let v = (y - py).to_double() / h.to_double()
    let half = (w.to_double() * (1.0 - v) * 0.5).to_int()
    for px in (x - half)..=(x + half) {
      let edge = px == x - half || px == x + half
      let core = px == x && v < 0.72
      let stop = if edge { 3 } else if core { 4 } else if (px + py + seed) % 3 == 0 { 2 } else { 1 }
      creature_fx_paint(field, palette, px, py, if core { 0 } else { 2 }, stop, if core { 55 } else { 0 })
    }
  }
  creature_fx_paint(field, palette, x, y - h, 0, 4, 120)
}

///|
fn creature_effect_flame_tongue(
  field : CreatureField,
  palette : FixedArray[FixedArray[Int32]],
  x : Int32,
  base : Int32,
  height : Int32,
  width : Int32,
  time : Double,
  seed : Int32,
) -> Unit {
  for row in 0..<height {
    let v = row.to_double() / height.to_double()
    let sway = (@math.sin(time * 7.0 + seed.to_double() + v * 5.0) * (1.0 - v) * 3.0).to_int()
    let half = (width.to_double() * (1.0 - v) * 0.5).to_int()
    let centre = x + sway
    for px in (centre - half)..=(centre + half) {
      let noise = indexed_art_noise(px, base - row, seed + 17)
      if noise < v * 0.35 {
        continue
      }
      let stop = if px == centre && v < 0.55 { 4 } else if v < 0.45 { 3 } else if v < 0.75 { 2 } else { 1 }
      creature_fx_paint(field, palette, px, base - row, 1, stop, if stop == 4 { 45 } else { 0 })
    }
  }
}

///|
fn creature_effect_bolt_points(
  x0 : Double,
  y0 : Double,
  x1 : Double,
  y1 : Double,
  seed : Int32,
) -> (FixedArray[Double], FixedArray[Double]) {
  let mut xs : Array[Double] = [x0, x1]
  let mut ys : Array[Double] = [y0, y1]
  let mut amplitude = 18.0
  for level in 0..<5 {
    let next_x : Array[Double] = []
    let next_y : Array[Double] = []
    let mut i = 0
    while i + 1 < xs.length() {
      let ax = xs[i]
      let ay = ys[i]
      let bx = xs[i + 1]
      let by = ys[i + 1]
      next_x.push(ax)
      next_y.push(ay)
      let dx = bx - ax
      let dy = by - ay
      let length = (dx * dx + dy * dy).sqrt()
      let offset = (indexed_art_noise(i, level, seed) * 2.0 - 1.0) * amplitude
      let mx = (ax + bx) * 0.5 - dy / length * offset
      let my = (ay + by) * 0.5 + dx / length * offset
      next_x.push(mx)
      next_y.push(my)
      i += 1
    }
    next_x.push(xs[xs.length() - 1])
    next_y.push(ys[ys.length() - 1])
    xs = next_x
    ys = next_y
    amplitude *= 0.52
  }
  (FixedArray::from_array(xs), FixedArray::from_array(ys))
}

///|
fn creature_effect_bolt(
  field : CreatureField,
  palette : FixedArray[FixedArray[Int32]],
  xs : FixedArray[Double],
  ys : FixedArray[Double],
  reveal : Double,
  hot : Bool,
) -> Unit {
  let count = xs.length()
  let visible = creature_fx_clamp((reveal * count.to_double()).to_int(), 0, count)
  let mut i = 0
  while i + 1 < visible {
    let x0 = xs[i].to_int()
    let y0 = ys[i].to_int()
    let x1 = xs[i + 1].to_int()
    let y1 = ys[i + 1].to_int()
    creature_fx_line(field, palette, x0, y0, x1, y1, 3, 2, 35)
    creature_fx_line(field, palette, x0, y0, x1, y1, 0, if hot { 4 } else { 2 }, if hot { 150 } else { 20 })
    i += 1
  }
}
