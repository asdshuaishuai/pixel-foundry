///|
let g_field : Surface = Surface::new(320, 132)

///|
fn build_field_bg() -> Surface {
  let s = Surface::new(320, 132)
  s.clear(rgb(8, 12, 24))
  draw_grid(s, 0, 0, 320, 132, 16, rgb(20, 30, 52))
  let label = c_steel
  ignore(draw_text(s, 8, 6, "POLYNOMIAL TERRAIN", label, 1))
  ignore(draw_text(s, 160, 6, "MARBLE", label, 1))
  ignore(draw_text(s, 240, 6, "WOOD", label, 1))
  ignore(draw_text(s, 160, 82, "STONE", label, 1))
  draw_polynomial_terrain(
    s,
    8,
    20,
    144,
    100,
    11.0,
    17,
    rgb(12, 42, 28),
    c_green,
    c_orange,
    c_white,
  )
  draw_marble_rect(
    s,
    160,
    20,
    72,
    48,
    9.0,
    5,
    rgb(25, 25, 35),
    rgb(235, 225, 215),
  )
  draw_wood_rect(s, 240, 20, 72, 48, 6.0, 9, rgb(45, 24, 12), rgb(215, 150, 80))
  draw_stone_rect(
    s,
    160,
    92,
    152,
    28,
    7.0,
    13,
    rgb(28, 28, 34),
    rgb(185, 185, 175),
  )
  s
}

///|
let g_field_bg : Surface = build_field_bg()

///|
fn render_field(t : Double) -> Unit {
  labs_draw_field(g_field, LabParams::default(), t, g_lab_render_context)
}
