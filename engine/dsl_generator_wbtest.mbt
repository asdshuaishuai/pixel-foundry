///|
fn generator_test_compile(source : String) -> DslScene raise {
  match dsl_compile_source(source, 0, 0) {
    Ok(scene) => scene
    Err(errors) => raise Failure(errors.text())
  }
}

///|
fn generator_test_parse_error(source : String) -> String {
  match dsl_parse(source) {
    Err(error) => error.message
    Ok(_) => ""
  }
}

///|
fn generator_test_compile_error(source : String) -> String {
  match dsl_compile_source(source, 0, 0) {
    Err(errors) => errors.text()
    Ok(_) => ""
  }
}

///|
fn generator_test_pixels_equal(
  left : FixedArray[Int32],
  right : FixedArray[Int32],
) -> Bool {
  if left.length() != right.length() {
    return false
  }
  for i in 0..<left.length() {
    if left[i] != right[i] {
      return false
    }
  }
  true
}

///|
fn generator_test_store_source(source : String) -> Int32 {
  let chars = source.to_array()
  for i in 0..<chars.length() {
    g_dsl_input[i] = chars[i].to_int().to_byte()
  }
  chars.length()
}

///|
test "pxs generator parser accepts every closed labs op and rejects unknown fields" {
  let ops = [
    "turntable", "slice_lab", "sprite_tokens", "four_view_forge", "rig_lab",
    "palette_blend", "pattern_lab", "snapshot_lab", "timeline_lab",
    "math_graphics", "field_kit", "warp_graph", "curve_core", "sdf_atlas",
    "slice_pbr", "transmittance", "fourier_contour", "grammar_turtle",
    "grid_laplacian", "projective_geometry", "fractal_flames", "pixel_hq",
  ]
  for op in ops {
    let source = "scene s 320x132 space=2d { generator " +
      op +
      " { seed=17 speed=1 } }"
    match dsl_parse(source) {
      Ok(document) => assert_eq(document.scenes[0].generator.unwrap().op, op)
      Err(error) => raise Failure(error.text())
    }
    ignore(generator_test_compile(source))
  }
  assert_true(
    generator_test_parse_error(
      "scene s 8x8 space=2d { generator mystery { seed=17 speed=1 } }",
    ).contains("unknown generator operation"),
  )
  assert_true(
    generator_test_parse_error(
      "scene s 8x8 space=2d { generator turntable { seed=17 speed=1 nope=2 } }",
    ).contains("unknown field 'nope'"),
  )
  assert_true(
    generator_test_parse_error(
      "scene s 8x8 space=2d { generator turntable { seed=17 seed=18 speed=1 } }",
    ).contains("duplicate field 'seed'"),
  )
  assert_true(
    generator_test_parse_error(
      "scene s 8x8 space=2d { generator turntable { seed=17 speed=1 }\ngenerator turntable { seed=17 speed=1 } }",
    ).contains("duplicate generator block"),
  )
}

///|
test "pxs generator compiler enforces required and view-specific fields" {
  assert_true(
    generator_test_compile_error(
      "scene s 8x8 space=2d { generator turntable { seed=17 } }",
    ).contains("requires field 'speed'"),
  )
  assert_true(
    generator_test_compile_error(
      "scene s 320x160 space=2d { generator creature_lab { view=stage creature=traveler clip=walk yaw=0 style=5 tones=5 action=strike } }",
    ).contains("not valid for this generator view"),
  )
  assert_true(
    generator_test_compile_error(
      "scene s 320x170 space=2d { generator creature_lab { view=effect effect=nope seed=17 } }",
    ).contains("unknown enum value or parameter 'nope'"),
  )
  assert_true(
    generator_test_compile_error(
      "scene s 8x8 space=2d { generator turntable { seed=missing speed=1 } }",
    ).contains("unknown variable 'missing'"),
  )
}

///|
test "pxs generator numeric fields use the live scene parameter environment" {
  let source =
    #|scene labs 320x180 space=2d {
    #|  params {
    #|    number seed = 17 min=0 max=9999 step=1
    #|    number speed = 1 min=0.1 max=3 step=0.1
    #|  }
    #|  generator math_graphics { seed=seed speed=speed }
    #|}
    #|
  let scene = generator_test_compile(source)
  match scene.set_params([
    DslParamNumberUpdate("seed", 23.0),
    DslParamNumberUpdate("speed", 1.5),
  ]) {
    Ok(_) => ()
    Err(error) => raise Failure(error.text())
  }
  dsl_render_scene(scene, 0.75)
  let expected = Surface::new(320, 180)
  labs_render(
    expected,
    LabMath,
    LabParams::new(1.5, 0.006),
    0.75,
    LabRenderContext::new(),
  )
  assert_true(generator_test_pixels_equal(scene.surface.pixels, expected.pixels))
}

///|
test "pxs timeline generator mirrors native clamped advances and backward reset" {
  let source =
    #|scene timeline 320x132 space=2d {
    #|  generator timeline_lab { seed=17 speed=1 }
    #|}
    #|
  let scene = generator_test_compile(source)
  let expected = Surface::new(320, 132)
  let native_context = LabRenderContext::new()
  for time in [0.0, 0.5, 1.0, 1.5, 2.0] {
    dsl_render_scene(scene, time)
    labs_render(
      expected,
      LabTimeline,
      LabParams::default(),
      time,
      native_context,
    )
    assert_true(generator_test_pixels_equal(scene.surface.pixels, expected.pixels))
  }
  // A rewind starts a fresh native context; the following forward sequence must
  // replay exactly with LabTimelineState's native 0.05s delta clamp.
  dsl_render_scene(scene, 0.0)
  let replay_context = LabRenderContext::new()
  for time in [0.0, 0.5, 1.0] {
    dsl_render_scene(scene, time)
    labs_render(
      expected,
      LabTimeline,
      LabParams::default(),
      time,
      replay_context,
    )
    assert_true(generator_test_pixels_equal(scene.surface.pixels, expected.pixels))
  }
}

///|
test "pxs art entity packs exact palette indices after canonical downsampling" {
  let source =
    #|art sand_ruins {
    #|  field=sand_ruins
    #|  material=sand_ruins
    #|  palette=sand_ruins
    #|  ramp=sand_ruins
    #|  animation=traveler
    #|  dither=light_bayer4
    #|  output=indexed
    #|}
    #|scene art 32x28 space=2d profile=indexed color_budget=16 quantization=palette_bayer4 {
    #|  entity hero art=sand_ruins at=(0,0) size=(32,28) profile=16 variant=14 seed=1337
    #|}
    #|
  let scene = generator_test_compile(source)
  dsl_render_scene(scene, 0.0)
  match scene.indexed_output {
    Some(output) => {
      assert_eq(output.palette.length(), 16)
      assert_eq(output.frame.byte_length(), output.frame.row_bytes * scene.height)
      assert_true(output.lint.off_palette_pixels == 0)
      for pixel in scene.surface.pixels {
        let mut found = false
        for i in 0..<output.palette.length() {
          if output.palette.color(i) == pixel {
            found = true
          }
        }
        assert_true(found)
      }
    }
    None => assert_true(false)
  }
  let frame = render_indexed_art_at(0, 14, 0.0, 1337).unwrap()
  for y in 0..<scene.height {
    for x in 0..<scene.width {
      assert_eq(
        scene.surface.get_pixel(x, y),
        frame.rgba[(y * INDEXED_ART_HEIGHT / scene.height) * INDEXED_ART_WIDTH + x * INDEXED_ART_WIDTH / scene.width],
      )
    }
  }
  let len = generator_test_store_source(source)
  let handle = pf_dsl_load(len, 0, 0)
  assert_true(handle > 0)
  assert_eq(pf_dsl_render(handle, 0.0), 1)
  assert_eq(pf_dsl_palette_count(handle), 16)
  assert_true(pf_dsl_indices(handle).length() > 0)
  assert_true(pf_dsl_unique_colors(handle) <= 16)
  assert_eq(pf_dsl_destroy(handle), 1)
}

///|
test "pxs compiled scene name FFI returns declared metadata" {
  let source = "scene named_generator 16x16 space=2d { generator pixel_hq { seed=17 speed=1 } }"
  let handle = pf_dsl_load(generator_test_store_source(source), 0, 0)
  assert_true(handle > 0)
  let name = dsl_bytes_to_string(
    pf_dsl_name_ptr(handle),
    pf_dsl_name_len(handle),
  )
  assert_eq(name, "named_generator")
  assert_eq(pf_dsl_destroy(handle), 1)
  assert_eq(pf_dsl_name_len(handle), 0)
}

///|
test "pxs vfx gallery clarity resizes the public framebuffer contract" {
  let source =
    #|scene vfx_gallery 960x540 space=2d {
    #|  params { number clarity = 0 min=0 max=1 step=1 }
    #|  generator vfx_gallery { category=critters page=0 selected=233 seed=17 clarity=clarity }
    #|}
    #|
  let handle = pf_dsl_load(generator_test_store_source(source), 0, 0)
  assert_true(handle > 0)
  assert_eq(pf_dsl_render(handle, 0.0), 1)
  assert_eq(pf_dsl_height(handle), 540)
  assert_eq(pf_dsl_set_param_number(handle, 0, 1.0), 1)
  assert_eq(pf_dsl_render(handle, 0.0), 1)
  assert_eq(pf_dsl_size(handle), 960)
  assert_eq(pf_dsl_height(handle), 840)
  assert_eq(pf_dsl_pixels(handle).length(), 960 * 840)
  assert_eq(pf_dsl_set_param_number(handle, 0, 0.0), 1)
  assert_eq(pf_dsl_render(handle, 0.0), 1)
  assert_eq(pf_dsl_height(handle), 540)
  assert_eq(pf_dsl_pixels(handle).length(), 960 * 540)
  assert_eq(pf_dsl_destroy(handle), 1)
}
