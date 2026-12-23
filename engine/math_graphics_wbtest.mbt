///|
fn count_opaque(surface : Surface) -> Int32 {
  let mut count = 0
  for pixel in surface.pixels {
    if alpha_of(pixel) != 0 {
      count += 1
    }
  }
  count
}

///|
test "analytic curves: line, parabola, cardioid and rose rasterize" {
  let surface = Surface::new(64, 64)
  draw_line_equation(surface, 1.0, 0.0, 0.0, 63.0, rgb(255, 0, 0), 1)
  assert_eq(surface.get_pixel(10, 10), rgb(255, 0, 0))
  draw_parabola(surface, 0.25, 0.0, 0.0, -16.0, 16.0, rgb(0, 255, 0), 1)
  assert_true(count_opaque(surface) > 80)
  let cardioid = Surface::new(64, 64)
  draw_cardioid(cardioid, 32.0, 32.0, 8.0, rgb(0, 0, 255), 1, 0.0)
  assert_true(count_opaque(cardioid) > 100)
  let rose = Surface::new(64, 64)
  draw_rose(rose, 32.0, 32.0, 24.0, 5, rgb(255, 0, 255), 1, 0.0)
  assert_true(count_opaque(rose) > 100)
}

///|
test "Bezier and B-spline: endpoint interpolation and deterministic rasterization" {
  let bezier = Surface::new(32, 32)
  let control = FixedArray::from_array([2, 28, 2, 4, 30, 4, 30, 28])
  draw_bezier(bezier, control, rgb(255, 255, 255), 1, 64)
  assert_eq(bezier.get_pixel(2, 28), rgb(255, 255, 255))
  assert_eq(bezier.get_pixel(30, 28), rgb(255, 255, 255))
  assert_eq(bezier.get_pixel(16, 10), rgb(255, 255, 255))
  assert_true(count_opaque(bezier) > 40)

  let spline = Surface::new(32, 32)
  let spline_control = FixedArray::from_array([2, 28, 10, 4, 22, 4, 30, 28])
  draw_bspline(spline, spline_control, rgb(0, 255, 255), 1, 16)
  assert_eq(spline.get_pixel(2, 28), rgb(0, 255, 255))
  assert_eq(spline.get_pixel(30, 28), rgb(0, 255, 255))
  assert_true(count_opaque(spline) > 30)
}

///|
test "Fourier contour reconstructs a closed sampled curve" {
  let points = FixedArray::make(32 * 2, 0)
  for i in 0..<32 {
    let angle = 6.283185307179586 * i.to_double() / 32.0
    points[i * 2] = round_int(48.0 + 20.0 * @math.cos(angle))
    points[i * 2 + 1] = round_int(48.0 + 20.0 * @math.sin(angle))
  }
  let surface = Surface::new(96, 96)
  draw_fourier_contour(surface, points, 12, rgb(255, 205, 117), 1)
  assert_true(count_opaque(surface) > 100)
}

///|
test "fractals: Koch growth and Mandelbrot interior" {
  let mut points : Array[(Double, Double)] = [
    (0.0, 0.0),
    (1.0, 0.0),
    (0.5, 1.0),
  ]
  points = koch_expand(points)
  assert_eq(points.length(), 12)
  points = koch_expand(points)
  assert_eq(points.length(), 48)
  let surface = Surface::new(48, 48)
  draw_mandelbrot(surface, 0, 0, 48, 48, 64, rgb(0, 0, 0), rgb(255, 255, 255))
  assert_eq(surface.get_pixel(24, 24), rgb(0, 0, 0))
  assert_true(count_opaque(surface) == 48 * 48)
}

///|
test "L-system and noise: deterministic generation" {
  let rules : FixedArray[(String, String)] = FixedArray::from_array([
    ("X", "F[X]"),
    ("F", "FF"),
  ])
  let first = lsystem_expand("X", rules, 3, 4096)
  let second = lsystem_expand("X", rules, 3, 4096)
  assert_eq(first, second)
  assert_true(first.length() > 3)
  let plant = Surface::new(96, 96)
  draw_fractal_plant(plant, 48.0, 90.0, 4, 22.5, 2.0, rgb(100, 220, 120), 1)
  assert_true(count_opaque(plant) > 100)

  let a = fbm(1.25, 2.5, 5, 7)
  let b = fbm(1.25, 2.5, 5, 7)
  let c = fbm(1.25, 2.5, 5, 8)
  assert_eq(a, b)
  assert_true(a >= 0.0 && a <= 1.0)
  assert_true(a != c)
  let noise = Surface::new(32, 32)
  draw_noise_rect(
    noise,
    0,
    0,
    32,
    32,
    8.0,
    5,
    7,
    rgb(0, 0, 0),
    rgb(255, 255, 255),
  )
  assert_true(count_opaque(noise) == 32 * 32)
}
