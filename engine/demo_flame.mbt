///|
let g_flame_demo : Surface = Surface::new(320, 132)

///|
fn flame_sprites(preset : Int32) -> FixedArray[Sprite2D] {
  let first = render_fractal_flame(96, 64, 1009 + preset * 101, preset, 60000)
  let second = render_fractal_flame(96, 64, 9001 + preset * 101, preset, 60000)
  FixedArray::from_array([
    Sprite2D::from_surface(first),
    Sprite2D::from_surface(second),
  ])
}

///|
let g_flame_spiral : FixedArray[Sprite2D] = flame_sprites(0)

///|
let g_flame_coral : FixedArray[Sprite2D] = flame_sprites(1)

///|
let g_flame_galaxy : FixedArray[Sprite2D] = flame_sprites(2)

///|
fn build_flame_demo_bg() -> Surface {
  let surface = Surface::new(320, 132)
  surface.clear(rgb(5, 7, 16))
  ignore(draw_text(surface, 8, 6, "SPIRAL", c_steel, 1))
  ignore(draw_text(surface, 112, 6, "CORAL", c_steel, 1))
  ignore(draw_text(surface, 216, 6, "GALAXY", c_steel, 1))
  surface
}

///|
let g_flame_demo_bg : Surface = build_flame_demo_bg()

///|
fn render_flame_demo(t : Double) -> Unit {
  copy_surface(g_flame_demo_bg, g_flame_demo)
  let variant = @math.floor(t * 0.4).to_int() % 2
  draw_sprite(g_flame_demo, g_flame_spiral[variant], 8, 36, 1, false, false)
  draw_sprite(g_flame_demo, g_flame_coral[variant], 112, 36, 1, false, false)
  draw_sprite(g_flame_demo, g_flame_galaxy[variant], 216, 36, 1, false, false)
  stroke_rect(g_flame_demo, 8, 36, 96, 64, rgb(35, 48, 72), 1)
  stroke_rect(g_flame_demo, 112, 36, 96, 64, rgb(35, 48, 72), 1)
  stroke_rect(g_flame_demo, 216, 36, 96, 64, rgb(35, 48, 72), 1)
  ignore(
    draw_text(
      g_flame_demo, 8, 112, "FIXED SEED / FIXED SAMPLES / LOG DENSITY", c_steel,
      1,
    ),
  )
}
