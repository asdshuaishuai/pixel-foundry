///|
/// Expand a deterministic L-system. Rules are single-character predecessor
/// strings; output is capped to keep hostile grammars from exhausting memory.
pub fn lsystem_expand(
  axiom : String,
  rules : FixedArray[(String, String)],
  iterations : Int32,
  max_chars : Int32,
) -> String {
  let levels = if iterations < 0 {
    0
  } else if iterations > 8 {
    8
  } else {
    iterations
  }
  let cap = if max_chars < 16 {
    16
  } else if max_chars > 262144 {
    262144
  } else {
    max_chars
  }
  let mut current = axiom
  for _ in 0..<levels {
    let output = StringBuilder()
    let mut written = 0
    let chars = current.to_array()
    for ch in chars {
      let key = ch.to_string()
      let mut replacement = key
      let mut matched = false
      for i in 0..<rules.length() {
        let (from, to) = rules[i]
        if from == key {
          replacement = to
          matched = true
          break
        }
      }
      ignore(matched)
      output.write_string(replacement)
      written += replacement.length()
      if written >= cap {
        break
      }
    }
    current = output.to_string()
    if current.length() >= cap {
      break
    }
  }
  current
}

///|
fn lsystem_turn(heading : Double, angle : Double) -> Double {
  let mut next = heading + angle
  while next >= 6.283185307179586 {
    next -= 6.283185307179586
  }
  while next < 0.0 {
    next += 6.283185307179586
  }
  next
}

///|
/// Render an L-system with a 2D turtle: F/G draw, f moves, +/- turn, [ ] push
/// and restore the turtle state.
pub fn draw_lsystem(
  surface : Surface,
  start_x : Double,
  start_y : Double,
  axiom : String,
  rules : FixedArray[(String, String)],
  iterations : Int32,
  angle_degrees : Double,
  step : Double,
  color : Int32,
  thickness : Int32,
) -> Unit {
  let source = lsystem_expand(axiom, rules, iterations, 131072)
  let angle = angle_degrees * 0.017453292519943295
  let mut x = start_x
  let mut y = start_y
  let mut heading = -1.5707963267948966
  let stack : Array[(Double, Double, Double)] = []
  for ch in source.to_array() {
    let code = ch.to_int()
    if code == 70 || code == 71 {
      let next_x = x + @math.cos(heading) * step
      let next_y = y + @math.sin(heading) * step
      draw_line_thick(
        surface,
        round_int(x),
        round_int(y),
        round_int(next_x),
        round_int(next_y),
        color,
        thickness,
      )
      x = next_x
      y = next_y
    } else if code == 102 {
      x += @math.cos(heading) * step
      y += @math.sin(heading) * step
    } else if code == 43 {
      heading = lsystem_turn(heading, angle)
    } else if code == 45 {
      heading = lsystem_turn(heading, -angle)
    } else if code == 91 {
      stack.push((x, y, heading))
    } else if code == 93 {
      match stack.pop() {
        Some((saved_x, saved_y, saved_heading)) => {
          x = saved_x
          y = saved_y
          heading = saved_heading
        }
        None => ()
      }
    }
  }
}

///|
/// Classic fractal plant: X -> F+[[X]-X]-F[-FX]+X, F -> FF.
pub fn draw_fractal_plant(
  surface : Surface,
  cx : Double,
  cy : Double,
  iterations : Int32,
  angle_degrees : Double,
  step : Double,
  color : Int32,
  thickness : Int32,
) -> Unit {
  let rules : FixedArray[(String, String)] = FixedArray::from_array([
    ("X", "F+[[X]-X]-F[-FX]+X"),
    ("F", "FF"),
  ])
  draw_lsystem(
    surface, cx, cy, "X", rules, iterations, angle_degrees, step, color, thickness,
  )
}
