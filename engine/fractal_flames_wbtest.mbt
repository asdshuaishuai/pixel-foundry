///|
fn flame_test_abs(value : Double) -> Double {
  if value < 0.0 {
    -value
  } else {
    value
  }
}

///|
test "FractalFlames: natural log approximation" {
  assert_true(flame_test_abs(flame_ln(1.0)) < 0.0000001)
  assert_true(flame_test_abs(flame_ln(2.0) - 0.6931471805599453) < 0.000001)
  assert_true(flame_test_abs(flame_ln(10.0) - 2.302585092994046) < 0.000001)
}

///|
test "FractalFlames: fixed seed and samples are deterministic" {
  let first = render_fractal_flame(48, 32, 1234, 0, 12000)
  let second = render_fractal_flame(48, 32, 1234, 0, 12000)
  assert_eq(first.pixels, second.pixels)
  assert_eq(first.width, 48)
  assert_eq(first.height, 32)
  let mut colored = 0
  for pixel in first.pixels {
    if pixel != rgb(5, 7, 16) {
      colored += 1
    }
  }
  assert_true(colored > 100)
}

///|
test "FractalFlames: seed and preset change the image" {
  let a = render_fractal_flame(48, 32, 11, 0, 12000)
  let b = render_fractal_flame(48, 32, 12, 0, 12000)
  let c = render_fractal_flame(48, 32, 11, 1, 12000)
  assert_true(a.pixels != b.pixels)
  assert_true(a.pixels != c.pixels)
}

///|
test "FractalFlames: dimensions and sample count are clamped" {
  let small = render_fractal_flame(1, 1, 3, 2, 1)
  let large = render_fractal_flame(999, 999, 3, 2, 999999)
  assert_eq(small.width, 16)
  assert_eq(small.height, 16)
  assert_eq(large.width, 256)
  assert_eq(large.height, 256)
  assert_eq(alpha_of(large.get_pixel(128, 128)), 255)
}
