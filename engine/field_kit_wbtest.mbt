///|
fn field_abs(value : Double) -> Double {
  if value < 0.0 {
    -value
  } else {
    value
  }
}

///|
fn field_pixel_sum(surface : Surface) -> Int64 {
  let mut sum : Int64 = 0
  for pixel in surface.pixels {
    sum += (red_of(pixel) + green_of(pixel) + blue_of(pixel) + alpha_of(pixel)).to_int64()
  }
  sum
}

///|
test "FieldKit polynomial heightfield and analytic gradient" {
  let (h, gx, gy) = polynomial_sample2(2.0, 3.0, 7)
  assert_eq(h, noise_hash(2, 3, 7))
  assert_eq(gx, 0.0)
  assert_eq(gy, 0.0)

  let x = 1.37
  let y = -2.18
  let (_, gx, gy) = polynomial_sample2(x, y, 11)
  let epsilon = 0.0001
  let dx = (polynomial2(x + epsilon, y, 11) - polynomial2(x - epsilon, y, 11)) /
    (2.0 * epsilon)
  let dy = (polynomial2(x, y + epsilon, 11) - polynomial2(x, y - epsilon, 11)) /
    (2.0 * epsilon)
  assert_true(field_abs(gx - dx) < 0.0001)
  assert_true(field_abs(gy - dy) < 0.0001)

  let (nx, ny, nz) = polynomial_normal2(x, y, 2.5, 11)
  let length = (nx * nx + ny * ny + nz * nz).sqrt()
  assert_true(field_abs(length - 1.0) < 0.000001)
}

///|
test "FieldKit fBm, ridged terrain and procedural textures are deterministic" {
  assert_eq(
    polynomial_fbm(1.2, 3.4, 5, 0.5, 2.0, 7),
    polynomial_fbm(1.2, 3.4, 5, 0.5, 2.0, 7),
  )
  assert_eq(
    ridged_polynomial(1.2, 3.4, 5, 7),
    ridged_polynomial(1.2, 3.4, 5, 7),
  )
  let ridge = ridged_polynomial(1.2, 3.4, 5, 7)
  assert_true(ridge >= 0.0 && ridge <= 1.0)

  let terrain = Surface::new(48, 32)
  draw_polynomial_terrain(
    terrain,
    0,
    0,
    48,
    32,
    9.0,
    5,
    rgb(10, 40, 20),
    rgb(30, 120, 60),
    rgb(120, 100, 70),
    rgb(240, 240, 240),
  )
  assert_true(field_pixel_sum(terrain) > 0)

  let marble = Surface::new(48, 32)
  draw_marble_rect(
    marble,
    0,
    0,
    48,
    32,
    10.0,
    7,
    rgb(20, 20, 30),
    rgb(230, 220, 210),
  )
  let wood = Surface::new(48, 32)
  draw_wood_rect(wood, 0, 0, 48, 32, 6.0, 9, rgb(50, 25, 10), rgb(210, 150, 80))
  let stone = Surface::new(48, 32)
  draw_stone_rect(
    stone,
    0,
    0,
    48,
    32,
    8.0,
    11,
    rgb(30, 30, 35),
    rgb(180, 180, 170),
  )
  assert_true(field_pixel_sum(marble) != field_pixel_sum(wood))
  assert_true(field_pixel_sum(wood) != field_pixel_sum(stone))
}

///|
test "FieldKit tensor smoothstep preserves C1 continuity across cell paths" {
  let epsilon = 0.000001
  for boundary in FixedArray::from_array([-3.0, 0.0, 4.0]) {
    let (left_h, left_gx, left_gy) = polynomial_sample2(
      boundary - epsilon,
      -2.37,
      23,
    )
    let (right_h, right_gx, right_gy) = polynomial_sample2(boundary, -2.37, 23)
    assert_true(field_abs(left_h - right_h) < 0.000001)
    assert_true(field_abs(left_gx - right_gx) < 0.00001)
    assert_true(field_abs(left_gy - right_gy) < 0.00001)

    let (bottom_h, bottom_gx, bottom_gy) = polynomial_sample2(
      1.41,
      boundary - epsilon,
      23,
    )
    let (top_h, top_gx, top_gy) = polynomial_sample2(1.41, boundary, 23)
    assert_true(field_abs(bottom_h - top_h) < 0.000001)
    assert_true(field_abs(bottom_gx - top_gx) < 0.00001)
    assert_true(field_abs(bottom_gy - top_gy) < 0.00001)
  }

  let (corner_h, corner_gx, corner_gy) = polynomial_sample2(2.0, 3.0, 29)
  assert_eq(corner_h, noise_hash(2, 3, 29))
  assert_eq(corner_gx, 0.0)
  assert_eq(corner_gy, 0.0)
}
