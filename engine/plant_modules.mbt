///|
pub fn grammar_preset_count() -> Int32 {
  4
}

///|
pub fn grammar_preset_name(preset : Int32) -> String {
  if preset == 1 {
    "branching tree"
  } else if preset == 2 {
    "coral"
  } else if preset == 3 {
    "bush"
  } else {
    "fractal plant"
  }
}

///|
/// Built-in deterministic grammars. Custom axiom/rule sets can still call
/// `generate_grammar_3d` directly.
pub fn generate_grammar_preset(
  preset : Int32,
  derivation_step : Int32,
  angle_degrees : Double,
  step_length : Double,
  seed : Int32,
) -> GrammarPlant {
  let step = if derivation_step < 0 {
    0
  } else if derivation_step > 8 {
    8
  } else {
    derivation_step
  }
  let angle = if angle_degrees <= 0.0 {
    22.5
  } else if angle_degrees > 90.0 {
    90.0
  } else {
    angle_degrees
  }
  let distance = if step_length <= 0.0 {
    1.0
  } else if step_length > 4.0 {
    4.0
  } else {
    step_length
  }
  if preset == 1 {
    let rules : FixedArray[(String, String)] = FixedArray::from_array([
      ("F", "FF+[+F-F-F]-[-F+F+F]"),
    ])
    generate_grammar_3d("F", rules, step, angle, distance, seed, 0.035)
  } else if preset == 2 {
    let rules : FixedArray[(String, String)] = FixedArray::from_array([
      ("F", "F[+F][-F][&F][^F]FF"),
    ])
    generate_grammar_3d("F", rules, step, angle, distance, seed, 0.012)
  } else if preset == 3 {
    let rules : FixedArray[(String, String)] = FixedArray::from_array([
      ("X", "F[+X][-X]FX"),
      ("F", "FF"),
    ])
    generate_grammar_3d("X", rules, step, angle, distance, seed, 0.028)
  } else {
    let rules : FixedArray[(String, String)] = FixedArray::from_array([
      ("X", "F+[[X]-X]-F[-FX]+X"),
      ("F", "FF"),
    ])
    generate_grammar_3d("X", rules, step, angle, distance, seed, 0.018)
  }
}
