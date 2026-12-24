///|
const SHOWCASE_PHYS_STEP : Double = 0.016666666666666666

///|
fn showcase_physics_advance(
  context : ShowcaseRenderContext,
  t : Double,
) -> Unit {
  let state = context.physics_state
  if !state.started {
    for _i in 0..<210 {
      context.physics_world.step(SHOWCASE_PHYS_STEP)
    }
    state.started = true
    state.last_t = t
    return
  }
  if t <= state.last_t {
    return
  }
  let mut dt = t - state.last_t
  if dt > 0.1 {
    dt = 0.1
  }
  state.last_t = t
  state.acc += dt
  let mut steps = 0
  while state.acc >= SHOWCASE_PHYS_STEP && steps < 6 {
    context.physics_world.step(SHOWCASE_PHYS_STEP)
    state.acc -= SHOWCASE_PHYS_STEP
    steps += 1
  }
}

///|
fn showcase_physics_draw_box(camera : OrbitCamera, surface : Surface) -> Unit {
  let bx0 = -60.0
  let bx1 = 60.0
  let by0 = -42.0
  let by1 = 42.0
  let bz1 = 86.0
  let floor_col = with_alpha(c_cyan, 70)
  let cage_col = with_alpha(c_slate, 55)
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
/// 04 Physics: fixed-step sphere sandbox with caller-owned simulation state.
pub fn showcase_draw_physics(
  surface : Surface,
  params : ShowcaseParams,
  time : Double,
  context : ShowcaseRenderContext,
) -> Unit {
  let t = params.time(time)
  showcase_physics_advance(context, t)
  copy_surface(g_physics_bg, surface)
  let yaw = 0.34 + @math.sin(t * 0.28) * 0.25
  let elev = 0.68 + @math.sin(t * 0.4) * 0.025
  context.physics_camera.set_orbit(yaw, elev)
  context.physics_camera.set_target(0.0, 0.0)
  showcase_physics_draw_box(context.physics_camera, surface)
  for i in 0..<12 {
    let b = context.physics_world.balls[i]
    let r = b.r
    let base_z = b.z - r * 0.85
    context.physics_stage.set_pos(i, b.x, b.y, base_z)
    context.physics_stage.set_yaw(i, t * 0.8 + i.to_double() * 0.4)
    let floor = context.physics_camera.project(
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
        surface,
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
    surface,
    context.physics_scratch,
    context.physics_stage,
    context.physics_camera,
    0.0,
    c_ink,
  )
  let label = mix(c_steel, c_slate, 0.35)
  ignore(
    draw_text(
      surface,
      8,
      168,
      "04 PHYSICS  TICK " +
      context.physics_world.ticks.to_string() +
      "  BALLS 12",
      label,
      1,
    ),
  )
}

///|
/// 05 Atmosphere: sunset cloud sea, floating islands, waterfall and birds.
pub fn showcase_draw_atmosphere(
  surface : Surface,
  params : ShowcaseParams,
  time : Double,
  context : ShowcaseRenderContext,
) -> Unit {
  let t = params.time(time)
  copy_surface(g_atmosphere_bg, surface)
  let mut i = 0
  while i < 54 {
    let x = (i * 61 + 13) % 320
    let y = (i * 37 + 5) % 68
    let hsh = showcase_hash(i, 5, 2)
    if hsh > 0.35 {
      let tw = 0.35 + 0.65 * (0.5 + 0.5 * @math.sin(t * 2.3 + i.to_double()))
      let col = if hsh > 0.82 { c_white } else { c_steel }
      surface.set_pixel(x, y, with_alpha(col, round_int(120.0 + 130.0 * tw)))
    }
    i += 1
  }
  draw_pixel_glow(surface, 242, 58, 74.0, 58.0, c_orange, 58)
  draw_pixel_glow(surface, 242, 58, 48.0, 40.0, c_yellow, 74)
  draw_pixel_glow(surface, 242, 58, 26.0, 24.0, c_white, 72)
  draw_circle(surface, 242, 58, 11, c_yellow, true)
  draw_circle(surface, 242, 58, 8, mix(c_yellow, c_white, 0.55), true)
  draw_circle(surface, 242, 58, 4, c_white, true)
  let ray_a = with_alpha(c_yellow, 20)
  let ray_b = with_alpha(c_orange, 18)
  let rays = FixedArray::from_array([
    242, 58, 88, 152, 120, 170, 242, 72, 242, 58, 158, 160, 196, 180, 242, 72, 242,
    58, 12, 96, 6, 132, 220, 72,
  ])
  for r in 0..<3 {
    let base = r * 8
    let pts = FixedArray::from_array([
      rays[base],
      rays[base + 1],
      rays[base + 2],
      rays[base + 3],
      rays[base + 4],
      rays[base + 5],
      rays[base + 6],
      rays[base + 7],
    ])
    draw_polygon(surface, pts, if r == 1 { ray_b } else { ray_a }, true)
  }
  draw_scrolled_layer(surface, g_atm_cloud_far, round_int(t * 5.0), 46)
  draw_scrolled_layer(surface, g_atm_cloud_mid, round_int(t * 9.0), 64)
  let bob_a = @math.sin(t * 0.8) * 2.2
  let bob_b = @math.sin(t * 0.6 + 1.4) * 1.6
  let ix_a = -58.0 + @math.sin(t * 0.15) * 4.0
  let iy_a = -20.0 + @math.cos(t * 0.21) * 2.0
  context.atmosphere_camera.set_orbit(0.0, 0.58)
  context.atmosphere_camera.set_target(0.0, 0.0)
  context.atmosphere_stage.set_pos(0, ix_a, iy_a, 26.0 + bob_a)
  context.atmosphere_stage.set_yaw(0, @math.sin(t * 0.3) * 0.12)
  context.atmosphere_stage.set_pos(1, ix_a - 2.0, iy_a + 2.0, 40.0 + bob_a)
  context.atmosphere_stage.set_yaw(1, t * 0.25 + 0.8)
  context.atmosphere_stage.set_pos(
    2,
    72.0 + @math.sin(t * 0.12 + 1.0) * 3.0,
    -24.0,
    30.0 + bob_b,
  )
  context.atmosphere_stage.set_yaw(2, t * 0.18)
  let edge = context.atmosphere_camera.project(
    ix_a + 17.0,
    iy_a - 5.0,
    26.0 + bob_a,
  )
  let wx = round_int(edge.x)
  let wy = round_int(edge.y)
  for k in 0..<4 {
    let x = wx + k * 2
    let mut yy = wy - 2
    let mut seg = 0
    while yy < 120 && yy < 128 {
      let raw = t * 26.0 + seg.to_double() * 3.0 + k.to_double() * 1.7
      let phase = raw - @math.floor(raw / 6.0) * 6.0
      if phase < 3.0 {
        let col = if phase < 1.2 { c_ice } else { c_cyan }
        surface.set_pixel(x, yy, with_alpha(col, 185))
        surface.set_pixel(x + 1, yy, with_alpha(c_cyan, 120))
      }
      yy += 2
      seg += 1
    }
  }
  draw_pixel_glow(surface, wx + 3, wy + 14, 13.0, 20.0, c_cyan, 46)
  render_stage(
    surface,
    context.atmosphere_scratch,
    context.atmosphere_stage,
    context.atmosphere_camera,
    0.0,
    c_ink,
  )
  draw_scrolled_layer(surface, g_atm_cloud_near, round_int(t * 14.0), 90)
  for b in 0..<4 {
    let bt = b.to_double()
    let bx = round_int((t * (10.0 + bt * 3.0) + bt * 76.0) % 360.0 - 20.0)
    let by = round_int(30.0 + bt * 9.0 + @math.sin(t * 1.2 + bt * 2.0) * 3.0)
    draw_pixel_bird(
      surface,
      bx,
      by,
      t * 6.5 + bt * 1.7,
      if b % 2 == 0 {
        c_ink
      } else {
        mix(c_plum, c_ink, 0.35)
      },
    )
  }
  let label = mix(c_steel, c_slate, 0.35)
  ignore(draw_text(surface, 8, 168, "05 ATMOSPHERE", label, 1))
}
