///|
fn generator_family_assert_pixels(
  actual : FixedArray[Int32],
  expected : FixedArray[Int32],
  label : String,
) -> Unit raise {
  if !generator_test_pixels_equal(actual, expected) {
    let mut index = 0
    while index < actual.length() && actual[index] == expected[index] {
      index += 1
    }
    raise Failure(
      label +
      " pixels differ from native reference at " +
      index.to_string() +
      ": " +
      actual[index].to_string() +
      " != " +
      expected[index].to_string(),
    )
  }
}

///|
test "pxs blackhole generator defaults match the native showcase canvas" {
  let scene = generator_test_compile(
    "scene blackhole 320x180 space=2d { generator blackhole { mass=1 spin=0.6 seed=17 } }",
  )
  dsl_render_scene(scene, 0.75)
  let expected = Surface::new(320, 180)
  blackhole_draw(expected, BlackholeParams::default(), 0.75)
  generator_family_assert_pixels(
    scene.surface.pixels,
    expected.pixels,
    "blackhole",
  )
}

///|
test "pxs creature stage generator matches native clip and style defaults" {
  let source =
    #|scene creature_stage 320x160 space=2d {
    #|  params {
    #|    enum species = traveler values=(traveler,fox,bird,koi,beetle,sapling,serpent,mirehopper,veilwing,gatekeeper)
    #|    enum clip = walk values=(idle,walk)
    #|    number yaw = 45 min=-180 max=180 step=1
    #|    number style = 5 min=0 max=7 step=1
    #|    number tones = 5 min=2 max=5 step=1
    #|  }
    #|  generator creature_lab { view=stage creature=species clip=clip yaw=yaw style=style tones=tones }
    #|}
    #|
  let scene = generator_test_compile(source)
  match scene.generator {
    Some(DslCompiledGeneratorCreature(generator)) => {
      let creature = creature_library()[0]
      assert_eq(dsl_generator_enum_name(generator.creature, 0.37, scene), "traveler")
      assert_eq(dsl_creature_clip_index(creature, generator.clip, 0.37, scene), 1)
      assert_eq(dsl_generator_int(generator.style, 0.37, scene), 5)
      assert_eq(dsl_generator_eval(generator.yaw, 0.37, scene), 45.0)
    }
    _ => assert_true(false)
  }
  dsl_render_scene(scene, 0.37)
  assert_eq(pf_creature_render_lab(0, 1, 5, 5, 785, 370.0), 1)
  assert_eq(g_creature_stage.clip_x, 0)
  assert_eq(g_creature_stage.clip_y, 0)
  assert_eq(g_creature_stage.clip_w, 320)
  assert_eq(g_creature_stage.clip_h, 160)
  let mut diff_count = 0
  let mut first_diff = -1
  let mut last_diff = -1
  for i in 0..<scene.surface.pixels.length() {
    if scene.surface.pixels[i] != g_creature_stage.pixels[i] {
      diff_count += 1
      if first_diff < 0 {
        first_diff = i
      }
      last_diff = i
    }
  }
  if diff_count > 0 {
    raise Failure(
      "creature stage diff count " +
      diff_count.to_string() +
      " first " +
      first_diff.to_string() +
      " last " +
      last_diff.to_string(),
    )
  }
}

///|
test "pxs creature action and effect generators match native cards" {
  let action_source =
    #|scene creature_action 320x170 space=2d {
    #|  generator creature_lab { view=action creature=traveler action=strike yaw=0 style=5 tones=5 status=1 status_intensity=1 }
    #|}
    #|
  let action = generator_test_compile(action_source)
  dsl_render_scene(action, 0.37)
  assert_eq(
    pf_creature_action_render_lab(0, 0, 5, 5, 0, 370.0, 1, 1000),
    1,
  )
  generator_family_assert_pixels(
    action.surface.pixels,
    g_creature_action.pixels,
    "creature action",
  )
  let effect = generator_test_compile(
    "scene creature_effect 320x170 space=2d { generator creature_lab { view=effect effect=lightning seed=17 } }",
  )
  dsl_render_scene(effect, 0.37)
  assert_eq(pf_creature_effect_render_lab(4, 370.0, 17), 1)
  generator_family_assert_pixels(
    effect.surface.pixels,
    g_creature_effect.pixels,
    "creature effect",
  )
}

///|
test "pxs vfx inspector generator matches the native inspector card" {
  let scene = generator_test_compile(
    "scene vfx_inspector 480x300 space=2d { generator vfx_inspector { effect=233 seed=17 } }",
  )
  dsl_render_scene(scene, 0.37)
  assert_eq(pf_vfx_render_lab(233, 370.0, 17), 1)
  generator_family_assert_pixels(
    scene.surface.pixels,
    g_vfx_stage.pixels,
    "vfx inspector",
  )
}

///|
fn generator_family_native_gallery_ids(category : String) -> Int32 {
  let ids = pf_vfx_gallery_ids()
  let mut count = 0
  for effect in vfx_library() {
    if category == "all" || effect.category == category {
      ids[count] = effect.id
      count += 1
    }
  }
  count
}

///|
test "pxs vfx gallery clarity zero matches native 1x cards" {
  let scene = generator_test_compile(
    "scene vfx_gallery 960x540 space=2d { generator vfx_gallery { category=critters page=0 selected=233 seed=17 clarity=0 } }",
  )
  dsl_render_scene(scene, 0.37)
  let count = generator_family_native_gallery_ids("critters")
  ignore(pf_vfx_set_clarity(0))
  assert_eq(pf_vfx_render_gallery(count, 233, 370.0, 17), 1)
  for y in 0..<540 {
    for x in 0..<960 {
      assert_eq(
        scene.surface.get_pixel(x, y),
        g_vfx_gallery.get_pixel(x, y),
      )
    }
  }
  ignore(pf_vfx_set_clarity(0))
}

///|
test "pxs vfx gallery clarity one matches native 2x visible rows" {
  let scene = generator_test_compile(
    "scene vfx_gallery 960x540 space=2d { generator vfx_gallery { category=critters page=0 selected=233 seed=17 clarity=1 } }",
  )
  dsl_render_scene(scene, 0.37)
  assert_eq(scene.height, 840)
  assert_eq(scene.surface.pixels.length(), 960 * 840)
  let count = generator_family_native_gallery_ids("critters")
  ignore(pf_vfx_set_clarity(1))
  assert_eq(pf_vfx_render_gallery(count, 233, 370.0, 17), 1)
  for y in 0..<840 {
    for x in 0..<960 {
      assert_eq(
        scene.surface.get_pixel(x, y),
        g_vfx_gallery.get_pixel(x, y),
      )
    }
  }
  ignore(pf_vfx_set_clarity(0))
}
