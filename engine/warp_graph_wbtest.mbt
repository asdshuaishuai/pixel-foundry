///|
fn warp_abs(value : Double) -> Double {
  if value < 0.0 {
    -value
  } else {
    value
  }
}

///|
fn warp_point(
  ops : FixedArray[WarpOp],
  x : Double,
  y : Double,
) -> (Double, Double) {
  let (px, py) = warp_eval(ops, x, y)
  (px.value, py.value)
}

///|
test "Dual2 forward AD matches finite differences" {
  let x = Dual2::variable(0.7, 1.0, 0.0)
  let y = Dual2::variable(-0.3, 0.0, 1.0)
  let value = Dual2::add(
    Dual2::sin(Dual2::mul(x, y)),
    Dual2::exp(Dual2::scale(x, 0.4)),
  )
  let epsilon = 0.000001
  let fx = @math.sin((x.value + epsilon) * y.value) +
    @math.exp((x.value + epsilon) * 0.4)
  let fy = @math.sin(x.value * (y.value + epsilon)) + @math.exp(x.value * 0.4)
  assert_true(warp_abs(value.dx - (fx - value.value) / epsilon) < 0.0001)
  assert_true(warp_abs(value.dy - (fy - value.value) / epsilon) < 0.0001)
}

///|
test "WarpGraph Jacobian matches finite differences for every preset" {
  for preset in 0..<5 {
    let ops = warp_preset(preset)
    let x = 0.31
    let y = -0.27
    let epsilon = 0.00001
    let (j00, j01, j10, j11) = warp_jacobian(ops, x, y)
    let (xp, yp) = warp_point(ops, x + epsilon, y)
    let (xm, ym) = warp_point(ops, x - epsilon, y)
    let (xp2, yp2) = warp_point(ops, x, y + epsilon)
    let (xm2, ym2) = warp_point(ops, x, y - epsilon)
    assert_true(warp_abs(j00 - (xp - xm) / (2.0 * epsilon)) < 0.001)
    assert_true(warp_abs(j10 - (yp - ym) / (2.0 * epsilon)) < 0.001)
    assert_true(warp_abs(j01 - (xp2 - xm2) / (2.0 * epsilon)) < 0.001)
    assert_true(warp_abs(j11 - (yp2 - ym2) / (2.0 * epsilon)) < 0.001)
  }
}

///|
test "WarpGraph singular fallback, normals and deterministic rendering" {
  let safe = FixedArray::from_array([WarpSwirl(0.0, 0.0, 0.0, 2.0)])
  let (j00, j01, j10, j11) = warp_jacobian(safe, 0.2, 0.3)
  assert_true(warp_abs(j00) < 1000000.0)
  assert_true(warp_abs(j01) < 1000000.0)
  assert_true(warp_abs(j10) < 1000000.0)
  assert_true(warp_abs(j11) < 1000000.0)

  let ops = warp_preset(0)
  let (nx, ny, nz) = warp_normal(ops, 0.2, 0.3, 7, 2.0)
  let length = (nx * nx + ny * ny + nz * nz).sqrt()
  assert_true(warp_abs(length - 1.0) < 0.000001)

  let first = Surface::new(48, 32)
  let second = Surface::new(48, 32)
  draw_warped_rect(
    first,
    0,
    0,
    48,
    32,
    ops,
    10.0,
    7,
    rgb(10, 20, 30),
    rgb(220, 230, 240),
  )
  draw_warped_rect(
    second,
    0,
    0,
    48,
    32,
    ops,
    10.0,
    7,
    rgb(10, 20, 30),
    rgb(220, 230, 240),
  )
  assert_eq(first.pixels, second.pixels)
  let different = Surface::new(48, 32)
  draw_warped_rect(
    different,
    0,
    0,
    48,
    32,
    warp_preset(3),
    10.0,
    7,
    rgb(10, 20, 30),
    rgb(220, 230, 240),
  )
  assert_true(first.pixels != different.pixels)
}
