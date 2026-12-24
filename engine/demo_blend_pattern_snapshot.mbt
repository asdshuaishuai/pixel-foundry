///|
fn build_blend_bg() -> Surface {
  let s = Surface::new(320, 132)
  s.clear(mix(c_ink, c_navy, 0.38))
  let grid = mix(c_ink, c_slate, 0.28)
  let mut x = 10
  while x < 312 {
    draw_line(s, x, 8, x, 124, grid)
    x += 12
  }
  let mut y = 8
  while y < 128 {
    draw_line(s, 10, y, 310, y, grid)
    y += 12
  }
  draw_line(s, 158, 12, 158, 120, mix(c_slate, c_ink, 0.3))
  let label = mix(c_steel, c_slate, 0.25)
  ignore(draw_text(s, 12, 10, "PALETTE REMAP", label, 1))
  ignore(draw_text(s, 176, 10, "BLEND MODES", label, 1))
  let orb_labels = ["AQUA", "EMBER", "MOSS", "ROSE"]
  for i in 0..<4 {
    draw_text_centered(s, 24 + i * 36, 64, orb_labels[i], label, 1)
  }
  let blend_labels = ["NORM", "ADD", "MUL", "SCRN"]
  for i in 0..<4 {
    draw_text_centered(s, 180 + i * 38, 64, blend_labels[i], label, 1)
  }
  s
}

///|
let g_blend : Surface = Surface::new(320, 132)

///|
let g_blend_bg : Surface = build_blend_bg()

///|
let g_palette_orbs : FixedArray[Sprite2D] = build_palette_orbs()

///|
/// 06 Palette & Blend Lab: left side re-colours one flat-palette orb through
/// `PaletteMap` into four themes; right side composites an identical orange
/// overlay circle over a blue base using NORMAL / ADD / MULTIPLY / SCREEN.
fn render_blend(t : Double) -> Unit {
  labs_draw_blend(g_blend, LabParams::default(), t, g_lab_render_context)
}

///|
fn build_pattern_bg() -> Surface {
  let s = Surface::new(320, 132)
  s.clear(mix(c_ink, c_navy, 0.38))
  let grid = mix(c_ink, c_slate, 0.26)
  let mut x = 10
  while x < 312 {
    draw_line(s, x, 8, x, 124, grid)
    x += 12
  }
  let mut y = 8
  while y < 128 {
    draw_line(s, 10, y, 310, y, grid)
    y += 12
  }
  stroke_rect(s, 12, 32, 80, 80, mix(c_slate, c_steel, 0.25), 1)
  stroke_rect(s, 112, 32, 80, 80, mix(c_slate, c_steel, 0.25), 1)
  s.fill_rect_mode(212, 32, 80, 80, mix(c_ink, c_navy, 0.65), BLEND_NORMAL)
  stroke_rect(s, 212, 32, 80, 80, mix(c_slate, c_steel, 0.25), 1)
  let label = mix(c_steel, c_slate, 0.25)
  ignore(draw_text(s, 12, 8, "PATTERN LAB", label, 1))
  draw_text_centered(s, 52, 20, "CHECKER", label, 1)
  draw_text_centered(s, 152, 20, "BRICK", label, 1)
  draw_text_centered(s, 252, 20, "SUN RAY", label, 1)
  s
}

///|
let g_pattern : Surface = Surface::new(320, 132)

///|
let g_pattern_bg : Surface = build_pattern_bg()

///|
let g_pattern_brushes : FixedArray[PatternBrush] = build_pattern_brushes()

///|
/// 07 Pattern Lab: an 8x8 checker and a 12x8 brick tile scroll through
/// `fill_pattern`; on the right a rotating sunburst is drawn with
/// `stroke_pattern_line` (thickness 3) using a transparent diagonal-stripe tile.
fn render_pattern(t : Double) -> Unit {
  labs_draw_pattern(g_pattern, LabParams::default(), t, g_lab_render_context)
}

///|
fn build_snapshot_bg() -> Surface {
  let s = Surface::new(320, 132)
  s.clear(mix(c_ink, c_navy, 0.38))
  let grid = mix(c_ink, c_slate, 0.26)
  let mut x = 10
  while x < 312 {
    draw_line(s, x, 8, x, 124, grid)
    x += 12
  }
  let mut y = 8
  while y < 128 {
    draw_line(s, 10, y, 310, y, grid)
    y += 12
  }
  s.fill_rect(12, 28, 132, 92, mix(c_ink, c_navy, 0.65))
  s.fill_rect(176, 28, 132, 92, mix(c_ink, c_navy, 0.65))
  stroke_rect(s, 12, 28, 132, 92, mix(c_slate, c_steel, 0.25), 1)
  stroke_rect(s, 176, 28, 132, 92, mix(c_slate, c_steel, 0.25), 1)
  let label = mix(c_steel, c_slate, 0.25)
  ignore(draw_text(s, 12, 4, "SNAPSHOT LAB", label, 1))
  draw_text_centered(s, 78, 16, "LIVE", label, 1)
  draw_text_centered(s, 242, 16, "RESTORED RLE", label, 1)
  s
}

///|
let g_snapshot : Surface = Surface::new(320, 132)

///|
let g_snapshot_bg : Surface = build_snapshot_bg()

///|
/// 08 Snapshot Lab: every 0.75 s boundary the live 60x40 canvas is snapshotted,
/// RLE-encoded, decoded and restored into a second surface. The right pane
/// therefore lags the live left pane and shows the round-trip result; the
/// bottom line reports token count and MATCH/DIFF status.
fn render_snapshot(t : Double) -> Unit {
  labs_draw_snapshot(g_snapshot, LabParams::default(), t, g_lab_render_context)
}
