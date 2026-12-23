///|
test "colour packing, blending and mixing" {
  let red = rgb(255, 0, 0)
  let green = rgb(0, 255, 0)
  let white = rgb(255, 255, 255)
  assert_eq(red_of(red), 255)
  assert_eq(alpha_of(red), 255)
  assert_eq(blend(green, red), green)
  assert_eq(blend(TRANSPARENT, red), red)
  let half = blend(rgba(255, 255, 255, 128), rgb(0, 0, 0))
  assert_true(red_of(half) >= 126 && red_of(half) <= 129)
  let m = mix(rgb(0, 0, 0), white, 0.5)
  assert_eq(red_of(m), 128)
  assert_eq(alpha_of(with_alpha(red, 40)), 40)
}

///|
test "surface clipping, alpha and fill_rect" {
  let s = Surface::new(8, 8)
  s.set_pixel(2, 2, rgb(255, 0, 0))
  assert_eq(s.get_pixel(2, 2), rgb(255, 0, 0))
  s.clear(rgb(255, 255, 255))
  s.set_clip(2, 2, 4, 4)
  s.fill_rect(0, 0, 8, 8, rgb(255, 0, 0))
  assert_eq(s.get_pixel(1, 1), rgb(255, 255, 255))
  assert_eq(s.get_pixel(2, 2), rgb(255, 0, 0))
  assert_eq(s.get_pixel(5, 5), rgb(255, 0, 0))
  assert_eq(s.get_pixel(6, 6), rgb(255, 255, 255))
  s.reset_clip()
  s.fill_rect(6, 6, 2, 2, rgba(0, 255, 0, 128))
  let b = s.get_pixel(6, 6)
  assert_true(red_of(b) < 255 && green_of(b) > 0)
  s.fill_rect(5, 5, -2, -2, rgb(0, 0, 255))
  assert_eq(s.get_pixel(4, 4), rgb(0, 0, 255))
}

///|
