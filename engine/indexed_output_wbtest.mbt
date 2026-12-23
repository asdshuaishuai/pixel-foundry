///|
fn indexed_palette_contains(palette : IndexedPalette, color : Int32) -> Bool {
  for i in 0..<palette.length() {
    if palette.color(i) == color {
      return true
    }
  }
  false
}

///|
fn indexed_gradient_surface() -> Surface {
  let surface = Surface::new(8, 8)
  for i in 0..<64 {
    let value = 64 + i * 23 % 192
    surface.pixels[i] = rgb(value, value, value)
  }
  surface
}

///|
test "indexed output: pure 4bpp conversion handles odd stride alpha and clip" {
  let palette = IndexedPalette::new(
    FixedArray::from_array([
      TRANSPARENT,
      rgb(0, 0, 0),
      rgb(255, 255, 255),
      rgb(255, 0, 0),
    ]),
  )
  let source = Surface::new(3, 2)
  source.pixels[0] = rgba(9, 8, 7, 0)
  source.pixels[1] = rgb(0, 0, 0)
  source.pixels[2] = rgb(255, 255, 255)
  source.pixels[3] = rgb(255, 0, 0)
  source.pixels[4] = rgb(128, 128, 128)
  source.pixels[5] = rgba(4, 5, 6, 0)
  let original : FixedArray[Int32] = FixedArray::make(6, 0)
  for i in 0..<6 {
    original[i] = source.pixels[i]
  }
  source.set_clip(0, 0, 1, 1)
  let output = index_surface(source, palette, 4, DitherNone, 0)
  assert_eq(output.frame.width, 3)
  assert_eq(output.frame.height, 2)
  assert_eq(output.frame.row_bytes, 2)
  assert_eq(output.frame.byte_length(), 4)
  assert_eq(output.frame.transparent_index, 0)
  assert_eq(output.frame.get_index(0, 0), 0)
  assert_eq(output.frame.get_index(1, 0), 1)
  assert_eq(output.frame.get_index(2, 0), 2)
  assert_eq(output.frame.get_index(0, 1), 3)
  assert_eq(output.frame.get_index(2, 1), 0)
  assert_eq(output.lint.unique_colors, 6)
  assert_eq(output.lint.off_palette_pixels, 3)
  assert_true(output.lint.max_error > 0.0)
  for i in 0..<6 {
    assert_eq(source.pixels[i], original[i])
  }
  let expanded = output.frame.to_surface(palette)
  for i in 0..<6 {
    assert_true(indexed_palette_contains(palette, expanded.pixels[i]))
  }
}

///|
test "indexed output: in-place quantization returns source lint and ignores clip" {
  let palette = IndexedPalette::new(
    FixedArray::from_array([TRANSPARENT, rgb(0, 0, 0), rgb(255, 255, 255)]),
  )
  let source = Surface::new(2, 2)
  source.pixels[0] = rgb(128, 128, 128)
  source.pixels[1] = rgba(100, 100, 100, 0)
  source.pixels[2] = rgb(0, 0, 0)
  source.pixels[3] = rgb(255, 255, 255)
  let expected_lint = lint_surface(source, palette)
  source.set_clip(0, 0, 1, 1)
  let lint = quantize_surface_in_place(source, palette, DitherNone, 0)
  assert_eq(lint.unique_colors, expected_lint.unique_colors)
  assert_eq(lint.off_palette_pixels, expected_lint.off_palette_pixels)
  assert_eq(lint.max_error, expected_lint.max_error)
  assert_eq(source.pixels[1], TRANSPARENT)
  assert_eq(source.pixels[2], rgb(0, 0, 0))
  assert_eq(source.pixels[3], rgb(255, 255, 255))
  for i in 0..<4 {
    assert_true(indexed_palette_contains(palette, source.pixels[i]))
  }
  assert_eq(unique_rgba_colors(source), 3)
}

///|
test "indexed output: Bayer and Floyd dithering are deterministic palette-only" {
  let palette = IndexedPalette::new(
    FixedArray::from_array([rgb(0, 0, 0), rgb(255, 255, 255)]),
  )
  for mode in [DitherBayer4, DitherFloydSteinberg] {
    let first = index_surface(indexed_gradient_surface(), palette, 8, mode, 0)
    let second = index_surface(indexed_gradient_surface(), palette, 8, mode, 0)
    let expanded = first.frame.to_surface(palette)
    let mut dark = 0
    let mut light = 0
    for i in 0..<64 {
      assert_eq(first.frame.pixels[i], second.frame.pixels[i])
      assert_true(indexed_palette_contains(palette, expanded.pixels[i]))
      if expanded.pixels[i] == rgb(0, 0, 0) {
        dark += 1
      } else {
        light += 1
      }
    }
    assert_true(dark > 0 && light > 0)
  }
  let row = Surface::new(1, 4)
  for i in 0..<4 {
    row.pixels[i] = rgb(99, 99, 99)
  }
  let diffused = index_surface(row, palette, 8, DitherFloydSteinberg, 0)
  assert_eq(diffused.frame.get_index(0, 0), 0)
  assert_eq(diffused.frame.get_index(0, 1), 1)
}

///|
test "indexed output: transparent index selection and invalid fallback are explicit" {
  let palette = IndexedPalette::new(
    FixedArray::from_array([rgb(0, 0, 0), TRANSPARENT, rgb(255, 255, 255)]),
  )
  let source = Surface::new(2, 1)
  source.pixels[0] = rgba(55, 66, 77, 0)
  source.pixels[1] = rgb(0, 0, 0)
  let selected = index_surface(source, palette, 8, DitherNone, 1)
  assert_eq(selected.frame.transparent_index, 1)
  assert_eq(selected.frame.get_index(0, 0), 1)
  assert_eq(selected.frame.get_rgba(palette, 0, 0), TRANSPARENT)
  let fallback = index_surface(source, palette, 8, DitherNone, 99)
  assert_eq(fallback.frame.transparent_index, 0)
  assert_eq(fallback.frame.get_index(0, 0), 0)
}

///|
test "indexed output: indexed to RGBA to indexed round trip is exact" {
  let palette = IndexedPalette::new(
    FixedArray::from_array([
      TRANSPARENT,
      rgb(1, 2, 3),
      rgb(200, 100, 50),
      rgba(9, 8, 7, 128),
    ]),
  )
  let source = Surface::new(3, 1)
  source.pixels[0] = rgba(3, 2, 1, 0)
  source.pixels[1] = rgb(1, 2, 3)
  source.pixels[2] = rgba(9, 8, 7, 128)
  let first = index_surface(source, palette, 8, DitherNone, 0)
  let expanded = first.frame.to_surface(palette)
  let second = index_surface(expanded, palette, 8, DitherNone, 0)
  for x in 0..<3 {
    assert_eq(second.frame.get_index(x, 0), first.frame.get_index(x, 0))
  }
}

///|
test "indexed output: unique RGBA includes alpha and invalid bpp is empty" {
  let red = rgb(255, 0, 0)
  let source = Surface::new(3, 1)
  source.pixels[0] = red
  source.pixels[1] = red
  source.pixels[2] = rgba(255, 0, 0, 128)
  assert_eq(unique_rgba_colors(source), 2)
  assert_eq(unique_rgba_colors(Surface::new(0, 0)), 0)
  let palette = IndexedPalette::new(FixedArray::from_array([red]))
  let invalid = index_surface(source, palette, 16, DitherNone, 0)
  assert_eq(invalid.frame.width, 0)
  assert_eq(invalid.frame.byte_length(), 0)
  assert_eq(source.pixels[2], rgba(255, 0, 0, 128))
  let too_many = IndexedPalette::new(FixedArray::make(17, red))
  assert_eq(index_surface(source, too_many, 4, DitherNone, 0).frame.width, 0)
  let empty_palette = IndexedPalette::new(FixedArray::make(0, 0))
  let empty = index_surface(source, empty_palette, 8, DitherNone, 0)
  assert_eq(empty.frame.width, 3)
  assert_eq(empty.frame.to_surface(empty_palette).get_pixel(0, 0), TRANSPARENT)
  assert_true(empty.lint.max_error.is_pos_inf())
}
