///|
fn indexed_assert_close(
  actual : Double,
  expected : Double,
  tolerance : Double,
) -> Unit raise {
  let delta = actual - expected
  assert_true(if delta < 0.0 { -delta < tolerance } else { delta < tolerance })
}

///|
test "indexed palette: OKLab round trips and known anchors" {
  let samples : FixedArray[Int32] = FixedArray::from_array([
    rgb(0, 0, 0),
    rgb(255, 255, 255),
    rgb(255, 0, 0),
    rgb(0, 255, 0),
    rgb(0, 0, 255),
    rgb(12, 34, 56),
    rgb(123, 217, 201),
    rgb(1, 1, 1),
    rgb(254, 254, 254),
  ])
  for color in samples {
    let (l, a, b) = srgb_to_oklab(color)
    let output = oklab_to_srgb(l, a, b)
    indexed_assert_close(
      red_of(output).to_double(),
      red_of(color).to_double(),
      1.001,
    )
    indexed_assert_close(
      green_of(output).to_double(),
      green_of(color).to_double(),
      1.001,
    )
    indexed_assert_close(
      blue_of(output).to_double(),
      blue_of(color).to_double(),
      1.001,
    )
    assert_eq(alpha_of(output), 255)
  }
  let (white_l, white_a, white_b) = srgb_to_oklab(rgb(255, 255, 255))
  indexed_assert_close(white_l, 1.0, 0.000001)
  indexed_assert_close(white_a, 0.0, 0.000001)
  indexed_assert_close(white_b, 0.0, 0.000001)
  assert_eq(srgb_to_oklab(rgb(0, 0, 0)), (0.0, 0.0, 0.0))
}

///|
test "indexed palette: nearest exact hits and low-index ties" {
  let red = rgb(255, 0, 0)
  let palette = IndexedPalette::new(
    FixedArray::from_array([
      rgb(250, 250, 250),
      red,
      red,
      rgb(0, 0, 255),
      rgb(0, 0, 0),
    ]),
  )
  assert_eq(palette.length(), 5)
  assert_eq(palette.color(1), red)
  assert_eq(palette.color(-1), TRANSPARENT)
  assert_eq(palette.color(99), TRANSPARENT)
  assert_eq(nearest_palette_index(palette, red), 1)
  assert_eq(nearest_palette_index(palette, rgb(8, 8, 8)), 4)
  assert_eq(nearest_palette_index(palette, rgb(0, 0, 254)), 3)
  let tied = IndexedPalette::new(FixedArray::from_array([red, red]))
  assert_eq(nearest_palette_index(tied, rgb(0, 255, 0)), 0)
  let empty = IndexedPalette::new(FixedArray::make(0, 0))
  assert_eq(nearest_palette_index(empty, red), 0)
}

///|
test "indexed palette: ramp endpoints interpolation and clamps" {
  let palette = IndexedPalette::new(FixedArray::from_array([0, 1, 2, 3]))
  let ramp = ColorRamp::new(palette, FixedArray::from_array([2, 5, 9, 12]))
  assert_eq(ramp.sample_index(-1.0), 2)
  assert_eq(ramp.sample_index(0.0), 2)
  assert_eq(ramp.sample_index(1.0 / 3.0), 5)
  assert_eq(ramp.sample_index(0.5), 9)
  assert_eq(ramp.sample_index(1.0), 12)
  assert_eq(ramp.sample_index(2.0), 12)
  assert_eq(ramp.sample_index(0.0 / 0.0), 2)
  let single = ColorRamp::new(palette, FixedArray::from_array([7]))
  assert_eq(single.sample_index(0.75), 7)
  let empty = ColorRamp::new(palette, FixedArray::make(0, 0))
  assert_eq(empty.sample_index(0.5), 0)
}

///|
test "indexed palette: Bayer quantization is deterministic and palette-only" {
  let palette = IndexedPalette::new(
    FixedArray::from_array([rgb(0, 0, 0), rgb(255, 255, 255)]),
  )
  let gray = rgb(99, 99, 99)
  let mut dark = 0
  let mut light = 0
  for y in 0..<4 {
    for x in 0..<4 {
      let index = quantize_index(palette, gray, x, y, DitherBayer4)
      assert_true(index == 0 || index == 1)
      assert_eq(index, quantize_index(palette, gray, x, y, DitherBayer4))
      if index == 0 {
        dark += 1
      } else {
        light += 1
      }
    }
  }
  assert_true(dark > 0 && light > 0)
  assert_eq(quantize_index(palette, rgb(0, 0, 0), 2, 2, DitherBayer4), 0)
  assert_eq(quantize_index(palette, rgb(255, 255, 255), 2, 2, DitherBayer4), 1)
  assert_eq(
    quantize_index(palette, gray, -1, -1, DitherBayer4),
    quantize_index(palette, gray, 3, 3, DitherBayer4),
  )
  assert_eq(
    quantize_index(palette, gray, 0, 0, DitherNone),
    nearest_palette_index(palette, gray),
  )
  assert_eq(
    quantize_index(palette, gray, 0, 0, DitherFloydSteinberg),
    nearest_palette_index(palette, gray),
  )
}

///|
test "indexed palette: lint counts colours palette misses and OKLab error" {
  let red = rgb(255, 0, 0)
  let blue = rgb(0, 0, 255)
  let palette = IndexedPalette::new(
    FixedArray::from_array([red, rgb(0, 255, 0)]),
  )
  let source = Surface::new(3, 1)
  source.pixels[0] = red
  source.pixels[1] = red
  source.pixels[2] = blue
  let lint = lint_surface(source, palette)
  assert_eq(lint.unique_colors, 2)
  assert_eq(lint.off_palette_pixels, 1)
  assert_true(lint.max_error > 0.0)
  assert_eq(source.pixels[2], blue)

  let exact = Surface::new(2, 1)
  exact.pixels[0] = red
  exact.pixels[1] = rgb(0, 255, 0)
  let exact_lint = lint_surface(exact, palette)
  assert_eq(exact_lint.unique_colors, 2)
  assert_eq(exact_lint.off_palette_pixels, 0)
  assert_eq(exact_lint.max_error, 0.0)

  let alpha = Surface::new(1, 1)
  alpha.pixels[0] = rgba(255, 0, 0, 128)
  let alpha_lint = lint_surface(alpha, palette)
  assert_eq(alpha_lint.off_palette_pixels, 1)
  assert_eq(alpha_lint.max_error, 0.0)

  let empty_surface = Surface::new(0, 0)
  assert_eq(lint_surface(empty_surface, palette).unique_colors, 0)
  let empty_palette = IndexedPalette::new(FixedArray::make(0, 0))
  let missing = lint_surface(source, empty_palette)
  assert_eq(missing.unique_colors, 2)
  assert_eq(missing.off_palette_pixels, 3)
  assert_true(missing.max_error.is_pos_inf())
}
