///|
test "allocation guards: checked Int64 area and volume" {
  assert_eq(checked_area(3, 4), Some(12))
  assert_eq(checked_area(0, 4), None)
  assert_eq(checked_area(-1, 4), None)
  assert_eq(checked_area(2147483647, 2147483647), Some(4611686014132420609))
  assert_eq(checked_volume(2, 3, 4), Some(24))
  assert_eq(checked_volume(65536, 65536, 2), Some(8589934592))
  assert_eq(
    checked_volume(2147483647, 1, 2147483647),
    Some(4611686014132420609),
  )
  assert_eq(
    checked_volume(2147483647, 2147483647, 2),
    Some(9223372028264841218),
  )
  assert_eq(checked_volume(2147483647, 2147483647, 2147483647), None)
  assert_eq(checked_volume(1, 1, 0), None)
}

///|
test "allocation guards: pixel budget boundaries" {
  assert_eq(pixel_area(4096, 4096), Some(16777216))
  assert_eq(pixel_area(4097, 4097), None)
  assert_eq(pixel_area(16777216, 1), Some(16777216))
  assert_eq(pixel_area(16777217, 1), None)
  assert_eq(pixel_area(2147483647, 2147483647), None)
  assert_eq(pixel_area(1, -1), None)
  assert_eq(pixel_volume(256, 256, 256), Some(16777216))
  assert_eq(pixel_volume(257, 257, 256), None)
  assert_eq(pixel_volume(16777216, 1, 1), Some(16777216))
  assert_eq(pixel_volume(16777217, 1, 1), None)
  assert_eq(pixel_volume(2147483647, 2147483647, 2147483647), None)
  assert_eq(pixel_volume(1, 1, -1), None)
}

///|
test "pixel constructors: invalid dimensions yield safe empty objects" {
  assert_true(Surface::try_new(2, 3) is Some(_))
  assert_true(Surface::try_new(0, 0) is None)
  assert_true(Surface::try_new(-1, 3) is None)
  assert_true(Surface::try_new(4097, 4097) is None)

  let surface = Surface::new(65536, 65536)
  assert_eq(surface.width, 0)
  assert_eq(surface.height, 0)
  assert_eq(surface.pixels.length(), 0)
  assert_eq(surface.clip_w, 0)
  assert_eq(surface.clip_h, 0)
  surface.clear(0)
  surface.set_pixel(0, 0, 0)
  assert_eq(surface.get_pixel(0, 0), TRANSPARENT)

  let overflow_surface = Surface::new(2147483647, 2)
  assert_eq(overflow_surface.width, 0)
  assert_eq(overflow_surface.height, 0)
  assert_eq(overflow_surface.pixels.length(), 0)
  assert_true(Surface::new(-1, 2).pixels.length() == 0)

  let sprite = Sprite2D::new(65536, 65536)
  assert_eq(sprite.width, 0)
  assert_eq(sprite.height, 0)
  assert_eq(sprite.pixels.length(), 0)
  assert_eq(sprite.get(0, 0), TRANSPARENT)
  sprite.set(0, 0, 0)
  assert_eq(Sprite2D::new(2147483647, 2).pixels.length(), 0)
  assert_eq(Sprite2D::new(0, 2).width, 0)

  let stack = SliceStack::new(65536, 65536, 2)
  assert_eq(stack.width, 0)
  assert_eq(stack.height, 0)
  assert_eq(stack.count, 0)
  assert_eq(stack.data.length(), 0)
  stack.set(0, 0, 0, 0)
  assert_eq(stack.get(0, 0, 0), TRANSPARENT)

  let overflow_stack = SliceStack::new(2147483647, 2147483647, 2147483647)
  assert_eq(overflow_stack.width, 0)
  assert_eq(overflow_stack.height, 0)
  assert_eq(overflow_stack.count, 0)
  assert_eq(overflow_stack.data.length(), 0)
  assert_eq(SliceStack::new(4097, 4097, 1).data.length(), 0)
  assert_eq(SliceStack::new(1, 1, -1).count, 0)
}

///|
test "carve: over-budget volume returns an empty stack before voxel writes" {
  let top = Sprite2D::new(300, 300)
  let side = Sprite2D::new(300, 300)
  let front = Sprite2D::new(300, 300)
  let back = Sprite2D::new(300, 300)
  let stack = carve_four_views({ top, side, front, back, })
  assert_eq(stack.width, 0)
  assert_eq(stack.height, 0)
  assert_eq(stack.count, 0)
  assert_eq(stack.data.length(), 0)
}

///|
test "handle pool: capacity tracking follows registration and destroy" {
  let pool = HandlePool::new(2)
  assert_true(pool.has_capacity())
  let first = pool.register(10)
  assert_eq(first, 1)
  assert_true(pool.has_capacity())
  let second = pool.register(20)
  assert_eq(second, 2)
  assert_false(pool.has_capacity())
  assert_eq(pool.register(30), 0)
  pool.destroy(first)
  assert_true(pool.has_capacity())
  assert_eq(pool.register(40), first)
  assert_false(pool.has_capacity())
  pool.destroy(second)
  assert_true(pool.has_capacity())
  assert_eq(pool.lookup(first), Some(40))
  assert_eq(pool.lookup(second), None)
}
