///|
/// A scalar value with its partial derivatives with respect to two independent
/// inputs. All operations are deterministic forward-mode automatic
/// differentiation; no runtime expression interpreter is involved.
pub struct Dual2 {
  value : Double
  dx : Double
  dy : Double
}

///|
pub fn Dual2::constant(value : Double) -> Dual2 {
  { value, dx: 0.0, dy: 0.0, }
}

///|
pub fn Dual2::variable(value : Double, dx : Double, dy : Double) -> Dual2 {
  { value, dx, dy, }
}

///|
pub fn Dual2::add(a : Dual2, b : Dual2) -> Dual2 {
  { value: a.value + b.value, dx: a.dx + b.dx, dy: a.dy + b.dy, }
}

///|
pub fn Dual2::sub(a : Dual2, b : Dual2) -> Dual2 {
  { value: a.value - b.value, dx: a.dx - b.dx, dy: a.dy - b.dy, }
}

///|
pub fn Dual2::mul(a : Dual2, b : Dual2) -> Dual2 {
  {
    value: a.value * b.value,
    dx: a.dx * b.value + a.value * b.dx,
    dy: a.dy * b.value + a.value * b.dy,
  }
}

///|
pub fn Dual2::div(a : Dual2, b : Dual2) -> Dual2 {
  let denominator = b.value * b.value
  if denominator <= 0.000000000001 {
    return Dual2::constant(0.0)
  }
  {
    value: a.value / b.value,
    dx: (a.dx * b.value - a.value * b.dx) / denominator,
    dy: (a.dy * b.value - a.value * b.dy) / denominator,
  }
}

///|
pub fn Dual2::scale(a : Dual2, factor : Double) -> Dual2 {
  { value: a.value * factor, dx: a.dx * factor, dy: a.dy * factor, }
}

///|
pub fn Dual2::sin(a : Dual2) -> Dual2 {
  let cosine = @math.cos(a.value)
  { value: @math.sin(a.value), dx: cosine * a.dx, dy: cosine * a.dy, }
}

///|
pub fn Dual2::cos(a : Dual2) -> Dual2 {
  let sine = @math.sin(a.value)
  { value: @math.cos(a.value), dx: -sine * a.dx, dy: -sine * a.dy, }
}

///|
pub fn Dual2::exp(a : Dual2) -> Dual2 {
  let value = @math.exp(a.value)
  { value, dx: value * a.dx, dy: value * a.dy, }
}

///|
pub fn Dual2::sqrt(a : Dual2) -> Dual2 {
  if a.value <= 0.000000000001 {
    return Dual2::constant(0.0)
  }
  let value = a.value.sqrt()
  let derivative = 0.5 / value
  { value, dx: derivative * a.dx, dy: derivative * a.dy, }
}

///|
pub fn Dual2::abs(a : Dual2) -> Dual2 {
  if a.value < 0.0 {
    Dual2::scale(a, -1.0)
  } else {
    a
  }
}

///|
/// Construct a dual scalar from a polynomial noise sample and its analytic
/// gradient, scaled into the requested coordinate space.
pub fn polynomial_dual(
  x : Double,
  y : Double,
  scale : Double,
  seed : Int32,
) -> Dual2 {
  let (height, gx, gy) = polynomial_sample2(x / scale, y / scale, seed)
  { value: height, dx: gx / scale, dy: gy / scale, }
}
