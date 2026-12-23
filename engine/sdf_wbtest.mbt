///|
fn sdf_test_abs(value : Double) -> Double {
  if value < 0.0 {
    -value
  } else {
    value
  }
}

///|
test "SDF bake: sign, edge distance and bilinear sample" {
  let square = Polyline2::new(
    [
      Point2::new(0.0, 0.0),
      Point2::new(10.0, 0.0),
      Point2::new(10.0, 10.0),
      Point2::new(0.0, 10.0),
    ],
    true,
  )
  let field = bake_sdf(square, 32, 32, 4)
  assert_eq(field.width, 32)
  assert_eq(field.height, 32)
  assert_true(sample_sdf(field, 16.0, 16.0) < 0.0)
  assert_true(sample_sdf(field, 1.0, 1.0) > 0.0)
  assert_true(sdf_test_abs(sample_sdf(field, 4.0, 16.0)) < 1.0)
  assert_true(sample_sdf(field, 16.25, 16.0) < 0.0)
}

///|
test "SDF draw: shape coverage, glow and transparent exterior" {
  let circle = Polyline2::new(
    [
      Point2::new(10.0, 0.0),
      Point2::new(7.0, 7.0),
      Point2::new(0.0, 10.0),
      Point2::new(-7.0, 7.0),
      Point2::new(-10.0, 0.0),
      Point2::new(-7.0, -7.0),
      Point2::new(0.0, -10.0),
      Point2::new(7.0, -7.0),
    ],
    true,
  )
  let field = bake_sdf(circle, 48, 48, 5)
  let surface = Surface::new(64, 64)
  draw_sdf(surface, field, 8, 8, 1, rgb(255, 80, 120), 1.0, 4.0)
  assert_eq(surface.get_pixel(32, 32), rgb(255, 80, 120))
  assert_eq(surface.get_pixel(0, 0), TRANSPARENT)
  assert_true(alpha_of(surface.get_pixel(8, 32)) > 0)
}

///|
test "SDF atlas: deterministic packing and entry sampling" {
  let square = Polyline2::new(
    [
      Point2::new(0.0, 0.0),
      Point2::new(10.0, 0.0),
      Point2::new(10.0, 10.0),
      Point2::new(0.0, 10.0),
    ],
    true,
  )
  let first = bake_sdf(square, 24, 24, 3)
  let second = bake_sdf(square, 20, 20, 3)
  let atlas = build_sdf_atlas([first, second], 3, 64)
  assert_eq(atlas.entries.length(), 2)
  assert_true(atlas.width <= 64)
  for entry in atlas.entries {
    assert_true(entry.x >= 0 && entry.y >= 0)
    assert_true(entry.x + entry.width <= atlas.width)
    assert_true(entry.y + entry.height <= atlas.height)
  }
  let center = sample_sdf_atlas(atlas, 0, 12.0, 12.0)
  assert_true(center < 0.0)
  let outside = sample_sdf_atlas(atlas, 1, 1.0, 1.0)
  assert_true(outside > 0.0)
}

///|
test "SDF atlas sampling clamps to entry bounds" {
  let data0 : FixedArray[Int32] = FixedArray::make(32 * 32, 896)
  let field0 : SdfField = {
    width: 32,
    height: 32,
    data: data0,
    quantization: 256,
  }
  let data1 : FixedArray[Int32] = FixedArray::make(8 * 8, 1280)
  let field1 : SdfField = {
    width: 8,
    height: 8,
    data: data1,
    quantization: 256,
  }
  let atlas = build_sdf_atlas([field0, field1], 4, 64)
  let edge = sample_sdf_atlas(atlas, 0, 31.5, 16.0)
  assert_true(sdf_test_abs(edge - 3.5) < 0.01)
  let far = sample_sdf_atlas(atlas, 0, 100.0, 100.0)
  assert_true(sdf_test_abs(far - 3.5) < 0.01)
  let neg = sample_sdf_atlas(atlas, 0, -1.0, 0.0)
  assert_true(sdf_test_abs(neg - 3.5) < 0.01)
  let below = sample_sdf_atlas(atlas, 0, 4.0, 36.0)
  assert_true(sdf_test_abs(below - 3.5) < 0.01)
  let second = sample_sdf_atlas(atlas, 1, 3.0, 3.0)
  assert_true(sdf_test_abs(second - 5.0) < 0.01)
}

///|
test "SDF atlas: mixed quantization is recalibrated before sampling" {
  let first : SdfField = {
    width: 2,
    height: 2,
    data: FixedArray::from_array([-64, 0, 128, 256]),
    quantization: 128,
  }
  let second : SdfField = {
    width: 2,
    height: 2,
    data: FixedArray::from_array([-256, 0, 512, 1024]),
    quantization: 512,
  }
  let third : SdfField = {
    width: 2,
    height: 2,
    data: FixedArray::from_array([100, -100, 301, -301]),
    quantization: 300,
  }
  let atlas = build_sdf_atlas([first, second, third], 1, 64)
  assert_eq(atlas.quantization, 512)
  let fields = [first, second, third]
  for entry_index in 0..<3 {
    for sample in 0..<4 {
      let x = if sample == 0 || sample == 3 { 0.25 } else { 1.5 }
      let y = if sample < 2 { 0.5 } else { 1.25 }
      let expected = sample_sdf(fields[entry_index], x, y)
      let actual = sample_sdf_atlas(atlas, entry_index, x, y)
      assert_true(sdf_test_abs(actual - expected) <= 1.0 / 1024.0)
    }
  }
  let entry = atlas.entries[2]
  let first_texel = atlas.data[entry.y * atlas.width + entry.x]
  assert_eq(first_texel, round_int(100.0 * 512.0 / 300.0))
  assert_eq(sample_sdf_atlas(atlas, -1, 0.0, 0.0), 1.0e30)
  assert_eq(sample_sdf_atlas(atlas, 3, 0.0, 0.0), 1.0e30)
}
