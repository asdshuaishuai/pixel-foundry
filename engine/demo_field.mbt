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
  copy_surface(g_field_bg, g_field)
  let phase = t * 0.12
  for gy in 0..<5 {
    for gx in 0..<6 {
      let world_x = gx.to_double() * 0.42 + phase
      let world_y = gy.to_double() * 0.38 - phase * 0.3
      let (nx, ny, _) = polynomial_normal2(world_x, world_y, 3.0, 17)
      let sx = 16 + gx * 23
      let sy = 30 + gy * 18
      let ex = sx.to_double() + nx * 10.0
      let ey = sy.to_double() + ny * 10.0
      draw_line_aa(g_field, sx, sy, round_int(ex), round_int(ey), c_ice, 1)
      g_field.set_pixel(sx, sy, c_yellow)
    }
  }
}
