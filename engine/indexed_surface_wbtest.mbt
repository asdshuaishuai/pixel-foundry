///|
fn indexed_surface_for_test(
  width : Int32,
  height : Int32,
  bpp : Int32,
  palette : IndexedPalette,
) -> IndexedSurface raise {
  let surface = IndexedSurface::try_new(width, height, bpp, palette).unwrap_or(
    IndexedSurface::empty(),
  )
  assert_eq(surface.width, width)
  surface
}

///|
test "indexed surface: 4bpp odd widths use high nibble first and zero padding" {
  let palette = IndexedPalette::new(FixedArray::make(16, 0))
  let surface = indexed_surface_for_test(3, 2, 4, palette)
  assert_eq(surface.bpp, 4)
  assert_eq(surface.row_bytes, 2)
  assert_eq(surface.byte_length(), 4)
  surface.set_index(0, 0, 1)
  surface.set_index(1, 0, 2)
  surface.set_index(2, 0, 3)
  surface.set_index(0, 1, 4)
  surface.set_index(1, 1, 5)
  surface.set_index(2, 1, 6)
  assert_eq(surface.pixels[0].to_int(), 0x12)
  assert_eq(surface.pixels[1].to_int(), 0x30)
  assert_eq(surface.pixels[2].to_int(), 0x45)
  assert_eq(surface.pixels[3].to_int(), 0x60)
  for y in 0..<2 {
    for x in 0..<3 {
      assert_eq(surface.get_index(x, y), y * 3 + x + 1)
    }
  }
  surface.transparent_index = 7
  assert_eq(surface.get_index(-1, 0), 7)
  assert_eq(surface.get_index(3, 0), 7)
  assert_eq(surface.get_rgba(palette, 3, 0), TRANSPARENT)
  surface.set_index(0, 0, 16)
  surface.set_index(0, 0, -1)
  assert_eq(surface.get_index(0, 0), 1)
}

///|
test "indexed surface: 8bpp odd width round trips every palette entry" {
  let palette = IndexedPalette::new(FixedArray::make(256, 0))
  for i in 0..<256 {
    palette.colors[i] = rgba(i, 255 - i, i ^ 85, 255)
  }
  let surface = indexed_surface_for_test(3, 2, 8, palette)
  assert_eq(surface.row_bytes, 3)
  assert_eq(surface.byte_length(), 6)
  for i in 0..<6 {
    surface.set_index(i % 3, i / 3, i * 37)
  }
  for i in 0..<6 {
    assert_eq(surface.get_index(i % 3, i / 3), i * 37)
    assert_eq(surface.pixels[i].to_int(), i * 37)
  }
  surface.set_clip(1, 0, 2, 2)
  let rgba_surface = surface.to_surface(palette)
  assert_eq(rgba_surface.width, 3)
  assert_eq(rgba_surface.height, 2)
  assert_eq(rgba_surface.clip_x, 1)
  assert_eq(rgba_surface.clip_w, 2)
  for y in 0..<2 {
    for x in 0..<3 {
      assert_eq(rgba_surface.get_pixel(x, y), surface.get_rgba(palette, x, y))
    }
  }
}

///|
test "indexed surface: clip clamps with Int64 and reset restores writes" {
  let palette = IndexedPalette::new(FixedArray::make(16, 0))
  let surface = indexed_surface_for_test(4, 4, 4, palette)
  surface.set_clip(-2, -1, 4, 3)
  assert_eq(surface.clip_x, 0)
  assert_eq(surface.clip_y, 0)
  assert_eq(surface.clip_w, 2)
  assert_eq(surface.clip_h, 2)
  surface.set_index(1, 1, 9)
  surface.set_index(2, 1, 10)
  assert_eq(surface.get_index(1, 1), 9)
  assert_eq(surface.get_index(2, 1), 0)
  surface.reset_clip()
  surface.set_index(2, 1, 10)
  assert_eq(surface.get_index(2, 1), 10)
  surface.set_clip(2147483647, 2147483647, 2147483647, 2147483647)
  assert_eq(surface.clip_w, 0)
  assert_eq(surface.clip_h, 0)
  assert_false(surface.in_clip(0, 0))
  surface.set_clip(2, 2, -3, -3)
  assert_eq(surface.clip_w, 0)
  assert_eq(surface.clip_h, 0)
}

///|
test "indexed surface: RGBA alpha policy and clear ignore clip" {
  let red = rgb(255, 0, 0)
  let palette = IndexedPalette::new(
    FixedArray::from_array([TRANSPARENT, red, rgb(0, 0, 255)]),
  )
  let surface = indexed_surface_for_test(3, 1, 8, palette)
  surface.transparent_index = 0
  surface.set_rgba(palette, 0, 0, rgba(123, 45, 67, 0))
  surface.set_rgba(palette, 1, 0, red)
  surface.set_rgba(palette, 2, 0, rgba(255, 0, 0, 128))
  assert_eq(surface.get_index(0, 0), 0)
  assert_eq(surface.get_index(1, 0), 1)
  assert_eq(surface.get_index(2, 0), 1)
  assert_eq(surface.get_rgba(palette, 2, 0), red)
  surface.set_clip(0, 0, 1, 1)
  surface.clear_index()
  for x in 0..<3 {
    assert_eq(surface.get_index(x, 0), 0)
  }
  surface.transparent_index = 99
  surface.clear_index()
  assert_eq(surface.get_index(2, 0), 99)
  surface.transparent_index = 256
  surface.clear_index()
  assert_eq(surface.get_index(2, 0), 0)
}

///|
test "indexed surface: invalid dimensions bpp and palette capacity fail safely" {
  let palette = IndexedPalette::new(FixedArray::make(16, 0))
  assert_true(IndexedSurface::try_new(0, 1, 4, palette) is None)
  assert_true(IndexedSurface::try_new(1, -1, 4, palette) is None)
  assert_true(IndexedSurface::try_new(4097, 4097, 4, palette) is None)
  assert_true(IndexedSurface::try_new(2147483647, 2, 4, palette) is None)
  assert_true(IndexedSurface::try_new(1, 1, 1, palette) is None)
  assert_true(IndexedSurface::try_new(1, 1, 16, palette) is None)
  let too_many = IndexedPalette::new(FixedArray::make(17, 0))
  assert_true(IndexedSurface::try_new(1, 1, 4, too_many) is None)
  let too_many_8 = IndexedPalette::new(FixedArray::make(257, 0))
  assert_true(IndexedSurface::try_new(1, 1, 8, too_many_8) is None)
  let empty_palette = IndexedPalette::new(FixedArray::make(0, 0))
  assert_true(IndexedSurface::try_new(1, 1, 4, empty_palette) is Some(_))
  let empty = IndexedSurface::empty()
  assert_eq(empty.byte_length(), 0)
  assert_eq(empty.row_bytes, 0)
}
