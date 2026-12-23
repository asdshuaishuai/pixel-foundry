///|
/// Draw the graph of y = m*x + b over an x interval.
pub fn draw_line_equation(
  surface : Surface,
  m : Double,
  b : Double,
  x0 : Double,
  x1 : Double,
  color : Int32,
  thickness : Int32,
) -> Unit {
  let steps = if x1 > x0 { x1 - x0 } else { x0 - x1 }
  let samples = if steps < 2.0 { 2 } else { steps.to_int() + 1 }
  draw_param_curve(
    surface,
    samples,
    x0,
    x1,
    fn(x) { (x, m * x + b) },
    color,
    thickness,
  )
}

///|
/// Draw the graph of y = a*x^2 + b*x + c over an x interval.
pub fn draw_parabola(
  surface : Surface,
  a : Double,
  b : Double,
  c : Double,
  x0 : Double,
  x1 : Double,
  color : Int32,
  thickness : Int32,
) -> Unit {
  let span = if x1 > x0 { x1 - x0 } else { x0 - x1 }
  let samples = if span < 2.0 {
    16
  } else if span > 512.0 {
    512
  } else {
    span.to_int() + 1
  }
  draw_param_curve(
    surface,
    samples,
    x0,
    x1,
    fn(x) { (x, a * x * x + b * x + c) },
    color,
    thickness,
  )
}

///|
/// Draw a polar curve r = radius(theta).
pub fn draw_polar_curve(
  surface : Surface,
  cx : Double,
  cy : Double,
  t0 : Double,
  t1 : Double,
  steps : Int32,
  radius : (Double) -> Double,
  color : Int32,
  thickness : Int32,
) -> Unit {
  draw_param_curve(
    surface,
    steps,
    t0,
    t1,
    fn(theta) {
      let r = radius(theta)
      (cx + r * @math.cos(theta), cy + r * @math.sin(theta))
    },
    color,
    thickness,
  )
}

///|
/// Cardioid r = a(1 + cos(theta)), equivalent to
/// x = 2a cos(theta) - a cos(2theta), y = 2a sin(theta) - a sin(2theta).
pub fn draw_cardioid(
  surface : Surface,
  cx : Double,
  cy : Double,
  size : Double,
  color : Int32,
  thickness : Int32,
  rotation : Double,
) -> Unit {
  let cos_r = @math.cos(rotation)
  let sin_r = @math.sin(rotation)
  draw_param_curve(
    surface,
    256,
    0.0,
    6.283185307179586,
    fn(theta) {
      let x = size * (2.0 * @math.cos(theta) - @math.cos(2.0 * theta))
      let y = size * (2.0 * @math.sin(theta) - @math.sin(2.0 * theta))
      (cx + x * cos_r - y * sin_r, cy + x * sin_r + y * cos_r)
    },
    color,
    thickness,
  )
}

///|
/// Rose curve r = radius * cos(petals * theta).
pub fn draw_rose(
  surface : Surface,
  cx : Double,
  cy : Double,
  radius : Double,
  petals : Int32,
  color : Int32,
  thickness : Int32,
  rotation : Double,
) -> Unit {
  if petals == 0 {
    return
  }
  let cos_r = @math.cos(rotation)
  let sin_r = @math.sin(rotation)
  draw_param_curve(
    surface,
    320,
    0.0,
    6.283185307179586,
    fn(theta) {
      let r = radius * @math.cos(petals.to_double() * theta)
      let x = r * @math.cos(theta)
      let y = r * @math.sin(theta)
      (cx + x * cos_r - y * sin_r, cy + x * sin_r + y * cos_r)
    },
    color,
    thickness,
  )
}
