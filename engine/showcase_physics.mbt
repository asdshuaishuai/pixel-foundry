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
let g_physics_scratch : Surface = Surface::new(320, 180)

///|
let g_physics_light : StackLight = {
  x: -0.35,
  y: -0.3,
  z: 0.88,
  ambient: 0.36,
}

///|
let g_physics_camera : OrbitCamera = OrbitCamera::new(
  160.0, 116.0, 0.0, 0.68, 1.0,
)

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
let g_physics_world : PhysicsWorld = build_physics_world()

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
let g_physics_stage : Stage = build_physics_stage()

///|
priv struct PhysicsDemoState {
  mut last_t : Double
  mut acc : Double
  mut started : Bool
}

///|
let g_physics_state : PhysicsDemoState = {
  last_t: -1.0,
  acc: 0.0,
  started: false,
}

///|
const PHYS_STEP : Double = 0.016666666666666666

///|
fn physics_demo_advance(t : Double) -> Unit {
  if !g_physics_state.started {
    // pre-roll three and a half seconds so the first visible frame is lively
    for i in 0..<210 {
      ignore(i)
      g_physics_world.step(PHYS_STEP)
    }
    g_physics_state.started = true
    g_physics_state.last_t = t
    return
  }
  if t <= g_physics_state.last_t {
    return
  }
  let mut dt = t - g_physics_state.last_t
  if dt > 0.1 {
    dt = 0.1
  }
  g_physics_state.last_t = t
  g_physics_state.acc += dt
  let mut steps = 0
  while g_physics_state.acc >= PHYS_STEP && steps < 6 {
    g_physics_world.step(PHYS_STEP)
    g_physics_state.acc -= PHYS_STEP
    steps += 1
  }
}

///|
fn physics_draw_box(camera : OrbitCamera, surface : Surface) -> Unit {
  let bx0 = -60.0
  let bx1 = 60.0
  let by0 = -42.0
  let by1 = 42.0
  let bz1 = 86.0
  let floor_col = with_alpha(c_cyan, 70)
  let cage_col = with_alpha(c_slate, 55)
  // floor grid
  let mut gx = -40.0
  while gx <= 40.0 {
    let a = camera.project(gx, by0, 0.0)
    let b = camera.project(gx, by1, 0.0)
    draw_line(
      surface,
      a.x.to_int(),
      a.y.to_int(),
      b.x.to_int(),
      b.y.to_int(),
      with_alpha(c_navy, 95),
    )
    gx += 20.0
  }
  let mut gy = -28.0
  while gy <= 28.0 {
    let a = camera.project(bx0, gy, 0.0)
    let b = camera.project(bx1, gy, 0.0)
    draw_line(
      surface,
      a.x.to_int(),
      a.y.to_int(),
      b.x.to_int(),
      b.y.to_int(),
      with_alpha(c_navy, 95),
    )
    gy += 14.0
  }
  // floor rectangle
  let f0 = camera.project(bx0, by0, 0.0)
  let f1 = camera.project(bx1, by0, 0.0)
  let f2 = camera.project(bx1, by1, 0.0)
  let f3 = camera.project(bx0, by1, 0.0)
  draw_line(
    surface,
    f0.x.to_int(),
    f0.y.to_int(),
    f1.x.to_int(),
    f1.y.to_int(),
    floor_col,
  )
  draw_line(
    surface,
    f1.x.to_int(),
    f1.y.to_int(),
    f2.x.to_int(),
    f2.y.to_int(),
    floor_col,
  )
  draw_line(
    surface,
    f2.x.to_int(),
    f2.y.to_int(),
    f3.x.to_int(),
    f3.y.to_int(),
    floor_col,
  )
  draw_line(
    surface,
    f3.x.to_int(),
    f3.y.to_int(),
    f0.x.to_int(),
    f0.y.to_int(),
    floor_col,
  )
  // top rectangle + vertical edges
  let t0 = camera.project(bx0, by0, bz1)
  let t1 = camera.project(bx1, by0, bz1)
  let t2 = camera.project(bx1, by1, bz1)
  let t3 = camera.project(bx0, by1, bz1)
  draw_line(
    surface,
    t0.x.to_int(),
    t0.y.to_int(),
    t1.x.to_int(),
    t1.y.to_int(),
    cage_col,
  )
  draw_line(
    surface,
    t1.x.to_int(),
    t1.y.to_int(),
    t2.x.to_int(),
    t2.y.to_int(),
    cage_col,
  )
  draw_line(
    surface,
    t2.x.to_int(),
    t2.y.to_int(),
    t3.x.to_int(),
    t3.y.to_int(),
    cage_col,
  )
  draw_line(
    surface,
    t3.x.to_int(),
    t3.y.to_int(),
    t0.x.to_int(),
    t0.y.to_int(),
    cage_col,
  )
  draw_line(
    surface,
    f0.x.to_int(),
    f0.y.to_int(),
    t0.x.to_int(),
    t0.y.to_int(),
    cage_col,
  )
  draw_line(
    surface,
    f1.x.to_int(),
    f1.y.to_int(),
    t1.x.to_int(),
    t1.y.to_int(),
    cage_col,
  )
  draw_line(
    surface,
    f2.x.to_int(),
    f2.y.to_int(),
    t2.x.to_int(),
    t2.y.to_int(),
    cage_col,
  )
  draw_line(
    surface,
    f3.x.to_int(),
    f3.y.to_int(),
    t3.x.to_int(),
    t3.y.to_int(),
    cage_col,
  )
}

///|
fn render_showcase_physics(t : Double) -> Unit {
  physics_demo_advance(t)
  copy_surface(g_physics_bg, g_physics_surface)
  let yaw = 0.34 + @math.sin(t * 0.28) * 0.25
  let elev = 0.68 + @math.sin(t * 0.4) * 0.025
  g_physics_camera.set_orbit(yaw, elev)
  g_physics_camera.set_target(0.0, 0.0)
  physics_draw_box(g_physics_camera, g_physics_surface)
  // projected floor shadows + stage entity positions
  for i in 0..<12 {
    let b = g_physics_world.balls[i]
    let r = b.r
    // physics center z -> visual stack base z (slightly sunk so slices meet the floor)
    let base_z = b.z - r * 0.85
    g_physics_stage.set_pos(i, b.x, b.y, base_z)
    g_physics_stage.set_yaw(i, t * 0.8 + i.to_double() * 0.4)
    // shadow lies on the floor at z=0, softer/smaller when the ball is high
    let floor = g_physics_camera.project(
      b.x - g_physics_light.x * 8.0,
      b.y - g_physics_light.y * 8.0,
      0.0,
    )
    let shrink = 1.0 - b.z / 110.0 * 0.35
    let rx = round_int(r * shrink * 1.05)
    let mut ry = round_int(rx.to_double() * 0.55)
    if ry < 1 {
      ry = 1
    }
    let a = round_int(86.0 * shrink)
    if a > 8 {
      draw_ellipse(
        g_physics_surface,
        round_int(floor.x),
        round_int(floor.y),
        rx,
        ry,
        rgba(8, 10, 20, a),
        true,
      )
    }
  }
  render_stage(
    g_physics_surface, g_physics_scratch, g_physics_stage, g_physics_camera, 0.0,
    c_ink,
  )
  let label = mix(c_steel, c_slate, 0.35)
  ignore(
    draw_text(
      g_physics_surface,
      8,
      168,
      "04 PHYSICS  TICK " + g_physics_world.ticks.to_string() + "  BALLS 12",
      label,
      1,
    ),
  )
}
