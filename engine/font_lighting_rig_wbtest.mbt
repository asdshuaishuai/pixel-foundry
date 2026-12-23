///|
test "bitmap font: glyph table, draw_text, width and lower-case folding" {
  assert_eq(font_rows.length(), 68 * 7)
  // every glyph except space has ink; space is empty
  for g in 0..<68 {
    let mut ink = false
    for r in 0..<7 {
      let mask = font_rows[g * 7 + r]
      assert_true(mask >= 0 && mask < 32)
      if mask != 0 {
        ink = true
      }
    }
    if g == 0 {
      assert_false(ink)
    } else {
      assert_true(ink)
    }
  }
  let s = Surface::new(24, 24)
  let col = rgb(255, 255, 0)
  let end_x = draw_text(s, 2, 2, "A", col, 1)
  assert_eq(end_x, 8)
  // 'A' rows: .###. / #...# / #...# / ##### / ...
  assert_eq(s.get_pixel(2, 2), TRANSPARENT)
  assert_eq(s.get_pixel(3, 2), col)
  assert_eq(s.get_pixel(5, 2), col)
  assert_eq(s.get_pixel(2, 5), col)
  assert_eq(s.get_pixel(6, 5), col)
  assert_eq(s.get_pixel(7, 2), TRANSPARENT)
  assert_eq(text_width("A", 1), 5)
  assert_eq(text_width("AB", 1), 11)
  assert_eq(text_width("AB", 2), 22)
  assert_eq(text_width("", 1), 0)
  assert_eq(text_width("AB\nC", 1), 11)
  // lower-case folds to upper-case glyph
  let s1 = Surface::new(16, 16)
  let s2 = Surface::new(16, 16)
  ignore(draw_text(s1, 1, 1, "a", col, 1))
  ignore(draw_text(s2, 1, 1, "A", col, 1))
  for i in 0..<s1.pixels.length() {
    assert_eq(s1.pixels[i], s2.pixels[i])
  }
  // newline moves to the next 9px line and resets pen x
  let s3 = Surface::new(24, 30)
  ignore(draw_text(s3, 2, 2, "A\nA", col, 1))
  assert_eq(s3.get_pixel(3, 2), col)
  assert_eq(s3.get_pixel(3, 11), col)
  // scale is integer nearest-neighbour growth
  let s4 = Surface::new(24, 24)
  ignore(draw_text(s4, 2, 2, "!", col, 2))
  // '!' row 0 has a pixel in column 2 -> doubled block at x=6..7, y=2..3
  assert_eq(s4.get_pixel(6, 2), col)
  assert_eq(s4.get_pixel(7, 3), col)
  assert_eq(s4.get_pixel(5, 2), TRANSPARENT)
  // centered text
  let s5 = Surface::new(30, 12)
  draw_text_centered(s5, 15, 2, "A", col, 1)
  // width 5 -> x = 13, first ink column at 13 + 1 = 14
  assert_eq(s5.get_pixel(14, 2), col)
}

///|
test "slice stack normals, directional lighting and emissive channel" {
  // 2x1x1 strip: left voxel normal (-1,0,0), right voxel normal (+1,0,0)
  let strip = SliceStack::new(2, 1, 1)
  let base = rgb(200, 100, 50)
  strip.set(0, 0, 0, base)
  strip.set(0, 1, 0, base)
  strip.build_normals()
  let s = Surface::new(12, 12)
  let from_right : StackLight = { x: 1.0, y: 0.0, z: 0.0, ambient: 0.5, }
  draw_stack_lit(s, strip, 5.5, 5.0, 0.0, 1.0, 0.0, 1, 0.0, 0.0, from_right)
  // right-facing voxel fully lit, left-facing voxel at ambient (x0.5)
  assert_eq(s.get_pixel(6, 5), base)
  assert_eq(s.get_pixel(5, 5), rgb(100, 50, 25))
  // the light direction is world-space: turning the stack 180° swaps the lit side
  let turned = Surface::new(12, 12)
  draw_stack_lit(
    turned,
    strip,
    5.5,
    5.0,
    @math.PI,
    1.0,
    0.0,
    1,
    0.0,
    0.0,
    from_right,
  )
  assert_eq(turned.get_pixel(5, 5), rgb(100, 50, 25))
  assert_eq(turned.get_pixel(6, 5), base)
  // single voxel: fallback normal points up; top light = full colour, under light = ambient
  let cube = SliceStack::new(1, 1, 1)
  cube.set(0, 0, 0, base)
  cube.build_normals()
  let top = Surface::new(8, 8)
  let light_top : StackLight = { x: 0.0, y: 0.0, z: 1.0, ambient: 0.5, }
  draw_stack_lit(top, cube, 4.0, 4.0, 0.0, 1.0, 0.0, 1, 0.0, 0.0, light_top)
  assert_eq(top.get_pixel(4, 4), base)
  let under = Surface::new(8, 8)
  let light_below : StackLight = { x: 0.0, y: 0.0, z: -1.0, ambient: 0.5, }
  draw_stack_lit(under, cube, 4.0, 4.0, 0.0, 1.0, 0.0, 1, 0.0, 0.0, light_below)
  assert_eq(under.get_pixel(4, 4), rgb(100, 50, 25))
  // emissive voxel bypasses the shading: full authored colour under the same light
  cube.set_emissive(0, 0, 0, 255)
  assert_eq(cube.get_emissive(0, 0, 0), 255)
  let glow = Surface::new(8, 8)
  draw_stack_lit(glow, cube, 4.0, 4.0, 0.0, 1.0, 0.0, 1, 0.0, 0.0, light_below)
  assert_eq(glow.get_pixel(4, 4), base)
  // half emissive lands between shaded and authored brightness
  cube.set_emissive(0, 0, 0, 128)
  let half = Surface::new(8, 8)
  draw_stack_lit(half, cube, 4.0, 4.0, 0.0, 1.0, 0.0, 1, 0.0, 0.0, light_below)
  let hp = half.get_pixel(4, 4)
  assert_true(red_of(hp) > 100 && red_of(hp) < 200)
  // outlined lit variant keeps a 1px outline around the lit stack
  let target = Surface::new(12, 12)
  let scratch = Surface::new(12, 12)
  draw_stack_lit_outlined(
    target,
    scratch,
    cube,
    6.0,
    6.0,
    0.0,
    1.0,
    0.0,
    1,
    0.0,
    0.0,
    light_top,
    rgb(26, 28, 44),
  )
  assert_eq(target.get_pixel(6, 6), base)
  assert_eq(target.get_pixel(5, 6), rgb(26, 28, 44))
  assert_eq(target.get_pixel(4, 4), TRANSPARENT)
}

///|
test "hierarchical rig: child offsets, parent yaw, pivots and outline" {
  let red = rgb(255, 0, 0)
  let green = rgb(0, 255, 0)
  let blue = rgb(0, 0, 255)
  let root_stack = SliceStack::new(1, 1, 1)
  root_stack.set(0, 0, 0, red)
  let child_stack = SliceStack::new(1, 1, 1)
  child_stack.set(0, 0, 0, green)
  let grand_stack = SliceStack::new(1, 1, 1)
  grand_stack.set(0, 0, 0, blue)
  let rig = Rig::new(
    FixedArray::from_array([
      RigPart::new(root_stack, -1, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0),
      RigPart::new(child_stack, 0, 3.0, 0.0, 0.0, 0.0, 0.0, 0.0),
      RigPart::new(grand_stack, 1, 2.0, 0.0, 0.0, 0.0, 0.0, 0.0),
    ]),
  )
  assert_eq(rig.part_count(), 3)
  let s = Surface::new(20, 20)
  draw_rig(s, rig, 10.0, 10.0, 0.0, 1.0, 1.0, 1)
  assert_eq(s.get_pixel(10, 10), red)
  assert_eq(s.get_pixel(13, 10), green)
  assert_eq(s.get_pixel(15, 10), blue)
  // rotating the root by 90° turns the child offset into world +y
  rig.set_yaw(0, @math.PI / 2.0)
  let turned = Surface::new(20, 20)
  draw_rig(turned, rig, 10.0, 10.0, 0.0, 1.0, 1.0, 1)
  assert_eq(turned.get_pixel(10, 10), red)
  assert_eq(turned.get_pixel(10, 13), green)
  assert_eq(turned.get_pixel(10, 15), blue)
  assert_eq(turned.get_pixel(13, 10), TRANSPARENT)
  // child local yaw rotates the grandchild offset within the parent frame
  let rig2 = Rig::new(
    FixedArray::from_array([
      RigPart::new(root_stack, -1, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0),
      RigPart::new(child_stack, 0, 3.0, 0.0, 0.0, 0.0, 0.0, @math.PI / 2.0),
      RigPart::new(grand_stack, 1, 2.0, 0.0, 0.0, 0.0, 0.0, 0.0),
    ]),
  )
  let nested = Surface::new(20, 20)
  draw_rig(nested, rig2, 10.0, 10.0, 0.0, 1.0, 1.0, 1)
  assert_eq(nested.get_pixel(10, 10), red)
  // child rotated around its own centre sits at (13,10); grandchild offset (2,0)
  // is rotated 90° by the child's yaw -> (13,12)
  assert_eq(nested.get_pixel(13, 10), green)
  assert_eq(nested.get_pixel(13, 12), blue)
  assert_eq(nested.get_pixel(15, 10), TRANSPARENT)
  // hinge pivot: a part with pivot_x=2, yaw=90° swings its centre by R(90)·(-2,0) = (0,-2)
  let pivot_rig = Rig::new(
    FixedArray::from_array([
      RigPart::new(grand_stack, -1, 0.0, 0.0, 0.0, 2.0, 0.0, @math.PI / 2.0),
    ]),
  )
  let hinged = Surface::new(20, 20)
  draw_rig(hinged, pivot_rig, 10.0, 10.0, 0.0, 1.0, 1.0, 1)
  assert_eq(hinged.get_pixel(10, 8), blue)
  assert_eq(hinged.get_pixel(10, 10), TRANSPARENT)
  // height offset lifts a part up by offset_z * spacing * scale
  let lifted_rig = Rig::new(
    FixedArray::from_array([
      RigPart::new(root_stack, -1, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0),
      RigPart::new(child_stack, 0, 0.0, 0.0, 2.0, 0.0, 0.0, 0.0),
    ]),
  )
  let lifted = Surface::new(20, 20)
  draw_rig(lifted, lifted_rig, 10.0, 10.0, 0.0, 1.0, 1.0, 1)
  assert_eq(lifted.get_pixel(10, 8), green)
  assert_eq(lifted.get_pixel(10, 9), TRANSPARENT)
  // outlined rig variant traces one outline around the whole composite
  let target = Surface::new(16, 16)
  let scratch = Surface::new(16, 16)
  draw_rig_outlined(
    target,
    scratch,
    rig2,
    8.0,
    8.0,
    0.0,
    1.0,
    1.0,
    1,
    rgb(26, 28, 44),
  )
  assert_eq(target.get_pixel(8, 8), red)
  assert_eq(target.get_pixel(11, 8), green)
  assert_eq(target.get_pixel(11, 10), blue)
  assert_eq(target.get_pixel(7, 8), rgb(26, 28, 44))
}

///|
