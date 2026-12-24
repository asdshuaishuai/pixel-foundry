///|
fn parser_param_vars(definitions : Array[DslParamDef]) -> FixedArray[String] {
  let names : Array[String] = []
  for def in definitions {
    names.push(def.name)
  }
  FixedArray::from_array(names)
}

///|
fn parser_param_number_expr(
  p : Parser,
  definitions : Array[DslParamDef],
  line : Int32,
  col : Int32,
) -> DslExpr {
  let token = parser_peek(p)
  if token.kind == TOK_NUM {
    ignore(parser_next(p))
    DslNum(token.num)
  } else if token.kind == TOK_MINUS {
    ignore(parser_next(p))
    let number = parser_expect(p, TOK_NUM, "number after '-'")
    DslNum(-number.num)
  } else if token.kind == TOK_STR || token.kind == TOK_IDENT {
    ignore(parser_next(p))
    match dsl_parse_expr_with_vars(token.text, parser_param_vars(definitions)) {
      Ok(expr) => expr
      Err(message) => {
        parser_fail(
          p,
          line,
          col,
          "bad parameter default expression: " + message,
        )
        DslNum(0.0)
      }
    }
  } else {
    parser_fail(p, line, col, "expected number, expression or parameter name")
    DslNum(0.0)
  }
}

///|
fn parser_param_enum_values(p : Parser) -> Array[String] {
  let values : Array[String] = []
  ignore(parser_expect(p, TOK_LPAREN, "'('"))
  if parser_at(p, TOK_RPAREN) {
    parser_fail_here(p, "enum requires at least one value")
  } else {
    while !parser_at(p, TOK_RPAREN) &&
          !parser_at(p, TOK_EOF) &&
          !parser_has_err(p) {
      values.push(parser_expect_ident(p, "enum value"))
      if parser_at(p, TOK_COMMA) {
        ignore(parser_next(p))
      } else {
        break
      }
    }
  }
  ignore(parser_expect(p, TOK_RPAREN, "')'"))
  values
}

///|
fn parser_param_attributes(
  p : Parser,
  param_type : DslParamType,
) -> (Double?, Double?, Double?, Array[String]) {
  let mut min = None
  let mut max = None
  let mut step = None
  let values : Array[String] = []
  while !parser_at(p, TOK_NEWLINE) &&
        !parser_at(p, TOK_RBRACE) &&
        !parser_at(p, TOK_EOF) &&
        !parser_has_err(p) {
    if parser_at_ident(p, "number") ||
      parser_at_ident(p, "enum") ||
      parser_at_ident(p, "bool") {
      break
    }
    let key = parser_expect_ident(p, "parameter attribute")
    parser_expect_equals(p)
    if key == "min" && param_type.code() == DSL_PARAM_NUMBER {
      min = Some(parser_parse_number(p))
    } else if key == "max" && param_type.code() == DSL_PARAM_NUMBER {
      max = Some(parser_parse_number(p))
    } else if key == "step" && param_type.code() == DSL_PARAM_NUMBER {
      step = Some(parser_parse_number(p))
    } else if key == "values" && param_type.code() == DSL_PARAM_ENUM {
      for value in parser_param_enum_values(p) {
        values.push(value)
      }
    } else {
      parser_fail_here(
        p,
        "unknown or invalid parameter attribute '" + key + "'",
      )
    }
  }
  (min, max, step, values)
}

///|
fn parse_param_line(p : Parser, scene : DslSceneDef) -> Unit {
  let type_token = parser_peek(p)
  let type_name = parser_expect_ident(p, "parameter type")
  let name = parser_expect_ident(p, "parameter name")
  for existing in scene.params {
    if existing.name == name {
      parser_fail(
        p,
        type_token.line,
        type_token.col,
        "duplicate parameter '" + name + "'",
      )
    }
  }
  parser_expect_equals(p)
  let param_type = if type_name == "number" {
    DslParamNumber
  } else if type_name == "enum" {
    DslParamEnum
  } else if type_name == "bool" {
    DslParamBool
  } else {
    parser_fail(
      p,
      type_token.line,
      type_token.col,
      "unknown parameter type '" + type_name + "'",
    )
    DslParamNumber
  }
  let mut default_expr = None
  let mut default_value = DslParamNumberValue(0.0)
  let mut enum_default : (String, Int32, Int32)? = None
  if param_type.code() == DSL_PARAM_NUMBER {
    let default_line = parser_peek(p).line
    let default_col = parser_peek(p).col
    let expr = parser_param_number_expr(
      p,
      scene.params,
      default_line,
      default_col,
    )
    default_expr = Some(expr)
    let env = dsl_param_env_from_definitions(scene.params)
    default_value = DslParamNumberValue(dsl_eval_with_env(expr, 0.0, 0.0, env))
  } else if param_type.code() == DSL_PARAM_ENUM {
    let token = parser_peek(p)
    let default_member = parser_expect_ident(p, "enum default value")
    enum_default = Some((default_member, token.line, token.col))
  } else {
    let token = parser_peek(p)
    if token.kind == TOK_IDENT &&
      (token.text == "true" || token.text == "false") {
      ignore(parser_next(p))
      default_value = DslParamBoolValue(token.text == "true")
    } else {
      parser_fail(
        p,
        token.line,
        token.col,
        "bool default must be true or false",
      )
      default_value = DslParamBoolValue(false)
    }
  }
  let (min, max, step, values) = parser_param_attributes(p, param_type)
  if param_type.code() == DSL_PARAM_ENUM {
    match enum_default {
      Some((default_member, line, col)) => {
        let mut found = -1
        for i in 0..<values.length() {
          if values[i] == default_member {
            found = i
            break
          }
        }
        if found < 0 {
          parser_fail(
            p,
            line,
            col,
            "enum default '" + default_member + "' is not in values",
          )
        }
        default_value = DslParamEnumValue(found)
      }
      None => ()
    }
  }
  let value_bytes = dsl_param_values_bytes(values)
  let def : DslParamDef = {
    name,
    name_bytes: dsl_param_name_bytes(name),
    param_type,
    default_value,
    default_expr,
    min,
    max,
    step,
    values: FixedArray::from_array(values),
    value_bytes,
    line: type_token.line,
    col: type_token.col,
  }
  match dsl_validate_param_definition(def) {
    Err(error) => parser_fail(p, error.line, error.col, error.message)
    Ok(_) => scene.params.push(def)
  }
  parser_end_line(p)
}

///|
fn parse_params(
  p : Parser,
  scene : DslSceneDef,
  line : Int32,
  col : Int32,
) -> Unit {
  if scene.params_declared {
    parser_fail(p, line, col, "duplicate params block (only one per scene)")
    return
  }
  scene.params_declared = true
  ignore(parser_expect(p, TOK_LBRACE, "'{'"))
  parser_skip_newlines(p)
  while !parser_at(p, TOK_RBRACE) &&
        !parser_at(p, TOK_EOF) &&
        !parser_has_err(p) {
    parser_skip_newlines(p)
    if parser_at(p, TOK_RBRACE) {
      break
    }
    parse_param_line(p, scene)
  }
  ignore(parser_expect(p, TOK_RBRACE, "'}'"))
}
