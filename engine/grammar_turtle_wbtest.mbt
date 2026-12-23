///|
fn grammar_test_abs(value : Double) -> Double {
  if value < 0.0 {
    -value
  } else {
    value
  }
}

///|
test "Vec3: dot, cross, normalization and Rodrigues rotation" {
  let x = Vec3::new(1.0, 0.0, 0.0)
  let y = Vec3::new(0.0, 1.0, 0.0)
  let z = Vec3::new(0.0, 0.0, 1.0)
  assert_eq(Vec3::dot(x, y), 0.0)
  assert_eq(Vec3::cross(x, y).x, 0.0)
  assert_eq(Vec3::cross(x, y).y, 0.0)
  assert_eq(Vec3::cross(x, y).z, 1.0)
  assert_true(
    grammar_test_abs(Vec3::new(3.0, 4.0, 0.0).length() - 5.0) < 0.000001,
  )
  let rotated = x.rotate_axis(z, 1.5707963267948966)
  assert_true(grammar_test_abs(rotated.x) < 0.000001)
  assert_true(grammar_test_abs(rotated.y - 1.0) < 0.000001)
}

///|
test "GrammarTurtle: deterministic geometry and derivation growth" {
  let first = generate_grammar_preset(0, 2, 22.5, 1.0, 7)
  let second = generate_grammar_preset(0, 2, 22.5, 1.0, 7)
  assert_eq(first.segment_data(), second.segment_data())
  assert_eq(first.leaf_data(), second.leaf_data())
  assert_eq(first.derivation_step, 2)
  let step1 = generate_grammar_preset(0, 1, 22.5, 1.0, 7)
  let step2 = generate_grammar_preset(0, 2, 22.5, 1.0, 7)
  assert_true(step1.segment_count() > 0)
  assert_true(step2.segment_count() > step1.segment_count())
  assert_eq(grammar_preset_count(), 4)
  assert_eq(grammar_preset_name(1), "branching tree")
}

///|
test "GrammarTurtle: branch stack restores position and width" {
  let plant = interpret_grammar_3d("F[+F]F", 25.0, 1.0, 3, 0.0)
  assert_eq(plant.segment_count(), 3)
  let data = plant.segment_data()
  assert_eq(data[16], data[3])
  assert_eq(data[17], data[4])
  assert_eq(data[18], data[5])
  assert_eq(data[22], data[14])
}

///|
test "GrammarTurtle: pitch creates true 3D branches and leaves are explicit" {
  let plant = interpret_grammar_3d("F^F&FL", 30.0, 1.0, 5, 0.0)
  assert_eq(plant.segment_count(), 3)
  assert_eq(plant.leaf_count(), 1)
  let data = plant.segment_data()
  assert_true(data[13] > data[5])
  assert_true(data[12] > 0.1)
  let leaves = plant.leaf_data()
  assert_eq(leaves.length(), 6)
  assert_true(leaves[3] > 0.0)
}

///|
test "GrammarTurtle: hostile string hits the hard segment cap" {
  let source = StringBuilder()
  for _ in 0..<5000 {
    source.write_string("F")
  }
  let plant = interpret_grammar_3d(source.to_string(), 20.0, 1.0, 1, 0.0)
  assert_eq(plant.segment_count(), 4096)
}

///|
test "GrammarTurtle: pixel renderer is deterministic and non-empty" {
  let plant = generate_grammar_preset(1, 3, 25.0, 0.8, 11)
  let camera = OrbitCamera::new(48.0, 84.0, 0.35, 0.72, 1.0)
  let first = Surface::new(96, 96)
  let second = Surface::new(96, 96)
  draw_grammar_plant(
    first,
    camera,
    plant,
    1.0,
    rgb(120, 82, 45),
    rgb(70, 180, 80),
    30,
  )
  draw_grammar_plant(
    second,
    camera,
    plant,
    1.0,
    rgb(120, 82, 45),
    rgb(70, 180, 80),
    30,
  )
  assert_eq(first.pixels, second.pixels)
  assert_true(first.pixels != FixedArray::make(96 * 96, 0))
}
