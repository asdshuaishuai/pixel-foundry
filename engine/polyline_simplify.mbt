///|
fn simplify_push(output : Array[Point2], point : Point2) -> Unit {
  if output.length() == 0 {
    output.push(point)
  } else {
    let last = output[output.length() - 1]
    if Point2::distance_linf(last, point) > 0.000000000001 {
      output.push(point)
    }
  }
}

///|
/// Sampled local-Fréchet distance. Both polylines are resampled at a quarter of
/// the requested tolerance before the discrete free-space DP, which keeps the
/// decision conservative for pixel-scale simplification.
pub fn frechet_distance_sampled_linf(
  a : Polyline2,
  b : Polyline2,
  tolerance : Double,
) -> Double {
  let step = if tolerance * 0.25 > 0.05 { tolerance * 0.25 } else { 0.05 }
  let sampled_a = resample_polyline(a, step)
  let sampled_b = resample_polyline(b, step)
  frechet_distance_linf(sampled_a, sampled_b)
}

///|
fn simplify_range(
  points : Array[Point2],
  start : Int32,
  end : Int32,
  tolerance : Double,
  output : Array[Point2],
) -> Unit {
  if end <= start + 1 {
    simplify_push(output, points[start])
    simplify_push(output, points[end])
    return
  }
  let sub : Array[Point2] = []
  for i in start..<(end + 1) {
    sub.push(points[i])
  }
  let candidate = Polyline2::new([points[start], points[end]], false)
  if frechet_distance_sampled_linf(
      Polyline2::new(sub, false),
      candidate,
      tolerance,
    ) <=
    tolerance {
    simplify_push(output, points[start])
    simplify_push(output, points[end])
    return
  }
  let mut split = start + 1
  let mut maximum = -1.0
  for i in (start + 1)..<end {
    let distance = point_segment_distance_linf(
      points[i],
      points[start],
      points[end],
    )
    if distance > maximum {
      maximum = distance
      split = i
    }
  }
  simplify_range(points, start, split, tolerance, output)
  simplify_range(points, split, end, tolerance, output)
}

///|
/// Deterministic recursive simplification with an L∞ local-Fréchet error
/// bound. The result is not guaranteed to use the minimum number of vertices,
/// but every retained subpath satisfies the requested tolerance.
pub fn simplify_polyline(poly : Polyline2, tolerance : Double) -> Polyline2 {
  let n = poly.points.length()
  if n <= 2 || tolerance < 0.0 {
    return Polyline2::new(poly.points, poly.closed)
  }
  if poly.closed {
    let opened : Array[Point2] = []
    for point in poly.points {
      opened.push(point)
    }
    opened.push(poly.points[0])
    let output : Array[Point2] = []
    simplify_range(opened, 0, opened.length() - 1, tolerance, output)
    if output.length() > 1 {
      let first = output[0]
      let last = output[output.length() - 1]
      if Point2::distance_linf(first, last) <= 0.000000000001 {
        ignore(output.pop())
      }
    }
    Polyline2::new(output, true)
  } else {
    let output : Array[Point2] = []
    simplify_range(poly.points, 0, n - 1, tolerance, output)
    Polyline2::new(output, false)
  }
}

///|
/// Maximum point-to-shortcut L∞ error for a retained subpath. Useful as a
/// conservative diagnostic alongside the stricter Fréchet test.
pub fn polyline_chord_error(poly : Polyline2) -> Double {
  let n = poly.points.length()
  if n <= 2 {
    return 0.0
  }
  let mut maximum = 0.0
  for i in 1..<(n - 1) {
    let distance = point_segment_distance_linf(
      poly.points[i],
      poly.points[0],
      poly.points[n - 1],
    )
    if distance > maximum {
      maximum = distance
    }
  }
  maximum
}
