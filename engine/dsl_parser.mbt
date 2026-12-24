///|
priv struct Parser {
  toks : FixedArray[DslTok]
  mut pos : Int32
  mut err : DslError?
  mut in_scene : Bool
  scene_exprs : Array[(DslExpr, Int32, Int32)]
}

///|
fn parser_peek(p : Parser) -> DslTok {
  if p.pos >= 0 && p.pos < p.toks.length() {
    p.toks[p.pos]
  } else {
    dsl_tok(TOK_EOF, 0, 0)
  }
}

///|
fn parser_next(p : Parser) -> DslTok {
  let t = parser_peek(p)
  if p.pos < p.toks.length() - 1 {
    p.pos += 1
  }
  t
}

///|
fn parser_has_err(p : Parser) -> Bool {
  match p.err {
    Some(_) => true
    None => false
  }
}

///|
fn parser_fail(p : Parser, line : Int32, col : Int32, msg : String) -> Unit {
  match p.err {
    Some(_) => ()
    None => p.err = Some(DslError::new(line, col, msg))
  }
}

///|
fn parser_fail_here(p : Parser, msg : String) -> Unit {
  let t = parser_peek(p)
  parser_fail(p, t.line, t.col, msg)
}

///|
fn parser_at(p : Parser, kind : Int32) -> Bool {
  parser_peek(p).kind == kind
}

///|
fn parser_at_ident(p : Parser, name : String) -> Bool {
  let t = parser_peek(p)
  t.kind == TOK_IDENT && t.text == name
}

///|
fn parser_skip_newlines(p : Parser) -> Unit {
  while parser_at(p, TOK_NEWLINE) {
    ignore(parser_next(p))
  }
}

///|
fn parser_end_line(p : Parser) -> Unit {
  if parser_at(p, TOK_NEWLINE) {
    ignore(parser_next(p))
  } else if parser_at(p, TOK_RBRACE) || parser_at(p, TOK_EOF) {
    ()
  } else {
    parser_fail_here(p, "unexpected token after statement")
  }
}

///|
fn parser_expect(p : Parser, kind : Int32, what : String) -> DslTok {
  if parser_at(p, kind) {
    parser_next(p)
  } else {
    parser_fail_here(p, "expected " + what)
    dsl_tok(kind, parser_peek(p).line, parser_peek(p).col)
  }
}

///|
fn parser_expect_ident(p : Parser, what : String) -> String {
  if parser_at(p, TOK_IDENT) {
    parser_next(p).text
  } else {
    parser_fail_here(p, "expected " + what)
    ""
  }
}

///|
fn parser_expect_equals(p : Parser) -> Unit {
  ignore(parser_expect(p, TOK_EQUALS, "'='"))
}

///|
fn parser_expect_color(p : Parser) -> String {
  let t = parser_peek(p)
  if t.kind == TOK_IDENT || t.kind == TOK_HEX {
    ignore(parser_next(p))
    t.text
  } else {
    parser_fail_here(p, "expected colour name or #rrggbb")
    ""
  }
}

///|
fn parser_record_scene_expr(
  p : Parser,
  expr : DslExpr,
  line : Int32,
  col : Int32,
) -> Unit {
  if p.in_scene {
    p.scene_exprs.push((expr, line, col))
  }
}

///|
fn parser_parse_expr_value(p : Parser) -> DslExpr {
  let t = parser_peek(p)
  if t.kind == TOK_NUM {
    ignore(parser_next(p))
    DslNum(t.num)
  } else if t.kind == TOK_MINUS {
    ignore(parser_next(p))
    let n = parser_expect(p, TOK_NUM, "number after '-'")
    DslNum(-n.num)
  } else if t.kind == TOK_STR {
    ignore(parser_next(p))
    let parsed = if p.in_scene {
      dsl_parse_expr_any_vars(t.text)
    } else {
      dsl_parse_expr(t.text)
    }
    match parsed {
      Ok(e) => {
        parser_record_scene_expr(p, e, t.line, t.col)
        e
      }
      Err(msg) => {
        parser_fail(p, t.line, t.col, "bad expression: " + msg)
        DslNum(0.0)
      }
    }
  } else if t.kind == TOK_IDENT && p.in_scene {
    ignore(parser_next(p))
    match dsl_parse_expr_any_vars(t.text) {
      Ok(e) => {
        parser_record_scene_expr(p, e, t.line, t.col)
        e
      }
      Err(msg) => {
        parser_fail(p, t.line, t.col, "bad expression: " + msg)
        DslNum(0.0)
      }
    }
  } else {
    parser_fail_here(p, "expected number, parameter name or quoted expression")
    DslNum(0.0)
  }
}

///|
fn parser_parse_number(p : Parser) -> Double {
  if parser_at(p, TOK_MINUS) {
    ignore(parser_next(p))
    -parser_expect(p, TOK_NUM, "number").num
  } else {
    parser_expect(p, TOK_NUM, "number").num
  }
}

///|
fn parser_parse_int(p : Parser) -> Int32 {
  let v = parser_parse_number(p)
  @math.floor(v + 0.5).to_int()
}

///|
fn parser_parse_bool(p : Parser) -> Bool {
  let name = parser_expect_ident(p, "true/false")
  if name == "true" {
    true
  } else if name == "false" {
    false
  } else {
    parser_fail_here(p, "expected true or false")
    false
  }
}

///|
fn parser_parse_pair(p : Parser) -> (DslExpr, DslExpr) {
  if parser_at(p, TOK_LPAREN) {
    ignore(parser_next(p))
    let a = parser_parse_expr_value(p)
    ignore(parser_expect(p, TOK_COMMA, "','"))
    let b = parser_parse_expr_value(p)
    ignore(parser_expect(p, TOK_RPAREN, "')'"))
    (a, b)
  } else {
    let a = parser_parse_expr_value(p)
    ignore(parser_expect(p, TOK_COMMA, "','"))
    let b = parser_parse_expr_value(p)
    (a, b)
  }
}

///|
fn parser_peek_offset(p : Parser, offset : Int32) -> DslTok {
  let i = p.pos + offset
  if i >= 0 && i < p.toks.length() {
    p.toks[i]
  } else {
    dsl_tok(TOK_EOF, 0, 0)
  }
}

///|
fn parser_parse_triple(p : Parser) -> (DslExpr, DslExpr, DslExpr) {
  if parser_at(p, TOK_LPAREN) {
    ignore(parser_next(p))
    // keyed form: at=(x=..., y=..., z=...)
    let t1 = parser_peek(p)
    let t2 = parser_peek_offset(p, 1)
    if t1.kind == TOK_IDENT && t2.kind == TOK_EQUALS {
      let mut a = dsl_zero()
      let mut b = dsl_zero()
      let mut c = dsl_zero()
      while !parser_at(p, TOK_RPAREN) &&
            !parser_at(p, TOK_EOF) &&
            !parser_has_err(p) {
        let key = parser_expect_ident(p, "coordinate name")
        parser_expect_equals(p)
        let v = parser_parse_expr_value(p)
        if key == "x" {
          a = v
        } else if key == "y" {
          b = v
        } else if key == "z" {
          c = v
        } else {
          parser_fail_here(p, "unknown coordinate '" + key + "'")
        }
        if parser_at(p, TOK_COMMA) {
          ignore(parser_next(p))
        } else {
          break
        }
      }
      ignore(parser_expect(p, TOK_RPAREN, "')'"))
      (a, b, c)
    } else {
      let a = parser_parse_expr_value(p)
      ignore(parser_expect(p, TOK_COMMA, "','"))
      let b = parser_parse_expr_value(p)
      let c = if parser_at(p, TOK_COMMA) {
        ignore(parser_next(p))
        parser_parse_expr_value(p)
      } else {
        DslNum(0.0)
      }
      ignore(parser_expect(p, TOK_RPAREN, "')'"))
      (a, b, c)
    }
  } else {
    let a = parser_parse_expr_value(p)
    ignore(parser_expect(p, TOK_COMMA, "','"))
    let b = parser_parse_expr_value(p)
    let c = if parser_at(p, TOK_COMMA) {
      ignore(parser_next(p))
      parser_parse_expr_value(p)
    } else {
      DslNum(0.0)
    }
    (a, b, c)
  }
}

///|
fn style_from_name(p : Parser, name : String) -> Int32 {
  if name == "smooth" {
    STYLE_SMOOTH
  } else if name == "metal" {
    STYLE_METAL
  } else if name == "dielectric" {
    STYLE_DIELECTRIC
  } else if name == "giant" {
    STYLE_GIANT
  } else if name == "earth" {
    STYLE_EARTH
  } else if name == "rock" {
    STYLE_ROCK
  } else {
    parser_fail_here(p, "unknown shape style '" + name + "'")
    STYLE_SMOOTH
  }
}

///|
fn loop_name_to_mode(p : Parser, name : String) -> Int32 {
  if name == "loop" {
    LOOP_LOOP
  } else if name == "once" {
    LOOP_ONCE
  } else if name == "pingpong" {
    LOOP_PINGPONG
  } else {
    parser_fail_here(p, "unknown loop mode '" + name + "'")
    LOOP_LOOP
  }
}

///|
fn parser_eval_number(p : Parser) -> Double {
  let e = parser_parse_expr_value(p)
  dsl_eval(e, 0.0, 0.0)
}

///|
pub fn dsl_parse(source : String) -> Result[DslDocument, DslError] {
  match dsl_lex(source) {
    Err(e) => Err(e)
    Ok(toks) => {
      let p : Parser = {
        toks,
        pos: 0,
        err: None,
        in_scene: false,
        scene_exprs: [],
      }
      let doc = DslDocument::new()
      parser_skip_newlines(p)
      while !parser_at(p, TOK_EOF) && !parser_has_err(p) {
        let t = parser_peek(p)
        let head = parser_expect_ident(p, "top-level keyword")
        if head == "library" {
          if doc.library_name != "" {
            parser_fail(p, t.line, t.col, "duplicate library declaration")
          } else {
            doc.library_name = parser_expect_ident(p, "library name")
          }
        } else if head == "import" {
          let name = parser_expect_ident(p, "library import name")
          doc.imports.push({ name, line: t.line, col: t.col, })
        } else if head == "palette" {
          parse_palette(p, doc)
        } else if head == "sprite" {
          parse_sprite(p, doc)
        } else if head == "art" {
          parse_art(p, doc)
        } else if head == "material" {
          parse_named_material(p, doc)
        } else if head == "model" {
          parse_model(p, doc)
        } else if head == "rig" {
          parse_rig(p, doc)
        } else if head == "clip" {
          parse_clip(p, doc)
        } else if head == "scene" {
          parse_scene(p, doc)
        } else {
          parser_fail(
            p,
            t.line,
            t.col,
            "unknown top-level declaration '" + head + "'",
          )
          break
        }
        parser_skip_newlines(p)
      }
      match p.err {
        Some(e) => Err(e)
        None => Ok(doc)
      }
    }
  }
}
