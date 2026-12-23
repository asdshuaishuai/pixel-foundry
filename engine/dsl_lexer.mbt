///|
/// Token kinds for the .pxs DSL lexer.
const TOK_IDENT : Int32 = 0

///|
const TOK_NUM : Int32 = 1

///|
const TOK_STR : Int32 = 2

///|
const TOK_HEX : Int32 = 3

///|
const TOK_DIM : Int32 = 4

///|
const TOK_LBRACE : Int32 = 5

///|
const TOK_RBRACE : Int32 = 6

///|
const TOK_LPAREN : Int32 = 7

///|
const TOK_RPAREN : Int32 = 8

///|
const TOK_EQUALS : Int32 = 9

///|
const TOK_COMMA : Int32 = 10

///|
const TOK_MINUS : Int32 = 11

///|
const TOK_NEWLINE : Int32 = 12

///|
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
  { kind, text: "", num: 0.0, ival: 0, ival2: 0, line, col, }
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
    } else if v == 47 &&
      lx.pos + 1 < lx.chars.length() &&
      lx.chars[lx.pos + 1] == '/' {
      lx.pos += 2
      lx.col += 2
      while lx.pos < lx.chars.length() && lx.chars[lx.pos].to_int() != 10 {
        lx.pos += 1
        lx.col += 1
      }
    } else if v == 123 {
      lx.toks.push(dsl_tok(TOK_LBRACE, line, col))
      lx.pos += 1
      lx.col += 1
    } else if v == 125 {
      lx.toks.push(dsl_tok(TOK_RBRACE, line, col))
      lx.pos += 1
      lx.col += 1
    } else if v == 40 {
      lx.toks.push(dsl_tok(TOK_LPAREN, line, col))
      lx.pos += 1
      lx.col += 1
    } else if v == 41 {
      lx.toks.push(dsl_tok(TOK_RPAREN, line, col))
      lx.pos += 1
      lx.col += 1
    } else if v == 61 {
      lx.toks.push(dsl_tok(TOK_EQUALS, line, col))
      lx.pos += 1
      lx.col += 1
    } else if v == 44 {
      lx.toks.push(dsl_tok(TOK_COMMA, line, col))
      lx.pos += 1
      lx.col += 1
    } else if v == 45 {
      lx.toks.push(dsl_tok(TOK_MINUS, line, col))
      lx.pos += 1
      lx.col += 1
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
      let mut num = 0.0
      while lx.pos < lx.chars.length() &&
            dsl_code_is_digit(lx.chars[lx.pos].to_int()) {
        num = num * 10.0 + (lx.chars[lx.pos].to_int() - 48).to_double()
        sb.write_char(lx.chars[lx.pos])
        lx.pos += 1
        lx.col += 1
      }
      let int_part = num
      let mut has_dot = false
      if lx.pos < lx.chars.length() && lx.chars[lx.pos].to_int() == 46 {
        has_dot = true
        sb.write_char('.')
        lx.pos += 1
        lx.col += 1
        let mut frac = 0.1
        while lx.pos < lx.chars.length() &&
              dsl_code_is_digit(lx.chars[lx.pos].to_int()) {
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
        let mut dim_height = 0.0
        let mut any = false
        while lx.pos < lx.chars.length() &&
              dsl_code_is_digit(lx.chars[lx.pos].to_int()) {
          any = true
          dim_height = dim_height * 10.0 +
            (lx.chars[lx.pos].to_int() - 48).to_double()
          lx.pos += 1
          lx.col += 1
        }
        if any {
          if int_part > 2147483647.0 || dim_height > 2147483647.0 {
            dsl_lexer_fail(lx, line, col, "dimension value is too large")
          } else {
            let t = dsl_tok(TOK_DIM, line, col)
            t.ival = int_part.to_int()
            t.ival2 = dim_height.to_int()
            lx.toks.push(t)
          }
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
      while lx.pos < lx.chars.length() &&
            dsl_code_is_ident(lx.chars[lx.pos].to_int()) {
        sb.write_char(lx.chars[lx.pos])
        lx.pos += 1
        lx.col += 1
      }
      let t = dsl_tok(TOK_IDENT, line, col)
      t.text = sb.to_string()
      lx.toks.push(t)
    } else {
      dsl_lexer_fail(lx, line, col, "unexpected character")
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
