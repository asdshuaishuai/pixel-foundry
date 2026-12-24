///|
test "pxs showcase generators match every native kind across sequential frames" {
  let cases = [
    ("showcase_studio", ShowcaseStudio),
    ("showcase_gallery", ShowcaseGallery),
    ("showcase_orrery", ShowcaseOrrery),
    ("showcase_physics", ShowcasePhysics),
    ("showcase_atmosphere", ShowcaseAtmosphere),
    ("showcase_solar", ShowcaseSolar),
    ("showcase_city", ShowcaseCity),
    ("blackhole", ShowcaseBlackhole),
  ]
  for (op, kind) in cases {
    let fields = if op == "blackhole" {
      " mass=1 spin=0.6 seed=17 "
    } else {
      " "
    }
    let scene = generator_test_compile(
      "scene native 320x180 space=2d { generator " + op + " {" + fields + "} }",
    )
    let expected = Surface::new(320, 180)
    let context = ShowcaseRenderContext::new()
    for milliseconds in [0.0, 500.0, 1000.0, 1500.0, 2000.0] {
      let time = milliseconds / 1000.0
      dsl_render_scene(scene, time)
      showcase_render(
        expected,
        kind,
        ShowcaseParams::default(),
        time,
        context,
      )
      if !generator_test_pixels_equal(scene.surface.pixels, expected.pixels) {
        raise Failure(
          op +
          " differs at " +
          milliseconds.to_string() +
          "ms",
        )
      }
    }
  }
}

///|
test "pxs showcase blackhole keeps mass spin and seed controls" {
  let source =
    #|scene native_blackhole 320x180 space=2d {
    #|  params {
    #|    number mass = 1 min=0.4 max=1.8 step=0.05
    #|    number spin = 0.6 min=-1 max=1 step=0.05
    #|    number seed = 17 min=0 max=9999 step=1
    #|  }
    #|  generator blackhole { mass=mass spin=spin seed=seed }
    #|}
    #|
  let scene = generator_test_compile(source)
  dsl_render_scene(scene, 0.75)
  let baseline : Array[Int32] = []
  for pixel in scene.surface.pixels {
    baseline.push(pixel)
  }
  match scene.set_params([
    DslParamNumberUpdate("mass", 1.4),
    DslParamNumberUpdate("spin", -0.2),
    DslParamNumberUpdate("seed", 99.0),
  ]) {
    Ok(_) => ()
    Err(error) => raise Failure(error.text())
  }
  dsl_render_scene(scene, 0.75)
  assert_true(
    !generator_test_pixels_equal(
      FixedArray::from_array(baseline),
      scene.surface.pixels,
    ),
  )
  let changed : Array[Int32] = []
  for pixel in scene.surface.pixels {
    changed.push(pixel)
  }
  dsl_render_scene(scene, 0.75)
  assert_true(
    generator_test_pixels_equal(
      FixedArray::from_array(changed),
      scene.surface.pixels,
    ),
  )
}

///|
test "pxs showcase generator fields stay closed per kind" {
  assert_true(
    generator_test_parse_error(
      "scene s 320x180 space=2d { generator showcase_studio { mass=1 } }",
    ).contains("unknown field 'mass'"),
  )
  assert_true(
    generator_test_parse_error(
      "scene s 320x180 space=2d { generator showcase_city { script=nope } }",
    ).contains("unknown field 'script'"),
  )
}
