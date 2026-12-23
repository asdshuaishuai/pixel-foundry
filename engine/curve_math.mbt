///|
/// Draw an open or closed polyline through integer x,y pairs. Consecutive
/// segments share endpoints, so thickness and alpha compositing stay consistent.
pub fn draw_polyline(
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
    draw_line_thick(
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
    draw_line_thick(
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

///|
/// Sample a parametric curve `at(t)` over [t0, t1] and draw it as a polyline.
/// The sampler returns continuous coordinates; rounding happens only at the
/// final rasterization boundary.
pub fn draw_param_curve(
  surface : Surface,
  steps : Int32,
  t0 : Double,
  t1 : Double,
  at : (Double) -> (Double, Double),
  color : Int32,
  thickness : Int32,
) -> Unit {
  if steps < 2 {
    return
  }
  let points = FixedArray::make(steps * 2, 0)
  for i in 0..<steps {
    let t = if steps == 1 {
      t0
    } else {
      t0 + (t1 - t0) * i.to_double() / (steps - 1).to_double()
    }
    let (x, y) = at(t)
    points[i * 2] = round_int(x)
    points[i * 2 + 1] = round_int(y)
  }
  draw_polyline(surface, points, color, thickness, false)
}

///|
/// Evaluate a Bézier curve of arbitrary degree with de Casteljau's algorithm.
fn bezier_point(points : FixedArray[Int32], t : Double) -> (Double, Double) {
  let count = points.length() / 2
  let xs : Array[Double] = []
  let ys : Array[Double] = []
  for i in 0..<count {
    xs.push(points[i * 2].to_double())
    ys.push(points[i * 2 + 1].to_double())
  }
  let mut level = count
  while level > 1 {
    for i in 0..<(level - 1) {
      xs[i] = xs[i] * (1.0 - t) + xs[i + 1] * t
      ys[i] = ys[i] * (1.0 - t) + ys[i + 1] * t
    }
    level -= 1
  }
  (xs[0], ys[0])
}

///|
/// Draw a Bézier curve through its control polygon using de Casteljau.
pub fn draw_bezier(
  surface : Surface,
  control_points : FixedArray[Int32],
  color : Int32,
  thickness : Int32,
  steps : Int32,
) -> Unit {
  let count = control_points.length() / 2
  if count < 2 {
    return
  }
  let samples = if steps < 8 { 8 } else if steps > 512 { 512 } else { steps }
  draw_param_curve(
    surface,
    samples,
    0.0,
    1.0,
    fn(t) { bezier_point(control_points, t) },
    color,
    thickness,
  )
}

///|
fn bspline_knots(count : Int32) -> FixedArray[Double] {
  let knots = FixedArray::make(count + 4, 0.0)
  for i in 0..<4 {
    knots[i] = 0.0
    knots[count + i] = 1.0
  }
  if count > 4 {
    for i in 1..<(count - 3) {
      knots[i + 3] = i.to_double() / (count - 3).to_double()
    }
  }
  knots
}

///|
/// Evaluate a clamped cubic B-spline with de Boor's algorithm.
fn bspline_point(
  control_points : FixedArray[Int32],
  knots : FixedArray[Double],
  u : Double,
) -> (Double, Double) {
  let count = control_points.length() / 2
  let mut span = 3
  while span < count - 1 && u >= knots[span + 1] {
    span += 1
  }
  let xs : Array[Double] = []
  let ys : Array[Double] = []
  for j in 0..<4 {
    let index = span - 3 + j
    xs.push(control_points[index * 2].to_double())
    ys.push(control_points[index * 2 + 1].to_double())
  }
  for level in 1..<4 {
    let mut j = 3
    while j >= level {
      let knot_index = span - 3 + j
      let denominator = knots[knot_index + 4 - level] - knots[knot_index]
      let alpha = if denominator <= 0.0 {
        0.0
      } else {
        (u - knots[knot_index]) / denominator
      }
      xs[j] = xs[j - 1] * (1.0 - alpha) + xs[j] * alpha
      ys[j] = ys[j - 1] * (1.0 - alpha) + ys[j] * alpha
      j -= 1
    }
  }
  (xs[3], ys[3])
}

///|
/// Draw a clamped cubic B-spline. The curve interpolates the first and last
/// control points while remaining smooth through the interior points.
pub fn draw_bspline(
  surface : Surface,
  control_points : FixedArray[Int32],
  color : Int32,
  thickness : Int32,
  steps_per_segment : Int32,
) -> Unit {
  let count = control_points.length() / 2
  if count < 4 {
    if count >= 2 {
      draw_bezier(surface, control_points, color, thickness, steps_per_segment)
    }
    return
  }
  let samples = if steps_per_segment < 4 {
    4
  } else if steps_per_segment > 64 {
    64
  } else {
    steps_per_segment
  }
  let knots = bspline_knots(count)
  let segments = count - 3
  let points = FixedArray::make((segments * samples + 1) * 2, 0)
  let mut out = 0
  for segment in 0..<segments {
    let mut sample_index = 0
    if segment > 0 {
      sample_index = 1
    }
    while sample_index < samples {
      let u = (
          segment.to_double() +
          sample_index.to_double() / (samples - 1).to_double()
        ) /
        segments.to_double()
      let (x, y) = bspline_point(control_points, knots, u)
      points[out * 2] = round_int(x)
      points[out * 2 + 1] = round_int(y)
      out += 1
      sample_index += 1
    }
  }
  points[out * 2] = control_points[(count - 1) * 2]
  points[out * 2 + 1] = control_points[(count - 1) * 2 + 1]
  out += 1
  let result = FixedArray::make(out * 2, 0)
  for i in 0..<(out * 2) {
    result[i] = points[i]
  }
  draw_polyline(surface, result, color, thickness, false)
}

///|
fn bezier_subdivide(
  points : FixedArray[Int32],
) -> (FixedArray[Int32], FixedArray[Int32]) {
  let count = points.length() / 2
  let left = FixedArray::make(points.length(), 0)
  let right = FixedArray::make(points.length(), 0)
  let work = FixedArray::make(points.length(), 0)
  for i in 0..<points.length() {
    work[i] = points[i]
  }
  left[0] = work[0]
  left[1] = work[1]
  right[(count - 1) * 2] = work[(count - 1) * 2]
  right[(count - 1) * 2 + 1] = work[(count - 1) * 2 + 1]
  let mut level = count
  let mut out = 1
  while level > 1 {
    for i in 0..<(level - 1) {
      work[i * 2] = (work[i * 2] + work[(i + 1) * 2]) / 2
      work[i * 2 + 1] = (work[i * 2 + 1] + work[(i + 1) * 2 + 1]) / 2
    }
    level -= 1
    left[out * 2] = work[0]
    left[out * 2 + 1] = work[1]
    right[(count - 1 - out) * 2] = work[(level - 1) * 2]
    right[(count - 1 - out) * 2 + 1] = work[(level - 1) * 2 + 1]
    out += 1
  }
  (left, right)
}

///|
fn bezier_flatness(points : FixedArray[Int32]) -> Double {
  let count = points.length() / 2
  if count <= 2 {
    return 0.0
  }
  let ax = points[0].to_double()
  let ay = points[1].to_double()
  let bx = points[(count - 1) * 2].to_double()
  let by = points[(count - 1) * 2 + 1].to_double()
  let dx = bx - ax
  let dy = by - ay
  let length_sq = dx * dx + dy * dy
  let mut maximum = 0.0
  for i in 1..<(count - 1) {
    let px = points[i * 2].to_double()
    let py = points[i * 2 + 1].to_double()
    let distance = if length_sq <= 0.000001 {
      let ox = px - ax
      let oy = py - ay
      (ox * ox + oy * oy).sqrt()
    } else {
      let t = ((px - ax) * dx + (py - ay) * dy) / length_sq
      let tc = if t < 0.0 { 0.0 } else if t > 1.0 { 1.0 } else { t }
      let ox = px - (ax + tc * dx)
      let oy = py - (ay + tc * dy)
      (ox * ox + oy * oy).sqrt()
    }
    if distance > maximum {
      maximum = distance
    }
  }
  maximum
}

///|
fn bezier_flatten_into(
  points : FixedArray[Int32],
  tolerance : Double,
  depth : Int32,
  output : Array[Int32],
) -> Unit {
  if bezier_flatness(points) <= tolerance || depth >= 14 {
    output.push(points[0])
    output.push(points[1])
    return
  }
  let (left, right) = bezier_subdivide(points)
  bezier_flatten_into(left, tolerance, depth + 1, output)
  bezier_flatten_into(right, tolerance, depth + 1, output)
}

///|
/// Adaptive device-space Bézier flattening. The returned polyline stays within
/// `tolerance` pixels of the control-net chord and is deterministic.
pub fn flatten_bezier(
  control_points : FixedArray[Int32],
  tolerance : Double,
) -> FixedArray[Int32] {
  let count = control_points.length() / 2
  if count < 2 {
    return FixedArray::make(0, 0)
  }
  let eps = if tolerance < 0.05 { 0.05 } else { tolerance }
  let output : Array[Int32] = []
  bezier_flatten_into(control_points, eps, 0, output)
  output.push(control_points[(count - 1) * 2])
  output.push(control_points[(count - 1) * 2 + 1])
  FixedArray::from_array(output)
}

///|
pub fn draw_bezier_adaptive(
  surface : Surface,
  control_points : FixedArray[Int32],
  color : Int32,
  thickness : Int32,
  tolerance : Double,
) -> Unit {
  draw_polyline(
    surface,
    flatten_bezier(control_points, tolerance),
    color,
    thickness,
    false,
  )
}

///|
pub fn draw_bezier_aa(
  surface : Surface,
  control_points : FixedArray[Int32],
  color : Int32,
  thickness : Int32,
  tolerance : Double,
) -> Unit {
  draw_polyline_aa(
    surface,
    flatten_bezier(control_points, tolerance),
    color,
    thickness,
    false,
  )
}
