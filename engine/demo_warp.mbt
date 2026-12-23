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
  copy_surface(g_warp_bg, g_warp)
  let x = 0.45 + @math.sin(t * 0.7) * 0.22
  let y = 0.35 + @math.cos(t * 0.9) * 0.18
  let (px, py) = warp_eval(warp_preset(3), x, y)
  let sx = 200 + round_int((px.value - x) * 70.0)
  let sy = 66 + round_int((py.value - y) * 70.0)
  let (nx, ny, _) = warp_normal(warp_preset(3), x, y, 52, 2.0)
  draw_line_aa(
    g_warp,
    sx,
    sy,
    sx + round_int(nx * 14.0),
    sy + round_int(ny * 14.0),
    c_yellow,
    1,
  )
  g_warp.set_pixel(sx, sy, c_white)
}
