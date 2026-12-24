///|
/// 04 Physics — deterministic 60 Hz sphere sandbox: 12 colorful sprite-slice
/// orbs fall, bounce off the container walls and collide with each other in a
/// fixed-step 3-D physics world (equal-mass impulses, per-ball restitution);
/// wireframe bounds and projected floor shadows are drawn with the same orbit
/// camera as every slice entity.
fn build_physics_bg() -> Surface {
  let s = Surface::new(320, 180)
  fill_vgrad(s, 0, 0, 320, 180, c_ink, mix(c_ink, c_navy, 0.35))
  draw_pixel_glow(s, 160, 122, 118.0, 38.0, c_navy, 80)
  draw_ellipse(s, 160, 148, 92, 18, with_alpha(c_ink, 110), true)
  let mut i = 0
  while i < 32 {
    s.set_pixel(
      (i * 53 + 9) % 320,
      (i * 29 + 5) % 150,
      with_alpha(c_slate, 110),
    )
    i += 1
  }
  s
}

///|
let g_physics_bg : Surface = build_physics_bg()

///|
let g_physics_surface : Surface = Surface::new(320, 180)

///|
let g_physics_light : StackLight = {
  x: -0.35,
  y: -0.3,
  z: 0.88,
  ambient: 0.36,
}

///|
let g_physics_models : FixedArray[SliceStack] = build_physics_models()

///|
fn build_physics_models() -> FixedArray[SliceStack] {
  let m = FixedArray::make(6, SliceStack::new(1, 1, 1))
  m[0] = build_sprite_sphere(9, 9, c_red, c_orange, c_yellow, c_white, 0)
  m[1] = build_sprite_sphere(9, 9, c_teal, c_cyan, c_ice, c_white, 2)
  m[2] = build_sprite_sphere(7, 7, c_green, c_lime, c_yellow, c_white, 0)
  m[3] = build_sprite_sphere(7, 7, c_orange, c_yellow, c_white, c_white, 0)
  m[4] = build_sprite_sphere(11, 11, c_plum, c_red, c_orange, c_yellow, 1)
  m[5] = build_sprite_sphere(11, 11, c_navy, c_blue, c_cyan, c_ice, 2)
  m
}

///|
fn physics_radius(model_id : Int32) -> Double {
  if model_id <= 1 {
    8.5
  } else if model_id <= 3 {
    6.5
  } else {
    10.5
  }
}

///|
fn build_physics_world() -> PhysicsWorld {
  let w = PhysicsWorld::new(-60.0, 60.0, -42.0, 42.0, 0.0, 86.0, 118.0)
  for i in 0..<12 {
    let model_id = i % 6
    let r = physics_radius(model_id)
    let fi = i.to_double()
    let x = -45.0 + (i % 4).to_double() * 30.0 + @math.sin(fi * 1.7) * 4.0
    let y = -25.0 + (i / 4).to_double() * 21.0 + @math.cos(fi * 1.3) * 3.0
    let z = 38.0 + @math.sin(fi * 2.1) * 20.0 + (i % 3).to_double() * 10.0
    let b = PhysBall::new(x, y, z, r, 0.82)
    b.set_velocity(
      @math.sin(fi * 2.7 + 0.4) * 44.0,
      @math.cos(fi * 1.9 + 0.7) * 36.0,
      @math.sin(fi * 3.1) * 26.0 - 4.0,
    )
    ignore(w.add(b))
  }
  w
}

///|
fn build_physics_stage() -> Stage {
  let st = Stage::new(g_physics_light)
  for i in 0..<12 {
    let model_id = i % 6
    let e = StageEntity::new(g_physics_models[model_id])
    e.set_scale(2, 0.8)
    e.set_material(StackMaterial::new(0.36, 11.0, 0.16, 0))
    e.set_shadow(0.0, 0)
    e.set_outlined(true)
    ignore(st.add(e))
  }
  st
}

///|
fn render_showcase_physics(t : Double) -> Unit {
  showcase_draw_physics(
    g_physics_surface,
    ShowcaseParams::default(),
    t,
    g_showcase_render_context,
  )
}
