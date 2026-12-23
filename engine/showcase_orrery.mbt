///|
/// 03 Orrery — deterministic clockwork armillary: a brass pedestal carries an
/// emissive sun, three sprite-slice planets ride tilted 3-D orbits at Kepler-ish
/// decreasing angular speeds, and small moons orbit the outer two planets.
/// All motion is closed-form from an integer 60 Hz tick (no hidden state), with
/// visible orbit traces and an engraved brass backdrop.
fn build_orrery_bg() -> Surface {
  let s = Surface::new(320, 180)
  fill_vgrad(s, 0, 0, 320, 180, c_ink, mix(c_ink, c_plum, 0.35))
  // subtle radial halo behind the instrument
  draw_pixel_glow(s, 160, 84, 96.0, 86.0, c_navy, 52)
  // armillary engraving: outer calibration circles + tick marks
  draw_circle(s, 160, 82, 66, mix(c_slate, c_ink, 0.35), false)
  draw_circle(s, 160, 82, 74, mix(c_slate, c_ink, 0.55), false)
  let mut i = 0
  while i < 48 {
    let a = i.to_double() * 7.5 * 0.017453292519943295
    let cx = 160.0 + @math.cos(a) * 74.0
    let cy = 82.0 + @math.sin(a) * 74.0
    let r1 = if i % 4 == 0 { 4.0 } else { 2.0 }
    let px = 160.0 + @math.cos(a) * (74.0 - r1)
    let py = 82.0 + @math.sin(a) * (74.0 - r1)
    draw_line(
      s,
      px.to_int(),
      py.to_int(),
      cx.to_int(),
      cy.to_int(),
      mix(c_slate, c_ink, 0.2),
    )
    i += 1
  }
  // stars
  let mut k = 0
  while k < 70 {
    let x = (k * 53 + 17) % 320
    let y = (k * 41 + 7) % 160
    let h = showcase_hash(k, 3, 1)
    let col = if h > 0.82 {
      c_white
    } else if h > 0.55 {
      c_steel
    } else if h > 0.25 {
      c_cyan
    } else {
      c_slate
    }
    s.set_pixel(x, y, col)
    if h > 0.9 {
      s.set_pixel(x + 1, y, mix(col, c_ink, 0.4))
      s.set_pixel(x, y - 1, mix(col, c_ink, 0.4))
    }
    k += 1
  }
  // floor ring below the instrument
  draw_ellipse(s, 160, 142, 92, 18, mix(c_ink, c_plum, 0.35), true)
  draw_ellipse(s, 160, 142, 70, 12, mix(c_ink, c_orange, 0.12), true)
  s
}

///|
let g_orrery_bg : Surface = build_orrery_bg()

///|
let g_orrery_surface : Surface = Surface::new(320, 180)

///|
let g_orrery_scratch : Surface = Surface::new(320, 180)

///|
let g_orrery_light : StackLight = { x: -0.4, y: 0.25, z: 0.86, ambient: 0.4, }

///|
let g_orrery_camera : OrbitCamera = OrbitCamera::new(
  160.0, 108.0, 0.0, 0.66, 1.0,
)

///|
let g_orrery_pedestal : SliceStack = build_sprite_column(
  13, 12, c_ink, c_dark, c_orange, c_yellow,
)

///|
let g_orrery_sun : SliceStack = build_orrery_sun()

///|
fn build_orrery_sun() -> SliceStack {
  let st = build_sprite_sphere(13, 13, c_red, c_orange, c_yellow, c_white, 0)
  showcase_emissive_all(st, 255)
  st
}

///|
let g_orrery_planet_a : SliceStack = build_sprite_sphere(
  9, 9, c_red, c_orange, c_yellow, c_white, 0,
)

///|
let g_orrery_planet_b : SliceStack = build_sprite_sphere(
  11, 11, c_teal, c_cyan, c_ice, c_white, 2,
)

///|
let g_orrery_planet_c : SliceStack = build_sprite_sphere(
  13, 13, c_plum, c_red, c_orange, c_yellow, 1,
)

///|
let g_orrery_moon : SliceStack = build_orrery_moon()

///|
fn build_orrery_moon() -> SliceStack {
  let st = build_sprite_sphere(5, 5, c_slate, c_steel, c_white, c_white, 0)
  showcase_emissive_all(st, 70)
  st
}

///|
const ORRERY_SUN_Y : Double = 8.0

///|
const ORRERY_SUN_Z : Double = 28.0

///|
fn build_orrery_stage() -> Stage {
  let st = Stage::new(g_orrery_light)
  let ped = StageEntity::new(g_orrery_pedestal)
  ped.set_pos(0.0, ORRERY_SUN_Y, 0.0)
  ped.set_scale(2, 0.9)
  ped.set_material(StackMaterial::new(0.45, 18.0, 0.15, 3))
  ped.set_shadow(0.0, 0)
  ignore(st.add(ped))
  let sun = StageEntity::new(g_orrery_sun)
  sun.set_pos(0.0, ORRERY_SUN_Y, ORRERY_SUN_Z)
  sun.set_scale(2, 0.86)
  sun.set_material(StackMaterial::new(0.2, 4.0, 0.55, 0))
  sun.set_shadow(0.0, 0)
  ignore(st.add(sun))
  let pa = StageEntity::new(g_orrery_planet_a)
  pa.set_scale(2, 0.86)
  pa.set_material(StackMaterial::new(0.3, 8.0, 0.18, 0))
  ignore(st.add(pa))
  let pb = StageEntity::new(g_orrery_planet_b)
  pb.set_scale(2, 0.86)
  pb.set_material(StackMaterial::new(0.38, 10.0, 0.18, 0))
  ignore(st.add(pb))
  let pc = StageEntity::new(g_orrery_planet_c)
  pc.set_scale(2, 0.86)
  pc.set_material(StackMaterial::new(0.5, 12.0, 0.2, 0))
  ignore(st.add(pc))
  let m0 = StageEntity::new(g_orrery_moon)
  m0.set_scale(2, 0.86)
  m0.set_material(StackMaterial::new(0.15, 5.0, 0.25, 0))
  ignore(st.add(m0))
  let m1 = StageEntity::new(g_orrery_moon)
  m1.set_scale(2, 0.86)
  m1.set_material(StackMaterial::new(0.15, 5.0, 0.25, 0))
  ignore(st.add(m1))
  // 0 pedestal, 1 sun, 2..4 planets, 5..6 moons
  st
}

///|
let g_orrery_stage : Stage = build_orrery_stage()

///|
fn orrery_orbit_point(
  r : Double,
  angle : Double,
  tilt : Double,
) -> (Double, Double, Double) {
  let x = r * @math.cos(angle)
  let y = ORRERY_SUN_Y + r * @math.sin(angle) * @math.cos(tilt)
  let z = ORRERY_SUN_Z + r * @math.sin(angle) * @math.sin(tilt)
  (x, y, z)
}

///|
fn draw_orrery_orbit(
  surface : Surface,
  camera : OrbitCamera,
  r : Double,
  tilt : Double,
  color : Int32,
) -> Unit {
  let segs = 72
  let p0 = orrery_orbit_point(r, 0.0, tilt)
  let q0 = camera.project(p0.0, p0.1, p0.2)
  let mut px = q0.x.to_int()
  let mut py = q0.y.to_int()
  for i in 1..<=segs {
    let a = i.to_double() / segs.to_double() * 6.283185307179586
    let pt = orrery_orbit_point(r, a, tilt)
    let q = camera.project(pt.0, pt.1, pt.2)
    let qx = q.x.to_int()
    let qy = q.y.to_int()
    draw_line(surface, px, py, qx, qy, color)
    px = qx
    py = qy
  }
}

///|
fn orrery_planet_pos(
  r : Double,
  phase : Double,
  speed : Double,
  tick : Double,
  tilt : Double,
) -> (Double, Double, Double) {
  orrery_orbit_point(r, phase + tick * speed, tilt)
}

///|
fn render_showcase_orrery(t : Double) -> Unit {
  copy_surface(g_orrery_bg, g_orrery_surface)
  let tick = @math.floor(t * 60.0)
  let tick_s = tick / 60.0
  let yaw = 0.22 + t * 0.17
  let elev = 0.66 + @math.sin(t * 0.31) * 0.04
  g_orrery_camera.set_orbit(yaw, elev)
  g_orrery_camera.set_target(0.0, ORRERY_SUN_Y)
  // orbit traces
  draw_orrery_orbit(
    g_orrery_surface,
    g_orrery_camera,
    50.0,
    0.16,
    with_alpha(c_cyan, 105),
  )
  draw_orrery_orbit(
    g_orrery_surface,
    g_orrery_camera,
    78.0,
    -0.2,
    with_alpha(c_orange, 105),
  )
  draw_orrery_orbit(
    g_orrery_surface,
    g_orrery_camera,
    106.0,
    0.12,
    with_alpha(c_steel, 95),
  )
  // planet positions from deterministic tick
  let pa = orrery_planet_pos(50.0, 0.4, 1.05, tick_s, 0.16)
  let pb = orrery_planet_pos(78.0, 2.2, 0.55, tick_s, -0.2)
  let pc = orrery_planet_pos(106.0, 4.3, 0.31, tick_s, 0.12)
  let mb = orrery_orbit_point(15.0, tick_s * 2.4, 0.7)
  let mc = orrery_orbit_point(17.0, tick_s * 1.8 + 1.4, -0.5)
  g_orrery_stage.set_pos(2, pa.0, pa.1, pa.2)
  g_orrery_stage.set_pos(3, pb.0, pb.1, pb.2)
  g_orrery_stage.set_pos(4, pc.0, pc.1, pc.2)
  g_orrery_stage.set_pos(
    5,
    pb.0 + mb.0,
    pb.1 + mb.1 - ORRERY_SUN_Y,
    pb.2 + mb.2 - ORRERY_SUN_Z,
  )
  g_orrery_stage.set_pos(
    6,
    pc.0 + mc.0,
    pc.1 + mc.1 - ORRERY_SUN_Y,
    pc.2 + mc.2 - ORRERY_SUN_Z,
  )
  g_orrery_stage.set_yaw(2, t * 0.7)
  g_orrery_stage.set_yaw(3, t * 0.5 + 1.0)
  g_orrery_stage.set_yaw(4, t * 0.4 + 2.0)
  g_orrery_stage.set_yaw(5, t * 2.0)
  g_orrery_stage.set_yaw(6, t * 1.6)
  // sun halo behind objects
  let sunp = g_orrery_camera.project(0.0, ORRERY_SUN_Y, ORRERY_SUN_Z + 4.0)
  draw_pixel_glow(
    g_orrery_surface,
    round_int(sunp.x),
    round_int(sunp.y),
    34.0,
    34.0,
    c_orange,
    78,
  )
  draw_pixel_glow(
    g_orrery_surface,
    round_int(sunp.x),
    round_int(sunp.y),
    20.0,
    20.0,
    c_yellow,
    90,
  )
  render_stage(
    g_orrery_surface, g_orrery_scratch, g_orrery_stage, g_orrery_camera, 0.0, c_ink,
  )
  let label = mix(c_steel, c_slate, 0.35)
  ignore(
    draw_text(
      g_orrery_surface,
      8,
      168,
      "03 ORRERY  TICK " + tick.to_int().to_string(),
      label,
      1,
    ),
  )
}
