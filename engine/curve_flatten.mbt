///|
pub struct Point2 {
  x : Double
  y : Double
}

///|
pub fn Point2::new(x : Double, y : Double) -> Point2 {
  { x, y, }
}

///|
pub fn Point2::distance_linf(a : Point2, b : Point2) -> Double {
  let dx = a.x - b.x
  let dy = a.y - b.y
  let adx = if dx < 0.0 { -dx } else { dx }
  let ady = if dy < 0.0 { -dy } else { dy }
  if adx > ady {
    adx
  } else {
    ady
  }
}

///|
pub struct Polyline2 {
  points : Array[Point2]
  closed : Bool
}

///|
pub fn Polyline2::new(points : Array[Point2], closed : Bool) -> Polyline2 {
  { points, closed, }
}

///|
pub fn Polyline2::from_interleaved(
  values : FixedArray[Double],
  closed : Bool,
) -> Polyline2 {
  let points : Array[Point2] = []
  for i in 0..<(values.length() / 2) {
    points.push(Point2::new(values[i * 2], values[i * 2 + 1]))
  }
  { points, closed, }
}

///|
pub fn Polyline2::to_interleaved(self : Polyline2) -> FixedArray[Double] {
  let values = FixedArray::make(self.points.length() * 2, 0.0)
  for i in 0..<self.points.length() {
    values[i * 2] = self.points[i].x
    values[i * 2 + 1] = self.points[i].y
  }
  values
}

///|
pub fn Polyline2::to_int_interleaved(self : Polyline2) -> FixedArray[Int32] {
  let values = FixedArray::make(self.points.length() * 2, 0)
  for i in 0..<self.points.length() {
    values[i * 2] = round_int(self.points[i].x)
    values[i * 2 + 1] = round_int(self.points[i].y)
  }
  values
}

///|
fn curve_abs(value : Double) -> Double {
  if value < 0.0 {
    -value
  } else {
    value
  }
}

///|
fn segment_interval(
  position : Double,
  start : Double,
  delta : Double,
  radius : Double,
) -> (Double, Double)? {
  if curve_abs(delta) <= 0.000000000001 {
    if curve_abs(position - start) <= radius {
      Some((-1.0e30, 1.0e30))
    } else {
      None
    }
  } else {
    let a = (position - start - radius) / delta
    let b = (position - start + radius) / delta
    if a <= b {
      Some((a, b))
    } else {
      Some((b, a))
    }
  }
}

///|
/// Exact L∞ distance from a point to a segment, computed by binary searching
/// the smallest radius whose feasible parameter interval intersects [0, 1].
pub fn point_segment_distance_linf(
  point : Point2,
  start : Point2,
  end : Point2,
) -> Double {
  let dx = end.x - start.x
  let dy = end.y - start.y
  let endpoint = Point2::distance_linf(point, start)
  let endpoint2 = Point2::distance_linf(point, end)
  let mut high = if endpoint > endpoint2 { endpoint } else { endpoint2 }
  let mut low = 0.0
  for _ in 0..<40 {
    let mid = (low + high) * 0.5
    let ix = segment_interval(point.x, start.x, dx, mid)
    let iy = segment_interval(point.y, start.y, dy, mid)
    let feasible = match (ix, iy) {
      (Some((x0, x1)), Some((y0, y1))) => {
        let lo = if x0 > y0 { x0 } else { y0 }
        let hi = if x1 < y1 { x1 } else { y1 }
        lo <= 1.0 && hi >= 0.0
      }
      _ => false
    }
    if feasible {
      high = mid
    } else {
      low = mid
    }
  }
  high
}

///|
/// Discrete Fréchet distance under L∞ using the standard free-space dynamic
/// program. Rows are reused, so memory is O(m).
pub fn frechet_distance_linf(a : Polyline2, b : Polyline2) -> Double {
  let n = a.points.length()
  let m = b.points.length()
  if n == 0 || m == 0 {
    return if n == 0 && m == 0 { 0.0 } else { 1.0e30 }
  }
  let infinity = 1.0e30
  let previous : Array[Double] = []
  for _ in 0..<m {
    previous.push(infinity)
  }
  for i in 0..<n {
    let current : Array[Double] = []
    for j in 0..<m {
      let distance = Point2::distance_linf(a.points[i], b.points[j])
      if i == 0 && j == 0 {
        current.push(distance)
      } else if i == 0 {
        let left = current[j - 1]
        current.push(if distance > left { distance } else { left })
      } else if j == 0 {
        let up = previous[j]
        current.push(if distance > up { distance } else { up })
      } else {
        let mut best = previous[j]
        if previous[j - 1] < best {
          best = previous[j - 1]
        }
        if current[j - 1] < best {
          best = current[j - 1]
        }
        current.push(if distance > best { distance } else { best })
      }
    }
    for j in 0..<m {
      previous[j] = current[j]
    }
  }
  previous[m - 1]
}
