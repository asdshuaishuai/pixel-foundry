///|
fn params_test_parse(source : String) -> DslDocument {
  match dsl_parse(source) {
    Ok(document) => document
    Err(error) => abort(error.text())
  }
}

///|
fn params_test_compile(source : String) -> DslScene {
  match dsl_compile_source(source, 0, 0) {
    Ok(scene) => scene
    Err(errors) => abort(errors.text())
  }
}

///|
fn params_test_parse_error(source : String, expected : String) -> Unit {
  match dsl_parse(source) {
    Err(error) =>
      if error.message.contains(expected) {
        ()
      } else {
        abort(
          "source: " +
          source +
          "\nexpected '" +
          expected +
          "', got '" +
          error.message +
          "'",
        )
      }
    Ok(_) => abort("expected parse error containing '" + expected + "'")
  }
}

///|
fn params_test_pixels_equal(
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
test "pxs params: schema parsing, defaults, metadata and diagnostics" {
  let source =
    #|scene demo 32x24 space=2d {
    #|  params {
    #|    number base = 10
    #|    number yaw = "base * 2" min=-180 max=180 step=1
    #|    enum creature = traveler values=(traveler,fox,bird)
    #|    bool outlined = true
    #|  }
    #|}
    #|
  let scene = params_test_parse(source).scenes[0]
  assert_eq(scene.params.length(), 4)
  let yaw = scene.params[1]
  assert_eq(yaw.name, "yaw")
  assert_eq(yaw.param_type.code(), DSL_PARAM_NUMBER)
  assert_eq(yaw.line, 4)
  assert_true(yaw.col > 0)
  assert_eq(yaw.default_value.number(), 20.0)
  assert_true(yaw.default_expr is Some(_))
  assert_eq(yaw.min.unwrap_or(0.0), -180.0)
  assert_eq(yaw.max.unwrap_or(0.0), 180.0)
  assert_eq(yaw.step.unwrap_or(0.0), 1.0)
  let creature = scene.params[2]
  assert_eq(creature.param_type.code(), DSL_PARAM_ENUM)
  assert_eq(creature.default_value.number(), 0.0)
  assert_eq(creature.values.length(), 3)
  assert_eq(creature.values[2], "bird")
  assert_eq(scene.params[3].param_type.code(), DSL_PARAM_BOOL)
  assert_eq(scene.params[3].default_value.number(), 1.0)

  params_test_parse_error(
    "scene s 8x8 space=2d { params { number yaw = 181 min=-180 max=180 step=1 } }",
    "above max",
  )
  params_test_parse_error(
    "scene s 8x8 space=2d { params { number yaw = 0 min=10 max=1 } }", "min must be <= max",
  )
  params_test_parse_error(
    "scene s 8x8 space=2d { params { number yaw = 0 step=0 } }", "step must be positive",
  )
  params_test_parse_error(
    "scene s 8x8 space=2d { params { enum kind = wolf values=(fox,bird) } }", "not in values",
  )
  params_test_parse_error(
    "scene s 8x8 space=2d { params { enum kind = fox values=(fox,fox) } }", "duplicate enum value",
  )
  params_test_parse_error(
    "scene s 8x8 space=2d { params {\nnumber yaw = 0\nnumber yaw = 1\n} }", "duplicate parameter",
  )
  params_test_parse_error(
    "scene s 8x8 space=2d { params { bool outlined = yes } }", "bool default",
  )
  params_test_parse_error(
    "scene s 8x8 space=2d { params { number t = 0 } }", "reserved name",
  )
  params_test_parse_error(
    "scene s 8x8 space=2d { params { number yaw = 0 } params { number x = 1 } }",
    "duplicate params block",
  )
  params_test_parse_error(
    "scene s 8x8 space=2d { entity hero yaw=nope }", "unknown variable 'nope'",
  )
  params_test_parse_error(
    "scene s 8x8 space=2d { params { number yaw = 0 number x = 1 } }", "unexpected token after statement",
  )
  let forward_use = params_test_parse(
    "scene s 8x8 space=2d {\nentity hero yaw=yaw\nparams { number yaw = 5 }\n}",
  )
  assert_eq(forward_use.scenes[0].params.length(), 1)
  match forward_use.scenes[0].entities[0].yaw {
    DslVar(name) => assert_eq(name, "yaw")
    _ => assert_true(false)
  }
}

///|
test "pxs params: expressions use the parameter environment and keep built-ins" {
  let scene = params_test_compile(
    "scene s 8x8 space=2d { params { number yaw = 10 min=-180 max=180 } }",
  )
  let env = scene.param_env()
  let expr = match
    dsl_parse_expr_with_vars("yaw + tick + t", FixedArray::from_array(["yaw"])) {
    Ok(parsed) => parsed
    Err(message) => abort(message)
  }
  assert_eq(dsl_eval_with_env(expr, 2.0, 120.0, env), 132.0)
  assert_eq(dsl_eval_with_env(DslVar("yaw"), 0.0, 0.0, env), 10.0)
  assert_eq(dsl_eval(DslVar("yaw"), 0.0, 0.0), 0.0)
  assert_true(dsl_parse_expr("yaw + 1") is Err(_))
}

///|
test "pxs params: setParams validates batches atomically" {
  let source =
    #|scene s 8x8 space=2d {
    #|  params {
    #|    number yaw = 0 min=-180 max=180 step=1
    #|    number x = 2 min=0 max=10 step=1
    #|    enum creature = traveler values=(traveler,fox,bird)
    #|    bool outlined = true
    #|  }
    #|}
    #|
  let scene = params_test_compile(source)
  match
    scene.set_params([
      DslParamNumberUpdate("yaw", 30.0),
      DslParamBoolUpdate("outlined", false),
      DslParamEnumUpdate("creature", 2),
    ]) {
    Ok(_) => ()
    Err(error) => abort(error.text())
  }
  assert_eq(
    scene.params.value(0).unwrap_or(DslParamNumberValue(-1.0)).number(),
    30.0,
  )
  assert_eq(
    scene.params.value(2).unwrap_or(DslParamEnumValue(-1)).number(),
    2.0,
  )
  assert_eq(
    scene.params.value(3).unwrap_or(DslParamBoolValue(true)).number(),
    0.0,
  )

  match
    scene.set_params([
      DslParamNumberUpdate("yaw", 40.0),
      DslParamNumberUpdate("x", 999.0),
    ]) {
    Err(error) => assert_true(error.message.contains("above max"))
    Ok(_) => assert_true(false)
  }
  assert_eq(
    scene.params.value(0).unwrap_or(DslParamNumberValue(-1.0)).number(),
    30.0,
  )
  assert_eq(
    scene.params.value(1).unwrap_or(DslParamNumberValue(-1.0)).number(),
    2.0,
  )

  match scene.set_params([DslParamBoolUpdate("yaw", true)]) {
    Err(error) => assert_true(error.message.contains("does not match"))
    Ok(_) => assert_true(false)
  }
  match scene.set_params([DslParamEnumUpdate("creature", 9)]) {
    Err(error) => assert_true(error.message.contains("out of range"))
    Ok(_) => assert_true(false)
  }
  match scene.set_params([DslParamNumberUpdate("missing", 1.0)]) {
    Err(error) => assert_true(error.message.contains("unknown parameter"))
    Ok(_) => assert_true(false)
  }
  assert_eq(
    scene.params.value(0).unwrap_or(DslParamNumberValue(-1.0)).number(),
    30.0,
  )
  assert_eq(
    scene.params.value(2).unwrap_or(DslParamEnumValue(-1)).number(),
    2.0,
  )
  assert_eq(
    scene.params.value(3).unwrap_or(DslParamBoolValue(true)).number(),
    0.0,
  )
  assert_true(scene.validate_params() is Ok(_))
}

///|
test "pxs params: rendering is deterministic and responds to current values" {
  let source =
    #|palette p { k #101020 w #ffffff }
    #|sprite dot palette=p { "w" }
    #|scene s 16x16 space=2d {
    #|  params { number x = 2 min=0 max=12 step=1 }
    #|  entity hero sprite=dot x=x y=2 outline=false
    #|}
    #|
  let first = params_test_compile(source)
  let second = params_test_compile(source)
  match first.set_params([DslParamNumberUpdate("x", 6.0)]) {
    Ok(_) => ()
    Err(error) => abort(error.text())
  }
  match second.set_params([DslParamNumberUpdate("x", 6.0)]) {
    Ok(_) => ()
    Err(error) => abort(error.text())
  }
  dsl_render_scene(first, 0.25)
  dsl_render_scene(second, 0.25)
  assert_true(
    params_test_pixels_equal(first.surface.pixels, second.surface.pixels),
  )
  let snapshot : Array[Int32] = []
  for pixel in first.surface.pixels {
    snapshot.push(pixel)
  }
  let before = FixedArray::from_array(snapshot)
  dsl_render_scene(first, 0.25)
  assert_true(params_test_pixels_equal(before, first.surface.pixels))
  match first.set_param_number(0, 10.0) {
    Ok(_) => ()
    Err(error) => abort(error.text())
  }
  dsl_render_scene(first, 0.25)
  assert_true(!params_test_pixels_equal(before, first.surface.pixels))
}

///|
fn params_test_store_source(source : String) -> Int32 {
  let chars = source.to_array()
  for i in 0..<chars.length() {
    g_dsl_input[i] = chars[i].to_int().to_byte()
  }
  chars.length()
}

///|
test "pxs params: raw FFI metadata, enum options and typed setters" {
  let source =
    #|scene s 8x8 space=2d {
    #|  params {
    #|    number yaw = 0 min=-180 max=180 step=1
    #|    enum creature = traveler values=(traveler,fox,bird)
    #|    bool outlined = true
    #|  }
    #|}
    #|
  let handle = pf_dsl_load(params_test_store_source(source), 0, 0)
  assert_true(handle > 0)
  assert_eq(pf_dsl_param_count(handle), 3)
  assert_eq(pf_dsl_param_type(handle, 0), DSL_PARAM_NUMBER)
  assert_eq(pf_dsl_param_type(handle, 1), DSL_PARAM_ENUM)
  assert_eq(pf_dsl_param_type(handle, 2), DSL_PARAM_BOOL)
  let name_ptr = pf_dsl_param_name_ptr(handle, 0)
  assert_eq(
    dsl_bytes_to_string(name_ptr, pf_dsl_param_name_len(handle, 0)),
    "yaw",
  )
  assert_eq(pf_dsl_param_default(handle, 0), 0.0)
  assert_eq(pf_dsl_param_min(handle, 0), -180.0)
  assert_eq(pf_dsl_param_max(handle, 0), 180.0)
  assert_eq(pf_dsl_param_step(handle, 0), 1.0)
  assert_eq(pf_dsl_param_enum_count(handle, 1), 3)
  let enum_ptr = pf_dsl_param_enum_name_ptr(handle, 1, 2)
  assert_eq(
    dsl_bytes_to_string(enum_ptr, pf_dsl_param_enum_name_len(handle, 1, 2)),
    "bird",
  )
  assert_eq(pf_dsl_set_param_number(handle, 0, 45.0), 1)
  assert_eq(pf_dsl_param_value(handle, 0), 45.0)
  assert_eq(pf_dsl_set_param_number(handle, 0, 999.0), 0)
  assert_eq(pf_dsl_param_value(handle, 0), 45.0)
  assert_eq(pf_dsl_set_param_bool(handle, 2, 0), 1)
  assert_eq(pf_dsl_param_value(handle, 2), 0.0)
  assert_eq(pf_dsl_set_param_enum(handle, 1, 2), 1)
  assert_eq(pf_dsl_param_value(handle, 1), 2.0)
  assert_eq(pf_dsl_set_param_bool(handle, 0, 1), 0)
  assert_eq(pf_dsl_destroy(handle), 1)
}
