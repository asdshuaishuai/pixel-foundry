///|
fn build_forge_bg() -> Surface {
  let s = Surface::new(320, 132)
  s.clear(mix(c_ink, c_navy, 0.32))
  // faint blueprint grid on the view-sheet side
  let grid = mix(c_ink, c_slate, 0.28)
  draw_grid(s, 10, 8, 204, 124, 12, grid)
  draw_line(s, 206, 10, 206, 121, mix(c_slate, c_ink, 0.35))
  draw_ellipse(s, 266, 119, 34, 7, mix(c_navy, c_slate, 0.35), false)
  draw_ellipse(s, 266, 124, 40, 5, with_alpha(c_ink, 120), true)
  let label = mix(c_steel, c_slate, 0.25)
  ignore(draw_text(s, 14, 26, "TOP", label, 1))
  ignore(draw_text(s, 62, 26, "SIDE", label, 1))
  ignore(draw_text(s, 110, 26, "FRONT", label, 1))
  ignore(draw_text(s, 158, 26, "BACK", label, 1))
  ignore(draw_text(s, 244, 26, "CARVED", label, 1))
  s
}

///|
let g_forge : Surface = Surface::new(320, 132)

///|
let g_forge_bg : Surface = build_forge_bg()

///|
let g_rocket_views : FourViews = build_rocket_views()

///|
let g_rocket : SliceStack = build_rocket_carved()

///|
let g_slime_clip : StackClip = build_bounce_slime_clip()

///|
fn render_forge(t : Double) -> Unit {
  labs_draw_forge(g_forge, LabParams::default(), t, g_lab_render_context)
}

///|
fn build_rig_bg() -> Surface {
  let s = Surface::new(320, 132)
  s.clear(mix(c_ink, c_navy, 0.36))
  let grid = mix(c_ink, c_slate, 0.30)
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
  draw_ellipse(s, 160, 116, 58, 10, mix(c_navy, c_steel, 0.35), false)
  draw_ellipse(s, 160, 122, 72, 6, with_alpha(c_ink, 120), true)
  let label = mix(c_steel, c_slate, 0.25)
  ignore(draw_text(s, 14, 12, "RIG LAB", label, 1))
  ignore(draw_text(s, 230, 12, "6 PARTS", label, 1))
  s
}

///|
let g_rig : Surface = Surface::new(320, 132)

///|
let g_rig_bg : Surface = build_rig_bg()

///|
/// 05 Rig Lab: a 6-part hierarchical car rig. The whole rig turns on a
/// turntable (`base_yaw`); four wheel sub-stacks spin independently around
/// their own centres (front pair adds a steering wiggle); a roof radar stack
/// is a child of the body at offset_z=6 and yaws independently.
fn render_rig(t : Double) -> Unit {
  labs_draw_rig(g_rig, LabParams::default(), t, g_lab_render_context)
}

///|
