///|
/// Token kinds for the .pxs DSL lexer.
const TOK_IDENT : Int32 = 0

const TOK_NUM : Int32 = 1

const TOK_STR : Int32 = 2

const TOK_HEX : Int32 = 3

const TOK_DIM : Int32 = 4

const TOK_LBRACE : Int32 = 5

const TOK_RBRACE : Int32 = 6

const TOK_LPAREN : Int32 = 7

const TOK_RPAREN : Int32 = 8

const TOK_EQUALS : Int32 = 9

const TOK_COMMA : Int32 = 10

const TOK_MINUS : Int32 = 11

const TOK_NEWLINE : Int32 = 12

const TOK_EOF : Int32 = 13

///|
priv struct DslTok {
  kind : Int32
  mut text : String
  mut num : Double
  mut ival : Int32
  mut ival2 : Int32
  line : Int32
  col : Int32
}

///|
fn dsl_tok(kind : Int32, line : Int32, col : Int32) -> DslTok {
  { kind, text: "", num: 0.0, ival: 0, ival2: 0, line, col }
}

///|
fn dsl_code_is_digit(v : Int32) -> Bool {
  v >= 48 && v <= 57
}

///|
fn dsl_code_is_ident_start(v : Int32) -> Bool {
  (v >= 65 && v <= 90) || (v >= 97 && v <= 122) || v == 95
}

///|
fn dsl_code_is_ident(v : Int32) -> Bool {
  dsl_code_is_ident_start(v) || dsl_code_is_digit(v)
}

///|
fn dsl_hex_val(v : Int32) -> Int32 {
  if v >= 48 && v <= 57 {
    v - 48
  } else if v >= 65 && v <= 70 {
    v - 55
  } else if v >= 97 && v <= 102 {
    v - 87
  } else {
    -1
  }
}

///|
priv struct DslLexer {
  chars : Array[Char]
  mut pos : Int32
  mut line : Int32
  mut col : Int32
  mut err : DslError?
  toks : Array[DslTok]
}

///|
fn lexer_has_err(lx : DslLexer) -> Bool {
  match lx.err {
    Some(_) => true
    None => false
  }
}


///|
fn dsl_lexer_fail(
  self : DslLexer,
  line : Int32,
  col : Int32,
  msg : String,
) -> Unit {
  match self.err {
    Some(_) => ()
    None => self.err = Some(DslError::new(line, col, msg))
  }
}



///|
fn dsl_lex(source : String) -> Result[FixedArray[DslTok], DslError] {
  let lx : DslLexer = {
    chars: source.to_array(),
    pos: 0,
    line: 1,
    col: 1,
    err: None,
    toks: [],
  }
  while lx.pos < lx.chars.length() && !lexer_has_err(lx) {
    let v = lx.chars[lx.pos].to_int()
    let line = lx.line
    let col = lx.col
    if v == 10 {
      let t = dsl_tok(TOK_NEWLINE, line, col)
      lx.toks.push(t)
      lx.pos += 1
      lx.line += 1
      lx.col = 1
    } else if v == 32 || v == 9 || v == 13 {
      lx.pos += 1
      lx.col += 1
    } else if v == 47 && lx.pos + 1 < lx.chars.length() && lx.chars[lx.pos + 1] == '/' {
      lx.pos += 2
      lx.col += 2
      while lx.pos < lx.chars.length() && lx.chars[lx.pos].to_int() != 10 {
        lx.pos += 1
        lx.col += 1
      }
    } else if v == 123 {
      lx.toks.push(dsl_tok(TOK_LBRACE, line, col)); lx.pos += 1; lx.col += 1
    } else if v == 125 {
      lx.toks.push(dsl_tok(TOK_RBRACE, line, col)); lx.pos += 1; lx.col += 1
    } else if v == 40 {
      lx.toks.push(dsl_tok(TOK_LPAREN, line, col)); lx.pos += 1; lx.col += 1
    } else if v == 41 {
      lx.toks.push(dsl_tok(TOK_RPAREN, line, col)); lx.pos += 1; lx.col += 1
    } else if v == 61 {
      lx.toks.push(dsl_tok(TOK_EQUALS, line, col)); lx.pos += 1; lx.col += 1
    } else if v == 44 {
      lx.toks.push(dsl_tok(TOK_COMMA, line, col)); lx.pos += 1; lx.col += 1
    } else if v == 45 {
      lx.toks.push(dsl_tok(TOK_MINUS, line, col)); lx.pos += 1; lx.col += 1
    } else if v == 34 {
      // string literal
      lx.pos += 1
      lx.col += 1
      let sb = StringBuilder()
      let mut closed = false
      while lx.pos < lx.chars.length() {
        let c = lx.chars[lx.pos].to_int()
        if c == 34 {
          lx.pos += 1
          lx.col += 1
          closed = true
          break
        } else if c == 10 {
          break
        } else if c == 92 {
          if lx.pos + 1 < lx.chars.length() {
            let n = lx.chars[lx.pos + 1].to_int()
            if n == 34 {
              sb.write_char('"')
            } else if n == 92 {
              sb.write_char('\\')
            } else if n == 110 {
              sb.write_char('\n')
            } else {
              sb.write_char(lx.chars[lx.pos + 1])
            }
            lx.pos += 2
            lx.col += 2
          } else {
            break
          }
        } else {
          sb.write_char(lx.chars[lx.pos])
          lx.pos += 1
          lx.col += 1
        }
      }
      if !closed {
        dsl_lexer_fail(lx, line, col, "unterminated sprite/text string")
      } else {
        let t = dsl_tok(TOK_STR, line, col)
        t.text = sb.to_string()
        lx.toks.push(t)
      }
    } else if v == 35 {
      // hex colour literal #rrggbb / #rrggbbaa
      let start = lx.pos
      lx.pos += 1
      lx.col += 1
      let mut digits = 0
      let mut r = 0
      let mut g = 0
      let mut b = 0
      let mut a = 255
      while lx.pos < lx.chars.length() {
        let hv = dsl_hex_val(lx.chars[lx.pos].to_int())
        if hv < 0 {
          break
        }
        if digits < 2 {
          r = r * 16 + hv
        } else if digits < 4 {
          g = g * 16 + hv
        } else if digits < 6 {
          b = b * 16 + hv
        } else if digits < 8 {
          if digits == 6 {
            a = 0
          }
          a = a * 16 + hv
        }
        digits += 1
        lx.pos += 1
        lx.col += 1
      }
      if digits != 6 && digits != 8 {
        dsl_lexer_fail(lx, line, col, "hex colour needs 6 or 8 digits")
      } else {
        let t = dsl_tok(TOK_HEX, line, col)
        t.ival = rgba(r, g, b, a)
        let sb = StringBuilder()
        for i in start..<lx.pos {
          sb.write_char(lx.chars[i])
        }
        t.text = sb.to_string()
        lx.toks.push(t)
      }
    } else if dsl_code_is_digit(v) {
      let sb = StringBuilder()
      let mut ival = 0
      while lx.pos < lx.chars.length() && dsl_code_is_digit(lx.chars[lx.pos].to_int()) {
        ival = ival * 10 + (lx.chars[lx.pos].to_int() - 48)
        sb.write_char(lx.chars[lx.pos])
        lx.pos += 1
        lx.col += 1
      }
      let int_part = ival
      let mut num = int_part.to_double()
      let mut has_dot = false
      if lx.pos < lx.chars.length() && lx.chars[lx.pos].to_int() == 46 {
        has_dot = true
        sb.write_char('.')
        lx.pos += 1
        lx.col += 1
        let mut frac = 0.1
        while lx.pos < lx.chars.length() && dsl_code_is_digit(lx.chars[lx.pos].to_int()) {
          num = num + (lx.chars[lx.pos].to_int() - 48).to_double() * frac
          frac = frac * 0.1
          sb.write_char(lx.chars[lx.pos])
          lx.pos += 1
          lx.col += 1
        }
      }
      let nxt = lx.chars.get(lx.pos).map(fn(c) { c.to_int() }).unwrap_or(-1)
      if !has_dot && (nxt == 120 || nxt == 88) {
        // WIDTHxHEIGHT dimension token
        lx.pos += 1
        lx.col += 1
        let mut ival2 = 0
        let mut any = false
        while lx.pos < lx.chars.length() && dsl_code_is_digit(lx.chars[lx.pos].to_int()) {
          any = true
          ival2 = ival2 * 10 + (lx.chars[lx.pos].to_int() - 48)
          lx.pos += 1
          lx.col += 1
        }
        if any {
          let t = dsl_tok(TOK_DIM, line, col)
          t.ival = int_part
          t.ival2 = ival2
          lx.toks.push(t)
        } else {
          dsl_lexer_fail(lx, line, col, "expected height after x in dimension")
        }
      } else if nxt == 100 || nxt == 68 {
        // 2d / 2.5d / 3d space tag
        sb.write_char(lx.chars[lx.pos])
        lx.pos += 1
        lx.col += 1
        let t = dsl_tok(TOK_IDENT, line, col)
        t.text = sb.to_string()
        lx.toks.push(t)
      } else {
        let t = dsl_tok(TOK_NUM, line, col)
        t.num = num
        t.text = sb.to_string()
        lx.toks.push(t)
      }
    } else if dsl_code_is_ident_start(v) {
      let sb = StringBuilder()
      while lx.pos < lx.chars.length() && dsl_code_is_ident(lx.chars[lx.pos].to_int()) {
        sb.write_char(lx.chars[lx.pos])
        lx.pos += 1
        lx.col += 1
      }
      let t = dsl_tok(TOK_IDENT, line, col)
      t.text = sb.to_string()
      lx.toks.push(t)
    } else {
      dsl_lexer_fail(
        lx, line, col,
        "unexpected character",
      )
    }
  }
  match lx.err {
    Some(e) => Err(e)
    None => {
      let eof = dsl_tok(TOK_EOF, lx.line, lx.col)
      lx.toks.push(eof)
      Ok(FixedArray::from_array(lx.toks))
    }
  }
}

///|
priv struct Parser {
  toks : FixedArray[DslTok]
  mut pos : Int32
  mut err : DslError?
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
    match dsl_parse_expr(t.text) {
      Ok(e) => e
      Err(msg) => {
        parser_fail(p, t.line, t.col, "bad expression: " + msg)
        DslNum(0.0)
      }
    }
  } else {
    parser_fail_here(p, "expected number or quoted expression")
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
      while !parser_at(p, TOK_RPAREN) && !parser_at(p, TOK_EOF) && !parser_has_err(p) {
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
fn parse_palette(p : Parser, doc : DslDocument) -> Unit {
  let name = parser_expect_ident(p, "palette name")
  ignore(parser_expect(p, TOK_LBRACE, "'{'"))
  let colors : Array[DslColorDef] = []
  parser_skip_newlines(p)
  while !parser_at(p, TOK_RBRACE) && !parser_at(p, TOK_EOF) && !parser_has_err(p) {
    parser_skip_newlines(p)
    if parser_at(p, TOK_RBRACE) {
      break
    }
    let key = parser_expect_ident(p, "palette colour key")
    let hex = parser_expect(p, TOK_HEX, "hex colour like #1a1c2c")
    colors.push({ name: key, color: hex.ival })
    if !parser_at(p, TOK_NEWLINE) && !parser_at(p, TOK_RBRACE) && !parser_at(p, TOK_COMMA) && !parser_at(p, TOK_EOF) {
      // allow whitespace-separated pairs on one line
      ()
    }
    if parser_at(p, TOK_COMMA) {
      ignore(parser_next(p))
    }
  }
  ignore(parser_expect(p, TOK_RBRACE, "'}'"))
  doc.palettes.push({ name, colors })
}

///|
fn parse_sprite(p : Parser, doc : DslDocument) -> Unit {
  let t0 = parser_peek(p)
  let name = parser_expect_ident(p, "sprite name")
  let mut palette = ""
  while !parser_at(p, TOK_LBRACE) && !parser_at(p, TOK_NEWLINE) && !parser_at(p, TOK_EOF) {
    let key = parser_expect_ident(p, "sprite attribute")
    if key == "palette" {
      parser_expect_equals(p)
      palette = parser_expect_ident(p, "palette name")
    } else if key == "palette:" {
      palette = parser_expect_ident(p, "palette name")
    } else {
      parser_fail_here(p, "unknown sprite attribute '" + key + "'")
      break
    }
  }
  ignore(parser_expect(p, TOK_LBRACE, "'{'"))
  let rows : Array[String] = []
  parser_skip_newlines(p)
  while !parser_at(p, TOK_RBRACE) && !parser_at(p, TOK_EOF) && !parser_has_err(p) {
    if parser_at(p, TOK_NEWLINE) {
      ignore(parser_next(p))
      continue
    }
    let row = parser_expect(p, TOK_STR, "quoted sprite row")
    rows.push(row.text)
    parser_skip_newlines(p)
  }
  ignore(parser_expect(p, TOK_RBRACE, "'}'"))
  doc.sprites.push({
    name,
    palette,
    rows,
    line: t0.line,
    col: t0.col,
  })
}

///|
fn parse_material_kv_line(
  p : Parser,
  mat : DslMaterial,
  in_block : Bool,
) -> Unit {
  let key = parser_expect_ident(p, "material field")
  parser_expect_equals(p)
  if key == "specular" {
    mat.specular = parser_parse_number(p)
  } else if key == "shine" || key == "shininess" {
    mat.shine = parser_parse_number(p)
  } else if key == "rim" {
    mat.rim = parser_parse_number(p)
  } else if key == "bands" {
    mat.bands = parser_parse_int(p)
  } else {
    parser_fail_here(p, "unknown material field '" + key + "'")
  }
  if in_block {
    parser_end_line(p)
  }
  ignore(in_block)
}

///|
fn parse_named_material(p : Parser, doc : DslDocument) -> Unit {
  let name = parser_expect_ident(p, "material name")
  ignore(parser_expect(p, TOK_LBRACE, "'{'"))
  let mat = DslMaterial::none()
  parser_skip_newlines(p)
  while !parser_at(p, TOK_RBRACE) && !parser_at(p, TOK_EOF) && !parser_has_err(p) {
    parser_skip_newlines(p)
    if parser_at(p, TOK_RBRACE) {
      break
    }
    parse_material_kv_line(p, mat, true)
  }
  ignore(parser_expect(p, TOK_RBRACE, "'}'"))
  doc.materials.push({ name, material: mat })
}

///|
fn parse_shape_colors(p : Parser) -> Array[String] {
  let out : Array[String] = []
  ignore(parser_expect(p, TOK_LPAREN, "'('"))
  if parser_at(p, TOK_RPAREN) {
    ignore(parser_next(p))
    return out
  }
  while true {
    out.push(parser_expect_color(p))
    if parser_at(p, TOK_COMMA) {
      ignore(parser_next(p))
    } else {
      break
    }
  }
  ignore(parser_expect(p, TOK_RPAREN, "')'"))
  out
}

///|
fn parse_model(p : Parser, doc : DslDocument) -> Unit {
  let t0 = parser_peek(p)
  let name = parser_expect_ident(p, "model name")
  ignore(parser_expect(p, TOK_LBRACE, "'{'"))
  let m = DslModelDef::blank(name, t0.line, t0.col)
  parser_skip_newlines(p)
  while !parser_at(p, TOK_RBRACE) && !parser_at(p, TOK_EOF) && !parser_has_err(p) {
    parser_skip_newlines(p)
    if parser_at(p, TOK_RBRACE) {
      break
    }
    let head = parser_expect_ident(p, "model statement")
    if head == "slices" {
      m.kind = MODEL_SLICES
      while parser_at(p, TOK_IDENT) && !parser_has_err(p) {
        m.slices.push(parser_next(p).text)
      }
      parser_end_line(p)
    } else if head == "carve" {
      m.kind = MODEL_CARVE
      while !parser_at(p, TOK_NEWLINE) && !parser_at(p, TOK_RBRACE) && !parser_at(p, TOK_EOF) && !parser_has_err(p) {
        let key = parser_expect_ident(p, "carve side")
        parser_expect_equals(p)
        let val = parser_expect_ident(p, "sprite name")
        if key == "top" {
          m.carve_top = val
        } else if key == "side" {
          m.carve_side = val
        } else if key == "front" {
          m.carve_front = val
        } else if key == "back" {
          m.carve_back = val
        } else {
          parser_fail_here(p, "unknown carve key '" + key + "'")
        }
      }
      parser_end_line(p)
    } else if head == "sphere" ||
      head == "torus" ||
      head == "cylinder" ||
      head == "box" ||
      head == "cone" {
      if head == "sphere" {
        m.kind = MODEL_SPHERE
      } else if head == "torus" {
        m.kind = MODEL_TORUS
      } else if head == "cylinder" {
        m.kind = MODEL_CYLINDER
      } else if head == "box" {
        m.kind = MODEL_BOX
      } else {
        m.kind = MODEL_CONE
      }
      while !parser_at(p, TOK_NEWLINE) && !parser_at(p, TOK_RBRACE) && !parser_at(p, TOK_EOF) && !parser_has_err(p) {
        let key = parser_expect_ident(p, "shape field")
        parser_expect_equals(p)
        if key == "size" {
          m.shape_size = parser_parse_int(p)
        } else if key == "slices" {
          m.shape_count = parser_parse_int(p)
        } else if key == "w" {
          m.shape_w = parser_parse_int(p)
        } else if key == "h" {
          m.shape_h = parser_parse_int(p)
        } else if key == "major" {
          m.shape_major = parser_parse_number(p)
        } else if key == "minor" {
          m.shape_minor = parser_parse_number(p)
        } else if key == "colors" {
          m.shape_colors = parse_shape_colors(p)
        } else if key == "style" {
          let s = parser_expect_ident(p, "shape style")
          m.shape_style = style_from_name(p, s)
        } else {
          parser_fail_here(p, "unknown shape field '" + key + "'")
        }
      }
      parser_end_line(p)
    } else if head == "normals" {
      m.normals = true
      parser_end_line(p)
    } else if head == "emissive" {
      let t = parser_peek(p)
      if t.kind == TOK_IDENT && t.text == "all" {
        ignore(parser_next(p))
        m.emissive_mode = 1
      } else {
        m.emissive_color = parser_expect_color(p)
        m.emissive_mode = 2
      }
      m.emissive_strength = parser_parse_int(p)
      parser_end_line(p)
    } else if head == "material" {
      if parser_at(p, TOK_EQUALS) {
        ignore(parser_next(p))
        m.material_ref = parser_expect_ident(p, "material name")
        parser_end_line(p)
      } else {
        if parser_at(p, TOK_NEWLINE) || parser_at(p, TOK_RBRACE) {
          parser_fail_here(p, "expected material fields after 'material'")
        } else {
          parse_material_kv_line(p, m.material, false)
          while !parser_at(p, TOK_NEWLINE) && !parser_at(p, TOK_RBRACE) && !parser_at(p, TOK_EOF) && !parser_has_err(p) {
            parse_material_kv_line(p, m.material, false)
          }
          parser_end_line(p)
        }
      }
    } else {
      parser_fail_here(p, "unknown model statement '" + head + "'")
      break
    }
  }
  ignore(parser_expect(p, TOK_RBRACE, "'}'"))
  doc.models.push(m)
}

///|
fn parse_rig(p : Parser, doc : DslDocument) -> Unit {
  let t0 = parser_peek(p)
  let name = parser_expect_ident(p, "rig name")
  ignore(parser_expect(p, TOK_LBRACE, "'{'"))
  let parts : Array[DslRigPartDef] = []
  parser_skip_newlines(p)
  while !parser_at(p, TOK_RBRACE) && !parser_at(p, TOK_EOF) && !parser_has_err(p) {
    parser_skip_newlines(p)
    if parser_at(p, TOK_RBRACE) {
      break
    }
    let line = parser_peek(p).line
    let col = parser_peek(p).col
    let head = parser_expect_ident(p, "rig statement")
    if head == "part" {
      let pn = parser_expect_ident(p, "part name")
      let part = DslRigPartDef::blank(line, col)
      part.name = pn
      while !parser_at(p, TOK_NEWLINE) && !parser_at(p, TOK_RBRACE) && !parser_at(p, TOK_EOF) && !parser_has_err(p) {
        let key = parser_expect_ident(p, "part field")
        parser_expect_equals(p)
        if key == "model" {
          part.model = parser_expect_ident(p, "model name")
        } else if key == "parent" {
          part.parent = parser_expect_ident(p, "parent part name")
        } else if key == "offset" {
          let (ox, oy, oz) = parser_parse_triple(p)
          part.offset_x = dsl_eval(ox, 0.0, 0.0)
          part.offset_y = dsl_eval(oy, 0.0, 0.0)
          part.offset_z = dsl_eval(oz, 0.0, 0.0)
        } else if key == "pivot" {
          let (px, py) = parser_parse_pair(p)
          part.pivot_x = dsl_eval(px, 0.0, 0.0)
          part.pivot_y = dsl_eval(py, 0.0, 0.0)
        } else if key == "yaw" {
          part.yaw = parser_parse_expr_value(p)
        } else if key == "offset_z" {
          part.offset_z = parser_eval_number(p)
        } else {
          parser_fail_here(p, "unknown part field '" + key + "'")
        }
      }
      parser_end_line(p)
      parts.push(part)
    } else {
      parser_fail(p, line, col, "unknown rig statement '" + head + "'")
      break
    }
  }
  ignore(parser_expect(p, TOK_RBRACE, "'}'"))
  doc.rigs.push({ name, parts, line: t0.line, col: t0.col })
}

///|
fn parse_clip(p : Parser, doc : DslDocument) -> Unit {
  let t0 = parser_peek(p)
  let name = parser_expect_ident(p, "clip name")
  ignore(parser_expect(p, TOK_LBRACE, "'{'"))
  let c = DslClipDef::blank(name, t0.line, t0.col)
  parser_skip_newlines(p)
  while !parser_at(p, TOK_RBRACE) && !parser_at(p, TOK_EOF) && !parser_has_err(p) {
    parser_skip_newlines(p)
    if parser_at(p, TOK_RBRACE) {
      break
    }
    let head = parser_expect_ident(p, "clip statement")
    if head == "frames" {
      while parser_at(p, TOK_IDENT) && !parser_has_err(p) {
        c.frames.push(parser_next(p).text)
      }
      parser_end_line(p)
    } else if head == "durations" {
      while (parser_at(p, TOK_NUM) || parser_at(p, TOK_MINUS)) && !parser_has_err(p) {
        c.durations.push(parser_parse_number(p))
      }
      parser_end_line(p)
    } else if head == "loop" {
      let mode = parser_expect_ident(p, "loop|once|pingpong")
      c.loop_mode = loop_name_to_mode(p, mode)
      parser_end_line(p)
    } else {
      parser_fail_here(p, "unknown clip statement '" + head + "'")
      break
    }
  }
  ignore(parser_expect(p, TOK_RBRACE, "'}'"))
  doc.clips.push(c)
}

///|
fn parse_camera_line(p : Parser, scene : DslSceneDef) -> Unit {
  if parser_at(p, TOK_IDENT) {
    let mode = parser_peek(p).text
    if mode == "orbit" || mode == "oblique" || mode == "flat" || mode == "iso" {
      ignore(parser_next(p))
      scene.camera.mode = mode
    }
  }
  while !parser_at(p, TOK_NEWLINE) && !parser_at(p, TOK_RBRACE) && !parser_at(p, TOK_EOF) && !parser_has_err(p) {
    let key = parser_expect_ident(p, "camera field")
    parser_expect_equals(p)
    if key == "origin" {
      let (x, y) = parser_parse_pair(p)
      scene.camera.origin_x = x
      scene.camera.origin_y = y
    } else if key == "target" {
      let (x, y) = parser_parse_pair(p)
      scene.camera.target_x = x
      scene.camera.target_y = y
    } else if key == "yaw" {
      scene.camera.yaw = parser_parse_expr_value(p)
    } else if key == "elevation" {
      scene.camera.elevation = parser_parse_expr_value(p)
    } else if key == "zoom" {
      scene.camera.zoom = parser_parse_expr_value(p)
    } else {
      parser_fail_here(p, "unknown camera field '" + key + "'")
    }
  }
  parser_end_line(p)
}

///|
fn parse_light_line(p : Parser, scene : DslSceneDef) -> Unit {
  while !parser_at(p, TOK_NEWLINE) && !parser_at(p, TOK_RBRACE) && !parser_at(p, TOK_EOF) && !parser_has_err(p) {
    let key = parser_expect_ident(p, "light field")
    parser_expect_equals(p)
    if key == "dir" {
      let (x, y, z) = parser_parse_triple(p)
      scene.light.x = dsl_eval(x, 0.0, 0.0)
      scene.light.y = dsl_eval(y, 0.0, 0.0)
      scene.light.z = dsl_eval(z, 0.0, 0.0)
    } else if key == "x" {
      scene.light.x = dsl_eval(parser_parse_expr_value(p), 0.0, 0.0)
    } else if key == "y" {
      scene.light.y = dsl_eval(parser_parse_expr_value(p), 0.0, 0.0)
    } else if key == "z" {
      scene.light.z = dsl_eval(parser_parse_expr_value(p), 0.0, 0.0)
    } else if key == "ambient" {
      scene.light.ambient = parser_parse_number(p)
    } else {
      parser_fail_here(p, "unknown light field '" + key + "'")
    }
  }
  parser_end_line(p)
}

///|
fn parse_pattern_style(p : Parser, name : String) -> Int32 {
  if name == "checker" {
    PATTERN_CHECKER
  } else if name == "stripes" {
    PATTERN_STRIPES
  } else if name == "brick" {
    PATTERN_BRICK
  } else {
    parser_fail_here(p, "unknown pattern kind '" + name + "'")
    PATTERN_CHECKER
  }
}

///|
fn parse_backdrop_op(
  p : Parser,
  line : Int32,
  col : Int32,
  parallax : Double,
) -> DslBackdropOp {
  let opname = parser_expect_ident(p, "backdrop operation")
  let kind = if opname == "gradient" {
    BD_GRADIENT
  } else if opname == "stars" {
    BD_STARS
  } else if opname == "glow" {
    BD_GLOW
  } else if opname == "ellipse" {
    BD_ELLIPSE
  } else if opname == "rect" {
    BD_RECT
  } else if opname == "line" {
    BD_LINE
  } else if opname == "polygon" {
    BD_POLYGON
  } else if opname == "text" {
    BD_TEXT
  } else if opname == "pattern" {
    BD_PATTERN
  } else if opname == "event_text" {
    BD_EVENT_TEXT
  } else if opname == "clouds" {
    BD_CLOUDS
  } else if opname == "water" {
    BD_WATER
  } else if opname == "rain" {
    BD_RAIN
  } else if opname == "snow" {
    BD_SNOW
  } else {
    parser_fail(p, line, col, "unknown backdrop operation '" + opname + "'")
    BD_RECT
  }
  let op = DslBackdropOp::blank(kind, line, col)
  op.parallax = parallax
  while !parser_at(p, TOK_NEWLINE) && !parser_at(p, TOK_RBRACE) && !parser_at(p, TOK_EOF) && !parser_has_err(p) {
    let key = parser_expect_ident(p, "backdrop field")
    parser_expect_equals(p)
    if key == "from" {
      op.color = parser_expect_color(p)
    } else if key == "to" {
      op.color2 = parser_expect_color(p)
    } else if key == "color" {
      op.color = parser_expect_color(p)
    } else if key == "color2" {
      op.color2 = parser_expect_color(p)
    } else if key == "x" {
      op.x = parser_parse_expr_value(p)
    } else if key == "y" {
      op.y = parser_parse_expr_value(p)
    } else if key == "w" {
      op.w = parser_parse_expr_value(p)
    } else if key == "h" {
      op.h = parser_parse_expr_value(p)
    } else if key == "x2" || key == "x1" {
      op.x2 = parser_parse_expr_value(p)
    } else if key == "y2" || key == "y1" {
      op.y2 = parser_parse_expr_value(p)
    } else if key == "cx" {
      op.x = parser_parse_expr_value(p)
    } else if key == "cy" {
      op.y = parser_parse_expr_value(p)
    } else if key == "rx" {
      op.rx = parser_parse_expr_value(p)
    } else if key == "ry" {
      op.ry = parser_parse_expr_value(p)
    } else if key == "alpha" {
      op.alpha = parser_parse_expr_value(p)
    } else if key == "text" {
      op.text = parser_expect(p, TOK_STR, "quoted text").text
    } else if key == "scale" {
      op.scale = parser_parse_int(p)
    } else if key == "count" {
      op.count = parser_parse_int(p)
    } else if key == "seed" {
      op.seed = parser_parse_int(p)
    } else if key == "y_max" {
      op.h = parser_parse_expr_value(p)
    } else if key == "speed" {
      op.speed = parser_parse_expr_value(p)
    } else if key == "thick" || key == "thickness" {
      op.thick = parser_parse_number(p)
    } else if key == "amp" || key == "amplitude" {
      op.amp = parser_parse_expr_value(p)
    } else if key == "step" || key == "gap" {
      op.step = parser_parse_expr_value(p)
    } else if key == "kind" {
      let name = parser_expect_ident(p, "checker|stripes|brick")
      op.style = parse_pattern_style(p, name)
    } else if key == "points" {
      ignore(parser_expect(p, TOK_LPAREN, "'('"))
      if !parser_at(p, TOK_RPAREN) {
        while true {
          op.points.push(parser_parse_expr_value(p))
          if parser_at(p, TOK_COMMA) {
            ignore(parser_next(p))
          } else {
            break
          }
        }
      }
      ignore(parser_expect(p, TOK_RPAREN, "')'"))
    } else if key == "colors" {
      ignore(parser_expect(p, TOK_LPAREN, "'('"))
      if !parser_at(p, TOK_RPAREN) {
        while true {
          op.colors.push(parser_expect_color(p))
          if parser_at(p, TOK_COMMA) {
            ignore(parser_next(p))
          } else {
            break
          }
        }
      }
      ignore(parser_expect(p, TOK_RPAREN, "')'"))
    } else {
      parser_fail_here(p, "unknown backdrop field '" + key + "'")
    }
  }
  parser_end_line(p)
  op
}

///|
fn parse_layer(
  p : Parser,
  scene : DslSceneDef,
  line : Int32,
  col : Int32,
) -> Unit {
  let _name = parser_expect_ident(p, "layer name")
  let mut parallax = 1.0
  while !parser_at(p, TOK_LBRACE) && !parser_at(p, TOK_NEWLINE) && !parser_at(p, TOK_EOF) && !parser_has_err(p) {
    let key = parser_expect_ident(p, "layer attribute")
    parser_expect_equals(p)
    if key == "parallax" {
      parallax = parser_eval_number(p)
    } else {
      parser_fail_here(p, "unknown layer attribute '" + key + "'")
    }
  }
  ignore(parser_expect(p, TOK_LBRACE, "'{'"))
  parser_skip_newlines(p)
  while !parser_at(p, TOK_RBRACE) && !parser_at(p, TOK_EOF) && !parser_has_err(p) {
    parser_skip_newlines(p)
    if parser_at(p, TOK_RBRACE) {
      break
    }
    let op_line = parser_peek(p).line
    let op_col = parser_peek(p).col
    if parser_at_ident(p, "backdrop") {
      ignore(parser_next(p))
      let op = parse_backdrop_op(p, op_line, op_col, parallax)
      scene.backdrops.push(op)
    } else {
      parser_fail_here(p, "layer body expects 'backdrop ...' lines")
      break
    }
  }
  ignore(parser_expect(p, TOK_RBRACE, "'}'"))
  ignore(line)
  ignore(col)
}

///|
fn parser_eval_number(p : Parser) -> Double {
  let e = parser_parse_expr_value(p)
  dsl_eval(e, 0.0, 0.0)
}

///|
fn parse_entity_line(
  p : Parser,
  scene : DslSceneDef,
  line : Int32,
  col : Int32,
) -> Unit {
  let name = parser_expect_ident(p, "entity name")
  let e = DslEntityDef::blank(name, line, col)
  while !parser_at(p, TOK_NEWLINE) && !parser_at(p, TOK_RBRACE) && !parser_at(p, TOK_EOF) && !parser_has_err(p) {
    let key = parser_expect_ident(p, "entity field")
    parser_expect_equals(p)
    if key == "model" {
      e.model = parser_expect_ident(p, "model name")
    } else if key == "sprite" {
      e.sprite = parser_expect_ident(p, "sprite name")
    } else if key == "clip" {
      e.clip = parser_expect_ident(p, "clip name")
    } else if key == "rig" {
      e.rig = parser_expect_ident(p, "rig name")
    } else if key == "at" {
      let (x, y, z) = parser_parse_triple(p)
      e.x = x
      e.y = y
      e.z = z
    } else if key == "x" {
      e.x = parser_parse_expr_value(p)
    } else if key == "y" {
      e.y = parser_parse_expr_value(p)
    } else if key == "z" {
      e.z = parser_parse_expr_value(p)
    } else if key == "yaw" {
      e.yaw = parser_parse_expr_value(p)
    } else if key == "pitch" {
      e.pitch = parser_parse_expr_value(p)
    } else if key == "roll" {
      e.roll = parser_parse_expr_value(p)
    } else if key == "sway_x" || key == "sway" {
      e.sway_x = parser_parse_expr_value(p)
    } else if key == "sway_phase" {
      e.sway_phase = parser_parse_expr_value(p)
    } else if key == "scale" {
      e.scale = parser_parse_expr_value(p)
    } else if key == "spacing" {
      e.spacing = parser_parse_expr_value(p)
    } else if key == "shadow" {
      e.shadow = parser_parse_expr_value(p)
    } else if key == "shadow_alpha" {
      e.shadow_alpha = parser_parse_expr_value(p)
    } else if key == "sort_bias" {
      e.sort_bias = parser_parse_expr_value(p)
    } else if key == "lit" {
      e.lit = parser_parse_bool(p)
    } else if key == "outlined" || key == "outline" {
      e.outlined = parser_parse_bool(p)
    } else if key == "outline_color" {
      e.outline_key = parser_expect_color(p)
    } else if key == "flip_x" || key == "flip" {
      e.flip_x = parser_parse_bool(p)
    } else if key == "material" {
      e.material_ref = parser_expect_ident(p, "material name")
    } else if key == "specular" {
      e.material.specular = parser_eval_number(p)
      e.material_custom = true
    } else if key == "shine" || key == "shininess" {
      e.material.shine = parser_eval_number(p)
      e.material_custom = true
    } else if key == "rim" {
      e.material.rim = parser_eval_number(p)
      e.material_custom = true
    } else if key == "bands" {
      e.material.bands = parser_parse_int(p)
      e.material_custom = true
    } else {
      parser_fail_here(p, "unknown entity field '" + key + "'")
    }
  }
  parser_end_line(p)
  scene.entities.push(e)
}

///|
fn parse_track(
  p : Parser,
  scene : DslSceneDef,
  line : Int32,
  col : Int32,
) -> Unit {
  let target = parser_expect_ident(p, "track entity name")
  if !parser_at_ident(p, "events") {
    parser_fail_here(p, "expected 'events' after track target")
  } else {
    ignore(parser_next(p))
  }
  ignore(parser_expect(p, TOK_LBRACE, "'{'"))
  let events : Array[DslEventDef] = []
  parser_skip_newlines(p)
  while !parser_at(p, TOK_RBRACE) && !parser_at(p, TOK_EOF) && !parser_has_err(p) {
    parser_skip_newlines(p)
    if parser_at(p, TOK_RBRACE) {
      break
    }
    let frame = parser_parse_int(p)
    let ev_name = parser_expect(p, TOK_STR, "event name string").text
    let value = parser_parse_int(p)
    events.push({ frame, name: ev_name, value })
  }
  ignore(parser_expect(p, TOK_RBRACE, "'}'"))
  scene.tracks.push({ target, events, line, col })
}

///|
fn parser_parse_six(p : Parser) -> (Double, Double, Double, Double, Double, Double) {
  let paren = parser_at(p, TOK_LPAREN)
  if paren {
    ignore(parser_next(p))
  }
  let a = parser_eval_number(p)
  ignore(parser_expect(p, TOK_COMMA, "','"))
  let b = parser_eval_number(p)
  ignore(parser_expect(p, TOK_COMMA, "','"))
  let c = parser_eval_number(p)
  ignore(parser_expect(p, TOK_COMMA, "','"))
  let d = parser_eval_number(p)
  ignore(parser_expect(p, TOK_COMMA, "','"))
  let e = parser_eval_number(p)
  ignore(parser_expect(p, TOK_COMMA, "','"))
  let f = parser_eval_number(p)
  if paren {
    ignore(parser_expect(p, TOK_RPAREN, "')'"))
  }
  (a, b, c, d, e, f)
}

///|
fn parse_physics(
  p : Parser,
  scene : DslSceneDef,
  line : Int32,
  col : Int32,
) -> Unit {
  ignore(parser_expect(p, TOK_LBRACE, "'{'"))
  let ph = DslPhysicsDef::default(line, col)
  parser_skip_newlines(p)
  while !parser_at(p, TOK_RBRACE) && !parser_at(p, TOK_EOF) && !parser_has_err(p) {
    parser_skip_newlines(p)
    if parser_at(p, TOK_RBRACE) {
      break
    }
    let head = parser_expect_ident(p, "physics statement")
    if head == "gravity" {
      parser_expect_equals(p)
      ph.gravity = parser_eval_number(p)
      parser_end_line(p)
    } else if head == "bounds" {
      parser_expect_equals(p)
      let (xmin, xmax, ymin, ymax, zmin, zmax) = parser_parse_six(p)
      ph.xmin = xmin
      ph.xmax = xmax
      ph.ymin = ymin
      ph.ymax = ymax
      ph.zmin = zmin
      ph.zmax = zmax
      parser_end_line(p)
    } else if head == "ball" {
      let b = DslPhysBallDef::blank(line, col)
      while !parser_at(p, TOK_NEWLINE) && !parser_at(p, TOK_RBRACE) && !parser_at(p, TOK_EOF) && !parser_has_err(p) {
        let key = parser_expect_ident(p, "ball field")
        parser_expect_equals(p)
        if key == "entity" {
          b.entity = parser_expect_ident(p, "entity name")
        } else if key == "radius" {
          b.radius = parser_eval_number(p)
        } else if key == "restitution" {
          b.restitution = parser_eval_number(p)
        } else if key == "velocity" {
          let (vx, vy, vz) = parser_parse_triple(p)
          b.vx = dsl_eval(vx, 0.0, 0.0)
          b.vy = dsl_eval(vy, 0.0, 0.0)
          b.vz = dsl_eval(vz, 0.0, 0.0)
        } else if key == "vx" {
          b.vx = parser_eval_number(p)
        } else if key == "vy" {
          b.vy = parser_eval_number(p)
        } else if key == "vz" {
          b.vz = parser_eval_number(p)
        } else {
          parser_fail_here(p, "unknown physics ball field '" + key + "'")
        }
      }
      parser_end_line(p)
      ph.balls.push(b)
    } else {
      parser_fail(p, line, col, "unknown physics statement '" + head + "'")
      break
    }
  }
  ignore(parser_expect(p, TOK_RBRACE, "'}'"))
  scene.physics = Some(ph)
}

///|
fn parse_scene(p : Parser, doc : DslDocument) -> Unit {
  let t0 = parser_peek(p)
  let name = parser_expect_ident(p, "scene name")
  let (w, h) = if parser_at(p, TOK_DIM) {
    let d = parser_next(p)
    (d.ival, d.ival2)
  } else {
    let ww = parser_parse_int(p)
    let hh = parser_parse_int(p)
    (ww, hh)
  }
  let scene = DslSceneDef::blank(name, t0.line, t0.col)
  scene.width = w
  scene.height = h
  while !parser_at(p, TOK_LBRACE) && !parser_at(p, TOK_NEWLINE) && !parser_at(p, TOK_EOF) && !parser_has_err(p) {
    let key = parser_expect_ident(p, "scene header attribute")
    parser_expect_equals(p)
    if key == "space" {
      let v = parser_expect_ident(p, "2d|2.5d|3d")
      if v == "2d" {
        scene.space = SPACE_2D
      } else if v == "2.5d" {
        scene.space = SPACE_25D
      } else if v == "3d" {
        scene.space = SPACE_3D
      } else {
        parser_fail_here(p, "unknown scene space '" + v + "'")
      }
    } else if key == "palette" {
      scene.palette = parser_expect_ident(p, "palette name")
    } else {
      parser_fail_here(p, "unknown scene header attribute '" + key + "'")
    }
  }
  ignore(parser_expect(p, TOK_LBRACE, "'{'"))
  parser_skip_newlines(p)
  while !parser_at(p, TOK_RBRACE) && !parser_at(p, TOK_EOF) && !parser_has_err(p) {
    parser_skip_newlines(p)
    if parser_at(p, TOK_RBRACE) {
      break
    }
    let line = parser_peek(p).line
    let col = parser_peek(p).col
    let head = parser_expect_ident(p, "scene statement")
    if head == "camera" {
      parse_camera_line(p, scene)
    } else if head == "light" {
      parse_light_line(p, scene)
    } else if head == "backdrop" {
      let op = parse_backdrop_op(p, line, col, 1.0)
      scene.backdrops.push(op)
    } else if head == "layer" {
      parse_layer(p, scene, line, col)
    } else if head == "entity" {
      parse_entity_line(p, scene, line, col)
    } else if head == "track" {
      parse_track(p, scene, line, col)
    } else if head == "physics" {
      parse_physics(p, scene, line, col)
    } else {
      parser_fail(p, line, col, "unknown scene statement '" + head + "'")
      break
    }
  }
  ignore(parser_expect(p, TOK_RBRACE, "'}'"))
  doc.scenes.push(scene)
}

///|
pub fn dsl_parse(source : String) -> Result[DslDocument, DslError] {
  match dsl_lex(source) {
    Err(e) => Err(e)
    Ok(toks) => {
      let p : Parser = { toks, pos: 0, err: None }
      let doc = DslDocument::new()
      parser_skip_newlines(p)
      while !parser_at(p, TOK_EOF) && !parser_has_err(p) {
        let t = parser_peek(p)
        let head = parser_expect_ident(p, "top-level keyword")
        if head == "palette" {
          parse_palette(p, doc)
        } else if head == "sprite" {
          parse_sprite(p, doc)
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
          parser_fail(p, t.line, t.col, "unknown top-level declaration '" + head + "'")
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
