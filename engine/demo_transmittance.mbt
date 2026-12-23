///|
let g_transmittance : Surface = Surface::new(320, 132)

///|
let g_transmittance_scratch : Surface = Surface::new(320, 132)

///|
fn build_transmittance_bg() -> Surface {
  let s = Surface::new(320, 132)
  s.clear(rgb(7, 12, 22))
  draw_grid(s, 0, 0, 320, 132, 16, rgb(18, 28, 46))
  ignore(draw_text(s, 8, 6, "GLASS STACK", c_steel, 1))
  ignore(draw_text(s, 112, 6, "DENSE VOLUME", c_steel, 1))
  ignore(draw_text(s, 224, 6, "8-TAP AREA", c_steel, 1))
  s
}

///|
let g_transmittance_bg : Surface = build_transmittance_bg()

///|
let g_trans_glass : SliceStack = slice_sphere(
  13,
  13,
  FixedArray::from_array([
    rgba(20, 90, 130, 120),
    rgba(40, 180, 220, 150),
    rgba(150, 240, 255, 180),
    rgba(235, 255, 255, 210),
  ]),
  STYLE_DIELECTRIC,
)

///|
let g_trans_dense : SliceStack = slice_torus(
  15,
  11,
  4.2,
  1.8,
  FixedArray::from_array([
    rgba(70, 20, 110, 170),
    rgba(150, 50, 200, 190),
    rgba(235, 120, 255, 210),
    rgba(255, 220, 255, 230),
  ]),
)

///|
let g_trans_area : SliceStack = slice_sphere(
  13,
  13,
  FixedArray::from_array([
    rgba(150, 60, 10, 140),
    rgba(245, 130, 30, 165),
    rgba(255, 220, 110, 195),
    rgba(255, 250, 220, 220),
  ]),
  STYLE_SMOOTH,
)

///|
fn render_transmittance(t : Double) -> Unit {
  copy_surface(g_transmittance_bg, g_transmittance)
  let light : StackLight = {
    x: -0.5 + @math.sin(t * 0.45) * 0.2,
    y: -0.3 + @math.cos(t * 0.35) * 0.12,
    z: 0.82,
    ambient: 0.28,
  }
  let glass = StackTransmittanceSettings::new(48, 4, 0.28, 0.12)
  let dense = StackTransmittanceSettings::new(64, 4, 0.18, 0.55).with_soft_shadow(
    0.45,
  )
  let area = StackTransmittanceSettings::new(64, 8, 0.38, 0.2).with_soft_shadow(
    0.35,
  )
  draw_stack_transmittance_outlined(
    g_transmittance,
    g_transmittance_scratch,
    g_trans_glass,
    56.0,
    108.0,
    t * 0.25,
    0.72,
    0.72,
    2,
    0.0,
    0.0,
    0.0,
    0.0,
    light,
    StackPbrMaterial::new(0.05, 0.16, 0.9, 0.06).with_ibl(0.35),
    glass,
    c_ink,
  )
  draw_stack_transmittance_outlined(
    g_transmittance,
    g_transmittance_scratch,
    g_trans_dense,
    160.0,
    108.0,
    -t * 0.2,
    0.72,
    0.7,
    2,
    0.0,
    0.0,
    0.0,
    0.0,
    light,
    StackPbrMaterial::new(0.15, 0.32, 0.35, 0.12),
    dense,
    c_ink,
  )
  draw_stack_transmittance_outlined(
    g_transmittance,
    g_transmittance_scratch,
    g_trans_area,
    264.0,
    108.0,
    t * 0.18,
    0.72,
    0.72,
    2,
    0.0,
    0.0,
    0.0,
    0.0,
    light,
    StackPbrMaterial::new(0.25, 0.24, 0.55, 0.08).with_ibl(0.5),
    area,
    c_ink,
  )
}
