///|
let g_grammar_demo : Surface = Surface::new(320, 132)

///|
fn grammar_steps(preset : Int32) -> FixedArray[GrammarPlant] {
  let empty = generate_grammar_preset(preset, 0, 22.5, 0.7, 17)
  let output = FixedArray::make(5, empty)
  for step in 0..<5 {
    output[step] = generate_grammar_preset(preset, step, 22.5, 0.7, 17)
  }
  output
}

///|
let g_grammar_plant_steps : FixedArray[GrammarPlant] = grammar_steps(0)

///|
let g_grammar_tree_steps : FixedArray[GrammarPlant] = grammar_steps(1)

///|
let g_grammar_coral_steps : FixedArray[GrammarPlant] = grammar_steps(2)

///|
fn build_grammar_demo_bg() -> Surface {
  let surface = Surface::new(320, 132)
  surface.clear(rgb(7, 14, 18))
  draw_grid(surface, 0, 0, 320, 132, 16, rgb(17, 31, 36))
  ignore(draw_text(surface, 8, 6, "FRACTAL PLANT", c_steel, 1))
  ignore(draw_text(surface, 112, 6, "BRANCHING TREE", c_steel, 1))
  ignore(draw_text(surface, 224, 6, "CORAL", c_steel, 1))
  surface
}

///|
let g_grammar_demo_bg : Surface = build_grammar_demo_bg()

///|
fn render_grammar_demo(t : Double) -> Unit {
  copy_surface(g_grammar_demo_bg, g_grammar_demo)
  let step = 1 + @math.floor(t * 0.7).to_int() % 4
  let yaw = t * 0.18
  let plant_camera = OrbitCamera::new(56.0, 116.0, yaw, 0.72, 0.9)
  let tree_camera = OrbitCamera::new(160.0, 116.0, -yaw * 0.8, 0.72, 0.8)
  let coral_camera = OrbitCamera::new(264.0, 116.0, yaw * 0.65, 0.76, 0.9)
  draw_grammar_plant(
    g_grammar_demo,
    plant_camera,
    g_grammar_plant_steps[step],
    1.0,
    rgb(105, 72, 42),
    rgb(65, 190, 85),
    28,
  )
  draw_grammar_plant(
    g_grammar_demo,
    tree_camera,
    g_grammar_tree_steps[step],
    1.0,
    rgb(125, 88, 52),
    rgb(85, 175, 75),
    32,
  )
  draw_grammar_plant(
    g_grammar_demo,
    coral_camera,
    g_grammar_coral_steps[step],
    1.0,
    rgb(170, 95, 105),
    rgb(240, 130, 150),
    24,
  )
  let label = "STEP " + step.to_string()
  ignore(draw_text(g_grammar_demo, 144, 120, label, c_steel, 1))
}
