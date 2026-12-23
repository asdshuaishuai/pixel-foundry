///|
/// 01 Studio — pixel-3D material matrix on a turntable plinth: five gold metal
/// spheres and five blue dielectric spheres (roughness falls along each row via
/// StackMaterial specular/shininess), a clearcoat teal torus, a chalk column,
/// a warm wax orb with rim light, all drawn as sprite-slice stacks lit by a
/// shared normal-map key light while the orbit camera sweeps around the plinth.
fn build_studio_bg() -> Surface {
  let s = Surface::new(320, 180)
  for y in 0..<180 {
    let t = y.to_double() / 179.0
    let col = if t < 0.58 {
      mix(c_ink, mix(c_ink, c_navy, 0.55), t / 0.58 * 0.85)
    } else {
      mix(mix(c_ink, c_navy, 0.42), c_dark, (t - 0.58) / 0.42 * 0.55)
    }
    s.fill_rect(0, y, 320, 1, col)
  }
  // soft cyclorama light strips and a studio pool under the plinth
  s.fill_rect(0, 0, 34, 110, with_alpha(mix(c_navy, c_blue, 0.35), 26))
  s.fill_rect(286, 0, 34, 110, with_alpha(mix(c_ink, c_plum, 0.35), 26))
  draw_line(s, 0, 112, 319, 112, mix(c_ink, c_slate, 0.35))
  draw_ellipse(s, 160, 128, 142, 39, mix(c_ink, c_navy, 0.72), true)
  draw_ellipse(s, 160, 129, 120, 31, mix(c_navy, c_steel, 0.12), true)
  draw_ellipse(s, 160, 130, 88, 22, mix(c_navy, c_slate, 0.28), true)
  // faint vertical studio seams
  let mut x = 20
  while x < 320 {
    draw_line(s, x, 0, x, 110, with_alpha(c_navy, 20))
    x += 24
  }
  s
}

///|
let g_studio_bg : Surface = build_studio_bg()

///|
let g_studio_surface : Surface = Surface::new(320, 180)

///|
let g_studio_scratch : Surface = Surface::new(320, 180)

///|
let g_studio_light : StackLight = {
  x: -0.42,
  y: -0.28,
  z: 0.86,
  ambient: 0.32,
}

///|
let g_studio_camera : OrbitCamera = OrbitCamera::new(
  160.0, 112.0, 0.0, 0.72, 1.0,
)

///|
let g_studio_plinth : SliceStack = build_sprite_box(
  118, 46, 3, c_ink, c_dark, c_slate, c_steel,
)

///|
let g_studio_gold : SliceStack = build_sprite_sphere(
  13, 13, c_orange, c_yellow, c_white, c_white, 1,
)

///|
let g_studio_blue : SliceStack = build_sprite_sphere(
  13, 13, c_navy, c_blue, c_cyan, c_ice, 2,
)

///|
let g_studio_torus : SliceStack = build_sprite_torus(
  17, 7, 5.6, 2.15, c_teal, c_green, c_ice, c_white,
)

///|
let g_studio_column : SliceStack = build_sprite_column(
  11, 14, c_slate, c_steel, c_white, c_white,
)

///|
let g_studio_wax : SliceStack = build_sprite_sphere(
  15, 14, c_red, c_orange, c_yellow, c_white, 0,
)

///|
fn studio_add(
  stage : Stage,
  stack : SliceStack,
  x : Double,
  y : Double,
  z : Double,
  scale : Int32,
  spacing : Double,
  mat : StackMaterial,
  shadow_r : Double,
) -> Unit {
  let e = StageEntity::new(stack)
  e.set_pos(x, y, z)
  e.set_scale(scale, spacing)
  e.set_material(mat)
  e.set_shadow(shadow_r, 92)
  ignore(stage.add(e))
}

///|
fn build_studio_stage() -> Stage {
  let st = Stage::new(g_studio_light)
  // bevelled plinth slab
  let p = StageEntity::new(g_studio_plinth)
  p.set_pos(0.0, 4.0, 0.0)
  p.set_scale(2, 1.0)
  p.set_material(StackMaterial::new(0.12, 14.0, 0.0, 2))
  p.set_shadow(0.0, 0)
  p.set_sort_bias(-10000.0)
  ignore(st.add(p))
  // back row: gold metal spheres, roughness 0.08 -> 0.9 (spec shrinks, shininess falls)
  let gold_spec = FixedArray::from_array([0.62, 0.54, 0.46, 0.38, 0.3])
  let gold_shin = FixedArray::from_array([15.0, 12.0, 9.0, 7.0, 5.0])
  for i in 0..<5 {
    studio_add(
      st,
      g_studio_gold,
      -64.0 + i.to_double() * 32.0,
      -23.0,
      4.5,
      2,
      0.82,
      StackMaterial::new(gold_spec[i], gold_shin[i], 0.18, 0),
      12.5,
    )
  }
  // front row: blue dielectric spheres with matching roughness sweep
  let blue_spec = FixedArray::from_array([0.32, 0.27, 0.22, 0.17, 0.12])
  for i in 0..<5 {
    studio_add(
      st,
      g_studio_blue,
      -64.0 + i.to_double() * 32.0,
      18.0,
      4.5,
      2,
      0.82,
      StackMaterial::new(blue_spec[i], gold_shin[i] * 0.65, 0.1, 0),
      12.5,
    )
  }
  // clearcoat teal torus on the left, chalk column on the right, wax orb front
  studio_add(
    st,
    g_studio_torus,
    -90.0,
    36.0,
    4.5,
    2,
    0.9,
    StackMaterial::new(0.48, 18.0, 0.18, 0),
    14.0,
  )
  studio_add(
    st,
    g_studio_column,
    94.0,
    38.0,
    4.5,
    2,
    0.95,
    StackMaterial::new(0.06, 8.0, 0.12, 3),
    10.0,
  )
  studio_add(
    st,
    g_studio_wax,
    0.0,
    39.0,
    4.5,
    2,
    0.86,
    StackMaterial::new(0.12, 5.0, 0.35, 0),
    14.0,
  )
  st
}

///|
let g_studio_stage : Stage = build_studio_stage()

///|
fn render_showcase_studio(t : Double) -> Unit {
  copy_surface(g_studio_bg, g_studio_surface)
  // gentle turntable orbit + breathing elevation
  let yaw = 0.12 + @math.sin(t * 0.34) * 0.38
  let elev = 0.72 + @math.sin(t * 0.47) * 0.025
  g_studio_camera.set_orbit(yaw, elev)
  g_studio_camera.set_target(0.0, 4.0)
  render_stage(
    g_studio_surface, g_studio_scratch, g_studio_stage, g_studio_camera, 0.0, c_ink,
  )
  let label = mix(c_steel, c_slate, 0.35)
  ignore(draw_text(g_studio_surface, 8, 168, "01 STUDIO", label, 1))
}
