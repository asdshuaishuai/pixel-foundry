///|
let g_pbr : Surface = Surface::new(320, 132)

///|
let g_pbr_scratch : Surface = Surface::new(320, 132)

///|
fn build_pbr_bg() -> Surface {
  let s = Surface::new(320, 132)
  s.clear(rgb(8, 12, 24))
  draw_grid(s, 0, 0, 320, 132, 16, rgb(20, 30, 52))
  ignore(draw_text(s, 8, 6, "METALLIC", c_steel, 1))
  ignore(draw_text(s, 112, 6, "ROUGH DIELECTRIC", c_steel, 1))
  ignore(draw_text(s, 224, 6, "COATED", c_steel, 1))
  s
}

///|
let g_pbr_bg : Surface = build_pbr_bg()

///|
fn render_pbr(t : Double) -> Unit {
  copy_surface(g_pbr_bg, g_pbr)
  let light : StackLight = {
    x: -0.45 + @math.sin(t * 0.5) * 0.15,
    y: -0.25,
    z: 0.86,
    ambient: 0.22,
  }
  let metal = slice_sphere(
    11,
    11,
    FixedArray::from_array([c_orange, c_yellow, c_white, c_white]),
    STYLE_METAL,
  )
  let dielectric = slice_sphere(
    11,
    11,
    FixedArray::from_array([c_navy, c_blue, c_cyan, c_ice]),
    STYLE_DIELECTRIC,
  )
  let coated = slice_sphere(
    11,
    11,
    FixedArray::from_array([c_red, c_orange, c_yellow, c_white]),
    STYLE_SMOOTH,
  )
  metal.build_normals()
  dielectric.build_normals()
  coated.build_normals()
  draw_stack_pbr_outlined(
    g_pbr,
    g_pbr_scratch,
    metal,
    56.0,
    104.0,
    t * 0.35,
    0.72,
    0.75,
    3,
    0.0,
    0.0,
    0.0,
    0.0,
    light,
    StackPbrMaterial::new(0.95, 0.18, 0.0, 0.1),
    c_ink,
  )
  draw_stack_pbr_outlined(
    g_pbr,
    g_pbr_scratch,
    dielectric,
    160.0,
    104.0,
    -t * 0.28,
    0.72,
    0.75,
    3,
    0.0,
    0.0,
    0.0,
    0.0,
    light,
    StackPbrMaterial::new(0.0, 0.65, 0.0, 0.2),
    c_ink,
  )
  draw_stack_pbr_outlined(
    g_pbr,
    g_pbr_scratch,
    coated,
    264.0,
    104.0,
    t * 0.22,
    0.72,
    0.75,
    3,
    0.0,
    0.0,
    0.0,
    0.0,
    light,
    StackPbrMaterial::new(0.05, 0.38, 0.85, 0.08).with_ibl(0.7),
    c_ink,
  )
}
