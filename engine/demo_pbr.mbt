///|
let g_pbr : Surface = Surface::new(320, 132)

///|
fn build_pbr_bg() -> Surface {
  let s = Surface::new(320, 132)
  s.clear(rgb(8, 12, 24))
  draw_grid(s, 0, 0, 320, 132, 16, rgb(20, 30, 52))
  ignore(draw_text(s, 8, 6, "METALLIC", c_steel, 1))
  ignore(draw_text(s, 112, 6, "ROUGH DIELECTRIC", c_steel, 1))
  ignore(draw_text(s, 224, 6, "COATED", c_steel, 1))
  s
}

///|
let g_pbr_bg : Surface = build_pbr_bg()

///|
fn render_pbr(t : Double) -> Unit {
  labs_draw_pbr(g_pbr, LabParams::default(), t, g_lab_render_context)
}
