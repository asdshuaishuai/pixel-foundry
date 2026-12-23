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
let g_blend_layer : Surface = Surface::new(20, 20)

///|
let g_palette_orbs : FixedArray[Sprite2D] = build_palette_orbs()

///|
/// 06 Palette & Blend Lab: left side re-colours one flat-palette orb through
/// `PaletteMap` into four themes; right side composites an identical orange
/// overlay circle over a blue base using NORMAL / ADD / MULTIPLY / SCREEN.
fn render_blend(t : Double) -> Unit {
  copy_surface(g_blend_bg, g_blend)
  for i in 0..<4 {
    let bob = round_int(@math.sin(t * 1.8 + i.to_double()) * 2.0)
    draw_sprite(
      g_blend,
      g_palette_orbs[i],
      8 + i * 36,
      26 + bob,
      2,
      false,
      false,
    )
  }
  let modes = FixedArray::from_array([
    BLEND_NORMAL,
    BLEND_ADD,
    BLEND_MULTIPLY,
    BLEND_SCREEN,
  ])
  let base_col = rgb(70, 130, 205)
  let over_col = rgb(255, 145, 40)
  for i in 0..<4 {
    let cx = 180 + i * 38
    draw_circle(g_blend, cx, 42, 11, base_col, true)
    draw_circle(g_blend, cx - 3, 39, 5, mix(base_col, c_white, 0.22), true)
    g_blend_layer.clear(TRANSPARENT)
    draw_circle(g_blend_layer, 10, 10, 9, over_col, true)
    draw_circle(g_blend_layer, 8, 8, 4, mix(over_col, c_yellow, 0.35), true)
    blit_surface_mode(g_blend, g_blend_layer, cx - 10, 32, modes[i])
  }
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
  copy_surface(g_pattern_bg, g_pattern)
  let off_x = round_int(t * 6.0) % 8
  let off_y = round_int(t * 3.0) % 8
  fill_pattern(
    g_pattern,
    g_pattern_brushes[0],
    12,
    32,
    80,
    80,
    off_x,
    0,
    BLEND_NORMAL,
  )
  fill_pattern(
    g_pattern,
    g_pattern_brushes[1],
    112,
    32,
    80,
    80,
    0,
    off_y,
    BLEND_NORMAL,
  )
  let cx = 252
  let cy = 72
  let slider = round_int(t * 5.0) % 8
  let mut i = 0
  while i < 8 {
    let ang = i.to_double() * @math.PI / 4.0 + t * 0.22
    let ex = cx.to_double() + @math.cos(ang) * 31.0
    let ey = cy.to_double() + @math.sin(ang) * 31.0
    stroke_pattern_line(
      g_pattern,
      g_pattern_brushes[2],
      cx,
      cy,
      ex.to_int(),
      ey.to_int(),
      slider,
      0,
      BLEND_NORMAL,
      3,
    )
    i += 1
  }
  draw_circle(g_pattern, cx, cy, 3, c_orange, true)
  g_pattern.set_pixel(cx, cy, c_white)
}

///|
fn paint_snap_scene(s : Surface, t : Double) -> Unit {
  s.clear(mix(c_ink, c_navy, 0.55))
  s.fill_rect(0, 7, 60, 7, mix(c_navy, c_plum, 0.45))
  s.fill_rect(0, 14, 60, 6, mix(c_plum, c_red, 0.45))
  s.fill_rect(0, 20, 60, 6, mix(c_red, c_orange, 0.55))
  let sx = 6 + round_int(t * 9.0) % 46
  draw_circle(s, sx, 11, 7, with_alpha(c_orange, 55), true)
  draw_circle(s, sx, 11, 4, c_yellow, true)
  draw_circle(s, sx - 1, 10, 2, mix(c_yellow, c_white, 0.55), true)
  draw_polygon(
    s,
    [0, 27, 12, 21, 24, 26, 36, 20, 48, 26, 60, 22, 60, 33, 0, 33],
    mix(c_teal, c_ink, 0.55),
    true,
  )
  s.fill_rect(0, 30, 60, 10, mix(c_green, c_ink, 0.68))
  dither_rect(s, 0, 30, 60, 2, mix(c_green, c_teal, 0.35), 0.5)
  let bx = 5 + round_int(t * 11.0) % 50
  let bob = @math.sin(t * 3.2)
  let up = if bob < 0.0 { -bob } else { bob }
  let by = 31 - round_int(up * 8.0)
  draw_ellipse(s, bx, 36, 4, 1, with_alpha(c_ink, 110), true)
  draw_circle(s, bx, by, 3, c_cyan, true)
  draw_circle(s, bx - 1, by - 1, 1, c_ice, true)
  s.set_pixel(bx + 1, by, c_ink)
  let mut k = 0
  while k < 4 {
    let fx = 6 + k * 13
    let fy = 34 + k % 2
    s.set_pixel(fx, fy, if k % 2 == 0 { c_yellow } else { c_white })
    s.set_pixel(fx, fy + 1, c_green)
    k += 1
  }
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
let g_snap_live : Surface = Surface::new(60, 40)

///|
let g_snap_restored : Surface = Surface::new(60, 40)

///|
/// 08 Snapshot Lab: every 0.75 s boundary the live 60x40 canvas is snapshotted,
/// RLE-encoded, decoded and restored into a second surface. The right pane
/// therefore lags the live left pane and shows the round-trip result; the
/// bottom line reports token count and MATCH/DIFF status.
fn render_snapshot(t : Double) -> Unit {
  copy_surface(g_snapshot_bg, g_snapshot)
  let capture_time = @math.floor(t / 0.75) * 0.75
  paint_snap_scene(g_snap_live, capture_time)
  let snap = snapshot_surface(g_snap_live)
  let tokens = encode_snapshot(snap)
  let round = match decode_snapshot(tokens) {
    Some(d) => d
    None => snap
  }
  let restored_ok = restore_snapshot(round, g_snap_restored)
  let match_ok = restored_ok &&
    snapshot_equal(snap, snapshot_surface(g_snap_restored))
  paint_snap_scene(g_snap_live, t)
  let live_sprite = Sprite2D::from_surface(g_snap_live)
  let saved_sprite = Sprite2D::from_surface(g_snap_restored)
  draw_sprite(g_snapshot, live_sprite, 18, 34, 2, false, false)
  draw_sprite(g_snapshot, saved_sprite, 182, 34, 2, false, false)
  let label = mix(c_steel, c_slate, 0.25)
  let status = if match_ok { "MATCH" } else { "DIFF" }
  ignore(
    draw_text(
      g_snapshot,
      12,
      121,
      "RLE " + tokens.length().to_string() + " TOKENS  ROUNDTRIP " + status,
      label,
      1,
    ),
  )
}
