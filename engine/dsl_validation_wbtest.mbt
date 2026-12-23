///|
test "dsl validation: shape allocation and backdrop limits" {
  let huge_shape =
    #|palette p { k #1a1c2c }
    #|model big {
    #|  sphere size=257 slices=65 colors=(k,k,k,k)
    #|}
    #|scene s 16x12 space=3d {
    #|  backdrop gradient from=k to=k
    #|}
    #|
  match dsl_compile_source(huge_shape, 0, 0) {
    Err(e) => assert_true(e.text().contains("dimensions too large"))
    Ok(_) => assert_true(false)
  }
  let mut slice_layers = ""
  for _ in 0..<65 {
    slice_layers += "dot "
  }
  let huge_slices = "palette p { k #1a1c2c }\n" +
    "sprite dot palette=p { \"k\" }\n" +
    "model big { slices " +
    slice_layers +
    "}\n" +
    "scene s 16x12 space=3d { backdrop gradient from=k to=k }\n"
  match dsl_compile_source(huge_slices, 0, 0) {
    Err(e) => assert_true(e.text().contains("dimensions too large"))
    Ok(_) => assert_true(false)
  }
  let mut wide_row = ""
  for _ in 0..<257 {
    wide_row += "k"
  }
  let huge_carve = "palette p { k #1a1c2c }\n" +
    "sprite top palette=p { \"" +
    wide_row +
    "\" }\n" +
    "sprite side palette=p { \"k\" }\n" +
    "sprite front palette=p { \"" +
    wide_row +
    "\" }\n" +
    "sprite back palette=p { \"" +
    wide_row +
    "\" }\n" +
    "model big { carve top=top side=side front=front back=back }\n" +
    "scene s 16x12 space=3d { backdrop gradient from=k to=k }\n"
  match dsl_compile_source(huge_carve, 0, 0) {
    Err(e) => assert_true(e.text().contains("dimensions too large"))
    Ok(_) => assert_true(false)
  }
  let bad_color =
    #|scene s 16x12 space=2d {
    #|  backdrop gradient from=missing to=missing
    #|}
    #|
  match dsl_compile_source(bad_color, 0, 0) {
    Err(e) => assert_true(e.text().contains("unknown colour 'missing'"))
    Ok(_) => assert_true(false)
  }
  let bad_halo =
    #|palette p { k #1a1c2c }
    #|scene s 16x12 space=2d {
    #|  backdrop gradient from=k to=k
    #|  particle dust {
    #|    count=1
    #|    seed=1
    #|    life=1
    #|    size=1
    #|    halo=65
    #|    color=k
    #|  }
    #|}
    #|
  match dsl_compile_source(bad_halo, 0, 0) {
    Err(e) => assert_true(e.text().contains("particle halo must be 0..64"))
    Ok(_) => assert_true(false)
  }
}

///|
test "dsl expressions: arity, identifier and nesting diagnostics" {
  match dsl_parse_expr("sin(1,2)") {
    Err(message) => assert_true(message.contains("expects 1 argument"))
    Ok(_) => assert_true(false)
  }
  match dsl_parse_expr("clamp(1,2)") {
    Err(message) => assert_true(message.contains("expects 3 argument"))
    Ok(_) => assert_true(false)
  }
  match dsl_parse_expr("a_b + 1") {
    Err(message) => assert_true(message.contains("unknown variable 'a_b'"))
    Ok(_) => assert_true(false)
  }
  let mut nested = ""
  for _ in 0..<130 {
    nested += "("
  }
  nested += "1"
  for _ in 0..<130 {
    nested += ")"
  }
  match dsl_parse_expr(nested) {
    Err(message) => assert_true(message.contains("nesting exceeds 128"))
    Ok(_) => assert_true(false)
  }
  let mut chain = "1"
  for _ in 0..<160 {
    chain += "+1"
  }
  match dsl_parse_expr(chain) {
    Err(message) => assert_true(message.contains("nesting exceeds 128"))
    Ok(_) => assert_true(false)
  }
  let mut unary = ""
  for _ in 0..<160 {
    unary += "-"
  }
  unary += "1"
  match dsl_parse_expr(unary) {
    Err(message) => assert_true(message.contains("nesting exceeds 128"))
    Ok(_) => assert_true(false)
  }
  let long_unary = StringBuilder()
  for _ in 0..<4096 {
    long_unary.write_char('-')
  }
  long_unary.write_char('1')
  match dsl_parse_expr(long_unary.to_string()) {
    Err(message) => assert_true(message.contains("nesting exceeds 128"))
    Ok(_) => assert_true(false)
  }
}

///|
test "dsl lexer: oversized dimension literals do not wrap" {
  match dsl_parse("scene bad 999999999999x2 space=2d {\n}\n") {
    Err(e) => assert_true(e.text().contains("dimension value is too large"))
    Ok(_) => assert_true(false)
  }
}

///|
test "dsl validation: duplicate declarations and entities are rejected" {
  let duplicate_model =
    #|palette p { k #1a1c2c }
    #|model orb { sphere size=3 slices=3 colors=(k,k,k,k) }
    #|model orb { sphere size=3 slices=3 colors=(k,k,k,k) }
    #|scene s 16x12 space=3d {
    #|  backdrop gradient from=k to=k
    #|}
    #|
  match dsl_compile_source(duplicate_model, 0, 0) {
    Err(e) => assert_true(e.text().contains("duplicate model 'orb'"))
    Ok(_) => assert_true(false)
  }
  let duplicate_physics =
    #|scene s 16x12 space=3d {
    #|  physics { gravity=1 }
    #|  physics { gravity=2 }
    #|}
    #|
  match dsl_parse(duplicate_physics) {
    Err(e) => assert_true(e.text().contains("duplicate physics block"))
    Ok(_) => assert_true(false)
  }
  let duplicate_effect =
    #|scene s 16x12 space=2d {
    #|  effect { vignette=10 }
    #|  effect { vignette=20 }
    #|}
    #|
  match dsl_parse(duplicate_effect) {
    Err(e) => assert_true(e.text().contains("duplicate effect block"))
    Ok(_) => assert_true(false)
  }
  let duplicate_entity =
    #|palette p { k #1a1c2c }
    #|sprite dot palette=p { "k" }
    #|scene s 16x12 space=2d {
    #|  entity same sprite=dot at=(1,1)
    #|  entity same sprite=dot at=(2,2)
    #|}
    #|
  match dsl_compile_source(duplicate_entity, 0, 0) {
    Err(e) => assert_true(e.text().contains("duplicate entity 'same'"))
    Ok(_) => assert_true(false)
  }
}

///|
fn dsl_test_store_source(source : String) -> Int32 {
  let chars = source.to_array()
  for i in 0..<chars.length() {
    g_dsl_input[i] = chars[i].to_int().to_byte()
  }
  chars.length()
}

///|
fn dsl_test_error_text() -> String {
  dsl_bytes_to_string(g_dsl_error_buf, g_dsl_error_len[0])
}

///|
test "dsl sdk: resident scene and library budgets are released on destroy" {
  let before = g_dsl_resident_bytes[0]
  let scene_source =
    #|scene sdk_budget 16x12 space=2d {
    #|  backdrop gradient from=#1a1c2c to=#29346f
    #|}
    #|
  let scene_len = dsl_test_store_source(scene_source)
  let scene_handle = pf_dsl_load(scene_len, 0, 0)
  assert_true(scene_handle > 0)
  let scene_bytes = match g_dsl_scenes.lookup(scene_handle) {
    Some(scene) => scene.alloc_bytes
    None => 0L
  }
  assert_true(scene_bytes > 0L)
  assert_eq(g_dsl_resident_bytes[0], before + scene_bytes)
  assert_eq(pf_dsl_destroy(scene_handle), 1)
  assert_eq(g_dsl_resident_bytes[0], before)
  assert_eq(pf_dsl_destroy(scene_handle), 0)

  let library_source =
    #|library sdk_budget_lib
    #|palette p { k #1a1c2c }
    #|model orb { sphere size=3 slices=3 colors=(k,k,k,k) }
    #|
  let library_len = dsl_test_store_source(library_source)
  let library_handle = pf_dsl_library_load(library_len)
  assert_true(library_handle > 0)
  let library_bytes = match g_dsl_libraries.lookup(library_handle) {
    Some(library) => library.alloc_bytes()
    None => 0L
  }
  assert_true(library_bytes > 0L)
  assert_eq(g_dsl_resident_bytes[0], before + library_bytes)
  assert_eq(pf_dsl_library_destroy(library_handle), 1)
  assert_eq(g_dsl_resident_bytes[0], before)

  let saved = g_dsl_resident_bytes[0]
  g_dsl_resident_bytes[0] = DSL_ALLOC_BUDGET_BYTES - 1L
  match dsl_compile_source(scene_source, 0, 0) {
    Ok(scene) => {
      let rejected = dsl_register_scene(scene)
      let message = dsl_test_error_text()
      g_dsl_resident_bytes[0] = saved
      assert_eq(rejected, 0)
      assert_true(message.contains("resident .pxs allocation budget exceeded"))
      assert_eq(g_dsl_resident_bytes[0], saved)
    }
    Err(e) => {
      g_dsl_resident_bytes[0] = saved
      assert_true(false)
      ignore(e)
    }
  }
}

///|
test "dsl sdk: parsed document cache is bounded and failures restore diagnostics" {
  g_dsl_parse_cache.clear()
  g_dsl_parse_cache_bytes[0] = 0L
  let bad =
    #|scene bad 8x8 space=2d {
    #|  bogus
    #|}
    #|
  let bad_len = dsl_test_store_source(bad)
  assert_eq(pf_dsl_scene_count(bad_len), 0)
  let first_error = dsl_test_error_text()
  assert_true(first_error.length() > 0)
  assert_eq(g_dsl_parse_cache.length(), 1)
  dsl_clear_error()
  assert_eq(pf_dsl_scene_count(bad_len), 0)
  assert_eq(dsl_test_error_text(), first_error)
  assert_eq(g_dsl_parse_cache.length(), 1)

  let good =
    #|scene cached 8x8 space=2d {
    #|  backdrop gradient from=#1a1c2c to=#29346f
    #|}
    #|
  let good_len = dsl_test_store_source(good)
  assert_eq(pf_dsl_scene_count(good_len), 1)
  assert_eq(g_dsl_parse_cache.length(), 2)
  let before = g_dsl_resident_bytes[0]
  let first = pf_dsl_load(good_len, 0, 0)
  let second = pf_dsl_load(good_len, 0, 0)
  assert_true(first > 0 && second > 0 && first != second)
  assert_eq(g_dsl_parse_cache.length(), 2)
  match (g_dsl_scenes.lookup(first), g_dsl_scenes.lookup(second)) {
    (Some(a), Some(b)) => {
      a.surface.pixels[0] = rgb(255, 0, 0)
      assert_true(b.surface.pixels[0] != rgb(255, 0, 0))
    }
    _ => assert_true(false)
  }
  assert_eq(pf_dsl_destroy(first), 1)
  assert_eq(pf_dsl_destroy(second), 1)
  assert_eq(g_dsl_resident_bytes[0], before)

  for i in 0..<(DSL_PARSE_CACHE_CAP + 4) {
    let source = "scene cache_" +
      i.to_string() +
      " 1x1 space=2d { backdrop gradient from=#000000 to=#000000 }\n"
    let len = dsl_test_store_source(source)
    ignore(dsl_parse_cached(source, len))
    assert_true(g_dsl_parse_cache.length() <= DSL_PARSE_CACHE_CAP)
    assert_true(g_dsl_parse_cache_bytes[0] <= DSL_PARSE_CACHE_BYTES)
  }
  assert_eq(g_dsl_parse_cache.length(), DSL_PARSE_CACHE_CAP)
  g_dsl_parse_cache.clear()
  g_dsl_parse_cache_bytes[0] = 0L
}
