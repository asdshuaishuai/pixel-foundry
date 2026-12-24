///|
fn build_lab_bg() -> Surface {
  let s = Surface::new(240, 144)
  let base = mix(c_ink, c_navy, 0.30)
  s.clear(base)
  let grid = mix(c_ink, c_slate, 0.30)
  let mut x = 12
  while x < 240 {
    draw_line(s, x, 0, x, 143, grid)
    x += 12
  }
  let mut y = 12
  while y < 144 {
    draw_line(s, 0, y, 239, y, grid)
    y += 12
  }
  let mut gx = 12
  while gx < 240 {
    let mut gy = 12
    while gy < 144 {
      s.set_pixel(gx, gy, mix(c_slate, c_steel, 0.5))
      gy += 24
    }
    gx += 24
  }
  draw_ellipse(s, 120, 128, 62, 9, mix(c_navy, c_steel, 0.35), false)
  let label = mix(c_steel, c_slate, 0.25)
  ignore(draw_text(s, 12, 4, "SLICE LAB", label, 1))
  ignore(draw_text(s, 208, 42, "26", label, 1))
  s
}

///|
fn build_tokens_bg() -> Surface {
  let s = Surface::new(240, 72)
  s.clear(mix(c_ink, c_navy, 0.25))
  s.fill_rect(0, 0, 240, 2, mix(c_cyan, c_ink, 0.55))
  let mut x = 80
  while x < 240 {
    let mut y = 6
    while y < 58 {
      s.set_pixel(x, y, mix(c_slate, c_ink, 0.4))
      y += 3
    }
    x += 80
  }
  let label = mix(c_slate, c_steel, 0.35)
  draw_text_centered(s, 40, 65, "SLIME", label, 1)
  draw_text_centered(s, 120, 65, "COIN", label, 1)
  draw_text_centered(s, 200, 65, "MOTH", label, 1)
  s
}

///|
/// Demo state (built once at module start).
let g_scene : Surface = Surface::new(320, 180)

///|
let g_lab : Surface = Surface::new(240, 144)

///|
let g_tokens : Surface = Surface::new(240, 72)

///|
let g_scene_bg : Surface = build_scene_bg()

///|
let g_lab_bg : Surface = build_lab_bg()

///|
let g_tokens_bg : Surface = build_tokens_bg()

///|
let g_gem : SliceStack = build_gem()

///|
let g_tree : SliceStack = build_tree()

///|
let g_mushroom : SliceStack = build_mushroom()

///|
let g_anims : FixedArray[SpriteFrames] = build_token_anims()

///|
fn render_lab(t : Double) -> Unit {
  labs_draw_slice_lab(g_lab, LabParams::default(), t, g_lab_render_context)
}

///|
fn render_tokens(t : Double) -> Unit {
  labs_draw_tokens(g_tokens, LabParams::default(), t, g_lab_render_context)
}

///|
