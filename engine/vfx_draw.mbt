///|
/// Shared indexed VFX drawing tools. These wrap the proven creature-effect
/// primitives so the gallery and creature labs use the same palette/light path.
fn vfx_paint(
  field : CreatureField,
  palette : FixedArray[FixedArray[Int32]],
  x : Int32,
  y : Int32,
  material : Int32,
  stop : Int32,
  light : Int32,
) -> Unit {
  let block = g_vfx_source_block[0]
  if block <= 1 {
    creature_fx_paint(field, palette, x, y, material, stop, light)
  } else {
    for dy in 0..<block {
      let py = y + dy
      if py < 0 || py >= field.height { continue }
      for dx in 0..<block {
        let px = x + dx
        if px >= 0 && px < field.width {
          creature_fx_paint(field, palette, px, py, material, stop, light)
        }
      }
    }
  }
}

///|
fn vfx_line(
  field : CreatureField,
  palette : FixedArray[FixedArray[Int32]],
  x0 : Int32,
  y0 : Int32,
  x1 : Int32,
  y1 : Int32,
  material : Int32,
  stop : Int32,
  light : Int32,
) -> Unit {
  creature_fx_line(field, palette, x0, y0, x1, y1, material, stop, light)
}

///|
fn vfx_disc(
  field : CreatureField,
  palette : FixedArray[FixedArray[Int32]],
  x : Int32,
  y : Int32,
  radius : Double,
  coverage : Double,
  seed : Int32,
  material : Int32,
  stop : Int32,
) -> Unit {
  if coverage <= 0.0 || radius <= 0.0 {
    return
  }
  let r = if radius < 0.5 { 0.5 } else { radius }
  let rr = r.ceil().to_int()
  let r2 = r * r
  let x_d = x.to_double()
  let y_d = y.to_double()
  for py in (y - rr)..=(y + rr) {
    for px in (x - rr)..=(x + rr) {
      let dx = px.to_double() - x_d
      let dy = py.to_double() - y_d
      if dx * dx + dy * dy <= r2 {
        vfx_paint_dither_pixel(field, palette, px, py, material, stop, coverage, seed + px * 31 + py * 17, 0)
      }
    }
  }
}

///|
fn vfx_ring(
  field : CreatureField,
  palette : FixedArray[FixedArray[Int32]],
  x : Int32,
  y : Int32,
  radius : Double,
  coverage : Double,
  seed : Int32,
  material : Int32,
  stop : Int32,
) -> Unit {
  if coverage <= 0.0 {
    return
  }
  let r = if radius < 1.0 { 1.0 } else { radius }
  let rr = r.to_int() + 1
  let x_d = x.to_double()
  let y_d = y.to_double()
  for py in (y - rr)..=(y + rr) {
    for px in (x - rr)..=(x + rr) {
      let dx = px.to_double() - x_d
      let dy = py.to_double() - y_d
      let d = (dx * dx + dy * dy).sqrt()
      if (d - r).abs() <= 0.65 {
        vfx_paint_dither_pixel(field, palette, px, py, material, stop, coverage, seed + px * 31 + py * 17, 0)
      }
    }
  }
}

///|
fn vfx_light(field : CreatureField, x : Int32, y : Int32, radius : Int32, power : Int32) -> Unit {
  let scale = vfx_target_w()
  let scaled = if scale == 160 { radius } else { (radius * scale + 80) / 160 }
  creature_fx_light_disc(field, x * vfx_canvas_scale(), y * vfx_canvas_scale(), scaled, power)
}

///|
fn vfx_ray(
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
  creature_effect_ray(field, palette, x, y, angle, length, width, from, material, light)
}

///|
fn vfx_crystal(
  field : CreatureField,
  palette : FixedArray[FixedArray[Int32]],
  x : Int32,
  y : Int32,
  height : Int32,
  width : Int32,
  growth : Double,
  seed : Int32,
) -> Unit {
  creature_effect_crystal(field, palette, x, y, height, width, growth, seed)
}

///|
fn vfx_bolt_points(x0 : Double, y0 : Double, x1 : Double, y1 : Double, seed : Int32) -> (FixedArray[Double], FixedArray[Double]) {
  creature_effect_bolt_points(x0, y0, x1, y1, seed)
}

///|
fn vfx_bolt(
  field : CreatureField,
  palette : FixedArray[FixedArray[Int32]],
  xs : FixedArray[Double],
  ys : FixedArray[Double],
  reveal : Double,
  hot : Bool,
) -> Unit {
  creature_effect_bolt(field, palette, xs, ys, reveal, hot)
}

///|
fn vfx_clamp(value : Double, low : Double, high : Double) -> Double {
  if value < low { low } else if value > high { high } else { value }
}

///|
fn vfx_smooth(value : Double) -> Double {
  let x = vfx_clamp(value, 0.0, 1.0)
  x * x * (3.0 - 2.0 * x)
}

///|
fn vfx_wrap(value : Double) -> Double {
  if !value.is_finite() {
    0.0
  } else {
    value - @math.floor(value)
  }
}

///|
fn vfx_hash(index : Int32, seed : Int32) -> Double {
  indexed_art_noise(index, 0, seed)
}

///|
/// Filled polygon from a flat `[x0,y0,x1,y1,...]` array. Scan intersections are
/// sorted with a tiny insertion sort; presets use only a handful of vertices.
fn vfx_polygon(
  field : CreatureField,
  palette : FixedArray[FixedArray[Int32]],
  points : FixedArray[Int32],
  material : Int32,
  stop : Int32,
  light : Int32,
) -> Unit {
  let count = points.length() / 2
  if count < 3 {
    return
  }
  let mut min_y = points[1]
  let mut max_y = points[1]
  for i in 1..<count {
    let y = points[i * 2 + 1]
    if y < min_y { min_y = y }
    if y > max_y { max_y = y }
  }
  for y in min_y..=max_y {
    let scan = y.to_double() + 0.5
    let crossings : Array[Int32] = []
    let mut i = 0
    while i < count {
      let next = (i + 1) % count
      let x0 = points[i * 2]
      let y0 = points[i * 2 + 1]
      let x1 = points[next * 2]
      let y1 = points[next * 2 + 1]
      let y0d = y0.to_double()
      let y1d = y1.to_double()
      if (y0d <= scan && y1d > scan) || (y1d <= scan && y0d > scan) {
        let t = (scan - y0d) / (y1d - y0d)
        crossings.push((x0.to_double() + (x1 - x0).to_double() * t).to_int())
      }
      i += 1
    }
    let mut a = 1
    while a < crossings.length() {
      let value = crossings[a]
      let mut b = a - 1
      while b >= 0 && crossings[b] > value {
        crossings[b + 1] = crossings[b]
        b -= 1
      }
      crossings[b + 1] = value
      a += 1
    }
    let mut p = 0
    while p + 1 < crossings.length() {
      let x0 = crossings[p]
      let x1 = crossings[p + 1]
      for x in x0..=x1 {
        vfx_paint(field, palette, x, y, material, stop, light)
      }
      p += 2
    }
  }
}

///|
fn vfx_ellipse(
  field : CreatureField,
  palette : FixedArray[FixedArray[Int32]],
  cx : Int32,
  cy : Int32,
  rx : Int32,
  ry : Int32,
  material : Int32,
  stop : Int32,
  light : Int32,
) -> Unit {
  if rx <= 0 || ry <= 0 {
    return
  }
  let rx_d = rx.to_double()
  let ry_d = ry.to_double()
  let ry2 = ry_d * ry_d
  for y in (cy - ry)..=(cy + ry) {
    let dy = y - cy
    let span = (1.0 - dy.to_double() * dy.to_double() / ry2) * rx_d
    if span < 0.0 {
      continue
    }
    let half = span.sqrt().to_int()
    for x in (cx - half)..=(cx + half) {
      vfx_paint(field, palette, x, y, material, stop, light)
    }
  }
}

///|
/// Compact 3x5 bitmap font used by UI/critter recipes.
fn vfx_glyph_row(code : Int32, row : Int32) -> Int32 {
  if code >= 48 && code <= 57 {
    let digits = [
      7, 5, 5, 5, 7, 2, 6, 2, 2, 7, 7, 1, 7, 4, 7, 7, 1, 7, 1, 7,
      5, 5, 7, 1, 1, 7, 4, 7, 1, 7, 7, 4, 7, 5, 7, 7, 1, 2, 2, 2,
      7, 5, 7, 5, 7, 7, 5, 7, 1, 7,
    ]
    return digits[(code - 48) * 5 + row]
  }
  if code >= 65 && code <= 90 {
    let letters = [
      2, 5, 7, 5, 5, 6, 5, 6, 5, 6, 3, 4, 4, 4, 3, 6, 5, 5, 5, 6,
      7, 4, 6, 4, 7, 7, 4, 6, 4, 4, 3, 4, 5, 5, 3, 5, 5, 7, 5, 5,
      7, 2, 2, 2, 7, 1, 1, 1, 5, 7, 5, 5, 6, 5, 5, 4, 4, 4, 4, 7,
      5, 7, 7, 5, 5, 5, 7, 7, 7, 5, 2, 5, 5, 5, 2, 6, 5, 6, 4, 4,
      2, 5, 5, 7, 3, 6, 5, 6, 5, 5, 3, 4, 2, 1, 6, 7, 2, 2, 2, 2,
      5, 5, 5, 5, 7, 5, 5, 5, 5, 2, 5, 5, 7, 7, 5, 5, 5, 2, 5, 5,
      5, 5, 2, 2, 2, 7, 1, 2, 4, 7,
    ]
    return letters[(code - 65) * 5 + row]
  }
  if code == 33 { return [5, 5, 5, 0, 5][row] }
  if code == 43 { return [0, 2, 7, 2, 0][row] }
  if code == 45 { return [0, 0, 7, 0, 0][row] }
  0
}

///|
fn vfx_text(
  field : CreatureField,
  palette : FixedArray[FixedArray[Int32]],
  x : Int32,
  y : Int32,
  text : String,
  scale : Int32,
  material : Int32,
  stop : Int32,
  light : Int32,
) -> Unit {
  let size = if scale < 1 { 1 } else { scale }
  let mut pen = x
  for ch in text.to_array() {
    let code = ch.to_int()
    if code == 32 {
      pen += 4 * size
      continue
    }
    for row in 0..<5 {
      let glyph = vfx_glyph_row(code, row)
      for column in 0..<3 {
        let bit = 1 << (2 - column)
        if (glyph & bit) != 0 {
          for sy in 0..<size {
            for sx in 0..<size {
              vfx_paint(field, palette, pen + column * size + sx, y + row * size + sy, material, stop, light)
            }
          }
        }
      }
    }
    pen += 4 * size
  }
}

///|
/// True on the 2× HD gallery target. Canonical 1× rendering keeps the original
/// single-pixel dot/line placement byte for byte.
fn vfx_hd_target() -> Bool {
  vfx_target_w() != VFX_WIDTH || vfx_target_h() != VFX_HEIGHT
}

///|
priv struct VfxHdScaleScratch {
  mut width : Int32
  mut height : Int32
  mut x : Int32
  mut y : Int32
}

///|
let g_vfx_hd_scale_scratch : VfxHdScaleScratch = { width: 0, height: 0, x: 1, y: 1 }

///|
fn vfx_hd_scale_pair(field : CreatureField) -> (Int32, Int32) {
  if g_vfx_hd_scale_scratch.width != field.width || g_vfx_hd_scale_scratch.height != field.height {
    let x = field.width / VFX_WIDTH
    let y = field.height / VFX_HEIGHT
    g_vfx_hd_scale_scratch.width = field.width
    g_vfx_hd_scale_scratch.height = field.height
    g_vfx_hd_scale_scratch.x = if x < 1 { 1 } else { x }
    g_vfx_hd_scale_scratch.y = if y < 1 { 1 } else { y }
  }
  (g_vfx_hd_scale_scratch.x, g_vfx_hd_scale_scratch.y)
}

///|
/// Paint the HD block corresponding to one canonical target pixel (opaque).
fn vfx_paint_block_hd(field : CreatureField, palette : FixedArray[FixedArray[Int32]], tx : Int32, ty : Int32, material : Int32, stop : Int32, light : Int32) -> Unit {
  let (scale_x, scale_y) = vfx_hd_scale_pair(field)
  let ox = tx * scale_x
  let oy = ty * scale_y
  for dy in 0..<scale_y {
    let py = oy + dy
    if py < 0 || py >= field.height { continue }
    for dx in 0..<scale_x {
      let px = ox + dx
      if px >= 0 && px < field.width {
        vfx_paint(field, palette, px, py, material, stop, light)
      }
    }
  }
}

///|
/// Paint the HD block corresponding to one canonical target pixel with dither
/// coverage. Each target pixel keeps its own Bayer threshold and continuous
/// display coverage, so translucent dots scale by area like opaque ones.
fn vfx_paint_dither_block_hd(field : CreatureField, palette : FixedArray[FixedArray[Int32]], tx : Int32, ty : Int32, material : Int32, stop : Int32, coverage : Double, light : Int32) -> Unit {
  let (scale_x, scale_y) = vfx_hd_scale_pair(field)
  let ox = tx * scale_x
  let oy = ty * scale_y
  for dy in 0..<scale_y {
    let py = oy + dy
    if py < 0 || py >= field.height { continue }
    for dx in 0..<scale_x {
      let px = ox + dx
      if px >= 0 && px < field.width {
        vfx_paint_dither(field, palette, px, py, material, stop, coverage, px * 71 + py * 37, light)
      }
    }
  }
}

///|
/// Map-style HD block paint (arcane/holy/shadow): the alpha gate uses the
/// source cell's ordered Bayer threshold once for the whole block, matching
/// the `_put` contract per target pixel without breaking the 2× block.
fn vfx_put_block_hd(field : CreatureField, palette : FixedArray[FixedArray[Int32]], tx : Int32, ty : Int32, sx : Int32, sy : Int32, material : Int32, stop : Int32, alpha : Double, light : Int32) -> Unit {
  if alpha <= 0.0 { return }
  if alpha < 1.0 && vfx_bayer(sx, sy) > alpha { return }
  let (scale_x, scale_y) = vfx_hd_scale_pair(field)
  let ox = tx * scale_x
  let oy = ty * scale_y
  for dy in 0..<scale_y {
    let py = oy + dy
    if py < 0 || py >= field.height { continue }
    for dx in 0..<scale_x {
      let px = ox + dx
      if px < 0 || px >= field.width { continue }
      if material >= 0 {
        vfx_paint(field, palette, px, py, material, stop, light)
      } else if light > 0 {
        creature_fx_add_light(field, py * field.width + px, light)
      }
    }
  }
}

///|
/// Rasterize a canonical target-space line into HD pixel blocks. Follows the
/// exact sampling rule of `creature_fx_line` so every source line pixel becomes
/// a full 2×2 block on the HD target while canonical 1× stays untouched.
fn vfx_paint_line_hd(field : CreatureField, palette : FixedArray[FixedArray[Int32]], x0 : Int32, y0 : Int32, x1 : Int32, y1 : Int32, material : Int32, stop : Int32, light : Int32) -> Unit {
  let dx = x1 - x0
  let dy = y1 - y0
  let steps = if dx.abs() > dy.abs() { dx.abs() } else { dy.abs() }
  if steps == 0 {
    vfx_paint_block_hd(field, palette, x0, y0, material, stop, light)
    return
  }
  for i in 0..=steps {
    let x = x0 + (dx.to_double() * i.to_double() / steps.to_double()).to_int()
    let y = y0 + (dy.to_double() * i.to_double() / steps.to_double()).to_int()
    vfx_paint_block_hd(field, palette, x, y, material, stop, light)
  }
}
