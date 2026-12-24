///|
/// 01 Studio: pixel-3D material matrix on a slowly orbiting plinth.
pub fn showcase_draw_studio(
  surface : Surface,
  params : ShowcaseParams,
  time : Double,
  context : ShowcaseRenderContext,
) -> Unit {
  let t = params.time(time)
  copy_surface(g_studio_bg, surface)
  let yaw = 0.12 + @math.sin(t * 0.34) * 0.38
  let elev = 0.72 + @math.sin(t * 0.47) * 0.025
  context.studio_camera.set_orbit(yaw, elev)
  context.studio_camera.set_target(0.0, 4.0)
  render_stage(
    surface,
    context.studio_scratch,
    context.studio_stage,
    context.studio_camera,
    0.0,
    c_ink,
  )
  let label = mix(c_steel, c_slate, 0.35)
  ignore(draw_text(surface, 8, 168, "01 STUDIO", label, 1))
}

///|
/// 02 Gallery: colonnade rotunda with a floating glass orb and lanterns.
pub fn showcase_draw_gallery(
  surface : Surface,
  params : ShowcaseParams,
  time : Double,
  context : ShowcaseRenderContext,
) -> Unit {
  let t = params.time(time)
  copy_surface(g_gallery_bg, surface)
  let yaw = @math.sin(t * 0.22) * 0.3
  let elev = 0.66 + @math.sin(t * 0.37) * 0.025
  context.gallery_camera.set_orbit(yaw, elev)
  context.gallery_camera.set_target(0.0, 4.0)
  let bob = 10.0 + @math.sin(t * 1.4) * 2.2
  context.gallery_stage.set_pos(6, 0.0, 4.0, bob)
  let a0 = t * 1.15
  context.gallery_stage.set_pos(
    7,
    48.0 * @math.cos(a0),
    4.0 + 26.0 * @math.sin(a0),
    18.0 + @math.sin(t * 2.1) * 5.0,
  )
  let a1 = a0 + 2.094
  context.gallery_stage.set_pos(
    8,
    48.0 * @math.cos(a1),
    4.0 + 26.0 * @math.sin(a1),
    14.0 + @math.sin(t * 1.7 + 1.0) * 4.0,
  )
  let a2 = a0 + 4.188
  context.gallery_stage.set_pos(
    9,
    48.0 * @math.cos(a2),
    4.0 + 26.0 * @math.sin(a2),
    22.0 + @math.sin(t * 1.9 + 2.0) * 4.0,
  )
  let lant_col = FixedArray::from_array([c_cyan, c_orange, c_lime])
  for i in 0..<3 {
    let epos_x = if i == 0 {
      48.0 * @math.cos(a0)
    } else if i == 1 {
      48.0 * @math.cos(a1)
    } else {
      48.0 * @math.cos(a2)
    }
    let epos_y = if i == 0 {
      4.0 + 26.0 * @math.sin(a0)
    } else if i == 1 {
      4.0 + 26.0 * @math.sin(a1)
    } else {
      4.0 + 26.0 * @math.sin(a2)
    }
    let p = context.gallery_camera.project(epos_x, epos_y, 0.0)
    draw_pixel_glow(
      surface,
      round_int(p.x),
      round_int(p.y),
      34.0,
      14.0,
      lant_col[i],
      44,
    )
  }
  render_stage(
    surface,
    context.gallery_scratch,
    context.gallery_stage,
    context.gallery_camera,
    0.0,
    c_ink,
  )
  let glass_center = context.gallery_camera.project(0.0, 4.0, bob + 3.0)
  draw_pixel_glow(
    surface,
    round_int(glass_center.x),
    round_int(glass_center.y),
    29.0,
    29.0,
    c_cyan,
    56,
  )
  let lp = context.gallery_camera.project(
    48.0 * @math.cos(a0),
    4.0 + 26.0 * @math.sin(a0),
    20.0,
  )
  draw_pixel_glow(
    surface,
    round_int(lp.x),
    round_int(lp.y),
    16.0,
    16.0,
    c_cyan,
    68,
  )
  let lp1 = context.gallery_camera.project(
    48.0 * @math.cos(a1),
    4.0 + 26.0 * @math.sin(a1),
    16.0,
  )
  draw_pixel_glow(
    surface,
    round_int(lp1.x),
    round_int(lp1.y),
    17.0,
    17.0,
    c_orange,
    68,
  )
  let lp2 = context.gallery_camera.project(
    48.0 * @math.cos(a2),
    4.0 + 26.0 * @math.sin(a2),
    24.0,
  )
  draw_pixel_glow(
    surface,
    round_int(lp2.x),
    round_int(lp2.y),
    17.0,
    17.0,
    c_lime,
    68,
  )
  let label = mix(c_steel, c_slate, 0.35)
  ignore(draw_text(surface, 8, 168, "02 GALLERY", label, 1))
}

///|
/// 03 Orrery: deterministic clockwork armillary driven by a 60 Hz tick.
pub fn showcase_draw_orrery(
  surface : Surface,
  params : ShowcaseParams,
  time : Double,
  context : ShowcaseRenderContext,
) -> Unit {
  let t = params.time(time)
  copy_surface(g_orrery_bg, surface)
  let tick = @math.floor(t * 60.0)
  let tick_s = tick / 60.0
  let yaw = 0.22 + t * 0.17
  let elev = 0.66 + @math.sin(t * 0.31) * 0.04
  context.orrery_camera.set_orbit(yaw, elev)
  context.orrery_camera.set_target(0.0, ORRERY_SUN_Y)
  draw_orrery_orbit(
    surface,
    context.orrery_camera,
    50.0,
    0.16,
    with_alpha(c_cyan, 105),
  )
  draw_orrery_orbit(
    surface,
    context.orrery_camera,
    78.0,
    -0.2,
    with_alpha(c_orange, 105),
  )
  draw_orrery_orbit(
    surface,
    context.orrery_camera,
    106.0,
    0.12,
    with_alpha(c_steel, 95),
  )
  let pa = orrery_planet_pos(50.0, 0.4, 1.05, tick_s, 0.16)
  let pb = orrery_planet_pos(78.0, 2.2, 0.55, tick_s, -0.2)
  let pc = orrery_planet_pos(106.0, 4.3, 0.31, tick_s, 0.12)
  let mb = orrery_orbit_point(15.0, tick_s * 2.4, 0.7)
  let mc = orrery_orbit_point(17.0, tick_s * 1.8 + 1.4, -0.5)
  context.orrery_stage.set_pos(2, pa.0, pa.1, pa.2)
  context.orrery_stage.set_pos(3, pb.0, pb.1, pb.2)
  context.orrery_stage.set_pos(4, pc.0, pc.1, pc.2)
  context.orrery_stage.set_pos(
    5,
    pb.0 + mb.0,
    pb.1 + mb.1 - ORRERY_SUN_Y,
    pb.2 + mb.2 - ORRERY_SUN_Z,
  )
  context.orrery_stage.set_pos(
    6,
    pc.0 + mc.0,
    pc.1 + mc.1 - ORRERY_SUN_Y,
    pc.2 + mc.2 - ORRERY_SUN_Z,
  )
  context.orrery_stage.set_yaw(2, t * 0.7)
  context.orrery_stage.set_yaw(3, t * 0.5 + 1.0)
  context.orrery_stage.set_yaw(4, t * 0.4 + 2.0)
  context.orrery_stage.set_yaw(5, t * 2.0)
  context.orrery_stage.set_yaw(6, t * 1.6)
  let sunp = context.orrery_camera.project(
    0.0,
    ORRERY_SUN_Y,
    ORRERY_SUN_Z + 4.0,
  )
  draw_pixel_glow(
    surface,
    round_int(sunp.x),
    round_int(sunp.y),
    34.0,
    34.0,
    c_orange,
    78,
  )
  draw_pixel_glow(
    surface,
    round_int(sunp.x),
    round_int(sunp.y),
    20.0,
    20.0,
    c_yellow,
    90,
  )
  render_stage(
    surface,
    context.orrery_scratch,
    context.orrery_stage,
    context.orrery_camera,
    0.0,
    c_ink,
  )
  let label = mix(c_steel, c_slate, 0.35)
  ignore(
    draw_text(
      surface,
      8,
      168,
      "03 ORRERY  TICK " + tick.to_int().to_string(),
      label,
      1,
    ),
  )
}
