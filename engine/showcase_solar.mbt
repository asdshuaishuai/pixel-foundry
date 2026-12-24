///|
/// 06 Solar — pixel-3D solar system: eight sprite-slice planets (banded gas
/// giants, earth-style continents, ice worlds) orbit the glowing slice sun on
/// inclined 3-D tracks with decreasing Kepler-like angular speeds; a slice
/// moon circles Earth, Saturn gets projected front/back ring arcs, and a field
/// of orbiting dots forms the asteroid belt.
fn build_solar_bg() -> Surface {
  let s = Surface::new(320, 180)
  fill_vgrad(s, 0, 0, 320, 180, c_ink, mix(c_ink, c_navy, 0.45))
  draw_pixel_glow(s, 70, 36, 74.0, 50.0, c_plum, 60)
  draw_pixel_glow(s, 262, 130, 82.0, 52.0, c_teal, 44)
  draw_pixel_glow(s, 160, 96, 96.0, 72.0, c_navy, 40)
  s
}

///|
let g_solar_bg : Surface = build_solar_bg()

///|
let g_solar_surface : Surface = Surface::new(320, 180)

///|
let g_solar_light : StackLight = { x: -0.45, y: -0.3, z: 0.84, ambient: 0.3, }

///|
fn build_solar_models() -> FixedArray[SliceStack] {
  let m = FixedArray::make(10, SliceStack::new(1, 1, 1))
  // 0 sun
  let sun = build_sprite_sphere(15, 14, c_orange, c_yellow, c_white, c_white, 2)
  showcase_emissive_all(sun, 255)
  m[0] = sun
  // 1 Mercury (rocky)
  m[1] = build_sprite_sphere(5, 5, c_slate, c_steel, c_white, c_white, 5)
  // 2 Venus
  m[2] = build_sprite_sphere(7, 7, c_orange, c_yellow, c_white, c_yellow, 0)
  // 3 Earth
  m[3] = build_sprite_sphere(9, 9, c_navy, c_blue, c_green, c_white, 4)
  // 4 Mars
  m[4] = build_sprite_sphere(6, 6, c_plum, c_red, c_orange, c_yellow, 5)
  // 5 Jupiter (banded + spot)
  m[5] = build_sprite_sphere(13, 13, c_red, c_orange, c_yellow, c_white, 3)
  // 6 Saturn
  m[6] = build_sprite_sphere(11, 11, c_orange, c_yellow, c_white, c_ice, 3)
  // 7 Uranus
  m[7] = build_sprite_sphere(8, 8, c_teal, c_cyan, c_ice, c_white, 2)
  // 8 Neptune
  m[8] = build_sprite_sphere(8, 8, c_navy, c_blue, c_cyan, c_ice, 2)
  // 9 Moon
  m[9] = build_sprite_sphere(5, 5, c_slate, c_steel, c_white, c_white, 5)
  m
}

///|
let g_solar_models : FixedArray[SliceStack] = build_solar_models()

///|
fn solar_center_lift(count : Int32, spacing : Double, scale : Int32) -> Double {
  (count - 1).to_double() * spacing * scale.to_double() * 0.5
}

///|
fn build_solar_stage() -> Stage {
  let st = Stage::new(g_solar_light)
  // entity indices: 0 sun, 1..8 planets, 9 earth moon
  for i in 0..<10 {
    let e = StageEntity::new(g_solar_models[i])
    let sc = if i == 9 { 1 } else { 2 }
    let sp = if i == 9 { 0.8 } else { 0.8 }
    e.set_scale(sc, sp)
    e.set_shadow(0.0, 0)
    if i == 0 {
      e.set_material(StackMaterial::new(0.15, 4.0, 0.6, 0))
    } else if i == 5 || i == 6 {
      e.set_material(StackMaterial::new(0.35, 10.0, 0.25, 3))
    } else {
      e.set_material(StackMaterial::new(0.32, 10.0, 0.22, 0))
    }
    ignore(st.add(e))
  }
  st
}

///|
let solar_radii : FixedArray[Double] = FixedArray::from_array([
  24.0, 34.0, 46.0, 58.0, 78.0, 96.0, 110.0, 122.0,
])

///|
let solar_speeds : FixedArray[Double] = FixedArray::from_array([
  2.15, 1.55, 1.15, 0.88, 0.55, 0.4, 0.27, 0.2,
])

///|
let solar_phases : FixedArray[Double] = FixedArray::from_array([
  0.3, 1.7, 2.9, 4.1, 5.2, 0.9, 2.2, 3.6,
])

///|
let solar_tilts : FixedArray[Double] = FixedArray::from_array([
  0.07, 0.1, 0.0, 0.12, 0.16, 0.2, 0.24, 0.18,
])

///|
fn solar_orbit_point(
  r : Double,
  angle : Double,
  tilt : Double,
) -> (Double, Double, Double) {
  let x = r * @math.cos(angle)
  let y = r * @math.sin(angle) * @math.cos(tilt)
  let z = r * @math.sin(angle) * @math.sin(tilt)
  (x, y, z)
}

///|
fn draw_solar_orbit_dotted(
  surface : Surface,
  camera : OrbitCamera,
  r : Double,
  tilt : Double,
  color : Int32,
) -> Unit {
  let segs = 96
  for i in 0..<segs {
    let a = i.to_double() / segs.to_double() * 6.283185307179586
    let pt = solar_orbit_point(r, a, tilt)
    let q = camera.project(pt.0, pt.1, pt.2)
    let c = with_alpha(color, 74)
    surface.set_pixel(q.x.to_int(), q.y.to_int(), c)
    if i % 4 == 0 {
      surface.set_pixel(q.x.to_int() + 1, q.y.to_int(), c)
    }
  }
}

///|
fn draw_solar_arc(
  surface : Surface,
  cx : Double,
  cy : Double,
  rx : Double,
  ry : Double,
  front : Bool,
  color : Int32,
  thickness : Int32,
) -> Unit {
  let segs = 64
  let mut px = 0
  let mut py = 0
  let mut has_prev = false
  for i in 0..<=segs {
    let a = i.to_double() / segs.to_double() * 6.283185307179586
    let s = @math.sin(a)
    let is_front = s > 0.0
    if is_front == front {
      let x = cx + @math.cos(a) * rx
      let y = cy + s * ry
      let xi = round_int(x)
      let yi = round_int(y)
      if has_prev {
        draw_line_thick(surface, px, py, xi, yi, color, thickness)
      }
      px = xi
      py = yi
      has_prev = true
    } else {
      has_prev = false
    }
  }
}

///|
fn render_showcase_solar(t : Double) -> Unit {
  showcase_draw_solar(
    g_solar_surface,
    ShowcaseParams::default(),
    t,
    g_showcase_render_context,
  )
}
