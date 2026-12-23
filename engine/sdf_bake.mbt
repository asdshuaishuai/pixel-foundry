///|
pub struct SdfField {
  width : Int32
  height : Int32
  data : FixedArray[Int32]
  quantization : Int32
}

///|
fn sdf_point_segment_distance(point : Point2, a : Point2, b : Point2) -> Double {
  let dx = b.x - a.x
  let dy = b.y - a.y
  let length_sq = dx * dx + dy * dy
  if length_sq <= 0.000000000001 {
    return point_distance(point, a)
  }
  let t = ((point.x - a.x) * dx + (point.y - a.y) * dy) / length_sq
  let tc = if t < 0.0 { 0.0 } else if t > 1.0 { 1.0 } else { t }
  let px = point.x - (a.x + tc * dx)
  let py = point.y - (a.y + tc * dy)
  (px * px + py * py).sqrt()
}

///|
fn sdf_inside_polygon(point : Point2, poly : Polyline2) -> Bool {
  let n = poly.points.length()
  if n < 3 {
    return false
  }
  let mut inside = false
  for i in 0..<n {
    let j = if i + 1 == n { 0 } else { i + 1 }
    let a = poly.points[i]
    let b = poly.points[j]
    if (a.y > point.y) != (b.y > point.y) {
      let cross_x = a.x + (point.y - a.y) * (b.x - a.x) / (b.y - a.y)
      if point.x < cross_x {
        inside = !inside
      }
    }
  }
  inside
}

///|
/// Bake a closed contour into a fixed-point signed distance field. Positive
/// values are outside, negative values inside; edge pixels approach zero.
pub fn bake_sdf(
  poly : Polyline2,
  width : Int32,
  height : Int32,
  padding : Int32,
) -> SdfField {
  let quantization = 256
  if !poly.closed || poly.points.length() < 3 || width <= 2 || height <= 2 {
    return { width: 0, height: 0, data: FixedArray::make(0, 0), quantization, }
  }
  let pad = if padding < 1 {
    1
  } else if padding * 2 >= width || padding * 2 >= height {
    0
  } else {
    padding
  }
  let mut min_x = poly.points[0].x
  let mut max_x = min_x
  let mut min_y = poly.points[0].y
  let mut max_y = min_y
  for point in poly.points {
    if point.x < min_x {
      min_x = point.x
    }
    if point.x > max_x {
      max_x = point.x
    }
    if point.y < min_y {
      min_y = point.y
    }
    if point.y > max_y {
      max_y = point.y
    }
  }
  let span_x = max_x - min_x
  let span_y = max_y - min_y
  if span_x <= 0.000000000001 || span_y <= 0.000000000001 {
    return { width: 0, height: 0, data: FixedArray::make(0, 0), quantization, }
  }
  let inner_w = (width - pad * 2).to_double()
  let inner_h = (height - pad * 2).to_double()
  let scale = if inner_w / span_x < inner_h / span_y {
    inner_w / span_x
  } else {
    inner_h / span_y
  }
  let offset_x = pad.to_double() + (inner_w - span_x * scale) * 0.5
  let offset_y = pad.to_double() + (inner_h - span_y * scale) * 0.5
  let data = FixedArray::make(width * height, 0)
  for y in 0..<height {
    let world_y = (y.to_double() + 0.5 - offset_y) / scale + min_y
    for x in 0..<width {
      let world_x = (x.to_double() + 0.5 - offset_x) / scale + min_x
      let point = Point2::new(world_x, world_y)
      let mut minimum = 1.0e30
      for i in 0..<poly.points.length() {
        let j = if i + 1 == poly.points.length() { 0 } else { i + 1 }
        let distance = sdf_point_segment_distance(
          point,
          poly.points[i],
          poly.points[j],
        )
        if distance < minimum {
          minimum = distance
        }
      }
      let signed = if sdf_inside_polygon(point, poly) {
        -minimum
      } else {
        minimum
      }
      data[y * width + x] = round_int(signed * scale * quantization.to_double())
    }
  }
  { width, height, data, quantization, }
}

///|
pub fn sdf_quantized_distance(field : SdfField, value : Int32) -> Double {
  value.to_double() / field.quantization.to_double()
}
