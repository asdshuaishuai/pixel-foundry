///|
/// Recursive-descent expression parser used for `.pxs` transform/backdrop
/// expressions such as `"222 + 56 * sin(t * 0.26)"`.
priv struct ExprParser {
  chars : Array[Char]
  mut pos : Int32
  mut depth : Int32
  mut err : String?
}

///|
fn ex_is_digit(c : Char) -> Bool {
  let v = c.to_int()
  v >= 48 && v <= 57
}

///|
fn ex_is_ident_start(c : Char) -> Bool {
  let v = c.to_int()
  (v >= 65 && v <= 90) || (v >= 97 && v <= 122) || v == 95
}

///|
fn ex_is_ident_char(c : Char) -> Bool {
  ex_is_ident_start(c) || ex_is_digit(c)
}

///|
fn expr_fail(p : ExprParser, msg : String) -> Unit {
  match p.err {
    Some(_) => ()
    None => p.err = Some(msg)
  }
}

///|
fn expr_skip_ws(p : ExprParser) -> Unit {
  while p.pos < p.chars.length() {
    let v = p.chars[p.pos].to_int()
    if v == 32 || v == 9 || v == 10 || v == 13 {
      p.pos += 1
    } else {
      break
    }
  }
}

///|
fn expr_peek(p : ExprParser) -> Int32 {
  if p.pos < p.chars.length() {
    p.chars[p.pos].to_int()
  } else {
    -1
  }
}

///|
fn expr_parse_number(p : ExprParser) -> Double {
  expr_skip_ws(p)
  let start = p.pos
  let mut v = 0.0
  let mut any = false
  while p.pos < p.chars.length() && ex_is_digit(p.chars[p.pos]) {
    any = true
    v = v * 10.0 + (p.chars[p.pos].to_int() - 48).to_double()
    p.pos += 1
  }
  if p.pos < p.chars.length() && p.chars[p.pos].to_int() == 46 {
    p.pos += 1
    let mut frac = 0.1
    while p.pos < p.chars.length() && ex_is_digit(p.chars[p.pos]) {
      any = true
      v = v + (p.chars[p.pos].to_int() - 48).to_double() * frac
      frac = frac * 0.1
      p.pos += 1
    }
  }
  if !any {
    expr_fail(p, "expected number at char " + start.to_string())
  }
  v
}

///|
fn expr_parse_ident(p : ExprParser) -> String {
  expr_skip_ws(p)
  let sb = StringBuilder()
  while p.pos < p.chars.length() && ex_is_ident_char(p.chars[p.pos]) {
    sb.write_char(p.chars[p.pos])
    p.pos += 1
  }
  sb.to_string()
}

///|
fn expr_parse_add(p : ExprParser) -> DslExpr {
  let mut left = expr_parse_mul(p)
  while true {
    expr_skip_ws(p)
    let ch = expr_peek(p)
    if ch == 43 {
      p.pos += 1
      let right = expr_parse_mul(p)
      left = DslBin(DSLEXPR_ADD, left, right)
    } else if ch == 45 {
      p.pos += 1
      let right = expr_parse_mul(p)
      left = DslBin(DSLEXPR_SUB, left, right)
    } else {
      break
    }
  }
  left
}

///|
fn expr_parse_mul(p : ExprParser) -> DslExpr {
  let mut left = expr_parse_unary(p)
  while true {
    expr_skip_ws(p)
    let ch = expr_peek(p)
    if ch == 42 {
      p.pos += 1
      let right = expr_parse_unary(p)
      left = DslBin(DSLEXPR_MUL, left, right)
    } else if ch == 47 {
      p.pos += 1
      let right = expr_parse_unary(p)
      left = DslBin(DSLEXPR_DIV, left, right)
    } else {
      break
    }
  }
  left
}

///|
fn expr_parse_unary(p : ExprParser) -> DslExpr {
  // Unary operators do not need parser recursion: collect the leading run,
  // parse its primary once, then fold the negations from the inside out. Each
  // minus contributes one AST level, so stop before constructing a chain that
  // cannot pass the final iterative depth check.
  let mut negations = 0
  let mut scanning = true
  while scanning {
    expr_skip_ws(p)
    let ch = expr_peek(p)
    if ch == 45 {
      p.pos += 1
      negations += 1
      if negations > 127 {
        expr_fail(p, "expression nesting exceeds 128 levels")
        return DslNum(0.0)
      }
    } else if ch == 43 {
      p.pos += 1
    } else {
      scanning = false
    }
  }
  let mut result = expr_parse_primary(p)
  let mut i = negations
  while i > 0 {
    result = DslBin(DSLEXPR_SUB, DslNum(0.0), result)
    i -= 1
  }
  result
}

///|
fn expr_known_func(name : String) -> Bool {
  expr_func_arity(name) >= 0
}

///|
fn expr_func_arity(name : String) -> Int32 {
  if name == "sin" ||
    name == "cos" ||
    name == "tan" ||
    name == "abs" ||
    name == "floor" ||
    name == "sqrt" {
    1
  } else if name == "min" || name == "max" || name == "pow" {
    2
  } else if name == "clamp" {
    3
  } else {
    -1
  }
}

///|
fn expr_parse_primary(p : ExprParser) -> DslExpr {
  p.depth += 1
  if p.depth > 128 {
    expr_fail(p, "expression nesting exceeds 128 levels")
    p.depth -= 1
    return DslNum(0.0)
  }
  let result = expr_parse_primary_inner(p)
  p.depth -= 1
  result
}

///|
fn expr_parse_primary_inner(p : ExprParser) -> DslExpr {
  expr_skip_ws(p)
  let ch = expr_peek(p)
  if ch >= 48 && ch <= 57 {
    DslNum(expr_parse_number(p))
  } else if ch == 40 {
    p.pos += 1
    let inner = expr_parse_add(p)
    expr_skip_ws(p)
    if expr_peek(p) == 41 {
      p.pos += 1
    } else {
      expr_fail(p, "expected ')' in expression")
    }
    inner
  } else if (ch >= 65 && ch <= 90) || (ch >= 97 && ch <= 122) || ch == 95 {
    let name = expr_parse_ident(p)
    expr_skip_ws(p)
    if expr_peek(p) == 40 {
      p.pos += 1
      let args : Array[DslExpr] = []
      expr_skip_ws(p)
      if expr_peek(p) == 41 {
        p.pos += 1
      } else {
        while true {
          let arg = expr_parse_add(p)
          args.push(arg)
          expr_skip_ws(p)
          let c2 = expr_peek(p)
          if c2 == 44 {
            p.pos += 1
          } else if c2 == 41 {
            p.pos += 1
            break
          } else {
            expr_fail(p, "expected ',' or ')' in call to " + name)
            break
          }
        }
      }
      if !expr_known_func(name) {
        expr_fail(p, "unknown function '" + name + "'")
      } else if args.length() != expr_func_arity(name) {
        expr_fail(
          p,
          "function '" +
          name +
          "' expects " +
          expr_func_arity(name).to_string() +
          " argument(s)",
        )
      }
      DslCall(name, FixedArray::from_array(args))
    } else if name == "t" || name == "tick" || name == "pi" {
      DslVar(name)
    } else {
      expr_fail(p, "unknown variable '" + name + "'")
      DslNum(0.0)
    }
  } else {
    expr_fail(
      p,
      "unexpected character in expression at char " + p.pos.to_string(),
    )
    DslNum(0.0)
  }
}

///|
fn expr_depth_within(root : DslExpr, limit : Int32) -> Bool {
  let pending : Array[DslExpr] = [root]
  let depths : Array[Int32] = [1]
  let mut i = 0
  while i < pending.length() {
    let expr = pending[i]
    let depth = depths[i]
    i += 1
    if depth > limit {
      return false
    }
    match expr {
      DslNum(_) => ()
      DslVar(_) => ()
      DslBin(_, a, b) => {
        pending.push(a)
        depths.push(depth + 1)
        pending.push(b)
        depths.push(depth + 1)
      }
      DslCall(_, args) =>
        for arg in args {
          pending.push(arg)
          depths.push(depth + 1)
        }
    }
  }
  true
}

///|
pub fn dsl_parse_expr(source : String) -> Result[DslExpr, String] {
  let p = { chars: source.to_array(), pos: 0, depth: 0, err: None, }
  let e = expr_parse_add(p)
  expr_skip_ws(p)
  if p.pos < p.chars.length() {
    expr_fail(
      p,
      "unexpected trailing text in expression at char " + p.pos.to_string(),
    )
  }
  match p.err {
    Some(m) => Err(m)
    None =>
      if expr_depth_within(e, 128) {
        Ok(e)
      } else {
        Err("expression nesting exceeds 128 levels")
      }
  }
}

///|
fn expr_arg(
  args : FixedArray[DslExpr],
  i : Int32,
  t : Double,
  tick : Double,
) -> Double {
  if i < args.length() {
    dsl_eval(args[i], t, tick)
  } else {
    0.0
  }
}

///|
/// Deterministic expression evaluation. Variables: `t` seconds, `tick` 60 Hz
/// integer count, `pi`. Functions: sin/cos/tan/abs/floor/sqrt/min/max/clamp/pow.
pub fn dsl_eval(expr : DslExpr, t : Double, tick : Double) -> Double {
  match expr {
    DslNum(v) => v
    DslVar(name) =>
      if name == "t" {
        t
      } else if name == "tick" {
        tick
      } else if name == "pi" {
        3.141592653589793
      } else {
        0.0
      }
    DslBin(op, a, b) => {
      let av = dsl_eval(a, t, tick)
      let bv = dsl_eval(b, t, tick)
      if op == DSLEXPR_ADD {
        av + bv
      } else if op == DSLEXPR_SUB {
        av - bv
      } else if op == DSLEXPR_MUL {
        av * bv
      } else if bv == 0.0 {
        0.0
      } else {
        av / bv
      }
    }
    DslCall(name, args) =>
      if name == "sin" {
        @math.sin(expr_arg(args, 0, t, tick))
      } else if name == "cos" {
        @math.cos(expr_arg(args, 0, t, tick))
      } else if name == "tan" {
        @math.sin(expr_arg(args, 0, t, tick)) /
        @math.cos(expr_arg(args, 0, t, tick))
      } else if name == "abs" {
        let v = expr_arg(args, 0, t, tick)
        if v < 0.0 {
          -v
        } else {
          v
        }
      } else if name == "floor" {
        @math.floor(expr_arg(args, 0, t, tick))
      } else if name == "sqrt" {
        expr_arg(args, 0, t, tick).sqrt()
      } else if name == "min" {
        let a = expr_arg(args, 0, t, tick)
        let b = expr_arg(args, 1, t, tick)
        if a < b {
          a
        } else {
          b
        }
      } else if name == "max" {
        let a = expr_arg(args, 0, t, tick)
        let b = expr_arg(args, 1, t, tick)
        if a > b {
          a
        } else {
          b
        }
      } else if name == "clamp" {
        let v = expr_arg(args, 0, t, tick)
        let lo = expr_arg(args, 1, t, tick)
        let hi = expr_arg(args, 2, t, tick)
        if v < lo {
          lo
        } else if v > hi {
          hi
        } else {
          v
        }
      } else if name == "pow" {
        @math.pow(expr_arg(args, 0, t, tick), expr_arg(args, 1, t, tick))
      } else {
        0.0
      }
  }
}
