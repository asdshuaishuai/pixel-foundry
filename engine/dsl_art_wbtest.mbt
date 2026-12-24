///|
let art_test_decl : String =
  #|art sand_ruins {
  #|  field = sand_ruins
  #|  material = sand_ruins
  #|  palette = sand_ruins
  #|  ramp = sand_ruins
  #|  animation = traveler
  #|  dither = light_bayer4
  #|  output = indexed
  #|}
  #|

///|
fn art_test_compile(source : String) -> DslScene raise {
  match dsl_compile_source(source, 0, 0) {
    Ok(scene) => scene
    Err(error) => raise Failure(error.text())
  }
}

///|
fn art_test_error(source : String) -> String {
  match dsl_compile_source(source, 0, 0) {
    Ok(_) => ""
    Err(error) => error.text()
  }
}

///|
fn art_test_hash_rgba(values : FixedArray[Int32]) -> Int32 {
  let mut hash = 0x811C9DC5
  for value in values {
    for shift in 0..<4 {
      hash = (hash ^ ((value >> (shift * 8)) & 255)) * 16777619
    }
  }
  hash
}

///|
fn art_test_hash_bytes(values : FixedArray[Byte]) -> Int32 {
  let mut hash = 0x811C9DC5
  for value in values {
    hash = (hash ^ value.to_int()) * 16777619
  }
  hash
}

///|
fn art_test_assert_oracle(
  scene : DslScene,
  native : IndexedArtFrame,
) -> Unit raise {
  let output = scene.indexed_output.unwrap()
  assert_eq(output.palette.length(), native.palette.length())
  for i in 0..<output.palette.length() {
    assert_eq(output.palette.color(i), native.palette.color(i))
  }
  for y in 0..<scene.height {
    let source_y = y * INDEXED_ART_HEIGHT / scene.height
    for x in 0..<scene.width {
      let source_x = x * INDEXED_ART_WIDTH / scene.width
      let source_offset = source_y * INDEXED_ART_WIDTH + source_x
      assert_eq(scene.surface.get_pixel(x, y), native.rgba[source_offset])
      assert_eq(output.frame.get_index(x, y), native.indices[source_offset].to_int())
    }
  }
}

///|
test "art DSL parses closed typed stages and entity options" {
  let source = art_test_decl +
    (#|scene parsed 256x224 space=2d profile=indexed color_budget=16 quantization=palette {
    #|  params {
    #|    number variant = 14 min=0 max=15 step=1
    #|    number seed = 1337 min=0 max=9999 step=1
    #|  }
    #|  entity hero art=sand_ruins at=(0,0) size=(256,224) profile=16 variant=variant seed=seed
    #|}
    #|
  )
  let doc = dsl_parse(source).unwrap()
  assert_eq(doc.arts.length(), 1)
  assert_eq(doc.arts[0].name, "sand_ruins")
  match doc.arts[0].field {
    ArtFieldSandRuins => ()
  }
  match doc.arts[0].animation {
    ArtAnimationTraveler => ()
  }
  let entity = doc.scenes[0].entities[0]
  assert_eq(entity.art, "sand_ruins")
  match entity.art_variant {
    DslVar("variant") => ()
    _ => assert_true(false)
  }
  match entity.art_seed {
    DslVar("seed") => ()
    _ => assert_true(false)
  }
}

///|
test "art DSL rejects unknown duplicate and missing stages" {
  let prefix =
    #|art bad {
    #|  field=sand_ruins
    #|  material=sand_ruins
    #|  palette=sand_ruins
    #|  ramp=sand_ruins
    #|  animation=traveler
    #|  dither=light_bayer4
    #|
  let unknown = prefix + "  output=rgba\n}\n"
  assert_true(art_test_error(unknown).contains("unknown art output stage 'rgba'"))
  let duplicate = prefix + "  output=indexed\n  output=indexed\n}\n"
  assert_true(art_test_error(duplicate).contains("duplicate art stage 'output'"))
  let missing = prefix + "}\n"
  assert_true(art_test_error(missing).contains("requires stage 'output'"))
  let extra = art_test_decl.replace(
    old="output = indexed",
    new="output = indexed\n  callback = nope",
  )
  assert_true(art_test_error(extra).contains("unknown art stage 'callback'"))
}

///|
test "art DSL validates 2d entities and the sole palette supplier" {
  let cases = [
    (
      "scene bad 2x2 space=3d profile=indexed color_budget=16 { entity e art=sand_ruins }",
      "art entities require a 2d scene",
    ),
    (
      "scene bad 2x2 space=2d profile=indexed color_budget=16 { entity e art=sand_ruins sprite=missing }",
      "art entity cannot also specify",
    ),
    (
      "scene bad 2x2 space=2d profile=indexed color_budget=16 { entity e art=missing }",
      "unknown art 'missing'",
    ),
    (
      "palette p { a #000000 }\nscene bad 2x2 space=2d profile=indexed palette=p color_budget=16 { entity e art=sand_ruins }",
      "art entities supply the scene palette",
    ),
    (
      "scene bad 2x2 space=2d quantization=none { entity e art=sand_ruins }",
      "requires palette quantization",
    ),
    (
      "scene bad 2x2 space=2d profile=indexed color_budget=16 { entity e art=sand_ruins profile=8 }",
      "art profile must be 16, 32 or 64",
    ),
    (
      "scene bad 2x2 space=2d profile=indexed color_budget=16 { entity e art=sand_ruins profile=32 }",
      "art palette exceeds color_budget 16",
    ),
    (
      "scene bad 2x2 space=2d profile=indexed color_budget=16 { entity e art=sand_ruins size=(0,2) }",
      "art width must be 1..2048",
    ),
    (
      "scene bad 2x2 space=2d { entity e sprite=missing size=(1,1) }",
      "require an art entity",
    ),
    (
      "scene bad 32x28 space=2d profile=indexed color_budget=16 { entity a art=sand_ruins profile=16 variant=0\n entity b art=sand_ruins profile=16 variant=1 }",
      "must share a palette",
    ),
  ]
  for (scene_source, message) in cases {
    let error = art_test_error(art_test_decl + scene_source)
    if !error.contains(message) {
      raise Failure(message + " | " + error)
    }
  }
}

///|
test "art entity fitted blit preserves nearest-neighbour RGBA and indices" {
  let source = art_test_decl +
    (#|scene placed 40x36 space=2d profile=indexed color_budget=16 quantization=palette {
    #|  entity hero art=sand_ruins at=(3,2) size=(32,28) profile=16 variant=6 seed=1337
    #|}
    #|
  )
  let scene = art_test_compile(source)
  dsl_render_scene(scene, 0.0)
  assert_eq(scene.render_error, "")
  let native = render_indexed_art_at(0, 6, 0.0, 1337).unwrap()
  let output = scene.indexed_output.unwrap()
  for y in 2..<30 {
    let source_y = (y - 2) * INDEXED_ART_HEIGHT / 28
    for x in 3..<35 {
      let source_x = (x - 3) * INDEXED_ART_WIDTH / 32
      let source_offset = source_y * INDEXED_ART_WIDTH + source_x
      assert_eq(scene.surface.get_pixel(x, y), native.rgba[source_offset])
      assert_eq(output.frame.get_index(x, y), native.indices[source_offset].to_int())
    }
  }
}

///|
test "art previews match the raw oracle exactly at every palette capacity" {
  for (budget, profile) in [(16, 0), (32, 1), (64, 2)] {
    for variant in [14, 15] {
      let source = art_test_decl +
        "scene preview 128x112 space=2d profile=indexed color_budget=" +
        budget.to_string() +
        " quantization=palette_bayer4 { entity hero art=sand_ruins at=(0,0) size=(128,112) profile=" +
        budget.to_string() +
        " variant=" +
        variant.to_string() +
        " seed=1337 }"
      let scene = art_test_compile(source)
      dsl_render_scene(scene, 0.75)
      assert_eq(scene.render_error, "")
      art_test_assert_oracle(
        scene,
        render_indexed_art_at(profile, variant, 750.0, 1337).unwrap(),
      )
    }
  }
}

///|
test "art animation uses absolute twelve fps seeks and replays backwards" {
  let source = art_test_decl +
    (#|scene animated 64x56 space=2d profile=indexed color_budget=32 quantization=palette {
    #|  entity hero art=sand_ruins at=(0,0) size=(64,56) profile=32 variant=14 seed=1337
    #|}
    #|
  )
  let scene = art_test_compile(source)
  dsl_render_scene(scene, 0.75)
  let replay_rgba = art_test_hash_rgba(scene.surface.pixels)
  let replay_indices = art_test_hash_bytes(scene.indexed_output.unwrap().frame.pixels)
  for time_ms in [700.0, 84.0, 1250.0, 750.0] {
    dsl_render_scene(scene, time_ms / 1000.0)
    assert_eq(scene.render_error, "")
    art_test_assert_oracle(
      scene,
      render_indexed_art_at(1, 14, time_ms, 1337).unwrap(),
    )
    if time_ms == 750.0 {
      assert_eq(art_test_hash_rgba(scene.surface.pixels), replay_rgba)
      assert_eq(
        art_test_hash_bytes(scene.indexed_output.unwrap().frame.pixels),
        replay_indices,
      )
    }
  }
  dsl_render_scene(scene, 0.084)
  let tick_one_rgba = art_test_hash_rgba(scene.surface.pixels)
  let tick_one_indices = art_test_hash_bytes(scene.indexed_output.unwrap().frame.pixels)
  dsl_render_scene(scene, 0.099)
  assert_eq(art_test_hash_rgba(scene.surface.pixels), tick_one_rgba)
  assert_eq(
    art_test_hash_bytes(scene.indexed_output.unwrap().frame.pixels),
    tick_one_indices,
  )
  dsl_render_scene(scene, 0.0)
  let cycle_rgba = art_test_hash_rgba(scene.surface.pixels)
  let cycle_indices = art_test_hash_bytes(scene.indexed_output.unwrap().frame.pixels)
  dsl_render_scene(scene, 24.0)
  assert_eq(art_test_hash_rgba(scene.surface.pixels), cycle_rgba)
  assert_eq(
    art_test_hash_bytes(scene.indexed_output.unwrap().frame.pixels),
    cycle_indices,
  )
}

///|
test "multiple art entities share a palette or fail clearly at render time" {
  let source = art_test_decl +
    (#|scene shared 32x28 space=2d profile=indexed color_budget=16 quantization=palette {
    #|  params {
    #|    number left = 0 min=0 max=15 step=1
    #|    number right = 0 min=0 max=15 step=1
    #|  }
    #|  entity a art=sand_ruins at=(0,0) size=(32,28) profile=16 variant=left
    #|  entity b art=sand_ruins at=(0,0) size=(32,28) profile=16 variant=right
    #|}
    #|
  )
  let scene = art_test_compile(source)
  dsl_render_scene(scene, 0.0)
  assert_eq(scene.render_error, "")
  assert_eq(scene.indexed_output.unwrap().palette.length(), 16)
  scene.params.set_number(1, 1.0).unwrap()
  dsl_render_scene(scene, 0.0)
  assert_true(scene.render_error.contains("must share a palette"))
  assert_true(scene.indexed_output is None)
}

///|
test "art assets are importable from compiled libraries" {
  let library = dsl_compile_library("library art_lib\n" + art_test_decl).unwrap()
  let source =
    #|import art_lib
    #|scene imported 32x28 space=2d profile=indexed color_budget=16 quantization=palette {
    #|  entity hero art=sand_ruins at=(0,0) size=(32,28) profile=16 variant=6
    #|}
    #|
  let scene = match dsl_compile_source_with_library(source, library, 0, 0) {
    Ok(scene) => scene
    Err(error) => raise Failure(error.text())
  }
  dsl_render_scene(scene, 0.0)
  assert_eq(scene.render_error, "")
  assert_eq(scene.indexed_output.unwrap().palette.length(), 16)
}
