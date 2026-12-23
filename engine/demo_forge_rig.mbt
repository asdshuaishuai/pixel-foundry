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
  copy_surface(g_forge_bg, g_forge)
  draw_sprite(g_forge, g_rocket_views.top, 14, 47, 2, false, false)
  draw_sprite(g_forge, g_rocket_views.side, 62, 38, 2, false, false)
  draw_sprite(g_forge, g_rocket_views.front, 110, 38, 2, false, false)
  draw_sprite(g_forge, g_rocket_views.back, 158, 38, 2, false, false)
  let bob = @math.sin(t * 1.4) * 2.0
  draw_ellipse(g_forge, 266, 121, 24, 5, with_alpha(c_ink, 120), true)
  stack_tilt_outlined(
    g_forge,
    g_forge_scratch,
    g_rocket,
    266.0,
    115.0 - bob,
    t * 0.85,
    0.75,
    0.9,
    2,
    0.0,
    0.0,
    @math.sin(t * 1.3) * 0.13,
    @math.sin(t * 0.8 + 0.7) * 0.12,
  )
  let mut k = 0
  while k < 6 {
    let kt = k.to_double()
    let px = 246.0 + @math.sin(t * 0.9 + kt) * 28.0
    let py = 78.0 + @math.cos(t * 1.1 + kt * 1.7) * 18.0
    if @math.sin(t * 2.6 + kt * 2.1) > 0.3 {
      g_forge.set_pixel(px.to_int(), py.to_int(), with_alpha(c_ice, 120))
    }
    k += 1
  }
}

///|
let g_scene_scratch : Surface = Surface::new(320, 180)

///|
let g_lab_scratch : Surface = Surface::new(240, 144)

///|
let g_forge_scratch : Surface = Surface::new(320, 132)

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
let g_rig_scratch : Surface = Surface::new(320, 132)

///|
let g_car_rig : Rig = build_car_rig()

///|
/// 05 Rig Lab: a 6-part hierarchical car rig. The whole rig turns on a
/// turntable (`base_yaw`); four wheel sub-stacks spin independently around
/// their own centres (front pair adds a steering wiggle); a roof radar stack
/// is a child of the body at offset_z=6 and yaws independently.
fn render_rig(t : Double) -> Unit {
  copy_surface(g_rig_bg, g_rig)
  let spin = t * 5.2
  let steer = @math.sin(t * 1.4) * 0.28
  g_car_rig.set_yaw(1, -spin + steer)
  g_car_rig.set_yaw(2, -spin + steer)
  g_car_rig.set_yaw(3, -spin)
  g_car_rig.set_yaw(4, -spin)
  g_car_rig.set_yaw(5, t * 2.2)
  let base_yaw = t * 0.42
  draw_ellipse(g_rig, 160, 116, 56, 9, with_alpha(c_ink, 120), true)
  draw_rig_outlined(
    g_rig, g_rig_scratch, g_car_rig, 160.0, 98.0, base_yaw, 0.74, 0.85, 3, c_ink,
  )
  let mut k = 0
  while k < 6 {
    let kt = k.to_double()
    let px = 34.0 + (kt * 53.0 + t * 9.0) % 252.0
    let py = 30.0 + @math.sin(t * 1.3 + kt * 1.7) * 14.0
    if @math.sin(t * 2.4 + kt * 1.9) > 0.4 {
      g_rig.set_pixel(px.to_int(), py.to_int(), with_alpha(c_ice, 110))
    }
    k += 1
  }
}

///|
