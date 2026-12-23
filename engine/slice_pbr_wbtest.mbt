///|
test "SlicePBR: GGX, Smith and Fresnel mathematical properties" {
  assert_true(pbr_ggx(1.0, 0.5) > pbr_ggx(0.2, 0.5))
  assert_true(pbr_smith(1.0, 1.0, 0.5) > 0.0)
  assert_true(pbr_smith(1.0, 1.0, 0.5) <= 1.000001)
  assert_true(pbr_fresnel(0.04, 1.0) == 0.04)
  assert_true(pbr_fresnel(0.04, 0.0) > 0.9)
}

///|
test "SlicePBR: deterministic metallic-roughness shading" {
  let material = StackPbrMaterial::new(0.8, 0.25, 0.4, 0.1)
  let first = pbr_shade(
    rgb(180, 90, 60),
    0.0,
    0.0,
    1.0,
    -0.4,
    -0.3,
    0.86,
    0.0,
    0.0,
    1.0,
    material,
    0.25,
  )
  let second = pbr_shade(
    rgb(180, 90, 60),
    0.0,
    0.0,
    1.0,
    -0.4,
    -0.3,
    0.86,
    0.0,
    0.0,
    1.0,
    material,
    0.25,
  )
  assert_eq(first, second)
  assert_eq(alpha_of(first), 255)
  let rough = pbr_shade(
    rgb(180, 90, 60),
    0.0,
    0.0,
    1.0,
    -0.4,
    -0.3,
    0.86,
    0.0,
    0.0,
    1.0,
    StackPbrMaterial::new(0.0, 0.9, 0.0, 0.2),
    0.25,
  )
  assert_true(first != rough)
}

///|
test "SlicePBR: stack draw and Stage opt-in path" {
  let stack = slice_sphere(
    9,
    9,
    FixedArray::from_array([c_red, c_orange, c_yellow, c_white]),
    STYLE_METAL,
  )
  stack.build_normals()
  let light : StackLight = { x: -0.4, y: -0.3, z: 0.86, ambient: 0.3, }
  let material = StackPbrMaterial::new(0.75, 0.22, 0.35, 0.08)
  let legacy = Surface::new(48, 48)
  let pbr = Surface::new(48, 48)
  draw_stack_shaded(
    legacy,
    stack,
    24.0,
    38.0,
    0.3,
    0.75,
    0.8,
    2,
    0.0,
    0.0,
    0.0,
    0.0,
    light,
    StackMaterial::new(0.4, 12.0, 0.2, 0),
  )
  draw_stack_pbr(
    pbr, stack, 24.0, 38.0, 0.3, 0.75, 0.8, 2, 0.0, 0.0, 0.0, 0.0, light, material,
  )
  assert_true(pbr.pixels != legacy.pixels)

  let stage = Stage::new(light)
  let entity = StageEntity::new(stack)
  entity.set_pos(0.0, 0.0, 0.0)
  entity.set_scale(2, 0.8)
  entity.set_pbr(Some(material))
  ignore(Stage::add(stage, entity))
  let camera = OrbitCamera::new(24.0, 38.0, 0.3, 0.75, 1.0)
  let surface = Surface::new(48, 48)
  let scratch = Surface::new(48, 48)
  render_stage(surface, scratch, stage, camera, 0.0, c_ink)
  assert_true(alpha_of(surface.get_pixel(24, 30)) != 0)
}

///|
test "SlicePBR: deterministic IBL glints are opt-in" {
  let base = StackPbrMaterial::new(0.0, 1.0, 0.0, 0.1)
  let glint = base.with_ibl(0.8)
  assert_eq(base.ibl, 0.0)
  assert_eq(glint.ibl, 0.8)
  assert_eq(glint.with_ibl(4.0).ibl, 1.0)
  let plain = pbr_shade(
    rgb(20, 30, 40),
    0.0,
    0.0,
    1.0,
    0.0,
    0.0,
    1.0,
    -0.35,
    -0.75,
    0.56,
    base,
    0.0,
  )
  let bright = pbr_shade(
    rgb(20, 30, 40),
    0.0,
    0.0,
    1.0,
    0.0,
    0.0,
    1.0,
    -0.35,
    -0.75,
    0.56,
    glint,
    0.0,
  )
  assert_true(plain != bright)
}
