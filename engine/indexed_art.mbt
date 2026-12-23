///|
/// Reusable procedural fields for the static indexed-art keyframe. All values
/// are pure functions of (x, y, seed); caching them here does not alter the
/// material, light, depth, index, or RGBA golden output.
pub const INDEXED_ART_WIDTH : Int32 = 256

///|
pub const INDEXED_ART_HEIGHT : Int32 = 224

///|
pub struct IndexedArtFields {
  seed : Int32
  dune_far : FixedArray[Int32]
  dune_mid : FixedArray[Int32]
  dune_near : FixedArray[Int32]
  dune_fore : FixedArray[Int32]
  ruin_mask : FixedArray[Byte]
  inner_rim_mask : FixedArray[Byte]
  sun_distance : FixedArray[Double]
  halo : FixedArray[Double]
  dither_halo : FixedArray[Double]
  grain : FixedArray[Double]
  haze_noise : FixedArray[Double]
}

///|
fn indexed_art_clamp01(value : Double) -> Double {
  if value < 0.0 {
    0.0
  } else if value > 1.0 {
    1.0
  } else {
    value
  }
}

///|
fn indexed_art_abs_i(value : Int32) -> Int32 {
  if value < 0 {
    -value
  } else {
    value
  }
}

///|
fn indexed_art_hash(x : Int32, y : Int32, seed : Int32) -> Int32 {
  let mut value = x * 374761393 + y * 668265263 + seed * 1442695041
  value = (value ^ (value >> 13)) * 1274126177
  value ^ (value >> 16)
}

///|
fn indexed_art_noise(x : Int32, y : Int32, seed : Int32) -> Double {
  (indexed_art_hash(x, y, seed) & 0x7FFFFFFF).to_double() / 2147483647.0
}

///|
fn indexed_art_smooth(value : Double) -> Double {
  value * value * (3.0 - 2.0 * value)
}

///|
fn indexed_art_value_noise(
  x : Int32,
  y : Int32,
  cell : Int32,
  seed : Int32,
) -> Double {
  let cx = x / cell
  let cy = y / cell
  let fx = indexed_art_smooth((x - cx * cell).to_double() / cell.to_double())
  let fy = indexed_art_smooth((y - cy * cell).to_double() / cell.to_double())
  let a = indexed_art_noise(cx, cy, seed)
  let b = indexed_art_noise(cx + 1, cy, seed)
  let c = indexed_art_noise(cx, cy + 1, seed)
  let d = indexed_art_noise(cx + 1, cy + 1, seed)
  let top = a + (b - a) * fx
  let bottom = c + (d - c) * fx
  top + (bottom - top) * fy
}

///|
fn indexed_art_dune_tops(
  x : Int32,
  seed : Int32,
) -> (Int32, Int32, Int32, Int32) {
  let xd = x.to_double()
  let phase = (seed & 1023).to_double() * 0.001
  let far = (89.0 +
  7.0 * @math.sin(xd * 0.035 + phase) +
  4.0 * @math.sin(xd * 0.012 - phase) +
  3.0 * indexed_art_value_noise(x, 17, 24, seed + 11)).to_int()
  let mid = (119.0 +
  9.0 * @math.sin(xd * 0.027 + 1.7 + phase) +
  4.0 * indexed_art_value_noise(x, 31, 19, seed + 23)).to_int()
  let near = (154.0 +
  10.0 * @math.sin(xd * 0.021 + 3.1 - phase) +
  5.0 * indexed_art_value_noise(x, 43, 17, seed + 37)).to_int()
  let fore = (198.0 +
  8.0 * @math.sin(xd * 0.033 + 4.4 + phase) +
  4.0 * indexed_art_value_noise(x, 59, 13, seed + 51)).to_int()
  (far, mid, near, fore)
}

///|
fn indexed_art_traveler(x : Int32, y : Int32) -> (Int32, Bool) {
  if x >= 150 && x <= 153 && y >= 150 && y <= 152 {
    return (ART_MATERIAL_TRAVELER, false)
  }
  if y >= 153 && y <= 159 && indexed_art_abs_i(x - 151) <= (y - 152) / 2 {
    if y >= 156 && x == 151 + (y - 152) / 2 {
      return (ART_MATERIAL_SUN, false)
    }
    return (ART_MATERIAL_TRAVELER, false)
  }
  if y >= 160 && y <= 161 && (x == 150 || x == 153) {
    return (ART_MATERIAL_INK, false)
  }
  if y >= 153 && y <= 155 && x >= 143 && x <= 150 && x >= 146 - (y - 153) * 2 {
    return (ART_MATERIAL_ACCENT, true)
  }
  (ART_MATERIAL_SKY, false)
}

///|
/// Precompute every repeated per-pixel input exactly once per cold render.
/// Dune arrays include x=-1 and x=width for slope neighbours.
pub fn indexed_art_build_fields(seed : Int32) -> IndexedArtFields {
  let stride = INDEXED_ART_WIDTH + 2
  let dune_far = FixedArray::make(stride, 0)
  let dune_mid = FixedArray::make(stride, 0)
  let dune_near = FixedArray::make(stride, 0)
  let dune_fore = FixedArray::make(stride, 0)
  for i in 0..<stride {
    let (far, mid, near, fore) = indexed_art_dune_tops(i - 1, seed)
    dune_far[i] = far
    dune_mid[i] = mid
    dune_near[i] = near
    dune_fore[i] = fore
  }
  let left_tops = FixedArray::make(INDEXED_ART_WIDTH, 0)
  let right_tops = FixedArray::make(INDEXED_ART_WIDTH, 0)
  for x in 0..<INDEXED_ART_WIDTH {
    left_tops[x] = 102 +
      (4.0 * indexed_art_value_noise(x, 7, 4, seed + 83)).to_int()
    right_tops[x] = 114 +
      (5.0 * indexed_art_value_noise(x, 13, 4, seed + 97)).to_int()
  }
  let count = INDEXED_ART_WIDTH * INDEXED_ART_HEIGHT
  let ruin_mask = FixedArray::make(count, (0).to_byte())
  let inner_rim_mask = FixedArray::make(count, (0).to_byte())
  let sun_distance = FixedArray::make(count, 0.0)
  let halo = FixedArray::make(count, 0.0)
  let dither_halo = FixedArray::make(count, 0.0)
  let grain = FixedArray::make(count, 0.0)
  let haze_noise = FixedArray::make(count, 0.0)
  for y in 0..<INDEXED_ART_HEIGHT {
    for x in 0..<INDEXED_ART_WIDTH {
      let offset = y * INDEXED_ART_WIDTH + x
      let dx = (x - 154).to_double() / 32.0
      let dy = (y - 129).to_double() / 39.0
      let radius = (dx * dx + dy * dy).sqrt()
      let inner_rim = radius >= 0.68 && radius < 0.76 && y >= 96 && y <= 135
      let ring = radius >= 0.76 && radius <= 1.08 && y <= 137
      let broken_crown = x > 164 &&
        y < 113 &&
        indexed_art_value_noise(x, y, 5, seed + 71) > 0.40
      let left_pier = x >= 123 && x <= 132 && y >= 130 && y <= 153
      let right_pier = x >= 177 &&
        x <= 186 &&
        y >= 132 &&
        y <= 151 &&
        !(x >= 183 && y <= 139)
      let arch = (ring && !broken_crown) || left_pier || right_pier
      let left_column = x >= 61 && x <= 69 && y >= left_tops[x] && y <= 149
      let right_column = x >= 211 && x <= 220 && y >= right_tops[x] && y <= 158
      let step = (x - 100) / 7
      let stairs = x >= 100 &&
        x < 128 &&
        step >= 0 &&
        step < 4 &&
        y >= 145 - step * 4 &&
        y <= 152 - step
      let ruin = arch || left_column || right_column || stairs
      ruin_mask[offset] = (if ruin { 1 } else { 0 }).to_byte()
      inner_rim_mask[offset] = (if inner_rim { 1 } else { 0 }).to_byte()
      let sun_dx = (x - 207).to_double()
      let sun_dy = (y - 43).to_double()
      let distance = (sun_dx * sun_dx + sun_dy * sun_dy).sqrt()
      sun_distance[offset] = distance
      halo[offset] = if distance <= 12.0 {
        1.0
      } else if distance < 58.0 {
        1.0 - (distance - 12.0) / 46.0
      } else {
        0.0
      }
      dither_halo[offset] = if distance < 58.0 {
        1.0 - distance / 58.0
      } else {
        0.0
      }
      grain[offset] = indexed_art_value_noise(x, y, 13, seed + 151) - 0.5
      haze_noise[offset] = indexed_art_value_noise(x, y, 11, seed + 101)
    }
  }
  {
    seed,
    dune_far,
    dune_mid,
    dune_near,
    dune_fore,
    ruin_mask,
    inner_rim_mask,
    sun_distance,
    halo,
    dither_halo,
    grain,
    haze_noise,
  }
}

///|
/// Environment-only material pass; the traveler is applied separately.
fn indexed_art_environment_at(
  fields : IndexedArtFields,
  x : Int32,
  y : Int32,
) -> (Int32, Double) {
  let dune = x + 1
  let far = fields.dune_far[dune]
  let mid = fields.dune_mid[dune]
  let near = fields.dune_near[dune]
  let fore = fields.dune_fore[dune]
  let offset = y * INDEXED_ART_WIDTH + x
  let mut material = ART_MATERIAL_SKY
  let mut depth = 0.04
  if y >= fore {
    material = ART_MATERIAL_SAND
    depth = 0.96
  } else if y >= near {
    material = ART_MATERIAL_SAND
    depth = 0.76
  } else if y >= mid {
    material = ART_MATERIAL_SAND
    depth = 0.54
  } else if y >= far {
    material = ART_MATERIAL_SAND
    depth = 0.27
  }
  if material == ART_MATERIAL_SKY &&
    y >= 70 &&
    y <= far + 5 &&
    fields.haze_noise[offset] > 0.43 {
    material = ART_MATERIAL_HAZE
    depth = 0.18
  }
  let sun_dx = x - 207
  let sun_dy = y - 43
  if sun_dx * sun_dx + sun_dy * sun_dy <= 121 {
    material = ART_MATERIAL_SUN
    depth = 0.08
  }
  if fields.ruin_mask[offset] != 0 {
    material = ART_MATERIAL_RUIN
    depth = 0.63
    if fields.inner_rim_mask[offset] != 0 ||
      indexed_art_value_noise(x, y, 3, fields.seed + 131) > 0.93 {
      material = ART_MATERIAL_INK
    }
  }
  (material, depth)
}

///|
/// Pass 1: deterministic material ID and normalized depth field.
pub fn indexed_art_material_at(
  fields : IndexedArtFields,
  x : Int32,
  y : Int32,
) -> (Int32, Double) {
  let (environment_material, environment_depth) = indexed_art_environment_at(fields, x, y)
  let mut material = environment_material
  let mut depth = environment_depth
  let (traveler_material, scarf) = indexed_art_traveler(x, y)
  if scarf ||
    traveler_material == ART_MATERIAL_TRAVELER ||
    traveler_material == ART_MATERIAL_SUN ||
    traveler_material == ART_MATERIAL_INK {
    material = traveler_material
    depth = 0.82
  }
  (material, depth)
}

///|
fn indexed_art_sand_slope(
  fields : IndexedArtFields,
  x : Int32,
  y : Int32,
) -> Double {
  let fore = fields.dune_fore[x]
  let near = fields.dune_near[x]
  let mid = fields.dune_mid[x]
  let left = if y >= fore {
    fields.dune_fore[x]
  } else if y >= near {
    fields.dune_near[x]
  } else if y >= mid {
    fields.dune_mid[x]
  } else {
    fields.dune_far[x]
  }
  let right = if y >= fore {
    fields.dune_fore[x + 2]
  } else if y >= near {
    fields.dune_near[x + 2]
  } else if y >= mid {
    fields.dune_mid[x + 2]
  } else {
    fields.dune_far[x + 2]
  }
  (right - left).to_double() / 28.0
}

///|
fn indexed_art_mask_at(mask : FixedArray[Byte], x : Int32, y : Int32) -> Bool {
  x >= 0 &&
  y >= 0 &&
  x < INDEXED_ART_WIDTH &&
  y < INDEXED_ART_HEIGHT &&
  mask[y * INDEXED_ART_WIDTH + x] != 0
}

///|
fn indexed_art_ruin_light(
  fields : IndexedArtFields,
  x : Int32,
  y : Int32,
  grain : Double,
) -> Double {
  let mask = fields.ruin_mask
  let top_edge = indexed_art_mask_at(mask, x, y) &&
    !indexed_art_mask_at(mask, x, y - 1)
  let left_side = indexed_art_mask_at(mask, x - 1, y) &&
    !indexed_art_mask_at(mask, x - 1, y - 1)
  let right_side = indexed_art_mask_at(mask, x + 1, y)
  let mut value = 0.50 + grain * 0.10
  if top_edge {
    value += 0.42
  } else if left_side {
    value -= 0.18
  } else if right_side {
    value += 0.06
  }
  value
}

///|
/// Pass 2: light is independent of palette variant and dither choice.
pub fn indexed_art_light_at(
  fields : IndexedArtFields,
  x : Int32,
  y : Int32,
  material : Int32,
  depth : Double,
) -> Double {
  let offset = y * INDEXED_ART_WIDTH + x
  let sun_distance = fields.sun_distance[offset]
  let halo = fields.halo[offset]
  let grain = fields.grain[offset]
  let sky_height = if y > 95 { 95 } else { y }
  let mut light = if material == ART_MATERIAL_SKY {
    0.10 + sky_height.to_double() * 0.0082 + halo * 0.16 + grain * 0.03
  } else if material == ART_MATERIAL_HAZE {
    0.42 + y.to_double() * 0.0016 + halo * 0.10 + grain * 0.025
  } else if material == ART_MATERIAL_SAND {
    0.24 +
    depth * 0.62 -
    indexed_art_sand_slope(fields, x, y) * 0.38 +
    grain * 0.14 +
    halo * 0.05
  } else if material == ART_MATERIAL_RUIN {
    indexed_art_ruin_light(fields, x, y, grain) + depth * 0.08
  } else if material == ART_MATERIAL_SUN {
    0.56 + 0.40 * (1.0 - sun_distance / 11.0)
  } else if material == ART_MATERIAL_TRAVELER {
    0.35 + grain * 0.06
  } else if material == ART_MATERIAL_ACCENT {
    0.68
  } else {
    0.34 + y.to_double() * 0.0030 + (grain + 0.5) * 0.08
  }
  light += (1.0 - depth) * 0.03
  indexed_art_clamp01(light)
}

///|
pub struct IndexedArtBase {
  fields : IndexedArtFields
  material_mask : FixedArray[Byte]
  depth : FixedArray[Double]
  light : FixedArray[Double]
  dither_halo : FixedArray[Double]
}

///|
/// Build the palette-independent material/depth/light fields once per seed.
pub fn indexed_art_build_base(seed : Int32) -> IndexedArtBase {
  let fields = indexed_art_build_fields(seed)
  let count = INDEXED_ART_WIDTH * INDEXED_ART_HEIGHT
  let material_mask = FixedArray::make(count, (0).to_byte())
  let depth = FixedArray::make(count, 0.0)
  let light = FixedArray::make(count, 0.0)
  for y in 0..<INDEXED_ART_HEIGHT {
    for x in 0..<INDEXED_ART_WIDTH {
      let offset = y * INDEXED_ART_WIDTH + x
      let (material, value) = indexed_art_material_at(fields, x, y)
      material_mask[offset] = material.to_byte()
      depth[offset] = value
    }
  }
  for y in 0..<INDEXED_ART_HEIGHT {
    for x in 0..<INDEXED_ART_WIDTH {
      let offset = y * INDEXED_ART_WIDTH + x
      light[offset] = indexed_art_light_at(
        fields,
        x,
        y,
        material_mask[offset].to_int(),
        depth[offset],
      )
    }
  }
  { fields, material_mask, depth, light, dither_halo: fields.dither_halo, }
}

///|
priv struct IndexedArtBaseCache {
  mut seed : Int32
  mut value : IndexedArtBase?
}

///|
let g_indexed_art_base_cache : IndexedArtBaseCache = { seed: -1, value: None, }

///| Seed-level base reused by every static and animated profile/variant.
fn indexed_art_base(seed : Int32) -> IndexedArtBase {
  if g_indexed_art_base_cache.seed == seed {
    match g_indexed_art_base_cache.value {
      Some(value) => return value
      None => ()
    }
  }
  let value = indexed_art_build_base(seed)
  g_indexed_art_base_cache.seed = seed
  g_indexed_art_base_cache.value = Some(value)
  value
}

///|
/// Count distinct packed palette colours without sorting the full RGBA frame.
pub fn indexed_art_unique_colors(
  indexed : IndexedSurface,
  palette : IndexedPalette,
) -> Int32 {
  let used = FixedArray::make(palette.length(), false)
  for value in indexed.pixels {
    let index = value.to_int()
    if index >= 0 && index < palette.length() {
      used[index] = true
    }
  }
  let mut count = 0
  for i in 0..<palette.length() {
    if !used[i] {
      continue
    }
    let color = palette.color(i)
    let mut duplicate = false
    for j in 0..<i {
      if used[j] && palette.color(j) == color {
        duplicate = true
      }
    }
    if !duplicate {
      count += 1
    }
  }
  count
}
