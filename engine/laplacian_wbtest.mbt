///|
fn grid_test_abs(value : Double) -> Double {
  if value < 0.0 {
    -value
  } else {
    value
  }
}

///|
fn grid_test_finite(value : Double) -> Bool {
  value == value && grid_test_abs(value) < 1.0e30
}

///|
test "GridLaplacian: linear field has zero curvature" {
  let field = GridField::new(5, 5)
  for y in 0..<5 {
    for x in 0..<5 {
      field.set(x, y, x.to_double() + y.to_double())
    }
  }
  let (normalized, raw) = grid_laplacian(field, 2, 2)
  assert_true(grid_test_abs(normalized) < 0.0000001)
  assert_true(grid_test_abs(raw) < 0.0000001)
  assert_eq(grid_curvature(field, 2, 2), 0.0)
}

///|
test "GridLaplacian: peak curvature and fixed smoothing" {
  let field = GridField::new(5, 5)
  for y in 0..<5 {
    for x in 0..<5 {
      field.set(x, y, 0.0)
    }
  }
  field.set(2, 2, 1.0)
  let before = field.get(2, 2)
  let (normalized, raw) = grid_laplacian(field, 2, 2)
  assert_true(normalized < 0.0)
  assert_true(raw < 0.0)
  assert_true(grid_curvature(field, 2, 2) > 0.0)
  let copy = GridField::new(5, 5)
  for y in 0..<5 {
    for x in 0..<5 {
      copy.set(x, y, field.get(x, y))
    }
  }
  smooth_grid(field, 4, 0.5)
  smooth_grid(copy, 4, 0.5)
  assert_true(field.get(2, 2) < before)
  assert_true(field.get(1, 2) > 0.0)
  for y in 0..<5 {
    for x in 0..<5 {
      assert_true(grid_test_abs(copy.get(x, y) - field.get(x, y)) < 0.0000001)
    }
  }
}

///|
test "GridLaplacian: invalid boundaries fall back without NaN" {
  let field = GridField::new(4, 4)
  field.set(0, 0, 1.0)
  field.set(1, 0, 0.5)
  field.set(0, 1, 0.25)
  let (normalized, _) = grid_laplacian(field, 0, 0)
  assert_true(grid_test_finite(normalized))
  assert_true(normalized < 0.0)
  smooth_grid(field, 8, 0.8)
  assert_true(grid_test_finite(field.get(0, 0)))
  assert_true(field.get(3, 3) == 0.0)
}

///|
test "GridLaplacian: cleanup removes isolated cells and fills holes" {
  let isolated = GridField::new(5, 5)
  isolated.set(0, 0, 1.0)
  assert_eq(cleanup_grid(isolated), 1)
  assert_true(!isolated.valid(0, 0))
  let plate = GridField::new(5, 5)
  for y in 0..<5 {
    for x in 0..<5 {
      plate.set(x, y, 0.5)
    }
  }
  plate.remove(2, 2)
  assert_eq(cleanup_grid(plate), 1)
  assert_true(plate.valid(2, 2))
  assert_true(grid_test_abs(plate.get(2, 2) - 0.5) < 0.0000001)
}

///|
test "GridLaplacian: slice occupancy and pixel rendering" {
  let stack = SliceStack::new(5, 5, 1)
  stack.slice_ellipse(0, 2, 2, 2, 2, rgb(255, 255, 255))
  let field = grid_from_slice(stack, 0)
  assert_true(field.valid(2, 2))
  assert_true(!field.valid(0, 0))
  assert_eq(field.get(2, 2), 1.0)
  let surface = Surface::new(16, 16)
  draw_grid_field(surface, field, 2, 2, 2, rgb(10, 20, 30), rgb(100, 200, 120))
  draw_grid_outline(surface, field, 2, 2, 2, 0.01, rgb(255, 255, 255))
  assert_true(surface.pixels != FixedArray::make(16 * 16, 0))
}
