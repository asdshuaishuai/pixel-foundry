///|
fn alpha_count_between(surface : Surface) -> Int32 {
  let mut count = 0
  for pixel in surface.pixels {
    let a = alpha_of(pixel)
    if a > 0 && a < 255 {
      count += 1
    }
  }
  count
}

///|
fn noise_test_signed_to_unit(value : Double) -> Double {
  let mapped = value * 0.5 + 0.5
  if mapped < 0.0 {
    0.0
  } else if mapped > 1.0 {
    1.0
  } else {
    mapped
  }
}

///|
test "coverage raster: fractional alpha and opaque interior" {
  let line = Surface::new(24, 24)
  draw_line_aa(line, 2, 2, 21, 21, rgb(255, 255, 255), 1)
  assert_true(alpha_count_between(line) > 0)
  assert_true(alpha_of(line.get_pixel(2, 2)) > 0)

  let polygon = Surface::new(24, 24)
  let triangle = FixedArray::from_array([2, 2, 22, 2, 12, 22])
  draw_polygon_aa(polygon, triangle, rgb(255, 0, 0), true)
  assert_eq(polygon.get_pixel(12, 8), rgb(255, 0, 0))
  assert_true(alpha_count_between(polygon) > 0)
}

///|
test "adaptive Bezier: endpoints, tolerance and deterministic flattening" {
  let control = FixedArray::from_array([2, 28, 2, 4, 30, 4, 30, 28])
  let first = flatten_bezier(control, 0.35)
  let second = flatten_bezier(control, 0.35)
  assert_eq(first, second)
  assert_eq(first[0], 2)
  assert_eq(first[1], 28)
  assert_eq(first[first.length() - 2], 30)
  assert_eq(first[first.length() - 1], 28)
  assert_true(first.length() >= 8)

  let surface = Surface::new(32, 32)
  draw_bezier_aa(surface, control, rgb(0, 255, 255), 1, 0.35)
  assert_true(alpha_of(surface.get_pixel(2, 28)) > 0)
  assert_true(alpha_of(surface.get_pixel(30, 28)) > 0)
  assert_true(alpha_count_between(surface) > 0)
}

///|
test "NoiseCore: deterministic Perlin/Simplex/fBm/ridged fields" {
  assert_eq(perlin2(0.0, 0.0, 7), 0.0)
  assert_eq(perlin2(1.25, 2.5, 7), perlin2(1.25, 2.5, 7))
  assert_eq(simplex2(1.25, 2.5, 7), simplex2(1.25, 2.5, 7))
  assert_eq(
    perlin_fbm(1.25, 2.5, 5, 0.5, 2.0, 7),
    perlin_fbm(1.25, 2.5, 5, 0.5, 2.0, 7),
  )
  assert_eq(
    simplex_fbm(1.25, 2.5, 5, 0.5, 2.0, 7),
    simplex_fbm(1.25, 2.5, 5, 0.5, 2.0, 7),
  )
  let mut min_perlin = 0.0
  let mut max_perlin = 0.0
  let mut min_simplex = 0.0
  let mut max_simplex = 0.0
  for y in 0..<20 {
    for x in 0..<20 {
      let p = perlin2(x.to_double() * 0.37, y.to_double() * 0.41, 11)
      let s = simplex2(x.to_double() * 0.37, y.to_double() * 0.41, 11)
      if p < min_perlin {
        min_perlin = p
      }
      if p > max_perlin {
        max_perlin = p
      }
      if s < min_simplex {
        min_simplex = s
      }
      if s > max_simplex {
        max_simplex = s
      }
    }
  }
  assert_true(min_perlin < 0.0 && max_perlin > 0.0)
  assert_true(min_simplex < 0.0 && max_simplex > 0.0)
  let ridge = ridged_perlin(1.25, 2.5, 5, 7)
  assert_true(ridge >= 0.0 && ridge <= 1.0)

  let surface = Surface::new(32, 32)
  draw_perlin_rect(
    surface,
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
  let mut colored = 0
  for pixel in surface.pixels {
    if pixel != rgb(0, 0, 0) && pixel != rgb(255, 255, 255) {
      colored += 1
    }
  }
  assert_true(colored > 100)
}

///|
test "NoiseCore: signed Perlin and Simplex map through the unit midpoint" {
  let width = 32
  let height = 32
  let scale = 8.0
  let black = rgb(0, 0, 0)
  let white = rgb(255, 255, 255)
  let perlin = Surface::new(width, height)
  let simplex = Surface::new(width, height)
  draw_perlin_rect(perlin, 0, 0, width, height, scale, 5, 7, black, white)
  draw_simplex_rect(simplex, 0, 0, width, height, scale, 5, 7, black, white)
  let mut negative_perlin = 0
  let mut negative_simplex = 0
  for y in 0..<height {
    for x in 0..<width {
      let px = x.to_double() / scale
      let py = y.to_double() / scale
      let raw_perlin = perlin_fbm(px, py, 5, 0.5, 2.0, 7)
      let raw_simplex = simplex_fbm(px, py, 5, 0.5, 2.0, 7)
      let index = y * width + x
      assert_eq(
        perlin.pixels[index],
        mix(black, white, noise_test_signed_to_unit(raw_perlin)),
      )
      assert_eq(
        simplex.pixels[index],
        mix(black, white, noise_test_signed_to_unit(raw_simplex)),
      )
      if raw_perlin < 0.0 {
        negative_perlin += 1
        assert_true(perlin.pixels[index] != black)
      }
      if raw_simplex < 0.0 {
        negative_simplex += 1
        assert_true(simplex.pixels[index] != black)
      }
    }
  }
  assert_true(negative_perlin > 0)
  assert_true(negative_simplex > 0)
}
