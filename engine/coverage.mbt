///|
fn coverage_blend_pixel(
  surface : Surface,
  x : Int32,
  y : Int32,
  color : Int32,
  covered : Int32,
  samples : Int32,
) -> Unit {
  if covered <= 0 {
    return
  }
  let source_alpha = alpha_of(color)
  if source_alpha == 0 {
    return
  }
  let alpha = if covered >= samples {
    source_alpha
  } else {
    (source_alpha * covered + samples / 2) / samples
  }
  if alpha == 0 {
    return
  }
  let index = y * surface.width + x
  surface.pixels[index] = blend(with_alpha(color, alpha), surface.pixels[index])
}

///|
/// Deterministic 4x4 coverage line. Each output pixel accumulates sixteen
/// point-to-segment tests; crisp rasterization remains available via draw_line.
pub fn draw_line_aa(
  surface : Surface,
  x0 : Int32,
  y0 : Int32,
  x1 : Int32,
  y1 : Int32,
  color : Int32,
  thickness : Int32,
) -> Unit {
  let radius = if thickness < 1 { 1.0 } else { thickness.to_double() * 0.5 }
  let min_x = if x0 < x1 { x0 } else { x1 }
  let max_x = if x0 > x1 { x0 } else { x1 }
  let min_y = if y0 < y1 { y0 } else { y1 }
  let max_y = if y0 > y1 { y0 } else { y1 }
  let pad = @math.ceil(radius).to_int()
  let x_start = if min_x - pad > surface.clip_x {
    min_x - pad
  } else {
    surface.clip_x
  }
  let x_end = if max_x + pad < surface.clip_x + surface.clip_w {
    max_x + pad + 1
  } else {
    surface.clip_x + surface.clip_w
  }
  let y_start = if min_y - pad > surface.clip_y {
    min_y - pad
  } else {
    surface.clip_y
  }
  let y_end = if max_y + pad < surface.clip_y + surface.clip_h {
    max_y + pad + 1
  } else {
    surface.clip_y + surface.clip_h
  }
  let dx = x1.to_double() - x0.to_double()
  let dy = y1.to_double() - y0.to_double()
  let length_sq = dx * dx + dy * dy
  for y in y_start..<y_end {
    for x in x_start..<x_end {
      let mut covered = 0
      for sy in 0..<4 {
        let py = y.to_double() + (sy.to_double() + 0.5) / 4.0
        for sx in 0..<4 {
          let px = x.to_double() + (sx.to_double() + 0.5) / 4.0
          let distance_sq = if length_sq <= 0.000001 {
            let ax = px - x0.to_double()
            let ay = py - y0.to_double()
            ax * ax + ay * ay
          } else {
            let t = ((px - x0.to_double()) * dx + (py - y0.to_double()) * dy) /
              length_sq
            let tc = if t < 0.0 { 0.0 } else if t > 1.0 { 1.0 } else { t }
            let ax = px - (x0.to_double() + tc * dx)
            let ay = py - (y0.to_double() + tc * dy)
            ax * ax + ay * ay
          }
          if distance_sq <= radius * radius {
            covered += 1
          }
        }
      }
      coverage_blend_pixel(surface, x, y, color, covered, 16)
    }
  }
}

///|
fn coverage_sort(values : Array[Double]) -> Unit {
  for i in 1..<values.length() {
    let value = values[i]
    let mut j = i - 1
    while j >= 0 && values[j] > value {
      values[j + 1] = values[j]
      j -= 1
    }
    values[j + 1] = value
  }
}

///|
/// Even-odd polygon fill with eight subscanlines per pixel row. Interior runs
/// accumulate full coverage; boundary pixels receive fractional alpha.
pub fn draw_polygon_aa(
  surface : Surface,
  points : FixedArray[Int32],
  color : Int32,
  fill : Bool,
) -> Unit {
  let count = points.length() / 2
  if count < 2 {
    return
  }
  if fill && count >= 3 {
    let mut min_y = points[1]
    let mut max_y = points[1]
    for i in 0..<count {
      let y = points[i * 2 + 1]
      if y < min_y {
        min_y = y
      }
      if y > max_y {
        max_y = y
      }
    }
    let y_start = if min_y > surface.clip_y { min_y } else { surface.clip_y }
    let y_end = if max_y + 1 < surface.clip_y + surface.clip_h {
      max_y + 1
    } else {
      surface.clip_y + surface.clip_h
    }
    let coverage = FixedArray::make(surface.width, 0)
    for y in y_start..<y_end {
      for x in surface.clip_x..<(surface.clip_x + surface.clip_w) {
        coverage[x] = 0
      }
      for sub in 0..<8 {
        let scan_y = y.to_double() + (sub.to_double() + 0.5) / 8.0
        let intersections : Array[Double] = []
        for i in 0..<count {
          let j = if i + 1 == count { 0 } else { i + 1 }
          let x1 = points[i * 2].to_double()
          let y1 = points[i * 2 + 1].to_double()
          let x2 = points[j * 2].to_double()
          let y2 = points[j * 2 + 1].to_double()
          if (y1 <= scan_y && y2 > scan_y) || (y2 <= scan_y && y1 > scan_y) {
            let t = (scan_y - y1) / (y2 - y1)
            intersections.push(x1 + (x2 - x1) * t)
          }
        }
        coverage_sort(intersections)
        let mut i = 0
        while i + 1 < intersections.length() {
          let left = @math.ceil(intersections[i] - 0.5).to_int()
          let right = @math.floor(intersections[i + 1] - 0.5).to_int()
          if right >= left {
            let x0 = if left < surface.clip_x { surface.clip_x } else { left }
            let x1 = if right + 1 < surface.clip_x + surface.clip_w {
              right + 1
            } else {
              surface.clip_x + surface.clip_w
            }
            for x in x0..<x1 {
              coverage[x] += 1
            }
          }
          i += 2
        }
      }
      for x in surface.clip_x..<(surface.clip_x + surface.clip_w) {
        coverage_blend_pixel(surface, x, y, color, coverage[x], 8)
      }
    }
  }
  for i in 0..<count {
    let j = if i + 1 == count { 0 } else { i + 1 }
    draw_line_aa(
      surface,
      points[i * 2],
      points[i * 2 + 1],
      points[j * 2],
      points[j * 2 + 1],
      color,
      1,
    )
  }
}

///|
pub fn draw_polyline_aa(
  surface : Surface,
  points : FixedArray[Int32],
  color : Int32,
  thickness : Int32,
  closed : Bool,
) -> Unit {
  let count = points.length() / 2
  if count < 2 {
    return
  }
  for i in 1..<count {
    draw_line_aa(
      surface,
      points[(i - 1) * 2],
      points[(i - 1) * 2 + 1],
      points[i * 2],
      points[i * 2 + 1],
      color,
      thickness,
    )
  }
  if closed {
    draw_line_aa(
      surface,
      points[(count - 1) * 2],
      points[(count - 1) * 2 + 1],
      points[0],
      points[1],
      color,
      thickness,
    )
  }
}
