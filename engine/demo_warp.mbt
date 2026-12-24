///|
let g_warp : Surface = Surface::new(320, 132)

///|
fn build_warp_bg() -> Surface {
  let s = Surface::new(320, 132)
  s.clear(rgb(8, 12, 24))
  draw_grid(s, 0, 0, 320, 132, 16, rgb(20, 30, 52))
  let names = ["MARBLE", "CLOUD", "STONE", "SWIRL", "TERRAIN"]
  let lows = [c_ink, rgb(16, 24, 48), rgb(30, 30, 36), c_navy, rgb(12, 42, 28)]
  let highs = [c_white, c_ice, c_steel, c_cyan, c_lime]
  for i in 0..<5 {
    let x = 8 + i * 64
    ignore(draw_text(s, x + 4, 6, names[i], c_steel, 1))
    draw_warped_rect(
      s,
      x,
      20,
      56,
      92,
      warp_preset(i),
      12.0,
      31 + i * 7,
      lows[i],
      highs[i],
    )
  }
  s
}

///|
let g_warp_bg : Surface = build_warp_bg()

///|
fn render_warp(t : Double) -> Unit {
  labs_draw_warp(g_warp, LabParams::default(), t, g_lab_render_context)
}
