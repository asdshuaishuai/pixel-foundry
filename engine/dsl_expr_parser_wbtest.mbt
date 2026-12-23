///|
test "dsl expressions: precedence, functions, vars and diagnostics" {
  match dsl_parse_expr("2 + 3 * 4 - 4 / 2") {
    Ok(e) => assert_eq(dsl_eval(e, 0.0, 0.0), 12.0)
    Err(_) => assert_true(false)
  }
  match dsl_parse_expr("2 + 3 * sin(pi / 2) + tick * 0.5") {
    Ok(e) => assert_eq(dsl_eval(e, 2.0, 10.0), 10.0)
    Err(_) => assert_true(false)
  }
  match dsl_parse_expr("clamp(t * 2, 0, 3) + abs(-4) + min(2, 5) + max(1, 3)") {
    Ok(e) => assert_eq(dsl_eval(e, 1.0, 0.0), 11.0)
    Err(_) => assert_true(false)
  }
  assert_true(dsl_parse_expr("1 +") is Err(_))
  assert_true(dsl_parse_expr("foo(1)") is Err(_))
  assert_true(dsl_parse_expr("nope + 1") is Err(_))
}

///|
test "pxs parser and compiler: diagnostics with line:col and reference checks" {
  let bad_line = "scene s 32x24 space=2d {\n  bogus here\n}\n"
  match dsl_parse(bad_line) {
    Err(e) => {
      assert_eq(e.line, 2)
      assert_true(e.text().contains("unknown scene statement"))
    }
    Ok(_) => assert_true(false)
  }
  let bad_ref = "palette p { k #1a1c2c w #f4f4f4 }\n" +
    "sprite a palette=p { \"ww\" \"ww\" }\n" +
    "scene s 16x12 space=2d {\n  backdrop gradient from=k to=w\n  entity e sprite=missing at=(0,0) outline=false\n}\n"
  match dsl_parse(bad_ref) {
    Ok(_) =>
      match dsl_compile_source(bad_ref, 0, 0) {
        Err(e) => assert_true(e.text().contains("unknown sprite 'missing'"))
        Ok(_) => assert_true(false)
      }
    Err(_) => assert_true(false)
  }
  let bad_palette = "palette p { k #1a1c2c }\nsprite a palette=p { \"kz\" \"kk\" }\n" +
    "scene s 16x12 space=2d { backdrop gradient from=k to=k }\n"
  match dsl_parse(bad_palette) {
    Ok(_) =>
      match dsl_compile_source(bad_palette, 0, 0) {
        Err(e) => assert_true(e.text().contains("undefined colour key 'z'"))
        Ok(_) => assert_true(false)
      }
    Err(_) => assert_true(false)
  }
  // rows must share width -> sprite line diagnostic
  let bad_sprite = "palette p { k #1a1c2c }\nsprite a palette=p { \"kk\" \"k\" }\n" +
    "scene s 16x12 space=2d { backdrop gradient from=k to=k }\n"
  match dsl_parse(bad_sprite) {
    Ok(_) =>
      match dsl_compile_source(bad_sprite, 0, 0) {
        Err(e) => assert_true(e.text().contains("wrong width"))
        Ok(_) => assert_true(false)
      }
    Err(_) => assert_true(false)
  }
}

///|
