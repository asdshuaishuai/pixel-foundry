///|
fn fourier_test_abs(value : Double) -> Double {
  if value < 0.0 {
    -value
  } else {
    value
  }
}

///|
fn fourier_square() -> FixedArray[Double] {
  FixedArray::from_array([0.0, 0.0, 10.0, 0.0, 10.0, 10.0, 0.0, 10.0])
}

///|
fn fourier_diamond() -> FixedArray[Double] {
  FixedArray::from_array([5.0, -5.0, 15.0, 5.0, 5.0, 15.0, -5.0, 5.0])
}

///|
test "FourierContour: periodic arc-length resampling" {
  let sampled = fourier_resample_closed(fourier_square(), 16)
  assert_eq(sampled.length(), 32)
  assert_eq(sampled[0], 0.0)
  assert_eq(sampled[1], 0.0)
  assert_true(sampled[30] != sampled[0] || sampled[31] != sampled[1])
  let degenerate = fourier_resample_closed(
    FixedArray::from_array([2.0, 3.0, 2.0, 3.0]),
    8,
  )
  for i in 0..<8 {
    assert_eq(degenerate[i * 2], 2.0)
    assert_eq(degenerate[i * 2 + 1], 3.0)
  }
}

///|
test "FourierContour: FFT reconstruction round trip" {
  let sampled = fourier_resample_closed(fourier_square(), 32)
  let contour = FourierContour::from_points(sampled, 32).low_pass(16)
  let restored = contour.to_points(32)
  assert_eq(restored.length(), 66)
  assert_eq(restored[0], restored[64])
  assert_eq(restored[1], restored[65])
  for i in 0..<32 {
    assert_true(fourier_test_abs(restored[i * 2] - sampled[i * 2]) < 0.0000001)
    assert_true(
      fourier_test_abs(restored[i * 2 + 1] - sampled[i * 2 + 1]) < 0.0000001,
    )
  }
  let dense = contour.to_points(16)
  for i in 0..<16 {
    let point = contour.evaluate(i.to_double() / 16.0)
    assert_true(fourier_test_abs(dense[i * 2] - point.x) < 0.0000001)
    assert_true(fourier_test_abs(dense[i * 2 + 1] - point.y) < 0.0000001)
  }
  for i in 0..<32 {
    let point = contour.evaluate(i.to_double() / 32.0)
    assert_true(fourier_test_abs(point.x - sampled[i * 2]) < 0.0000001)
    assert_true(fourier_test_abs(point.y - sampled[i * 2 + 1]) < 0.0000001)
  }
}

///|
test "FourierContour: low-pass and morph preserve periodic closure" {
  let a = FourierContour::from_points(fourier_square(), 32).low_pass(8)
  let b = FourierContour::from_points(fourier_diamond(), 32).low_pass(8)
  let left = fourier_morph(a, b, 0.0, 8).evaluate(0.37)
  let right = fourier_morph(a, b, 1.0, 8).evaluate(0.37)
  let middle = fourier_morph(a, b, 0.5, 8)
  assert_true(fourier_test_abs(left.x - a.evaluate(0.37).x) < 0.0000001)
  assert_true(fourier_test_abs(left.y - a.evaluate(0.37).y) < 0.0000001)
  assert_true(fourier_test_abs(right.x - b.evaluate(0.37).x) < 0.0000001)
  assert_true(fourier_test_abs(right.y - b.evaluate(0.37).y) < 0.0000001)
  let points = middle.to_points(48)
  assert_eq(points[0], points[96])
  assert_eq(points[1], points[97])
}

///|
test "FourierContour: epicycle chain endpoint matches evaluation" {
  let values = fourier_resample_closed(fourier_square(), 32)
  let contour = FourierContour::from_points(values, 32).low_pass(16)
  let surface = Surface::new(32, 32)
  let endpoint = draw_fourier_epicycles(
    surface,
    contour,
    0.37,
    rgb(255, 255, 255),
    1,
  )
  let expected = contour.evaluate(0.37)
  assert_true(fourier_test_abs(endpoint.x - expected.x) < 0.0000001)
  assert_true(fourier_test_abs(endpoint.y - expected.y) < 0.0000001)
  let drawn = contour.to_int_points(32)
  draw_polyline(surface, drawn, rgb(255, 0, 0), 1, true)
  assert_true(surface.pixels != FixedArray::make(32 * 32, 0))
}

///|
test "FourierContour: resampling crosses zero-length and uneven segments" {
  let values = FixedArray::from_array([
    0.0, 0.0, 0.0, 0.0, 3.0, 0.0, 3.0, 0.0, 3.0, 4.0, -1.0, 4.0,
  ])
  let poly = Polyline2::new(
    [
      Point2::new(0.0, 0.0),
      Point2::new(0.0, 0.0),
      Point2::new(3.0, 0.0),
      Point2::new(3.0, 0.0),
      Point2::new(3.0, 4.0),
      Point2::new(-1.0, 4.0),
    ],
    true,
  )
  let total = polyline_length(poly)
  let sampled = fourier_resample_closed(values, 37)
  assert_eq(sampled.length(), 74)
  for i in 0..<37 {
    let expected = polyline_point_at(poly, total * i.to_double() / 37.0)
    assert_eq(sampled[i * 2], expected.x)
    assert_eq(sampled[i * 2 + 1], expected.y)
  }
  assert_eq(fourier_resample_closed(values, 1).length(), 0)
}

///|
test "FourierContour: Nyquist imaginary part is consistent off-grid" {
  let coefficients = FixedArray::make(4, Complex::new(0.0, 0.0))
  coefficients[2] = Complex::new(2.0, 3.0)
  let contour : FourierContour = {
    count: 4,
    coefficients,
    center_x: 10.0,
    center_y: -4.0,
  }
  let phase = 0.125
  let expected = contour.evaluate(phase)
  assert_true(fourier_test_abs(expected.x - 9.25) < 0.0000001)
  assert_true(fourier_test_abs(expected.y + 3.5) < 0.0000001)
  let surface = Surface::new(32, 32)
  let endpoint = draw_fourier_epicycles(
    surface,
    contour,
    phase,
    rgb(255, 255, 255),
    1,
  )
  assert_true(fourier_test_abs(endpoint.x - expected.x) < 0.0000001)
  assert_true(fourier_test_abs(endpoint.y - expected.y) < 0.0000001)
  let sampled = contour.to_points(8)
  assert_true(fourier_test_abs(sampled[2] - expected.x) < 0.0000001)
  assert_true(fourier_test_abs(sampled[3] - expected.y) < 0.0000001)
}

///|
test "FourierContour: epicycles cover every odd-length coefficient once" {
  let coefficients : FixedArray[Complex] = FixedArray::from_array([
    Complex::new(0.5, -0.25),
    Complex::new(1.0, 0.5),
    Complex::new(-0.75, 0.25),
    Complex::new(0.25, -1.0),
    Complex::new(0.5, 0.75),
  ])
  let contour : FourierContour = {
    count: 5,
    coefficients,
    center_x: 16.0,
    center_y: 16.0,
  }
  let surface = Surface::new(32, 32)
  let endpoint = draw_fourier_epicycles(
    surface,
    contour,
    0.37,
    rgb(255, 255, 255),
    1,
  )
  let expected = contour.evaluate(0.37)
  assert_true(fourier_test_abs(endpoint.x - expected.x) < 0.0000001)
  assert_true(fourier_test_abs(endpoint.y - expected.y) < 0.0000001)
}
