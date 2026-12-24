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
  labs_draw_grammar(
    g_grammar_demo,
    LabParams::default(),
    t,
    g_lab_render_context,
  )
}
