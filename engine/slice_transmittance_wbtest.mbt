///|
fn trans_abs(value : Double) -> Double {
  if value < 0.0 {
    -value
  } else {
    value
  }
}

///|
test "SliceTransmittance: light basis is orthonormal" {
  let lights : FixedArray[StackLight] = FixedArray::from_array([
    { x: 0.0, y: 0.0, z: 1.0, ambient: 0.2, },
    { x: -0.4, y: 0.3, z: 0.8, ambient: 0.2, },
    { x: 1.0, y: 0.0, z: 0.0, ambient: 0.2, },
    { x: 0.2, y: -0.5, z: -0.7, ambient: 0.2, },
  ])
  for light in lights {
    let b = slice_light_basis(light)
    assert_true(trans_abs(b.dx * b.rx + b.dy * b.ry + b.dz * b.rz) < 0.000001)
    assert_true(trans_abs(b.dx * b.ux + b.dy * b.uy + b.dz * b.uz) < 0.000001)
    assert_true(trans_abs(b.rx * b.ux + b.ry * b.uy + b.rz * b.uz) < 0.000001)
    assert_true(
      trans_abs(b.dx * b.dx + b.dy * b.dy + b.dz * b.dz - 1.0) < 0.000001,
    )
  }
}

///|
test "SliceTransmittance: atlas resolution and Beer-Lambert visibility" {
  let stack = SliceStack::new(3, 3, 3)
  stack.set(2, 1, 1, rgb(255, 255, 255))
  let light : StackLight = { x: 0.0, y: 0.0, z: 1.0, ambient: 0.2, }
  let atlas = build_slice_transmittance_atlas(stack, light, 32)
  assert_eq(atlas.width, 32)
  assert_eq(atlas.height, 32)
  assert_eq(atlas.count, 3)
  assert_eq(atlas.data.length(), 32 * 32 * 3)
  assert_eq(
    slice_transmittance_visibility(atlas, 2, 1, 1, 0.0, 0.0, 1.0, 0.5),
    1.0,
  )
  assert_eq(
    slice_transmittance_visibility(atlas, 0, 1, 1, 0.0, 0.0, 1.0, 0.5),
    0.5,
  )
  assert_eq(
    slice_transmittance_visibility(atlas, 0, 1, 1, 0.0, 0.0, 1.0, 0.0),
    1.0,
  )
  assert_eq(
    slice_transmittance_visibility(atlas, 0, 1, 1, 1.0, 0.0, 0.0, 0.5),
    1.0,
  )
  let larger = build_slice_transmittance_atlas(stack, light, 96)
  assert_eq(larger.width, 96)
  assert_eq(larger.data.length(), 96 * 96 * 3)
  assert_eq(
    slice_transmittance_visibility(larger, 0, 1, 1, 0.0, 0.0, 1.0, 0.5),
    0.5,
  )
}

///|
test "SliceTransmittance: premultiplied front-to-back composite" {
  let translucent = trans_composite_premultiplied(
    TRANSPARENT,
    0.25,
    0.5,
    0.75,
    0.5,
  )
  assert_eq(alpha_of(translucent), 128)
  assert_eq(red_of(translucent), 128)
  assert_eq(green_of(translucent), 255)
  assert_eq(blue_of(translucent), 255)
  let over_red = trans_composite_premultiplied(
    rgb(255, 0, 0),
    0.25,
    0.0,
    0.0,
    0.5,
  )
  assert_eq(alpha_of(over_red), 255)
  assert_eq(red_of(over_red), 191)
}

///|
test "SliceTransmittance: deterministic translucent render and absorption" {
  let stack = SliceStack::new(5, 5, 4)
  for z in 0..<4 {
    stack.slice_ellipse(z, 2, 2, 2, 2, rgba(120, 80, 200, 128))
  }
  stack.build_normals()
  let light : StackLight = { x: 0.0, y: 0.0, z: 1.0, ambient: 0.35, }
  let material = StackPbrMaterial::none()
  let clear = StackTransmittanceSettings::new(32, 4, 0.0, 0.0)
  let dense = StackTransmittanceSettings::new(32, 4, 0.0, 0.8)
  let first = Surface::new(32, 32)
  let second = Surface::new(32, 32)
  let absorbed = Surface::new(32, 32)
  draw_stack_transmittance(
    first, stack, 16.0, 24.0, 0.0, 1.0, 1.0, 1, 0.0, 0.0, 0.0, 0.0, light, material,
    clear,
  )
  draw_stack_transmittance(
    second, stack, 16.0, 24.0, 0.0, 1.0, 1.0, 1, 0.0, 0.0, 0.0, 0.0, light, material,
    clear,
  )
  draw_stack_transmittance(
    absorbed, stack, 16.0, 24.0, 0.0, 1.0, 1.0, 1, 0.0, 0.0, 0.0, 0.0, light, material,
    dense,
  )
  assert_eq(first.pixels, second.pixels)
  let alpha = alpha_of(first.get_pixel(16, 21))
  assert_true(alpha > 128 && alpha < 255)
  assert_true(first.pixels != absorbed.pixels)
}

///|
test "SliceTransmittance: Stage opt-in path" {
  let stack = slice_sphere(
    9,
    9,
    FixedArray::from_array([
      rgba(20, 80, 120, 150),
      rgba(60, 180, 220, 180),
      c_ice,
      c_white,
    ]),
    STYLE_SMOOTH,
  )
  let light : StackLight = { x: -0.4, y: -0.2, z: 0.9, ambient: 0.3, }
  let stage = Stage::new(light)
  let entity = StageEntity::new(stack)
  entity.set_scale(2, 0.8)
  entity.set_pbr(Some(StackPbrMaterial::new(0.1, 0.2, 0.7, 0.08)))
  entity.set_transmittance(
    Some(StackTransmittanceSettings::new(32, 4, 0.25, 0.2)),
  )
  ignore(Stage::add(stage, entity))
  let camera = OrbitCamera::new(24.0, 38.0, 0.3, 0.75, 1.0)
  let surface = Surface::new(48, 48)
  let scratch = Surface::new(48, 48)
  render_stage(surface, scratch, stage, camera, 0.0, c_ink)
  assert_true(alpha_of(surface.get_pixel(24, 30)) != 0)
}

///|
test "SliceTransmittance: low-resolution SDF soft shadow is opt-in" {
  let stack = SliceStack::new(9, 9, 5)
  for z in 0..<5 {
    stack.slice_ellipse(z, 4, 4, 3, 3, rgba(80, 160, 200, 170))
  }
  let light : StackLight = { x: -0.3, y: -0.2, z: 0.9, ambient: 0.3, }
  let atlas = build_slice_transmittance_atlas(stack, light, 32)
  let shadow = build_slice_soft_shadow(atlas, 2)
  assert_eq(shadow.width, 32)
  assert_eq(shadow.data.length(), 32 * 32)
  assert_true(sample_slice_soft_shadow(shadow, 0.0, 0.0) > 0)
  let settings = StackTransmittanceSettings::new(32, 4, 0.2, 0.2)
  assert_eq(settings.soft_shadow, 0.0)
  assert_eq(settings.with_soft_shadow(2.0).soft_shadow, 1.0)
  let plain = Surface::new(48, 48)
  let soft = Surface::new(48, 48)
  draw_stack_transmittance(
    plain,
    stack,
    24.0,
    38.0,
    0.0,
    0.75,
    0.8,
    1,
    0.0,
    0.0,
    0.0,
    0.0,
    light,
    StackPbrMaterial::none(),
    settings,
  )
  draw_stack_transmittance(
    soft,
    stack,
    24.0,
    38.0,
    0.0,
    0.75,
    0.8,
    1,
    0.0,
    0.0,
    0.0,
    0.0,
    light,
    StackPbrMaterial::none(),
    settings.with_soft_shadow(0.8),
  )
  assert_true(plain.pixels != soft.pixels)
}

///|
test "SliceTransmittance: settings clamp deterministic area samples" {
  let settings = StackTransmittanceSettings::new(1, 1, -2.0, 4.0)
  assert_eq(settings.atlas_size, 16)
  assert_eq(settings.area_samples, 4)
  assert_eq(settings.area_radius, 0.0)
  assert_eq(settings.absorption, 1.0)
  let wide = StackTransmittanceSettings::new(999, 8, 0.5, 0.2)
  assert_eq(wide.atlas_size, 256)
  assert_eq(wide.area_samples, 8)
}
