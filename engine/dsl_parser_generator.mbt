///|
fn parse_generator_enum_expr(p : Parser, line : Int32, col : Int32) -> DslExpr {
  if parser_at(p, TOK_IDENT) {
    DslVar(parser_next(p).text)
  } else if parser_at(p, TOK_STR) {
    let token = parser_next(p)
    match dsl_parse_expr_any_vars(token.text) {
      Ok(expr) => expr
      Err(message) => {
        parser_fail(p, token.line, token.col, "bad expression: " + message)
        dsl_zero()
      }
    }
  } else if parser_at(p, TOK_NUM) || parser_at(p, TOK_MINUS) {
    parser_parse_expr_value(p)
  } else {
    parser_fail(p, line, col, "generator enum field expects a name or expression")
    dsl_zero()
  }
}

///|
fn parse_generator(p : Parser, scene : DslSceneDef, line : Int32, col : Int32) -> Unit {
  let op = parser_expect_ident(p, "generator operation")
  let kind = match dsl_generator_kind_from_name(op) {
    Some(value) => value
    None => {
      parser_fail(p, line, col, "unknown generator operation '" + op + "'")
      return
    }
  }
  let generator = DslGeneratorDef::{
    kind,
    op,
    fields: [],
    line,
    col,
  }
  ignore(parser_expect(p, TOK_LBRACE, "'{'"))
  parser_skip_newlines(p)
  while !parser_at(p, TOK_RBRACE) &&
        !parser_at(p, TOK_EOF) &&
        !parser_has_err(p) {
    parser_skip_newlines(p)
    if parser_at(p, TOK_RBRACE) {
      break
    }
    let field_line = parser_peek(p).line
    let field_col = parser_peek(p).col
    let name = parser_expect_ident(p, "generator field")
    let field_type = dsl_generator_field_type(kind, name)
    if field_type < 0 {
      parser_fail(
        p,
        field_line,
        field_col,
        "unknown field '" + name + "' for generator '" + op + "'",
      )
      break
    }
    for existing in generator.fields {
      if existing.name == name {
        parser_fail(
          p,
          field_line,
          field_col,
          "duplicate field '" + name + "' for generator '" + op + "'",
        )
        break
      }
    }
    if parser_has_err(p) {
      break
    }
    parser_expect_equals(p)
    let expr = if field_type == DSL_PARAM_ENUM {
      parse_generator_enum_expr(p, field_line, field_col)
    } else if field_type == DSL_PARAM_BOOL {
      let value = parser_expect_ident(p, "true/false")
      if value == "true" {
        DslNum(1.0)
      } else if value == "false" {
        DslNum(0.0)
      } else {
        parser_fail(p, field_line, field_col, "expected true or false")
        dsl_zero()
      }
    } else if field_type == DSL_PARAM_STRING {
      ignore(parser_expect(p, TOK_STR, "quoted string"))
      DslNum(0.0)
    } else {
      parser_parse_expr_value(p)
    }
    generator.fields.push({
      name,
      field_type,
      expr,
      line: field_line,
      col: field_col,
    })
    if parser_at(p, TOK_NEWLINE) {
      ignore(parser_next(p))
    }
  }
  ignore(parser_expect(p, TOK_RBRACE, "'}'"))
  parser_end_line(p)
  scene.generator = Some(generator)
}
