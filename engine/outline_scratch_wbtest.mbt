///|
fn outline_test_sprite(w : Int32, h : Int32, color : Int32) -> Sprite2D {
  let s = Surface::new(w, h)
  s.fill_rect(0, 0, w, h, color)
  Sprite2D::from_surface(s)
}

///|
test "outline region treats pixels outside scan rect as transparent" {
  let color = rgb(10, 12, 20)
  let clean = Surface::new(16, 16)
  clean.fill_rect(4, 4, 4, 4, rgb(200, 100, 50))
  let expected = Surface::new(16, 16)
  for i in 0..<clean.pixels.length() {
    expected.pixels[i] = clean.pixels[i]
  }
  outline_surface(expected, color)
  let dirty = Surface::new(16, 16)
  for i in 0..<dirty.pixels.length() {
    dirty.pixels[i] = clean.pixels[i]
  }
  for y in 0..<16 {
    for x in 0..<16 {
      if x < 2 || x >= 10 || y < 2 || y >= 10 {
        dirty.pixels[y * 16 + x] = rgb(255, 0, 255)
      }
    }
  }
  outline_surface_rect(dirty, color, 2, 2, 8, 8)
  for y in 2..<10 {
    for x in 2..<10 {
      assert_eq(dirty.pixels[y * 16 + x], expected.pixels[y * 16 + x])
    }
  }
}

///|
test "2d consecutive outline frames stay deterministic and stray-free" {
  let src = "palette p { k #101020 w #f4f4f4 y #ffcd75 }\n" +
    "sprite big palette=p {\n  \"wwwwwwww\"\n  \"wwwwwwww\"\n  \"wwwwwwww\"\n  \"wwwwwwww\"\n  \"wwwwwwww\"\n  \"wwwwwwww\"\n  \"wwwwwwww\"\n  \"wwwwwwww\"\n}\n" +
    "sprite small palette=p {\n  \"yyyy\"\n  \"yyyy\"\n  \"yyyy\"\n  \"yyyy\"\n}\n" +
    "clip walk {\n  frames big small\n  durations 1 1\n  loop loop\n}\n" +
    "scene s 32x32 space=2d {\n" +
    "  backdrop rect x=0 y=0 w=32 h=32 color=k alpha=255\n" +
    "  entity e clip=walk at=(x=\"7+t\", y=\"7+t\") scale=1 outline=true\n" +
    "}\n"
  match dsl_compile_source(src, 0, 0) {
    Ok(seq_scene) =>
      match dsl_compile_source(src, 0, 0) {
        Ok(fresh_scene) => {
          dsl_render_scene(seq_scene, 0.2)
          dsl_render_scene(seq_scene, 1.2)
          dsl_render_scene(fresh_scene, 1.2)
          assert_eq(seq_scene.surface.get_pixel(8, 8), rgb(255, 205, 117))
          assert_eq(seq_scene.surface.get_pixel(12, 7), rgb(16, 16, 32))
          assert_eq(seq_scene.surface.get_pixel(12, 12), rgb(16, 16, 32))
          for i in 0..<seq_scene.surface.pixels.length() {
            assert_eq(
              seq_scene.surface.pixels[i],
              fresh_scene.surface.pixels[i],
            )
          }
        }
        Err(e) => {
          assert_true(false)
          ignore(e)
        }
      }
    Err(e) => {
      assert_true(false)
      ignore(e)
    }
  }
}

///|
test "3d adjacent outlined billboards ignore stale scratch and stay deterministic" {
  let outline_color = rgb(26, 28, 44)
  let white = rgb(244, 244, 244)
  let yellow = rgb(255, 205, 117)
  let big = StageEntity::from_sprite(outline_test_sprite(8, 8, white))
  big.set_pos(-1.0, 0.0, 0.0)
  big.set_scale(1, 1.0)
  let small = StageEntity::from_sprite(outline_test_sprite(4, 4, yellow))
  small.set_pos(7.0, 0.0, 0.0)
  small.set_scale(1, 1.0)
  let stage = Stage::new({ x: 0.0, y: 0.0, z: 1.0, ambient: 1.0, })
  ignore(stage.add(big))
  ignore(stage.add(small))
  let camera = OrbitCamera::new(32.0, 32.0, 0.0, 1.0, 1.0)
  let surf = Surface::new(64, 48)
  let scratch = Surface::new(64, 48)
  scratch.clear(rgb(255, 0, 255))
  render_stage(surf, scratch, stage, camera, 0.0, outline_color)
  assert_eq(surf.get_pixel(27, 24), white)
  assert_eq(surf.get_pixel(37, 28), yellow)
  // Diagonal corners of the small sprite's outline box are not neighbours.
  assert_eq(surf.get_pixel(36, 27), TRANSPARENT)
  assert_eq(surf.get_pixel(36, 32), TRANSPARENT)
  let surf2 = Surface::new(64, 48)
  let scratch2 = Surface::new(64, 48)
  render_stage(surf2, scratch2, stage, camera, 0.0, outline_color)
  for i in 0..<surf.pixels.length() {
    assert_eq(surf.pixels[i], surf2.pixels[i])
  }
}

///|
test "outlined stack alias falls back without clearing the destination" {
  let separate = Surface::new(32, 32)
  assert_false(surface_alias(Surface::new(32, 32), separate))
  let surface = Surface::new(32, 32)
  surface.clear(rgb(255, 0, 0))
  let stack = SliceStack::new(5, 5, 3)
  for i in 0..<stack.data.length() {
    stack.data[i] = rgb(0, 255, 0)
  }
  assert_true(surface_alias(surface, surface))
  draw_stack_outlined(
    surface,
    surface,
    stack,
    16.0,
    16.0,
    0.0,
    0.75,
    1.0,
    2,
    0.0,
    0.0,
    rgb(26, 28, 44),
  )
  assert_eq(surface.get_pixel(0, 0), rgb(255, 0, 0))
  assert_eq(surface.get_pixel(11, 8), rgb(255, 0, 0))
  assert_eq(surface.get_pixel(16, 16), rgb(0, 255, 0))
}
