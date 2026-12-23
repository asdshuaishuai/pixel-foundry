///|
pub fn point_distance(a : Point2, b : Point2) -> Double {
  let dx = a.x - b.x
  let dy = a.y - b.y
  (dx * dx + dy * dy).sqrt()
}

///|
fn polyline_segment_count(poly : Polyline2) -> Int32 {
  let n = poly.points.length()
  if poly.closed {
    if n > 1 {
      n
    } else {
      0
    }
  } else if n > 1 {
    n - 1
  } else {
    0
  }
}

///|
fn polyline_point_at_index(poly : Polyline2, index : Int32) -> Point2 {
  let n = poly.points.length()
  if index >= n {
    poly.points[0]
  } else {
    poly.points[index]
  }
}

///|
/// Cumulative arc length at each vertex. For closed polylines the final entry
/// includes the closing segment.
pub fn polyline_cumulative_lengths(poly : Polyline2) -> FixedArray[Double] {
  let n = poly.points.length()
  let lengths = FixedArray::make(if poly.closed { n + 1 } else { n }, 0.0)
  if n == 0 {
    return lengths
  }
  let segments = polyline_segment_count(poly)
  for i in 0..<segments {
    lengths[i + 1] = lengths[i] +
      point_distance(poly.points[i], polyline_point_at_index(poly, i + 1))
  }
  lengths
}

///|
pub fn polyline_length(poly : Polyline2) -> Double {
  let lengths = polyline_cumulative_lengths(poly)
  if lengths.length() == 0 {
    0.0
  } else {
    lengths[lengths.length() - 1]
  }
}

///|
/// Interpolate within a known segment using precomputed cumulative lengths.
/// Keeping this separate lets periodic resamplers reuse one length table and a
/// monotonic segment cursor without changing the scalar sampler's arithmetic.
fn polyline_point_at_segment(
  poly : Polyline2,
  lengths : FixedArray[Double],
  segment : Int32,
  target : Double,
) -> Point2 {
  let segment_length = lengths[segment + 1] - lengths[segment]
  if segment_length <= 0.000000000001 {
    return poly.points[segment]
  }
  let t = (target - lengths[segment]) / segment_length
  let a = poly.points[segment]
  let b = polyline_point_at_index(poly, segment + 1)
  Point2::new(a.x + (b.x - a.x) * t, a.y + (b.y - a.y) * t)
}

///|
/// Sample a polyline at an arc-length distance. Closed paths wrap.
pub fn polyline_point_at(poly : Polyline2, distance : Double) -> Point2 {
  let n = poly.points.length()
  if n == 0 {
    return Point2::new(0.0, 0.0)
  }
  if n == 1 {
    return poly.points[0]
  }
  let lengths = polyline_cumulative_lengths(poly)
  let total = lengths[lengths.length() - 1]
  if total <= 0.000000000001 {
    return poly.points[0]
  }
  let mut target = distance
  if poly.closed {
    target = target % total
    if target < 0.0 {
      target += total
    }
  } else if target <= 0.0 {
    return poly.points[0]
  } else if target >= total {
    return poly.points[n - 1]
  }
  let segments = polyline_segment_count(poly)
  for i in 0..<segments {
    let next = lengths[i + 1]
    if target <= next {
      return polyline_point_at_segment(poly, lengths, i, target)
    }
  }
  poly.points[n - 1]
}

///|
/// Resample at approximately constant arc-length spacing.
pub fn resample_polyline(poly : Polyline2, spacing : Double) -> Polyline2 {
  if spacing <= 0.000000000001 || poly.points.length() < 2 {
    return Polyline2::new(poly.points, poly.closed)
  }
  let total = polyline_length(poly)
  if total <= 0.000000000001 {
    return Polyline2::new([poly.points[0]], poly.closed)
  }
  let count = @math.floor(total / spacing).to_int()
  let output : Array[Point2] = []
  output.push(poly.points[0])
  for i in 1..<(count + 1) {
    let distance = i.to_double() * spacing
    if distance >= total - 0.000000000001 {
      break
    }
    output.push(polyline_point_at(poly, distance))
  }
  if !poly.closed {
    output.push(poly.points[poly.points.length() - 1])
  }
  Polyline2::new(output, poly.closed)
}

///|
fn segment_normal(a : Point2, b : Point2) -> (Double, Double) {
  let dx = b.x - a.x
  let dy = b.y - a.y
  let length = (dx * dx + dy * dy).sqrt()
  if length <= 0.000000000001 {
    (0.0, 0.0)
  } else {
    (-dy / length, dx / length)
  }
}

///|
/// Offset a polyline by a signed distance using averaged vertex normals and a
/// bounded miter. Degenerate segments are skipped.
pub fn offset_polyline(poly : Polyline2, distance : Double) -> Polyline2 {
  let n = poly.points.length()
  if n < 2 {
    return Polyline2::new(poly.points, poly.closed)
  }
  let output : Array[Point2] = []
  for i in 0..<n {
    let previous = if i == 0 {
      if poly.closed {
        n - 1
      } else {
        0
      }
    } else {
      i - 1
    }
    let next = if i + 1 >= n { if poly.closed { 0 } else { i } } else { i + 1 }
    let n0 = segment_normal(poly.points[previous], poly.points[i])
    let n1 = segment_normal(poly.points[i], poly.points[next])
    let len0 = (n0.0 * n0.0 + n0.1 * n0.1).sqrt()
    let len1 = (n1.0 * n1.0 + n1.1 * n1.1).sqrt()
    let mut nx = n0.0 + n1.0
    let mut ny = n0.1 + n1.1
    let mut miter = 1.0
    if len0 <= 0.000000000001 && len1 <= 0.000000000001 {
      nx = 0.0
      ny = 0.0
    } else if len0 <= 0.000000000001 {
      nx = n1.0
      ny = n1.1
    } else if len1 <= 0.000000000001 {
      nx = n0.0
      ny = n0.1
    } else {
      let length = (nx * nx + ny * ny).sqrt()
      if length <= 0.000000000001 {
        nx = n1.0
        ny = n1.1
      } else {
        nx /= length
        ny /= length
      }
      let dot = nx * n1.0 + ny * n1.1
      miter = if dot <= 0.000001 { 4.0 } else { 1.0 / dot }
      if miter < 0.25 {
        miter = 0.25
      } else if miter > 4.0 {
        miter = 4.0
      }
    }
    let offset = distance * miter
    output.push(
      Point2::new(
        poly.points[i].x + nx * offset,
        poly.points[i].y + ny * offset,
      ),
    )
  }
  Polyline2::new(output, poly.closed)
}

///|
fn draw_dash_segment(
  surface : Surface,
  a : Point2,
  b : Point2,
  dash : Double,
  gap : Double,
  phase : Double,
  color : Int32,
  thickness : Int32,
) -> Unit {
  let length = point_distance(a, b)
  if length <= 0.000000000001 || dash <= 0.0 {
    return
  }
  let period = dash + gap
  if period <= 0.000000000001 {
    return
  }
  let mut position = 0.0
  let mut pattern = phase % period
  if pattern < 0.0 {
    pattern += period
  }
  while position < length {
    let remaining_dash = if pattern < dash {
      dash - pattern
    } else {
      period - pattern
    }
    let step = if remaining_dash < length - position {
      remaining_dash
    } else {
      length - position
    }
    if pattern < dash {
      let t0 = position / length
      let t1 = (position + step) / length
      draw_line_thick(
        surface,
        round_int(a.x + (b.x - a.x) * t0),
        round_int(a.y + (b.y - a.y) * t0),
        round_int(a.x + (b.x - a.x) * t1),
        round_int(a.y + (b.y - a.y) * t1),
        color,
        thickness,
      )
    }
    position += step
    pattern += step
    if pattern >= period {
      pattern -= period
    }
  }
}

///|
pub fn draw_polyline_dashed(
  surface : Surface,
  poly : Polyline2,
  dash : Double,
  gap : Double,
  phase : Double,
  color : Int32,
  thickness : Int32,
) -> Unit {
  let segments = polyline_segment_count(poly)
  let mut carried_phase = phase
  for i in 0..<segments {
    let a = poly.points[i]
    let b = polyline_point_at_index(poly, i + 1)
    draw_dash_segment(surface, a, b, dash, gap, carried_phase, color, thickness)
    carried_phase += point_distance(a, b)
  }
}
