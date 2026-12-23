///|
fn koch_expand(points : Array[(Double, Double)]) -> Array[(Double, Double)] {
  let output : Array[(Double, Double)] = []
  let count = points.length()
  for i in 0..<count {
    let p0 = points[i]
    let p1 = if i + 1 == count { points[0] } else { points[i + 1] }
    let dx = (p1.0 - p0.0) / 3.0
    let dy = (p1.1 - p0.1) / 3.0
    let p1 = (p0.0 + dx, p0.1 + dy)
    let p2 = (p0.0 + dx * 2.0, p0.1 + dy * 2.0)
    let peak_x = (p0.0 + p1.0) / 2.0 - dy * 0.8660254037844386
    let peak_y = (p0.1 + p1.1) / 2.0 + dx * 0.8660254037844386
    output.push(p0)
    output.push(p1)
    output.push((peak_x, peak_y))
    output.push(p2)
  }
  output
}

///|
/// Draw a Koch snowflake with `depth` subdivisions of an equilateral triangle.
pub fn draw_koch_snowflake(
  surface : Surface,
  cx : Double,
  cy : Double,
  size : Double,
  depth : Int32,
  color : Int32,
  thickness : Int32,
) -> Unit {
  if depth < 0 {
    return
  }
  let levels = if depth > 6 { 6 } else { depth }
  let mut points : Array[(Double, Double)] = []
  for i in 0..<3 {
    let angle = -1.5707963267948966 + i.to_double() * 2.0943951023931953
    points.push((cx + size * @math.cos(angle), cy + size * @math.sin(angle)))
  }
  for _ in 0..<levels {
    points = koch_expand(points)
  }
  let output = FixedArray::make(points.length() * 2, 0)
  for i in 0..<points.length() {
    output[i * 2] = round_int(points[i].0)
    output[i * 2 + 1] = round_int(points[i].1)
  }
  draw_polyline(surface, output, color, thickness, true)
}

///|
/// Draw a Mandelbrot viewport with smooth escape-time colouring.
pub fn draw_mandelbrot(
  surface : Surface,
  x : Int32,
  y : Int32,
  w : Int32,
  h : Int32,
  max_iterations : Int32,
  inside_color : Int32,
  outside_color : Int32,
) -> Unit {
  if w <= 0 || h <= 0 {
    return
  }
  let x0 = if x > surface.clip_x { x } else { surface.clip_x }
  let y0 = if y > surface.clip_y { y } else { surface.clip_y }
  let x1 = if x + w < surface.clip_x + surface.clip_w {
    x + w
  } else {
    surface.clip_x + surface.clip_w
  }
  let y1 = if y + h < surface.clip_y + surface.clip_h {
    y + h
  } else {
    surface.clip_y + surface.clip_h
  }
  let iterations = if max_iterations < 8 {
    8
  } else if max_iterations > 512 {
    512
  } else {
    max_iterations
  }
  let scale = if w.to_double() < h.to_double() * 1.4545454545454546 {
    w.to_double() / 3.5
  } else {
    h.to_double() / 2.4
  }
  for py in y0..<y1 {
    for px in x0..<x1 {
      let cr = -0.75 +
        (px.to_double() - x.to_double() - w.to_double() * 0.5) / scale
      let ci = (py.to_double() - y.to_double() - h.to_double() * 0.5) / scale
      let mut zr = 0.0
      let mut zi = 0.0
      let mut iter = 0
      while iter < iterations && zr * zr + zi * zi <= 16.0 {
        let next_r = zr * zr - zi * zi + cr
        zi = 2.0 * zr * zi + ci
        zr = next_r
        iter += 1
      }
      let color = if iter >= iterations {
        inside_color
      } else {
        let magnitude = (zr * zr + zi * zi).sqrt()
        let smooth = iter.to_double() + 1.0 - magnitude.sqrt() * 0.25
        let t = if smooth < 0.0 {
          0.0
        } else if smooth > iterations.to_double() {
          1.0
        } else {
          smooth / iterations.to_double()
        }
        mix(inside_color, outside_color, t)
      }
      surface.pixels[py * surface.width + px] = color
    }
  }
}
