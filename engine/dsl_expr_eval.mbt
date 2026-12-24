///|
fn expr_arg(
  args : FixedArray[DslExpr],
  i : Int32,
  t : Double,
  tick : Double,
  env : DslParamEnv,
) -> Double {
  if i < args.length() {
    dsl_eval_with_env(args[i], t, tick, env)
  } else {
    0.0
  }
}

///|
/// Deterministic expression evaluation with a scene parameter environment.
/// Built-ins remain `t` seconds, `tick` 60 Hz count and `pi`.
pub fn dsl_eval_with_env(
  expr : DslExpr,
  t : Double,
  tick : Double,
  env : DslParamEnv,
) -> Double {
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
        env.lookup(name)
      }
    DslBin(op, a, b) => {
      let av = dsl_eval_with_env(a, t, tick, env)
      let bv = dsl_eval_with_env(b, t, tick, env)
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
        @math.sin(expr_arg(args, 0, t, tick, env))
      } else if name == "cos" {
        @math.cos(expr_arg(args, 0, t, tick, env))
      } else if name == "tan" {
        @math.sin(expr_arg(args, 0, t, tick, env)) /
        @math.cos(expr_arg(args, 0, t, tick, env))
      } else if name == "abs" {
        let v = expr_arg(args, 0, t, tick, env)
        if v < 0.0 {
          -v
        } else {
          v
        }
      } else if name == "floor" {
        @math.floor(expr_arg(args, 0, t, tick, env))
      } else if name == "sqrt" {
        expr_arg(args, 0, t, tick, env).sqrt()
      } else if name == "min" {
        let a = expr_arg(args, 0, t, tick, env)
        let b = expr_arg(args, 1, t, tick, env)
        if a < b {
          a
        } else {
          b
        }
      } else if name == "max" {
        let a = expr_arg(args, 0, t, tick, env)
        let b = expr_arg(args, 1, t, tick, env)
        if a > b {
          a
        } else {
          b
        }
      } else if name == "clamp" {
        let v = expr_arg(args, 0, t, tick, env)
        let lo = expr_arg(args, 1, t, tick, env)
        let hi = expr_arg(args, 2, t, tick, env)
        if v < lo {
          lo
        } else if v > hi {
          hi
        } else {
          v
        }
      } else if name == "pow" {
        @math.pow(
          expr_arg(args, 0, t, tick, env),
          expr_arg(args, 1, t, tick, env),
        )
      } else {
        0.0
      }
  }
}

///|
/// Backward-compatible expression evaluator. Scene-aware callers should use
/// `dsl_eval_with_env`; this wrapper deliberately has no parameters.
pub fn dsl_eval(expr : DslExpr, t : Double, tick : Double) -> Double {
  dsl_eval_with_env(expr, t, tick, DslParamEnv::empty())
}
