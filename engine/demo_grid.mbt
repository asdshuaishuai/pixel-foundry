///|
let g_grid_demo : Surface = Surface::new(320, 132)

///|
fn grid_clone(field : GridField) -> GridField {
  let copy = GridField::new(field.width, field.height)
  for y in 0..<field.height {
    for x in 0..<field.width {
      if field.valid(x, y) {
        copy.set(x, y, field.get(x, y))
      }
    }
  }
  copy
}

///|
let g_grid_raw : GridField = grid_from_polynomial(32, 24, 6.0, 41)

///|
let g_grid_smooth : GridField = {
  let copy = grid_clone(g_grid_raw)
  smooth_grid(copy, 8, 0.65)
  copy
}

///|
fn build_cleanup_demo() -> (GridField, GridField) {
  let stack = SliceStack::new(24, 24, 1)
  stack.slice_ellipse(0, 11, 11, 9, 9, rgb(255, 255, 255))
  stack.set(0, 2, 2, rgb(255, 255, 255))
  stack.set(0, 21, 21, rgb(255, 255, 255))
  stack.set(0, 11, 11, TRANSPARENT)
  let before = grid_from_slice(stack, 0)
  let after = grid_clone(before)
  ignore(cleanup_grid(after))
  (before, after)
}

///|
let g_grid_cleanup_before : GridField = build_cleanup_demo().0

///|
let g_grid_cleanup_after : GridField = build_cleanup_demo().1

///|
fn build_grid_demo_bg() -> Surface {
  let surface = Surface::new(320, 132)
  surface.clear(rgb(8, 12, 20))
  draw_grid(surface, 0, 0, 320, 132, 16, rgb(18, 27, 43))
  ignore(draw_text(surface, 8, 6, "RAW FIELD", c_steel, 1))
  ignore(draw_text(surface, 112, 6, "SMOOTHED", c_steel, 1))
  ignore(draw_text(surface, 216, 6, "CLEANUP", c_steel, 1))
  surface
}

///|
let g_grid_demo_bg : Surface = build_grid_demo_bg()

///|
fn render_grid_demo(_t : Double) -> Unit {
  copy_surface(g_grid_demo_bg, g_grid_demo)
  draw_grid_field(
    g_grid_demo,
    g_grid_raw,
    8,
    24,
    3,
    rgb(20, 35, 55),
    rgb(80, 190, 170),
  )
  draw_grid_outline(g_grid_demo, g_grid_raw, 8, 24, 3, 0.08, rgb(120, 170, 210))
  draw_grid_field(
    g_grid_demo,
    g_grid_smooth,
    112,
    24,
    3,
    rgb(35, 30, 55),
    rgb(190, 110, 190),
  )
  draw_grid_outline(
    g_grid_demo,
    g_grid_smooth,
    112,
    24,
    3,
    0.04,
    rgb(230, 160, 220),
  )
  draw_grid_field(
    g_grid_demo,
    g_grid_cleanup_before,
    216,
    24,
    3,
    rgb(60, 35, 35),
    rgb(180, 80, 70),
  )
  draw_grid_field(
    g_grid_demo,
    g_grid_cleanup_after,
    216,
    24,
    3,
    rgb(25, 50, 40),
    rgb(90, 210, 130),
  )
  draw_grid_outline(
    g_grid_demo,
    g_grid_cleanup_after,
    216,
    24,
    3,
    0.02,
    rgb(160, 240, 190),
  )
  ignore(draw_text(g_grid_demo, 8, 116, "COTANGENT / GRID WEIGHTS", c_steel, 1))
  ignore(draw_text(g_grid_demo, 216, 116, "ISOLATES + HOLES", c_steel, 1))
}
