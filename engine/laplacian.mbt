///|
/// A narrow scalar grid used for heightfield/occupancy geometry processing.
/// Invalid cells are excluded from stencils, so boundaries never sample holes.
pub struct GridField {
  width : Int32
  height : Int32
  values : FixedArray[Double]
  mask : FixedArray[Bool]
}

///|
pub fn GridField::new(width : Int32, height : Int32) -> GridField {
  {
    width,
    height,
    values: FixedArray::make(width * height, 0.0),
    mask: FixedArray::make(width * height, false),
  }
}

///|
pub fn GridField::clear(self : GridField) -> Unit {
  for i in 0..<self.values.length() {
    self.values[i] = 0.0
    self.mask[i] = false
  }
}

///|
pub fn GridField::set(
  self : GridField,
  x : Int32,
  y : Int32,
  value : Double,
) -> Unit {
  if x >= 0 && y >= 0 && x < self.width && y < self.height {
    let index = y * self.width + x
    self.values[index] = value
    self.mask[index] = true
  }
}

///|
pub fn GridField::remove(self : GridField, x : Int32, y : Int32) -> Unit {
  if x >= 0 && y >= 0 && x < self.width && y < self.height {
    let index = y * self.width + x
    self.values[index] = 0.0
    self.mask[index] = false
  }
}

///|
pub fn GridField::valid(self : GridField, x : Int32, y : Int32) -> Bool {
  x >= 0 &&
  y >= 0 &&
  x < self.width &&
  y < self.height &&
  self.mask[y * self.width + x]
}

///|
pub fn GridField::get(self : GridField, x : Int32, y : Int32) -> Double {
  if self.valid(x, y) {
    self.values[y * self.width + x]
  } else {
    0.0
  }
}

///|
pub fn GridField::data(self : GridField) -> FixedArray[Double] {
  self.values
}

///|
/// Cotangent weights for a right-triangle grid: axial edges have weight 1,
/// diagonal edges have weight 1/2. Missing neighbours are skipped.
fn grid_weight(dx : Int32, dy : Int32) -> Double {
  if dx == 0 || dy == 0 {
    1.0
  } else {
    0.5
  }
}

///|
fn grid_laplacian_raw(
  field : GridField,
  x : Int32,
  y : Int32,
) -> (Double, Double) {
  if !field.valid(x, y) {
    return (0.0, 0.0)
  }
  let center = field.get(x, y)
  let mut weighted = 0.0
  let mut total = 0.0
  for dy in -1..<=1 {
    for dx in -1..<=1 {
      if dx == 0 && dy == 0 {
        continue
      }
      if !field.valid(x + dx, y + dy) {
        continue
      }
      let weight = grid_weight(dx, dy)
      weighted += (field.get(x + dx, y + dy) - center) * weight
      total += weight
    }
  }
  if total <= 0.0 {
    (0.0, 0.0)
  } else {
    (weighted / total, weighted)
  }
}

///|
/// Normalized cotangent/grid Laplacian. The raw sum is also returned for
/// curvature scaling and diagnostics.
pub fn grid_laplacian(
  field : GridField,
  x : Int32,
  y : Int32,
) -> (Double, Double) {
  grid_laplacian_raw(field, x, y)
}

///|
pub fn grid_curvature(field : GridField, x : Int32, y : Int32) -> Double {
  let (normalized, _) = grid_laplacian(field, x, y)
  if normalized < 0.0 {
    -normalized
  } else {
    normalized
  }
}

///|
/// Fixed Jacobi smoothing. High local range reduces the step so hard features
/// are not immediately erased; iteration count and strength are explicit.
pub fn smooth_grid(
  field : GridField,
  iterations : Int32,
  strength : Double,
) -> Unit {
  let steps = if iterations < 0 {
    0
  } else if iterations > 64 {
    64
  } else {
    iterations
  }
  let amount = if strength < 0.0 {
    0.0
  } else if strength > 1.0 {
    1.0
  } else {
    strength
  }
  if steps == 0 || amount <= 0.0 {
    return
  }
  let scratch = FixedArray::make(field.values.length(), 0.0)
  for _ in 0..<steps {
    for y in 0..<field.height {
      for x in 0..<field.width {
        let index = y * field.width + x
        if !field.mask[index] {
          scratch[index] = 0.0
          continue
        }
        let (laplacian, _) = grid_laplacian_raw(field, x, y)
        let mut min = field.values[index]
        let mut max = field.values[index]
        for dy in -1..<=1 {
          for dx in -1..<=1 {
            if field.valid(x + dx, y + dy) {
              let value = field.get(x + dx, y + dy)
              if value < min {
                min = value
              }
              if value > max {
                max = value
              }
            }
          }
        }
        let range = max - min
        let feature = if range > 0.35 { 0.25 } else { 1.0 }
        scratch[index] = field.values[index] + laplacian * amount * feature
      }
    }
    for i in 0..<field.values.length() {
      if field.mask[i] {
        field.values[i] = scratch[i]
      }
    }
  }
}

///|
/// One deterministic cleanup pass: remove isolated cells with fewer than two
/// valid neighbours and fill single-cell holes surrounded by at least seven.
pub fn cleanup_grid(field : GridField) -> Int32 {
  let mut changed = 0
  for y in 0..<field.height {
    for x in 0..<field.width {
      let index = y * field.width + x
      let mut neighbours = 0
      let mut sum = 0.0
      for dy in -1..<=1 {
        for dx in -1..<=1 {
          if dx == 0 && dy == 0 {
            continue
          }
          if field.valid(x + dx, y + dy) {
            neighbours += 1
            sum += field.get(x + dx, y + dy)
          }
        }
      }
      if field.mask[index] && neighbours < 2 {
        field.mask[index] = false
        field.values[index] = 0.0
        changed += 1
      } else if !field.mask[index] && neighbours >= 7 {
        field.mask[index] = true
        field.values[index] = sum / neighbours.to_double()
        changed += 1
      }
    }
  }
  changed
}

///|
/// Build a grid from one slice's alpha occupancy. This keeps geometry cleanup
/// directly applicable to existing pixel/sprite data.
pub fn grid_from_slice(stack : SliceStack, z : Int32) -> GridField {
  let field = GridField::new(stack.width, stack.height)
  if z < 0 || z >= stack.count {
    return field
  }
  for y in 0..<stack.height {
    for x in 0..<stack.width {
      let alpha = alpha_of(stack.get(z, x, y))
      if alpha > 0 {
        field.set(x, y, alpha.to_double() / 255.0)
      }
    }
  }
  field
}

///|
/// Build a polynomial heightfield grid using the existing FieldKit sampler.
pub fn grid_from_polynomial(
  width : Int32,
  height : Int32,
  scale : Double,
  seed : Int32,
) -> GridField {
  let field = GridField::new(width, height)
  let spacing = if scale <= 0.0 { 1.0 } else { scale }
  for y in 0..<height {
    for x in 0..<width {
      field.set(
        x,
        y,
        polynomial2(x.to_double() / spacing, y.to_double() / spacing, seed),
      )
    }
  }
  field
}

///|
/// Quantized heightfield pixels. `scale` is integer screen pixels per cell.
pub fn draw_grid_field(
  surface : Surface,
  field : GridField,
  x : Int32,
  y : Int32,
  scale : Int32,
  low : Int32,
  high : Int32,
) -> Unit {
  let size = if scale < 1 { 1 } else { scale }
  let mut min = 0.0
  let mut max = 1.0
  let mut first = true
  for value in field.values {
    if first {
      min = value
      max = value
      first = false
    } else {
      if value < min {
        min = value
      }
      if value > max {
        max = value
      }
    }
  }
  let span = if max - min < 0.000001 { 1.0 } else { max - min }
  for gy in 0..<field.height {
    for gx in 0..<field.width {
      if !field.valid(gx, gy) {
        continue
      }
      let t = (field.get(gx, gy) - min) / span
      surface.fill_rect(
        x + gx * size,
        y + gy * size,
        size,
        size,
        mix(low, high, t),
      )
    }
  }
}

///|
/// Curvature-aware silhouette: mask boundaries are always outlined; interior
/// cells are outlined only when normalized Laplacian exceeds the threshold.
pub fn draw_grid_outline(
  surface : Surface,
  field : GridField,
  x : Int32,
  y : Int32,
  scale : Int32,
  threshold : Double,
  color : Int32,
) -> Unit {
  let size = if scale < 1 { 1 } else { scale }
  for gy in 0..<field.height {
    for gx in 0..<field.width {
      if !field.valid(gx, gy) {
        continue
      }
      let boundary = !field.valid(gx - 1, gy) ||
        !field.valid(gx + 1, gy) ||
        !field.valid(gx, gy - 1) ||
        !field.valid(gx, gy + 1)
      if boundary || grid_curvature(field, gx, gy) >= threshold {
        stroke_rect(surface, x + gx * size, y + gy * size, size, size, color, 1)
      }
    }
  }
}
